import Testing
@testable import MyanglishCore

private func state(committed: String = "", composition: String = "", passThrough: Bool = false) -> ComposerState {
    ComposerState(committed: committed, composition: composition, candidates: [], highlight: 0, passThrough: passThrough)
}

@Test func firstLetterIsInserted() {
    #expect(InlinePlanner.edits(typedBefore: "", key: "b", state: state(composition: "b")) == [.insert("b")])
}

@Test func nextLetterInsertsOnlyTheNewLetter() {
    #expect(InlinePlanner.edits(typedBefore: "bit", key: "e", state: state(composition: "bite")) == [.insert("e")])
}

@Test func spaceInsideAPhraseIsInserted() {
    #expect(InlinePlanner.edits(typedBefore: "bite", key: " ", state: state(composition: "bite ")) == [.insert(" ")])
}

@Test func backspaceIsLeftToTheApp() {
    #expect(InlinePlanner.edits(typedBefore: "bite", key: "Backspace", state: state(composition: "bit")) == [.letAppHandleKey])
}

@Test func backspaceOnLastLetterIsLeftToTheApp() {
    #expect(InlinePlanner.edits(typedBefore: "b", key: "Backspace", state: state()) == [.letAppHandleKey])
}

@Test func reopeningAPickLetsTheAppDeleteThenRewritesToTheLetters() {
    let reopened = ComposerState(committed: "", composition: "zay", candidates: ["ဈေး"], highlight: 0, passThrough: false, reopened: "ဈေး")
    let edits = InlinePlanner.edits(typedBefore: "", key: "Backspace", state: reopened)
    #expect(edits == [.reopenAfterAppBackspace(count: 3, rewriteTo: "zay")])
    #expect(InlinePlanner.keyGoesToApp(edits: edits, state: reopened))
}

@Test func reopeningAKeptWordOnlyLetsTheAppDeleteTheMark() {
    let reopened = ComposerState(committed: "", composition: "kyanor", candidates: ["ကျွန်တော်"], highlight: 0, passThrough: false, reopened: "kyanor=")
    #expect(InlinePlanner.edits(typedBefore: "", key: "Backspace", state: reopened) == [.reopenAfterAppBackspace(count: 7, rewriteTo: nil)])
}

@Test func reopeningABackslashWordRewritesIt() {
    let reopened = ComposerState(committed: "", composition: "\\Htet", candidates: ["Htet"], highlight: 0, passThrough: false, reopened: "Htet ")
    #expect(InlinePlanner.edits(typedBefore: "", key: "Backspace", state: reopened) == [.reopenAfterAppBackspace(count: 5, rewriteTo: "\\Htet")])
}

@Test func choosingBurmeseReplacesTheTypedText() {
    #expect(InlinePlanner.edits(typedBefore: "bite sr dl", key: "Enter", state: state(committed: "ဗိုက်ဆာတယ်")) == [.replaceTyped("ဗိုက်ဆာတယ်")])
}

@Test func keepingTheTypedTextChangesNothing() {
    #expect(InlinePlanner.edits(typedBefore: "like testing", key: "Escape", state: state(committed: "like testing")).isEmpty)
}

@Test func punctuationKeepsTypedTextAndLeavesTheKeyToTheApp() {
    #expect(InlinePlanner.edits(typedBefore: "hello", key: ".", state: state(committed: "hello", passThrough: true)).isEmpty)
}

@Test func burmeseMarkAfterAChosenWordIsInserted() {
    #expect(InlinePlanner.edits(typedBefore: "", key: ".", state: state(committed: "။")) == [.insert("။")])
}

@Test func nothingTypedAndNothingCommittedChangesNothing() {
    #expect(InlinePlanner.edits(typedBefore: "", key: "Enter", state: state(passThrough: true)).isEmpty)
}

@Test func appKeepsKeyWhenPlannerLetsAppHandleIt() {
    #expect(InlinePlanner.keyGoesToApp(edits: [.letAppHandleKey], state: state()))
    #expect(InlinePlanner.keyGoesToApp(edits: [], state: state(passThrough: true)))
    #expect(!InlinePlanner.keyGoesToApp(edits: [.insert("b")], state: state(composition: "b")))
}
