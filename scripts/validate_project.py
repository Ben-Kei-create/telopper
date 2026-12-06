#!/usr/bin/env python3
"""Validate the committed Xcode wiring without requiring Xcode on Linux.

This is a structural check. It cannot replace an iOS SDK build or device test.
"""
from pathlib import Path
import json
import plistlib
import re
import struct
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def parse_openstep(source):
    """Parse the property-list subset used by project.pbxproj, checking syntax."""
    pattern = re.compile(
        r'\s+|/\*.*?\*/|//[^\n]*|"(?:\\.|[^"\\])*"|[{}()=;,]|[^\s{}()=;,"]+',
        re.DOTALL,
    )
    tokens = []
    cursor = 0
    for match in pattern.finditer(source):
        require(match.start() == cursor, f'Invalid project syntax near {source[cursor:cursor+30]!r}')
        cursor = match.end()
        token = match.group()
        if not token.isspace() and not token.startswith(('/*', '//')):
            tokens.append(token)
    require(cursor == len(source), 'Unparsed project syntax')
    index = 0

    def take():
        nonlocal index
        require(index < len(tokens), 'Unexpected end of project file')
        token = tokens[index]
        index += 1
        return token

    def expect(token):
        actual = take()
        require(actual == token, f'Expected {token!r}, found {actual!r}')

    def value():
        token = take()
        if token == '{':
            result = {}
            while index < len(tokens) and tokens[index] != '}':
                key = take()
                if key.startswith('"'):
                    key = json.loads(key)
                require(key not in result, f'Duplicate project key {key}')
                expect('=')
                result[key] = value()
                expect(';')
            expect('}')
            return result
        if token == '(':
            result = []
            while index < len(tokens) and tokens[index] != ')':
                result.append(value())
                if index < len(tokens) and tokens[index] == ',':
                    take()
                else:
                    break
            expect(')')
            return result
        require(token not in '{}()=;,', f'Expected value, found {token!r}')
        return json.loads(token) if token.startswith('"') else token

    result = value()
    require(index == len(tokens), 'Trailing project tokens')
    return result


