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

@Test func fromMyanglishSwitchesToLastLatinSource() {
    var history = SwitchHistory(defaultLatin: "com.apple.keylayout.ABC", defaultNonLatin: "org.myanglish.inputmethod.Myanglish")
    history.record(sourceID: "com.apple.keylayout.ABC", isLatin: true)
    history.record(sourceID: "org.myanglish.inputmethod.Myanglish", isLatin: false)
    #expect(history.target(fromLatin: false) == "com.apple.keylayout.ABC")
}

@Test func fromLatinSwitchesToLastNonLatinSource() {
    var history = SwitchHistory(defaultLatin: "com.apple.keylayout.ABC", defaultNonLatin: "org.myanglish.inputmethod.Myanglish")
    history.record(sourceID: "com.apple.inputmethod.Korean.2SetKorean", isLatin: false)
    history.record(sourceID: "com.apple.keylayout.ABC", isLatin: true)
    #expect(history.target(fromLatin: true) == "com.apple.inputmethod.Korean.2SetKorean")
}

@Test func defaultsBeforeAnyHistory() {
    let history = SwitchHistory(defaultLatin: "com.apple.keylayout.ABC", defaultNonLatin: "org.myanglish.inputmethod.Myanglish")
    #expect(history.target(fromLatin: true) == "org.myanglish.inputmethod.Myanglish")
    #expect(history.target(fromLatin: false) == "com.apple.keylayout.ABC")
}
