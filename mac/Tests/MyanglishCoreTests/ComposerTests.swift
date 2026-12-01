import Testing
@testable import MyanglishCore

private func makeComposer() -> Composer { Composer(source: sharedEngine) }

@discardableResult
private func typeAll(_ composer: Composer, _ text: String) -> ComposerState {
    var state = composer.flush()
    for character in text { state = composer.handleKey(String(character)) }
    return state
}

private let idle = ComposerState(committed: "", composition: "", candidates: [], highlight: 0, passThrough: false, english: false)

@Test func spaceStaysInComposition() { let composer = makeComposer(); typeAll(composer, "bite sr"); #expect(composer.handleKey("a").composition == "bite sra") }
@Test func candidatesUpdateWhileTyping() { #expect(typeAll(makeComposer(), "bite sr dl").candidates.first == "ဗိုက်ဆာတယ်") }
@Test func enterCommitsTop() { let composer = makeComposer(); typeAll(composer, "bite sr dl"); #expect(composer.handleKey("Enter").committed == "ဗိုက်ဆာတယ်") }
@Test func compositionClearsAfterCommit() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("Enter").composition == "") }
@Test func enterWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Enter").passThrough) }
@Test func digitRightAfterLetterPicks() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("2").committed == sharedEngine.candidates(for: "bite")[1]) }
@Test func digitAfterDigitIsTyped() { let composer = makeComposer(); typeAll(composer, "nga 5"); #expect(composer.handleKey("2").composition == "nga 52") }
@Test func digitSixAfterLetterIsTyped() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("7").composition == "bite7") }
@Test func optionDigitAfterLetterIsTyped() { let composer = makeComposer(); typeAll(composer, "m"); let state = composer.handleKey("Alt+2"); #expect(state.composition == "m2"); #expect(state.committed == "") }
@Test func digitWhileComposingIsTyped() { let composer = makeComposer(); typeAll(composer, "nga "); let state = composer.handleKey("5"); #expect(state.composition == "nga 5"); #expect(state.committed == "") }
@Test func optionDigitWithEmptyCompositionInsertsDigit() { let state = makeComposer().handleKey("Alt+1"); #expect(state.committed == "1"); #expect(!state.passThrough) }
@Test func tabCommitsAsTyped() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("Tab").committed == "bite") }
@Test func tabWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Tab").passThrough) }
@Test func periodAddsBurmeseFullStop() { let composer = makeComposer(); typeAll(composer, "ny kg lah"); #expect(composer.handleKey(".").committed == "နေကောင်းလား။") }
@Test func commaAddsBurmeseComma() { let composer = makeComposer(); typeAll(composer, "bite sr dl"); #expect(composer.handleKey(",").committed == "ဗိုက်ဆာတယ်၊") }

@Test func escapeCancels() {
    let composer = makeComposer()
    typeAll(composer, "bite")
    let state = composer.handleKey("Escape")
    #expect(state.composition == "")
    #expect(state.committed == "")
    #expect(!state.passThrough)
}

@Test func backspaceEdits() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("Backspace").composition == "bit") }
@Test func backspaceWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Backspace").passThrough) }

@Test func arrowMovesHighlightThenEnterCommitsIt() {
    let composer = makeComposer()
    typeAll(composer, "bite")
    _ = composer.handleKey("ArrowDown")
    #expect(composer.handleKey("Enter").committed == sharedEngine.candidates(for: "bite")[1])
}

@Test func arrowUpStopsAtFirst() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("ArrowUp").highlight == 0) }
@Test func spaceWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey(" ").passThrough) }
@Test func digitWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("3").passThrough) }

@Test func otherPunctuationCommitsThenPassesThrough() {
    let composer = makeComposer()
    typeAll(composer, "ny kg lah")
    let state = composer.handleKey("?")
    #expect(state.committed == "နေကောင်းလား")
    #expect(state.passThrough)
}

