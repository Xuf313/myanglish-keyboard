import Testing
@testable import MyanglishCore

@Test func tapSwitchesSource() {
    var tracker = LanguageKeyTracker()
    tracker.keyDown(at: 10.0)
    #expect(tracker.keyUp(at: 10.1) == .switchSource)
}

@Test func holdTurnsCapsLockOn() {
    var tracker = LanguageKeyTracker()
    tracker.keyDown(at: 10.0)
    #expect(tracker.keyUp(at: 10.6) == .capsLockOn)
}

@Test func tapAfterHoldTurnsCapsLockOffWithoutSwitching() {
    var tracker = LanguageKeyTracker()
    tracker.keyDown(at: 10.0)
    _ = tracker.keyUp(at: 10.6)
    tracker.keyDown(at: 12.0)
    #expect(tracker.keyUp(at: 12.1) == .capsLockOff)
    tracker.keyDown(at: 13.0)
    #expect(tracker.keyUp(at: 13.1) == .switchSource)
}

@Test func keyUpWithoutKeyDownDoesNothing() {
    var tracker = LanguageKeyTracker()
    #expect(tracker.keyUp(at: 10.0) == .none)
}

private let keyboards = ["com.apple.keylayout.ABC", "com.apple.inputmethod.Korean.2SetKorean", "org.myanglish.inputmethod.Myanglish"]

@Test func cycleMovesToNextKeyboard() {
    #expect(SourceCycle.next(after: "com.apple.keylayout.ABC", in: keyboards) == "com.apple.inputmethod.Korean.2SetKorean")
}

@Test func cycleWrapsAroundToFirst() {
    #expect(SourceCycle.next(after: "org.myanglish.inputmethod.Myanglish", in: keyboards) == "com.apple.keylayout.ABC")
}

@Test func cycleFromUnlistedSourceStartsAtFirst() {
    #expect(SourceCycle.next(after: "com.apple.keylayout.US", in: keyboards) == "com.apple.keylayout.ABC")
}

@Test func cycleWithOneKeyboardHasNowhereToGo() {
    #expect(SourceCycle.next(after: "com.apple.keylayout.ABC", in: ["com.apple.keylayout.ABC"]) == nil)
    #expect(SourceCycle.next(after: "com.apple.keylayout.ABC", in: []) == nil)
}
