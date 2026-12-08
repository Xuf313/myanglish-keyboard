import Foundation
@testable import MyanglishCore

let distDirectory = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("../../../dist", isDirectory: true)
    .standardized

func distURL(_ name: String) -> URL {
    distDirectory.appendingPathComponent(name)
}

let sharedEngine: MyanglishEngine = try! MyanglishEngine(scriptURL: distURL("myanglish-engine.js"), dataURL: distURL("data.json"))

struct ParityEntry: Decodable {
    let input: String
    let candidates: [String]
}

func loadParity() throws -> [ParityEntry] {
    try JSONDecoder().decode([ParityEntry].self, from: Data(contentsOf: distURL("parity.json")))
}

final class FixedSource: CandidateSource {
    let fixedCandidates: [String]
    init(_ fixedCandidates: [String]) { self.fixedCandidates = fixedCandidates }
    func candidates(for input: String, history: [TypedWord]) -> [String] { input.isEmpty ? [] : fixedCandidates }
}
