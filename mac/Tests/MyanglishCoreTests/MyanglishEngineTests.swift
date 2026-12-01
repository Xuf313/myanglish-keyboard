import Foundation
import Testing
@testable import MyanglishCore

@Test func topCandidate() {
    #expect(sharedEngine.candidates(for: "ny kg lah").first == "နေကောင်းလား")
}

@Test func parityWithNode() throws {
    for entry in try loadParity() {
        #expect(sharedEngine.candidates(for: entry.input) == entry.candidates, "\(entry.input)")
    }
}

@Test func missingResourceThrows() {
    #expect(throws: EngineError.self) {
        try MyanglishEngine(scriptURL: URL(fileURLWithPath: "/nonexistent.js"), dataURL: distURL("data.json"))
    }
}

@Test func corruptDataThrows() {
    #expect(throws: EngineError.self) {
        try MyanglishEngine(scriptURL: distURL("myanglish-engine.js"), dataURL: distURL("myanglish-engine.js"))
    }
}

@Test func keystrokeSpeed() {
    _ = sharedEngine.candidates(for: "warm up")
    for input in ["nykglahbitesrdlbrsrrmall", Array(repeating: "ny kg", count: 30).joined(separator: " ")] {
        for length in 1...input.count {
            let started = ContinuousClock.now
            _ = sharedEngine.candidates(for: String(input.prefix(length)))
            #expect(ContinuousClock.now - started < .milliseconds(20))
        }
    }
}
