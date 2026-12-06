import Foundation

/// Aho–Corasick index: walk the subtitle once, following suffix links when a word ends or diverges.
struct GlossaryIndex: Sendable {
    struct Match {
        let termIndex: Int
        let range: Range<Int>
    }

    private struct Node: Sendable {
        var edges: [Character: Int] = [:]
        var fallback = 0
        var outputLink: Int?
        var patterns: [Int] = []
    }

    private struct Pattern: Sendable {
        let termIndex: Int
        let length: Int
        let katakana: Bool
        let latin: Bool
        let singleKanji: Bool
        let wholeKanjiWord: Bool
        let blockedSuffixes: [[Character]]
        let blockedPrefixes: [[Character]]

        func permits(in characters: [Character], range: Range<Int>) -> Bool {
            let before = range.lowerBound > 0 ? characters[range.lowerBound - 1] : nil
            let after = range.upperBound < characters.count ? characters[range.upperBound] : nil
            if katakana && (GlossaryIndex.isKatakana(before) || GlossaryIndex.isKatakana(after)) { return false }
            if latin && (GlossaryIndex.isLatinWord(before) || GlossaryIndex.isLatinWord(after)) { return false }
            if singleKanji && (GlossaryIndex.isKanji(before) || GlossaryIndex.isKanji(after)) { return false }
            if wholeKanjiWord && (GlossaryIndex.isKanji(before) || GlossaryIndex.isKanji(after)) { return false }
            if blockedPrefixes.contains(where: { characters[..<range.lowerBound].suffix($0.count).elementsEqual($0) }) { return false }
            return !blockedSuffixes.contains { characters[range.upperBound...].starts(with: $0) }
        }
    }

    private let nodes: [Node]
    private let patterns: [Pattern]
    let canonicalIndices: [Int]
    private let canonicalIndexSet: Set<Int>

    init(terms: [GlossaryTerm]) {
        var nodes = [Node()]
        var patterns: [Pattern] = []
        var seenTerms: Set<String> = []
        var canonicalIndices: [Int] = []

        for (termIndex, term) in terms.enumerated() {
            if seenTerms.insert(term.id).inserted {
                canonicalIndices.append(termIndex)
            }
            let suffixes = term.blockedSuffixes.map { Array(Self.normalized($0)) }
            let prefixes = term.blockedPrefixes.map { Array(Self.normalized($0)) }
            var seenSpellings: Set<String> = []
            let spellings = (term.requiresContext == true ? [] : [term.term] + term.aliases) + (term.contextPhrases ?? [])
            for rawSpelling in spellings {
                let spelling = Self.normalized(rawSpelling)
                guard !spelling.isEmpty, seenSpellings.insert(spelling).inserted else { continue }
                var node = 0
                for character in spelling {
                    if let next = nodes[node].edges[character] {
                        node = next
                    } else {
                        let next = nodes.count
                        nodes[node].edges[character] = next
                        nodes.append(Node())
                        node = next
                    }
                }
                nodes[node].patterns.append(patterns.count)
                patterns.append(Pattern(termIndex: termIndex, length: spelling.count,
                                        katakana: spelling.allSatisfy { Self.isKatakana($0) },
                                        latin: spelling.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == " ") },
                                        singleKanji: spelling.count == 1 && Self.isKanji(spelling.first),
                                        wholeKanjiWord: term.matchesWholeKanjiWord == true && spelling.allSatisfy { Self.isKanji($0) },
                                        blockedSuffixes: suffixes, blockedPrefixes: prefixes))
            }
        }

        var queue = Array(nodes[0].edges.values)
        var cursor = 0
        while cursor < queue.count {
            let parent = queue[cursor]
            cursor += 1
            let edges = nodes[parent].edges
            for (character, child) in edges {
                var fallback = nodes[parent].fallback
                while fallback != 0 && nodes[fallback].edges[character] == nil {
                    fallback = nodes[fallback].fallback
                }
                let next = nodes[fallback].edges[character] ?? 0
                nodes[child].fallback = next
                nodes[child].outputLink = nodes[next].patterns.isEmpty ? nodes[next].outputLink : next
                queue.append(child)
            }
        }

        self.nodes = nodes
        self.patterns = patterns
        self.canonicalIndices = canonicalIndices
        canonicalIndexSet = Set(canonicalIndices)
    }

    func isCanonical(_ index: Int) -> Bool { canonicalIndexSet.contains(index) }

    func scan(_ text: String, onMatch: (Match) -> Void) {
        guard !text.isEmpty, !patterns.isEmpty else { return }
        let characters = Array(Self.normalized(text))
        var node = 0
        // As with the previous per-spelling search, never count overlapping copies of one spelling.
        var nextStart: [Int: Int] = [:]
        for (index, character) in characters.enumerated() {
            while node != 0 && nodes[node].edges[character] == nil {
                node = nodes[node].fallback
            }
            node = nodes[node].edges[character] ?? 0
            var output: Int? = node
            while let current = output {
                for patternID in nodes[current].patterns {
                    let pattern = patterns[patternID]
                    let range = (index + 1 - pattern.length)..<(index + 1)
                    guard range.lowerBound >= nextStart[patternID, default: 0] else { continue }
                    nextStart[patternID] = range.upperBound
                    if pattern.permits(in: characters, range: range) {
                        onMatch(Match(termIndex: pattern.termIndex, range: range))
                    }
                }
                output = nodes[current].outputLink
            }
        }
    }

    private static func normalized(_ text: String) -> String {
        text.precomposedStringWithCompatibilityMapping.lowercased()
    }

    private static func isKatakana(_ character: Character?) -> Bool {
        character?.unicodeScalars.allSatisfy {
            (0x30A1...0x30FA).contains($0.value) || (0x30FC...0x30FF).contains($0.value)
        } ?? false
    }

    private static func isLatinWord(_ character: Character?) -> Bool {
        guard let character else { return false }
        return character.isASCII && (character.isLetter || character.isNumber || character == "_")
    }

    private static func isKanji(_ character: Character?) -> Bool {
        character?.unicodeScalars.contains {
            (0x3400...0x9FFF).contains($0.value) || (0x20000...0x3134F).contains($0.value)
        } ?? false
    }
}