def validate():
    project_path = ROOT / 'Telopper.xcodeproj/project.pbxproj'
    project = parse_openstep(project_path.read_text())
    objects = project['objects']
    require(project['rootObject'] in objects, 'Missing project root object')

    def check_references(value):
        if isinstance(value, dict):
            for nested in value.values():
                check_references(nested)
        elif isinstance(value, list):
            for nested in value:
                check_references(nested)
        elif isinstance(value, str) and re.fullmatch(r'[A-F0-9]{24}', value):
            require(value in objects, f'Dangling project reference {value}')
    check_references(objects)

    targets = [(key, value) for key, value in objects.items()
               if value.get('isa') == 'PBXNativeTarget' and value.get('name') == 'Telopper']
    require(len(targets) == 1, 'Expected one Telopper iOS app target')
    target_id, target = targets[0]
    require(target['productType'] == 'com.apple.product-type.application', 'App target product type is wrong')
    require(any(objects[ref]['isa'] == 'PBXSourcesBuildPhase' for ref in target['buildPhases']), 'Missing Sources phase')
    require(any(objects[ref]['isa'] == 'PBXResourcesBuildPhase' for ref in target['buildPhases']), 'Missing Resources phase')
    app_groups = [objects[ref] for ref in target['fileSystemSynchronizedGroups']]
    require(any(group.get('path') == 'App' for group in app_groups), 'App sources are not included in target')
    require(any('Info.plist' in objects[exception].get('membershipExceptions', [])
                for group in app_groups for exception in group.get('exceptions', [])),
            'Info.plist must be excluded from copied resources')
    dependencies = [objects[ref] for ref in target['packageProductDependencies']]
    require(any(dep.get('productName') == 'TelopperCore' and
                objects[dep['package']].get('relativePath') == '.' for dep in dependencies),
            'Missing local TelopperCore package product dependency')
    require((ROOT / 'Package.swift').is_file(), 'Missing Swift package manifest')
    require((ROOT / 'Sources/TelopperCore').is_dir(), 'Missing TelopperCore sources')
    app_sources = list((ROOT / 'App').rglob('*.swift'))
    require(any('@main' in path.read_text() for path in app_sources), 'No SwiftUI app entry point')
    config_list = objects[target['buildConfigurationList']]
    for ref in config_list['buildConfigurations']:
        settings = objects[ref]['buildSettings']
        require(settings.get('ASSETCATALOG_COMPILER_APPICON_NAME') == 'AppIcon', 'Missing AppIcon build setting')
        require(settings['INFOPLIST_FILE'] == 'App/Info.plist', 'Wrong Info.plist build setting')
        require(settings['TARGETED_DEVICE_FAMILY'] == '1', 'Expected iPhone-only support')
        for key in ('SUPPORTS_MACCATALYST', 'SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD',
                    'SUPPORTS_XR_DESIGNED_FOR_IPHONE_IPAD'):
            require(settings.get(key) == 'NO', f'Unexpected non-iPhone support: {key}')

    info = plistlib.loads((ROOT / 'App/Info.plist').read_bytes())
    for key in ('NSMicrophoneUsageDescription', 'NSSpeechRecognitionUsageDescription'):
        require(bool(info.get(key)), f'Missing permission explanation: {key}')
    require(info.get('UIBackgroundModes') == ['audio'], 'Expected audio-only background mode')
    require(not info.get('NSAppTransportSecurity', {}).get('NSAllowsArbitraryLoads'), 'Unexpected insecure networking allowance')
    for filename in info.get('UIAppFonts', []):
        matches = list((ROOT / 'App').rglob(filename))
        require(len(matches) == 1, f'Font missing or ambiguous: {filename}')
    require(set(info.get('UIAppFonts', [])) == {'NotoSansJP.ttf', 'NotoSansJPBlack.ttf', 'Inter.ttf'},
            'Expected bundled Japanese body/display and Latin fonts')
    for path in (ROOT / 'App/Assets.xcassets').rglob('Contents.json'):
        catalog_entry = json.loads(path.read_text())
        for image in catalog_entry.get('images', []):
            if 'filename' in image:
                require((path.parent / image['filename']).is_file(), f'Missing asset image: {image["filename"]}')
    app_icons = ROOT / 'App/Assets.xcassets/AppIcon.appiconset'
    icons = json.loads((app_icons / 'Contents.json').read_text())['images']
    require({image['filename'] for image in icons} == {'app_icon.png', 'app_icon_dark.png'},
            'Expected both default and dark app icons')
    for icon in icons:
        header = (app_icons / icon['filename']).read_bytes()[:26]
        require(len(header) == 26 and header[:8] == b'\x89PNG\r\n\x1a\n'
                and struct.unpack('>IIBB', header[16:26]) == (1024, 1024, 8, 2),
                f'Expected a 1024 × 1024 RGB PNG for {icon["filename"]}')
    scheme = ET.parse(ROOT / 'Telopper.xcodeproj/xcshareddata/xcschemes/Telopper.xcscheme')
    test_targets = {key for key, value in objects.items()
                    if value.get('productType') == 'com.apple.product-type.bundle.unit-test'}
    for ref in scheme.findall('.//BuildableReference'):
        require(ref.attrib['BlueprintIdentifier'] in {target_id} | test_targets,
                'Scheme points to an unknown target')
        require(ref.attrib['ReferencedContainer'] == 'container:Telopper.xcodeproj', 'Scheme points to wrong project')
    require(any(ref.attrib['BlueprintIdentifier'] in test_targets
                for ref in scheme.findall('.//Testables//BuildableReference')),
            'Scheme must run the native recording regression tests')
    require(scheme.find('.//LaunchAction/BuildableProductRunnable') is not None, 'Scheme has no runnable app')
    print(f'Project structure OK: {len(objects)} objects, {len(app_sources)} Swift app files, bundled fonts, permissions and shared scheme.')


if __name__ == '__main__':
    try:
        validate()
    except (ValueError, KeyError, OSError, ET.ParseError) as error:
        print(f'Project validation failed: {error}', file=sys.stderr)
        sys.exit(1)
