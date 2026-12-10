import Testing
@testable import MyanglishCore

private func makeComposer() -> Composer { Composer(source: sharedEngine) }

@discardableResult
private func typeAll(_ composer: Composer, _ text: String) -> ComposerState {
    var state = ComposerState(committed: "", composition: composer.composition, candidates: [], highlight: 0, passThrough: false)
    for character in text { state = composer.handleKey(String(character)) }
    return state
}

private let idle = ComposerState(committed: "", composition: "", candidates: [], highlight: 0, passThrough: false)

@Test func candidatesUpdateWhileTyping() { #expect(typeAll(makeComposer(), "bite").candidates.first == "ဗိုက်") }
@Test func compositionClearsAfterCommit() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("Enter").composition == "") }
@Test func enterWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Enter").passThrough) }
@Test func digitRightAfterLetterPicks() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("2").committed == sharedEngine.candidates(for: "bite")[1]) }
@Test func digitSixAfterLetterIsTyped() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("7").composition == "bite7") }
@Test func optionDigitAfterLetterIsTyped() { let composer = makeComposer(); typeAll(composer, "m"); let state = composer.handleKey("Alt+2"); #expect(state.composition == "m2"); #expect(state.committed == "") }
@Test func optionDigitWithEmptyCompositionInsertsDigit() { let state = makeComposer().handleKey("Alt+1"); #expect(state.committed == "1"); #expect(!state.passThrough) }
@Test func tabWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Tab").passThrough) }
@Test func backspaceEdits() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("Backspace").composition == "bit") }
@Test func backspaceWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("Backspace").passThrough) }

@Test func arrowMovesHighlightThenSpaceTakesIt() {
    let composer = makeComposer()
    typeAll(composer, "bite")
    _ = composer.handleKey("ArrowDown")
    #expect(composer.handleKey(" ").committed == sharedEngine.candidates(for: "bite")[1])
}

