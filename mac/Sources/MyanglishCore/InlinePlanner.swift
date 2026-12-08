public enum InlineEdit: Equatable {
    case insert(String)
    case replaceTyped(String)
}

public enum InlinePlanner {
    public static func edits(typedBefore: String, key: String, state: ComposerState) -> [InlineEdit] {
        if typedBefore.isEmpty {
            if !state.composition.isEmpty { return [.insert(state.composition)] }
            if !state.committed.isEmpty { return [.insert(state.committed)] }
            return []
        }
        if key == "Backspace" { return [.replaceTyped(state.composition)] }
        if !state.composition.isEmpty {
            if state.composition.hasPrefix(typedBefore) { return [.insert(String(state.composition.dropFirst(typedBefore.count)))] }
            return [.replaceTyped(state.composition)]
        }
        if state.committed.isEmpty || state.committed == typedBefore { return [] }
        return [.replaceTyped(state.committed)]
    }

    public static func keyGoesToApp(edits: [InlineEdit], state: ComposerState) -> Bool {
        state.passThrough
    }
}
