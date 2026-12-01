import AppKit
import InputMethodKit
import MyanglishCore

@objc(MyanglishInputController)
final class InputController: IMKInputController {
    private static let notFoundRange = NSRange(location: NSNotFound, length: NSNotFound)
    private var composer: Composer?

    override init!(server: IMKServer!, delegate: Any!, client inputClient: Any!) {
        super.init(server: server, delegate: delegate, client: inputClient)
        if let engine = EngineHolder.shared { composer = Composer(source: engine) }
    }

    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask.keyDown.rawValue)
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event, event.type == .keyDown, let composer, let client = sender as? IMKTextInput else { return false }
        let key = KeyMap.composerKey(keyCode: event.keyCode, characters: event.characters, modifiers: event.modifierFlags)
        let wasComposing = composer.isComposing
        let state = composer.handleKey(key)
        apply(state, wasComposing: wasComposing, client: client)
        return !state.passThrough
    }

    override func commitComposition(_ sender: Any!) {
        flush(client: sender)
    }

    override func deactivateServer(_ sender: Any!) {
        flush(client: sender)
        CandidatePanel.shared.hide()
        super.deactivateServer(sender)
    }

    private func flush(client sender: Any!) {
        guard let composer, composer.isComposing, let client = (sender as? IMKTextInput) ?? (self.client() as IMKTextInput?) else { return }
        apply(composer.flush(), wasComposing: true, client: client)
    }

    private func apply(_ state: ComposerState, wasComposing: Bool, client: IMKTextInput) {
        if !state.committed.isEmpty {
            client.insertText(state.committed, replacementRange: Self.notFoundRange)
        } else if wasComposing && state.composition.isEmpty {
            client.setMarkedText("", selectionRange: NSRange(location: 0, length: 0), replacementRange: Self.notFoundRange)
        }
        if !state.composition.isEmpty {
            let marked = NSAttributedString(string: state.composition, attributes: [.underlineStyle: NSUnderlineStyle.single.rawValue])
            client.setMarkedText(marked, selectionRange: NSRange(location: marked.length, length: 0), replacementRange: Self.notFoundRange)
        }
        if state.candidates.isEmpty || state.composition.isEmpty {
            CandidatePanel.shared.hide()
        } else {
            CandidatePanel.shared.show(candidates: state.candidates, highlight: state.highlight, cursorRect: cursorRect(client: client))
        }
    }

    private func cursorRect(client: IMKTextInput) -> NSRect {
        var lineRect = NSRect.zero
        client.attributes(forCharacterIndex: 0, lineHeightRectangle: &lineRect)
        if lineRect == .zero {
            let mouse = NSEvent.mouseLocation
            return NSRect(x: mouse.x, y: mouse.y, width: 1, height: 1)
        }
        return lineRect
    }
}
