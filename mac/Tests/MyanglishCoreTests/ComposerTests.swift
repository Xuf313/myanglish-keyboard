import Testing
@testable import MyanglishCore

private func makeComposer() -> Composer { Composer(source: sharedEngine) }

@discardableResult
private func typeAll(_ composer: Composer, _ text: String) -> ComposerState {
    var state = composer.flush()
    for character in text { state = composer.handleKey(String(character)) }
    return state
}

private let idle = ComposerState(committed: "", composition: "", candidates: [], highlight: 0, passThrough: false)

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
@Test func tabWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Tab").passThrough) }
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

@Test func backslashWordStaysLatin() { let composer = makeComposer(); typeAll(composer, "\\Htet ny kg lah"); #expect(composer.handleKey("Enter").committed == "Htet နေကောင်းလား") }
@Test func suggestionsStayWhileStartingNewWord() { #expect(!typeAll(makeComposer(), "ny k").candidates.isEmpty) }

@Test(arguments: ["Home", "End", "Delete", "PageUp", "PageDown"])
func caretKeySwallowedWhileComposing(key: String) {
    let composer = makeComposer()
    typeAll(composer, "bite")
    let state = composer.handleKey(key)
    #expect(state.composition == "bite")
    #expect(state.committed == "")
    #expect(!state.passThrough)
}

@Test func shortcutWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Shortcut").passThrough) }
@Test func arrowLeftWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("ArrowLeft").passThrough) }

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

@Test(arguments: ["Shift", "CapsLock", "Dead", "Process", "Unidentified"])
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

@Test func tabLeavesTypingAsTyped() { let composer = makeComposer(); typeAll(composer, "bite"); let state = composer.handleKey("Tab"); #expect(state.committed == "bite"); #expect(state.passThrough) }
@Test func escapeKeepsTypingAndGoesToApp() { let composer = makeComposer(); typeAll(composer, "bite"); let state = composer.handleKey("Escape"); #expect(state.committed == "bite"); #expect(state.composition == ""); #expect(state.passThrough) }
@Test func periodWithoutChoosingKeepsTyping() { let composer = makeComposer(); typeAll(composer, "ny kg lah"); let state = composer.handleKey("."); #expect(state.committed == "ny kg lah"); #expect(state.passThrough) }
@Test func otherPunctuationKeepsTyping() { let composer = makeComposer(); typeAll(composer, "ny kg lah"); let state = composer.handleKey("?"); #expect(state.committed == "ny kg lah"); #expect(state.passThrough) }
@Test func shortcutKeepsTyping() { let composer = makeComposer(); typeAll(composer, "bite sr dl"); let state = composer.handleKey("Shortcut"); #expect(state.committed == "bite sr dl"); #expect(state.passThrough) }
@Test func periodRightAfterChosenWordIsBurmeseFullStop() { let composer = makeComposer(); typeAll(composer, "ny kg lah"); _ = composer.handleKey("Enter"); let state = composer.handleKey("."); #expect(state.committed == "။"); #expect(!state.passThrough) }
@Test func commaRightAfterPickedWordIsBurmeseComma() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("1"); #expect(composer.handleKey(",").committed == "၊") }
@Test func periodAfterTypingLeftAsTypedStaysPeriod() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("Tab"); #expect(composer.handleKey(".").passThrough) }
@Test func periodAfterSpaceFollowingChosenWordStaysPeriod() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("Enter"); _ = composer.handleKey(" "); #expect(composer.handleKey(".").passThrough) }
@Test func flushKeepsTypingAsTyped() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("ArrowDown"); let state = composer.flush(); #expect(state.committed == "bite"); #expect(state.composition == "") }
@Test func pickByIndexChoosesThatCandidate() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.pick(1).committed == sharedEngine.candidates(for: "bite")[1]) }
@Test func arrowRightMovesHighlightAlongRow() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("ArrowRight").highlight == 1) }
@Test func arrowLeftMovesHighlightBack() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("ArrowRight"); #expect(composer.handleKey("ArrowLeft").highlight == 0) }
@Test func periodAfterChoosingEnglishSuggestionStaysPeriod() { let composer = makeComposer(); typeAll(composer, "hello"); _ = composer.handleKey("Enter"); #expect(composer.handleKey(".").passThrough) }
@Test func enterOnEnglishPhraseKeepsEnglishAndActsAsEnter() { let composer = makeComposer(); typeAll(composer, "see you tomorrow"); let state = composer.handleKey("Enter"); #expect(state.committed == "see you tomorrow"); #expect(state.passThrough) }
@Test func enterOnBurmeseIsSwallowed() { let composer = makeComposer(); typeAll(composer, "bite sr dl"); #expect(!composer.handleKey("Enter").passThrough) }
