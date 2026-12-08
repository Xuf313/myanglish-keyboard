public enum InlineEdit: Equatable {
    case insert(String)
    case replaceTyped(String)
    case replaceBeforeCursor(count: Int, text: String)
    case letAppHandleKey
}

public enum InlinePlanner {
    public static func edits(typedBefore: String, key: String, state: ComposerState) -> [InlineEdit] {
        if typedBefore.isEmpty {
            if !state.reopened.isEmpty { return [.replaceBeforeCursor(count: state.reopened.utf16.count, text: state.composition)] }
            if !state.composition.isEmpty { return [.insert(state.composition)] }
            if !state.committed.isEmpty { return [.insert(state.committed)] }
            return []
        }
        if key == "Backspace" && typedBefore.hasPrefix(state.composition) && typedBefore.count - state.composition.count == 1 {
            return [.letAppHandleKey]
        }
        if !state.composition.isEmpty {
            if state.composition.hasPrefix(typedBefore) { return [.insert(String(state.composition.dropFirst(typedBefore.count)))] }
            return [.replaceTyped(state.composition)]
        }
        if state.committed.isEmpty || state.committed == typedBefore { return [] }
        return [.replaceTyped(state.committed)]
    }

    public static func keyGoesToApp(edits: [InlineEdit], state: ComposerState) -> Bool {
        state.passThrough || edits.contains(.letAppHandleKey)
    }
}