@Test func arrowUpStopsAtFirst() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("ArrowUp").highlight == 0) }
@Test func spaceWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey(" ").passThrough) }
@Test func digitWithEmptyCompositionPassesThrough() { #expect(makeComposer().handleKey("3").passThrough) }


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

@Test func digitBeyondCandidatesIsTyped() {
    let composer = Composer(source: FixedSource(["ဗိုက်", "ဘိုက်"]))
    _ = composer.handleKey("b")
    let state = composer.handleKey("4")
    #expect(state.committed == "")
    #expect(state.composition == "b4")
    #expect(!state.passThrough)
}
@Test func digitAfterEnglishWordIsTyped() { let composer = makeComposer(); typeAll(composer, "hello"); let state = composer.handleKey("1"); #expect(state.composition == "hello1"); #expect(state.committed == "") }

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
    typeAll(composer, "lah")
    composer.reset()
    #expect(!composer.isComposing)
    #expect(composer.handleKey("x").composition == "x")
}

@Test func tabLeavesTypingAsTyped() { let composer = makeComposer(); typeAll(composer, "bite"); let state = composer.handleKey("Tab"); #expect(state.committed == "bite"); #expect(state.passThrough) }
@Test func escapeKeepsTypingAndGoesToApp() { let composer = makeComposer(); typeAll(composer, "bite"); let state = composer.handleKey("Escape"); #expect(state.committed == "bite"); #expect(state.composition == ""); #expect(state.passThrough) }
@Test func periodWithoutChoosingKeepsTyping() { let composer = makeComposer(); typeAll(composer, "lah"); let state = composer.handleKey("."); #expect(state.committed == "lah"); #expect(state.passThrough) }
@Test func otherPunctuationKeepsTyping() { let composer = makeComposer(); typeAll(composer, "lah"); let state = composer.handleKey("?"); #expect(state.committed == "lah"); #expect(state.passThrough) }
@Test func shortcutKeepsTyping() { let composer = makeComposer(); typeAll(composer, "bite"); let state = composer.handleKey("Shortcut"); #expect(state.committed == "bite"); #expect(state.passThrough) }
@Test func commaRightAfterPickedWordIsBurmeseComma() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("1"); #expect(composer.handleKey(",").committed == "၊") }
@Test func periodAfterTypingLeftAsTypedStaysPeriod() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("Tab"); #expect(composer.handleKey(".").passThrough) }
@Test func flushKeepsTypingAsTyped() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("ArrowDown"); let state = composer.flush(); #expect(state.committed == "bite"); #expect(state.composition == "") }
@Test func pickByIndexChoosesThatCandidate() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.pick(1).committed == sharedEngine.candidates(for: "bite")[1]) }
@Test func arrowRightMovesHighlightAlongRow() { let composer = makeComposer(); typeAll(composer, "bite"); #expect(composer.handleKey("ArrowRight").highlight == 1) }
@Test func arrowLeftMovesHighlightBack() { let composer = makeComposer(); typeAll(composer, "bite"); _ = composer.handleKey("ArrowRight"); #expect(composer.handleKey("ArrowLeft").highlight == 0) }
@Test func spaceChoosesHighlightedBurmeseWithoutSpace() { let composer = makeComposer(); typeAll(composer, "zay"); let state = composer.handleKey(" "); #expect(state.committed == "ဈေး"); #expect(!state.passThrough) }
@Test func spaceAfterEnglishKeepsItAndTypesSpace() { let composer = makeComposer(); typeAll(composer, "hello"); let state = composer.handleKey(" "); #expect(state.committed == "hello"); #expect(state.passThrough) }
@Test func spaceChoosesArrowedSuggestion() { let composer = makeComposer(); typeAll(composer, "zay"); _ = composer.handleKey("ArrowRight"); #expect(composer.handleKey(" ").committed == sharedEngine.candidates(for: "zay")[1]) }
@Test func previousBurmeseWordGuidesNext() { let composer = makeComposer(); typeAll(composer, "zay "); #expect(typeAll(composer, "kya").candidates.first == "ကျ") }
@Test func secondSpaceAfterBurmeseTypesSpace() { let composer = makeComposer(); typeAll(composer, "zay "); #expect(composer.handleKey(" ").passThrough) }
@Test func hintSurvivesTypedSpace() { let composer = makeComposer(); typeAll(composer, "zay  "); #expect(typeAll(composer, "kya").candidates.first == "ကျ") }
@Test func englishContextKeepsBothLanguageWordsEnglish() { let composer = makeComposer(); typeAll(composer, "lets "); #expect(typeAll(composer, "go").candidates.isEmpty) }
@Test func sentenceStartEnglishIHasNoSuggestions() { #expect(typeAll(makeComposer(), "I").candidates.isEmpty) }
@Test func backslashWordPlusSpaceDropsBackslash() { let composer = makeComposer(); typeAll(composer, "\\Htet"); let state = composer.handleKey(" "); #expect(state.committed == "Htet"); #expect(state.passThrough) }
@Test func enterKeepsLettersOfMyanglishWord() { let composer = makeComposer(); typeAll(composer, "zay"); let state = composer.handleKey("Enter"); #expect(state.committed == "zay"); #expect(!state.passThrough) }
@Test func enterOnEnglishKeepsItAndActsAsEnter() { let composer = makeComposer(); typeAll(composer, "tomorrow"); let state = composer.handleKey("Enter"); #expect(state.committed == "tomorrow"); #expect(state.passThrough) }
@Test func flushForgetsPreviousWord() { let composer = makeComposer(); typeAll(composer, "lets "); _ = composer.flush(); #expect(!typeAll(composer, "go").candidates.isEmpty) }
@Test func punctuationForgetsPreviousWord() { let composer = makeComposer(); typeAll(composer, "lets "); _ = composer.handleKey("?"); #expect(!typeAll(composer, "go").candidates.isEmpty) }
@Test func periodAfterSpaceChosenWordIsBurmeseFullStop() { let composer = makeComposer(); typeAll(composer, "zay "); let state = composer.handleKey("."); #expect(state.committed == "။"); #expect(!state.passThrough) }
@Test func periodAfterSpaceFollowingChosenWordStaysPeriod() { let composer = makeComposer(); typeAll(composer, "zay  "); #expect(composer.handleKey(".").passThrough) }
@Test func periodAfterEnglishWordStaysPeriod() { let composer = makeComposer(); typeAll(composer, "hello "); #expect(composer.handleKey(".").passThrough) }
@Test func spaceDoesNotExtendWord() { let composer = makeComposer(); typeAll(composer, "hello "); #expect(composer.handleKey("a").composition == "a") }
@Test func englishWordRightAfterBurmeseGetsLeadingSpace() { let composer = makeComposer(); typeAll(composer, "tl "); let state = typeAll(composer, "hello "); #expect(state.committed == " hello"); #expect(state.passThrough) }
@Test func englishWordAfterTypedSpaceGetsNoExtraSpace() { let composer = makeComposer(); typeAll(composer, "tl  "); #expect(typeAll(composer, "hello ").committed == "hello") }
@Test func twoWordEntryContinuesFromChosenFirstWord() { let composer = makeComposer(); typeAll(composer, "a "); #expect(typeAll(composer, "yan").candidates.first == "ရမ်း") }
@Test func enterOnEnglishRightAfterBurmeseAddsLeadingSpace() { let composer = makeComposer(); typeAll(composer, "akhu "); typeAll(composer, "typing"); let state = composer.handleKey("Enter"); #expect(state.committed == " typing"); #expect(state.passThrough) }
@Test func punctuationOnEnglishRightAfterBurmeseAddsLeadingSpace() { let composer = makeComposer(); typeAll(composer, "akhu "); typeAll(composer, "typing"); #expect(composer.handleKey("?").committed == " typing") }
@Test func flushNeverAddsSpace() { let composer = makeComposer(); typeAll(composer, "akhu "); typeAll(composer, "typing"); #expect(composer.flush().committed == "typing") }
@Test func backspaceRightAfterSpacePickBringsBackLetters() { let composer = makeComposer(); typeAll(composer, "zay "); let state = composer.handleKey("Backspace"); #expect(state.composition == "zay"); #expect(state.reopened == "ဈေး"); #expect(state.candidates.first == "ဈေး"); #expect(state.committed == ""); #expect(!state.passThrough) }
@Test func backspaceAfterWordEndedByPunctuationReopensIt() { let composer = makeComposer(); typeAll(composer, "kyanor="); let state = composer.handleKey("Backspace"); #expect(state.composition == "kyanor"); #expect(state.reopened == "kyanor="); #expect(!state.candidates.isEmpty) }
@Test func backspaceAfterEnglishWordAndSpaceReopensIt() { let composer = makeComposer(); typeAll(composer, "hello "); let state = composer.handleKey("Backspace"); #expect(state.composition == "hello"); #expect(state.reopened == "hello ") }
@Test func backspaceAfterBurmeseWordAndSpaceDeletesSpaceFirst() { let composer = makeComposer(); typeAll(composer, "zay  "); #expect(composer.handleKey("Backspace").passThrough); #expect(composer.handleKey("Backspace").reopened == "ဈေး") }
@Test func backspaceAfterTwoPunctuationMarksDeletesOneFirst() { let composer = makeComposer(); typeAll(composer, "kyanor=="); #expect(composer.handleKey("Backspace").passThrough); #expect(composer.handleKey("Backspace").reopened == "kyanor=") }
@Test func reopenedWordKeepsItsContext() { let composer = makeComposer(); typeAll(composer, "zay "); typeAll(composer, "kya "); #expect(composer.handleKey("Backspace").candidates.first == "ကျ") }
@Test func reopenedWordCanBeChosenAgainWithSpace() { let composer = makeComposer(); typeAll(composer, "zay "); _ = composer.handleKey("Backspace"); _ = composer.handleKey("ArrowRight"); #expect(composer.handleKey(" ").committed == sharedEngine.candidates(for: "zay")[1]) }
@Test func reopenedEnglishWordAfterBurmeseAddsNoSecondSpace() { let composer = makeComposer(); typeAll(composer, "tl "); typeAll(composer, "hello "); #expect(composer.handleKey("Backspace").reopened == "hello "); #expect(composer.handleKey(" ").committed == "hello") }
@Test func backspaceAfterEnterOnEnglishIsNormal() { let composer = makeComposer(); typeAll(composer, "tomorrow"); _ = composer.handleKey("Enter"); let state = composer.handleKey("Backspace"); #expect(state.passThrough); #expect(state.reopened == "") }
@Test func backspaceAfterEnterKeepingLettersReopensThem() { let composer = makeComposer(); typeAll(composer, "zay"); _ = composer.handleKey("Enter"); #expect(composer.handleKey("Backspace").reopened == "zay") }
@Test func reopenTextTellsWhatNextBackspaceReopens() { let composer = makeComposer(); typeAll(composer, "zay "); #expect(composer.reopenText == "ဈေး"); _ = composer.handleKey(" "); #expect(composer.reopenText == nil) }
@Test func forgettingFinishedWordMakesBackspaceNormal() { let composer = makeComposer(); typeAll(composer, "zay "); composer.forgetFinishedWord(); #expect(composer.handleKey("Backspace").passThrough) }
@Test func startingNewWordForgetsFinishedOne() { let composer = makeComposer(); typeAll(composer, "zay "); typeAll(composer, "kya "); #expect(composer.handleKey("Backspace").reopened == "ကျ"); #expect(composer.reopenText == nil) }
@Test func deletingNewWordToNothingLetsBackspaceReopenWordBefore() { let composer = makeComposer(); typeAll(composer, "zay "); typeAll(composer, "k"); _ = composer.handleKey("Backspace"); #expect(composer.handleKey("Backspace").reopened == "ဈေး") }
@Test func arrowWithNothingTypedForgetsFinishedWord() { let composer = makeComposer(); typeAll(composer, "zay "); _ = composer.handleKey("ArrowLeft"); #expect(composer.handleKey("Backspace").passThrough) }
@Test func flushForgetsFinishedWord() { let composer = makeComposer(); typeAll(composer, "zay "); _ = composer.flush(); #expect(composer.handleKey("Backspace").passThrough) }
@Test func resetForgetsFinishedWord() { let composer = makeComposer(); typeAll(composer, "zay "); composer.reset(); #expect(composer.handleKey("Backspace").passThrough) }
@Test func reopenedWordDeletedToNothingLetsBackspaceReopenWordBefore() { let composer = makeComposer(); typeAll(composer, "akhu "); typeAll(composer, "kyanor "); _ = composer.handleKey("Backspace"); for _ in 0..<6 { _ = composer.handleKey("Backspace") }; #expect(composer.handleKey("Backspace").reopened == "အခု") }
@Test func englishWordRightAfterBurmeseTextGetsLeadingSpace() { let composer = makeComposer(); composer.noteTextBeforeCursor("ကျွန်တော်"); #expect(typeAll(composer, "typing ").committed == " typing") }
@Test func englishWordAfterLatinTextGetsNoExtraSpace() { let composer = makeComposer(); composer.noteTextBeforeCursor("a"); #expect(typeAll(composer, "typing ").committed == "typing") }
@Test func capsLockKeepsMyanglishWordAsTyped() { let composer = makeComposer(); typeAll(composer, "zay"); let state = composer.handleKey("CapsLock"); #expect(state.committed == "zay"); #expect(state.composition == ""); #expect(!state.passThrough) }
@Test func capsLockKeepsEnglishWordAfterBurmeseWithLeadingSpace() { let composer = makeComposer(); typeAll(composer, "tl "); typeAll(composer, "ok"); #expect(composer.handleKey("CapsLock").committed == " ok") }
@Test func backspaceAfterCapsLockReopensWord() { let composer = makeComposer(); typeAll(composer, "zay"); _ = composer.handleKey("CapsLock"); #expect(composer.handleKey("Backspace").reopened == "zay") }
@Test func capsLockWithNothingTypedChangesNothing() { let composer = makeComposer(); typeAll(composer, "zay "); #expect(composer.handleKey("CapsLock").committed == ""); #expect(composer.handleKey(".").committed == "။") }
@Test func capsLockWithNothingTypedKeepsContext() { let composer = makeComposer(); typeAll(composer, "zay "); _ = composer.handleKey("CapsLock"); #expect(typeAll(composer, "kya").candidates.first == "ကျ") }
@Test func knownLatinTextBeforeCaretOverridesStaleBurmeseChoice() { let composer = makeComposer(); typeAll(composer, "tl "); _ = composer.handleKey("ArrowLeft"); composer.noteTextBeforeCursor(""); #expect(typeAll(composer, "hello ").committed == "hello") }
@Test func knownLatinTextBeforeCaretKeepsPeriod() { let composer = makeComposer(); typeAll(composer, "zay "); composer.noteTextBeforeCursor("a"); #expect(composer.handleKey(".").passThrough) }
