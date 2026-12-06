import Foundation

extension GlossaryCatalog {
    private struct VocabularyBatch: Decodable {
        let schemaVersion: Int
        let batchId: String
        let entries: [GlossaryTerm]
    }

    /// Published packs only. Received, unreviewed candidates are never loaded here.
    static let bundledVocabulary: [GlossaryTerm] = {
        do {
            func data(_ name: String) throws -> Data {
                guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
                    throw CocoaError(.fileNoSuchFile)
                }
                return try Data(contentsOf: url)
            }
            let decoder = JSONDecoder()
            let files = try decoder.decode([String].self, from: data("vocabulary-manifest"))
            return try files.flatMap { name in
                let batch = try decoder.decode(VocabularyBatch.self, from: data(name))
                guard batch.schemaVersion == 1, batch.batchId == name else {
                    throw CocoaError(.coderReadCorrupt)
                }
                return batch.entries
            }
        } catch {
            assertionFailure("Published vocabulary resources could not be loaded: \(error)")
            return []
        }
    }()
}
