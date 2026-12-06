import Foundation

extension GlossaryCatalog {
    /// Received drafts retained for the final editorial pass. They do not affect recording,
    /// challenge targets, completion rates, or summaries until explicitly reviewed.
    public static let pendingTerms: [GlossaryTerm] = [
        receivedChatGPTDaily001Vocabulary,
        receivedChatGPTDaily002Vocabulary,
        receivedClaudeDaily001Batch2Vocabulary,
        receivedClaudeDaily001Vocabulary,
        receivedClaudeNews003Vocabulary,
        receivedClaudeNews003bVocabulary,
        receivedGeminiEverydayLifestyle001Vocabulary,
        receivedGeminiHobby001Vocabulary,
        receivedGeminiMixed001Vocabulary,
        receivedGeminiYojijukugo001Vocabulary,
        receivedHobbyVocabulary,
        receivedNews002Vocabulary,
        receivedPeopleVocabulary,
        receivedPoliticsEconomyVocabulary,
        reviewedNewsVocabulary,
        reviewedScienceVocabulary,
    ].flatMap { $0 }
}
