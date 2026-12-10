import AppKit
import InputMethodKit
import MyanglishCore

@objc(MyanglishInputController)
final class InputController: IMKInputController {
    private static let notFoundRange = NSRange(location: NSNotFound, length: NSNotFound)
    private var composer: Composer?
    private var typedStart: Int?
    private var backspacesLeftToApp = 0

    override init!(server: IMKServer!, delegate: Any!, client inputClient: Any!) {
        super.init(server: server, delegate: delegate, client: inputClient)
        if let engine = EngineHolder.shared { composer = Composer(source: engine) }
    }

    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask.keyDown.union(.flagsChanged).rawValue)
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event, let composer, let client = sender as? IMKTextInput else { return false }
        let key: String
        switch event.type {
        case .keyDown:
            key = KeyMap.composerKey(keyCode: event.keyCode, characters: event.characters, modifiers: event.modifierFlags)
        case .flagsChanged where event.keyCode == KeyMap.capsLockKeyCode:
            guard composer.isComposing else { return false }
            key = KeyMap.capsLockKey
        default:
            return false
        }
        if composer.isComposing && typedStart == nil && client.markedRange().length == 0 {
            endComposition()
        }
        if let typedStart, composer.isComposing, !caretIsAtTypedEnd(typedStart: typedStart, client: client) {
            endComposition()
        }
        if !composer.isComposing {
            let selection = client.selectedRange()
            typedStart = selection.location == NSNotFound ? nil : selection.location
            backspacesLeftToApp = 0
            if let before = textBefore(selection: selection, length: 1, client: client) { composer.noteTextBeforeCursor(before) }
            if key == "Backspace", let reopenText = composer.reopenText, !textBeforeCursor(is: reopenText, selection: selection, client: client) {
                composer.forgetFinishedWord()
            }
        }
        let typedBefore = composer.composition
        let state = composer.handleKey(key)
        if typedStart != nil {
            return !applyInline(state, typedBefore: typedBefore, key: key, client: client)
        }
        applyMarked(state, wasComposing: !typedBefore.isEmpty, client: client)
        return !state.passThrough
    }

    override func commitComposition(_ sender: Any!) {
        guard let composer, composer.isComposing else { return }
        if typedStart != nil {
            endComposition()
            return
        }
        guard let client = (sender as? IMKTextInput) ?? (self.client() as IMKTextInput?) else {
            endComposition()
            return
        }
        applyMarked(composer.flush(), wasComposing: true, client: client)
    }

    override func cancelComposition() {
        endComposition()
        super.cancelComposition()
    }

    override func deactivateServer(_ sender: Any!) {
        commitComposition(sender)
        CandidatePanel.shared.hide()
        super.deactivateServer(sender)
    }

    private func rewriteAfterAppBackspace(start: Int, oldLength: Int, letters: String, client: IMKTextInput) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.typedStart == start, self.composer?.composition == letters else { return }
            let caret = client.selectedRange().location
            let remaining = caret != NSNotFound && caret > start && caret < start + oldLength ? caret - start : oldLength - 1
            client.insertText(letters, replacementRange: NSRange(location: start, length: remaining))
            self.backspacesLeftToApp = 0
        }
    }

    private func caretIsAtTypedEnd(typedStart: Int, client: IMKTextInput) -> Bool {
        guard let composer else { return false }
        let expected = typedStart + composer.composition.utf16.count
        let location = client.selectedRange().location
        if location == expected {
            backspacesLeftToApp = 0
            return true
        }
        return location != NSNotFound && location > expected && location - expected <= backspacesLeftToApp
    }

    private func endComposition() {
        composer?.reset()
        typedStart = nil
        backspacesLeftToApp = 0
        CandidatePanel.shared.hide()
    }

    private func pickCandidate(_ index: Int) {
        guard let composer, composer.isComposing, let client = self.client() as IMKTextInput? else { return }
        let typedBefore = composer.composition
        let state = composer.pick(index)
        if typedStart != nil {
            _ = applyInline(state, typedBefore: typedBefore, key: "Pick", client: client)
        } else {
            applyMarked(state, wasComposing: true, client: client)
        }
    }

    private func applyInline(_ state: ComposerState, typedBefore: String, key: String, client: IMKTextInput) -> Bool {
        let edits = InlinePlanner.edits(typedBefore: typedBefore, key: key, state: state)
        for edit in edits {
            switch edit {
            case .insert(let text):
                client.insertText(text, replacementRange: Self.notFoundRange)
            case .replaceTyped(let text):
                guard let typedStart else { continue }
                client.insertText(text, replacementRange: NSRange(location: typedStart, length: typedBefore.utf16.count))
            case .reopenAfterAppBackspace(let count, let rewriteTo):
                guard let end = typedStart, end >= count else { continue }
                let start = end - count
                typedStart = start
                backspacesLeftToApp += 1
                if let rewriteTo { rewriteAfterAppBackspace(start: start, oldLength: count, letters: rewriteTo, client: client) }
            case .letAppHandleKey:
                backspacesLeftToApp += 1
            }
        }
        if state.composition.isEmpty {
            typedStart = nil
            CandidatePanel.shared.hide()
        } else {
            showCandidates(state, characterIndex: typedStart ?? 0, client: client)
        }
        return InlinePlanner.keyGoesToApp(edits: edits, state: state)
    }

    private func applyMarked(_ state: ComposerState, wasComposing: Bool, client: IMKTextInput) {
        if !state.committed.isEmpty {
            client.insertText(state.committed, replacementRange: Self.notFoundRange)
        } else if wasComposing && state.composition.isEmpty {
            client.setMarkedText("", selectionRange: NSRange(location: 0, length: 0), replacementRange: Self.notFoundRange)
        }
        if !state.composition.isEmpty {
            client.setMarkedText(state.composition, selectionRange: NSRange(location: state.composition.utf16.count, length: 0), replacementRange: Self.notFoundRange)
        }
        if state.candidates.isEmpty || state.composition.isEmpty {
            CandidatePanel.shared.hide()
        } else {
            showCandidates(state, characterIndex: 0, client: client)
        }
    }

    private func textBeforeCursor(is expected: String, selection: NSRange, client: IMKTextInput) -> Bool {
        textBefore(selection: selection, length: expected.utf16.count, client: client) == expected
    }

    private func textBefore(selection: NSRange, length: Int, client: IMKTextInput) -> String? {
        guard selection.location != NSNotFound, selection.length == 0, selection.location >= length else { return nil }
        return client.attributedSubstring(from: NSRange(location: selection.location - length, length: length))?.string
    }

    private func showCandidates(_ state: ComposerState, characterIndex: Int, client: IMKTextInput) {
        guard !state.candidates.isEmpty else {
            CandidatePanel.shared.hide()
            return
        }
        CandidatePanel.shared.show(candidates: state.candidates, highlight: state.highlight, cursorRect: cursorRect(characterIndex: characterIndex, client: client)) { [weak self] index in
            self?.pickCandidate(index)
        }
    }

    private func cursorRect(characterIndex: Int, client: IMKTextInput) -> NSRect {
        var lineRect = NSRect.zero
        client.attributes(forCharacterIndex: characterIndex, lineHeightRectangle: &lineRect)
        if lineRect == .zero {
            let mouse = NSEvent.mouseLocation
            return NSRect(x: mouse.x, y: mouse.y, width: 1, height: 1)
        }
        return lineRect
    }
}
