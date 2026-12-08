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

@Test func backspaceRewritesTheTypedWordItself() {
    #expect(InlinePlanner.edits(typedBefore: "bite", key: "Backspace", state: state(composition: "bit")) == [.replaceTyped("bit")])
}

@Test func backspaceOnLastLetterDeletesItItself() {
    #expect(InlinePlanner.edits(typedBefore: "b", key: "Backspace", state: state()) == [.replaceTyped("")])
}

@Test func backspaceNeverGoesToTheAppWhileTyping() {
    #expect(!InlinePlanner.keyGoesToApp(edits: [.replaceTyped("bit")], state: state(composition: "bit")))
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

@Test func appGetsTheKeyOnlyOnPassThrough() {
    #expect(InlinePlanner.keyGoesToApp(edits: [], state: state(passThrough: true)))
    #expect(!InlinePlanner.keyGoesToApp(edits: [.insert("b")], state: state(composition: "b")))
}
