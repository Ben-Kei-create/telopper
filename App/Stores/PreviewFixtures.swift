#if DEBUG
import Foundation
import TelopperCore

/// Explicit screenshot fixtures. These are never written to the user's repository.
enum PreviewFixtures {
    static let periodSession = makeSession(offset: -172_800, lines: [
        "ファミコンと写ルンですの話。",
        "黒板と黒板消し、時間割を見ていた。"
    ])
    static let sessions: [RecordingSession] = [
        makeSession(offset: 0, lines: [
            "週末はサウナで整うのが楽しみ。",
            "このお店、コスパがいいよね。",
            "最近の推しはこの音楽。"
        ]),
        makeSession(offset: -86_400, lines: [
            "この写真、なんだかエモいね。",
            "移動時間も楽しめるとタイパがいい。",
            "あの映画、オチとフラグが伏線になってたね。",
            "帰りはカフェインを控えてチルしよう。",
            "またサウナに行こう。コスパもいいし。"
        ]),
        periodSession
    ]

    private static func makeSession(offset: TimeInterval, lines: [String]) -> RecordingSession {
        let start = Date(timeIntervalSince1970: 1_796_198_400 + offset)
        var scheduler = TelopScheduler()
        var segments: [TranscriptSegment] = []
        for (index, line) in lines.enumerated() {
            let time = Double(index) * 12
            segments.append(TranscriptSegment(text: line, startTime: time, endTime: time + 8))
            _ = scheduler.process(text: line, at: time + 1)
            _ = scheduler.process(text: "", at: time + 9)
        }
        return RecordingSession(startedAt: start, endedAt: start.addingTimeInterval(Double(lines.count) * 12),
                                style: .variety, segments: segments, telops: scheduler.events)
    }
}
#endif