@Test func backslashWordStaysLatin() { let composer = makeComposer(); typeAll(composer, "\\Htet ny kg lah"); #expect(composer.handleKey("Enter").committed == "Htet နေကောင်းလား") }
@Test func suggestionsStayWhileStartingNewWord() { #expect(!typeAll(makeComposer(), "ny k").candidates.isEmpty) }

@Test(arguments: ["ArrowLeft", "ArrowRight", "Home", "End", "Delete", "PageUp", "PageDown"])
func caretKeySwallowedWhileComposing(key: String) {
    let composer = makeComposer()
    typeAll(composer, "bite")
    let state = composer.handleKey(key)
    #expect(state.composition == "bite")
    #expect(state.committed == "")
    #expect(!state.passThrough)
}

@Test func shortcutCommitsHighlightedThenPassesThrough() {
    let composer = makeComposer()
    typeAll(composer, "bite sr dl")
    let state = composer.handleKey("Shortcut")
    #expect(state.committed == "ဗိုက်ဆာတယ်")
    #expect(state.passThrough)
    #expect(state.composition == "")
}

@Test func shortcutWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Shortcut").passThrough) }
@Test func arrowLeftWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("ArrowLeft").passThrough) }

@Test func flushCommitsHighlighted() {
    let composer = makeComposer()
    typeAll(composer, "bite")
    _ = composer.handleKey("ArrowDown")
    let state = composer.flush()
    #expect(state.committed == sharedEngine.candidates(for: "bite")[1])
    #expect(state.composition == "")
    #expect(!state.passThrough)
    #expect(!composer.isComposing)
}

@Test func flushWhenIdle() { #expect(makeComposer().flush() == idle) }

@Test func isComposingTracksComposition() {
    let composer = makeComposer()
    #expect(!composer.isComposing)
    _ = composer.handleKey("b")
    #expect(composer.isComposing)
}

@Test func pickBeyondCandidatesIgnored() {
    let composer = Composer(source: FixedSource(["ဗိုက်", "ဘိုက်"]))
    _ = composer.handleKey("b")
    let state = composer.handleKey("4")
    #expect(state.committed == "")
    #expect(state.composition == "b")
    #expect(!state.passThrough)
}

@Test(arguments: ["Shift", "Dead", "Process", "Unidentified"])
func namedNonShortcutKeyKeepsComposition(key: String) {
    let composer = makeComposer()
    typeAll(composer, "\\")
    let state = composer.handleKey(key)
    #expect(state.composition == "\\")
    #expect(state.committed == "")
}

@Test func resetDropsCompositionWithoutCommitting() {
    let composer = makeComposer()
    typeAll(composer, "ny kg")
    composer.reset()
    #expect(!composer.isComposing)
    #expect(composer.handleKey("x").composition == "x")
}

@Test func languageToggleCommitsHighlightedAndEntersEnglish() {
    let composer = makeComposer()
    typeAll(composer, "bite sr dl")
    let state = composer.handleKey("LanguageToggle")
    #expect(state.committed == "ဗိုက်ဆာတယ်")
    #expect(state.composition == "")
    #expect(state.english)
    #expect(!state.passThrough)
}

@Test func englishModeInsertsLettersItself() {
    let composer = makeComposer()
    _ = composer.handleKey("LanguageToggle")
    let state = composer.handleKey("b")
    #expect(state.committed == "b")
    #expect(!state.passThrough)
    #expect(state.composition == "")
}

@Test func englishModePassesOtherKeysThrough() {
    let composer = makeComposer()
    _ = composer.handleKey("LanguageToggle")
    #expect(composer.handleKey("1").passThrough)
    #expect(composer.handleKey("Enter").passThrough)
    #expect(composer.handleKey("\u{F708}").passThrough)
}

@Test func togglingTwiceReturnsToBurmese() {
    let composer = makeComposer()
    _ = composer.handleKey("LanguageToggle")
    #expect(!composer.handleKey("LanguageToggle").english)
    #expect(composer.handleKey("b").composition == "b")
}
