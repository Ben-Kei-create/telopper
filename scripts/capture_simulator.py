#!/usr/bin/env python3
"""Capture the actual Debug iOS app in an installed Apple simulator.

Run on a Mac after the CI simulator build. The demo uses the app's existing
sample conversation; it does not exercise microphone capture or recognition.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import struct
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]


def run(*arguments: str, timeout: int = 60) -> str:
    print("Running: " + " ".join(arguments), flush=True)
    result = subprocess.run(
        arguments, cwd=ROOT, check=True, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout,
    )
    if result.stderr.strip():
        print(result.stderr.strip(), flush=True)
    return result.stdout.strip()


def version_numbers(version: str) -> tuple[int, ...]:
    return tuple(int(component) for component in re.findall(r'\d+', version))


def choose_device(devices: dict, sdk_version: str) -> tuple[str, dict]:
    candidates = []
    supported_version = version_numbers(sdk_version)[:2]
    for runtime, entries in devices.items():
        if '.iOS-' not in runtime:
            continue
        # Device-specific runtime suffixes are not newer iOS releases.
        runtime_version = version_numbers(runtime.rsplit('.iOS-', 1)[1])[:2]
        if runtime_version[:2] > supported_version:
            continue
        for device in entries:
            if device.get('isAvailable') and device.get('name', '').startswith('iPhone'):
                candidates.append((runtime, device, runtime_version))
    if not candidates:
        raise RuntimeError('No available iPhone simulator compatible with the selected iOS SDK.')
    runtime, device, _ = max(candidates, key=lambda candidate: (
        candidate[2], 'Pro Max' in candidate[1]['name'], candidate[1]['name'],
    ))
    return runtime, device


def png_metadata(path: Path) -> dict:
    data = path.read_bytes()
    if data[:8] != b'\x89PNG\r\n\x1a\n' or data[12:16] != b'IHDR':
        raise RuntimeError(f'Simulator did not produce a valid PNG: {path.name}')
    width, height = struct.unpack('>II', data[16:24])
    return {
        'file': path.name, 'width': width, 'height': height,
        'sha256': hashlib.sha256(data).hexdigest(),
    }


def capture(app: Path, output: Path, requested_device: str | None = None) -> None:
    app = app.resolve()
    output = output.resolve()
    if not app.is_dir():
        raise FileNotFoundError(f'Build the simulator app before capturing: {app}')
    with (app / 'Info.plist').open('rb') as plist_file:
        bundle_id = plistlib.load(plist_file)['CFBundleIdentifier']
    if '$(' in bundle_id:
        raise RuntimeError('Capture requires the built app with a resolved bundle identifier.')

    sdk_version = run('xcrun', '--sdk', 'iphonesimulator', '--show-sdk-version')
    inventory = json.loads(run('xcrun', 'simctl', 'list', 'devices', 'available', '-j'))
    if requested_device:
        inventory['devices'] = {
            runtime: [device for device in devices if device['udid'] == requested_device]
            for runtime, devices in inventory['devices'].items()
        }
    runtime, device = choose_device(inventory['devices'], sdk_version)
    device_id = device['udid']
    was_booted = device['state'] == 'Booted'
    output.mkdir(parents=True, exist_ok=True)
    print(f"Capturing actual app on {device['name']} / {runtime} / {device_id}", flush=True)
    screenshots = []

    try:
        if not was_booted:
            run('xcrun', 'simctl', 'boot', device_id)
        print(f'Waiting for simulator {device_id} to finish booting', flush=True)
        subprocess.run(['xcrun', 'simctl', 'bootstatus', device_id, '-b'], check=True, timeout=420)
        # The initial SpringBoard startup can finish after bootstatus reports ready.
        time.sleep(20)
        run('xcrun', 'simctl', 'ui', device_id, 'appearance', 'light')
        run('xcrun', 'simctl', 'status_bar', device_id, 'override',
            '--time', '9:41', '--batteryState', 'charged', '--batteryLevel', '100',
            '--wifiMode', 'active', '--wifiBars', '3')
        run('xcrun', 'simctl', 'install', device_id, str(app))

        screens = (
            ('01-home.png', None),
            ('02-consent.png', '-TELOPPER_CONSENT'),
            ('03-demo.png', '-TELOPPER_DEMO'),
            ('04-encyclopedia.png', '-TELOPPER_ENCYCLOPEDIA'),
            ('05-word-detail.png', '-TELOPPER_WORD_DETAIL'),
            ('06-session-words.png', '-TELOPPER_SESSION_WORDS'),
            ('07-session-detail.png', '-TELOPPER_SESSION_DETAIL'),
            ('08-home-data.png', '-TELOPPER_HOME_DATA'),
            ('09-recording-options.png', '-TELOPPER_OPTIONS'),
            ('10-word-suggestion.png', '-TELOPPER_SUGGESTION'),
            ('11-challenge.png', '-TELOPPER_CHALLENGE_DEMO'),
            ('12-conversation-scenes.png', '-TELOPPER_SCENES'),
            ('13-period-recap.png', '-TELOPPER_PERIOD_RECAP'),
            ('14-recording-results.png', '-TELOPPER_RESULTS'),
            ('15-discovery-settings.png', '-TELOPPER_DISCOVERY_SETTINGS'),
            ('16-plus-preview.png', '-TELOPPER_PLUS_PREVIEW'),
        )
        for filename, route_argument in screens:
            arguments = ['xcrun', 'simctl', 'launch', '--terminate-running-process',
                         device_id, bundle_id, '-SCREENSHOT_MODE']
            if route_argument:
                arguments.append(route_argument)
            run(*arguments)
            # The app presents the requested real screen. The demo's first sample
            # phrase appears at one second; capture while its telops are active.
            time.sleep(8 if route_argument == "-TELOPPER_RESULTS" else 3)
            screenshot = output / filename
            run('xcrun', 'simctl', 'io', device_id, 'screenshot', '--type=png', str(screenshot))
            entry = png_metadata(screenshot)
            entry['launchArguments'] = ['-SCREENSHOT_MODE'] + ([route_argument] if route_argument else [])
            entry['usesSampleConversation'] = route_argument in {
                '-TELOPPER_DEMO', '-TELOPPER_ENCYCLOPEDIA', '-TELOPPER_WORD_DETAIL',
                '-TELOPPER_SESSION_WORDS', '-TELOPPER_SESSION_DETAIL',
                '-TELOPPER_HOME_DATA',
                '-TELOPPER_CHALLENGE_DEMO',
                '-TELOPPER_SCENES', '-TELOPPER_PERIOD_RECAP',
                '-TELOPPER_RESULTS',
            }
            screenshots.append(entry)
            print(f"Saved {filename}: {entry['width']} x {entry['height']}", flush=True)

        metadata = {
            'capturedAtUTC': datetime.now(timezone.utc).isoformat(),
            'commit': run('git', 'rev-parse', 'HEAD'),
            'repository': os.environ.get('GITHUB_REPOSITORY', 'Ben-Kei-create/telopper'),
            'xcode': run('xcodebuild', '-version'),
            'sdkVersion': sdk_version,
            'device': {'name': device['name'], 'udid': device_id, 'runtime': runtime},
            'bundleIdentifier': bundle_id,
            'nativeScreenshots': True,
            'captureTool': 'xcrun simctl io screenshot',
            'imagesModified': False,
            'microphoneUsed': False,
            'audioRecognitionTested': False,
            'note': 'Debug build of the actual SwiftUI app. Demo and encyclopedia/history preview routes use clearly identified sample conversations in memory, without microphone or persisted history changes. These are implementation previews, not App Store submission images.',
            'screenshots': screenshots,
        }
        (output / 'metadata.json').write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + '\n')
    finally:
        # Clean up only the device selected by this script, using its exact UDID.
        subprocess.run(['xcrun', 'simctl', 'status_bar', device_id, 'clear'], check=False, timeout=30)
        if not was_booted:
            subprocess.run(['xcrun', 'simctl', 'shutdown', device_id], check=False, timeout=30)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--app', type=Path,
                        default=Path('/tmp/telopper-derived/Build/Products/Debug-iphonesimulator/Telopper.app'))
    parser.add_argument('--output', type=Path, default=ROOT / 'artifacts/screenshots')
    parser.add_argument('--device', help='Optional available iPhone simulator UDID.')
    options = parser.parse_args()
    try:
        capture(options.app, options.output, options.device)
    except subprocess.CalledProcessError as error:
        print(error.stdout or '', flush=True)
        print(error.stderr or '', flush=True)
        raise
