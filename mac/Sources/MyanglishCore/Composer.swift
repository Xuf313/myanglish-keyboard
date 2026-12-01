import Foundation
public struct ComposerState: Equatable {
    public let committed: String
    public let composition: String
    public let candidates: [String]
    public let highlight: Int
    public let passThrough: Bool
    public let english: Bool

    public init(committed: String, composition: String, candidates: [String], highlight: Int, passThrough: Bool, english: Bool) {
        self.committed = committed
        self.composition = composition
        self.candidates = candidates
        self.highlight = highlight
        self.passThrough = passThrough
        self.english = english
    }
}

public final class Composer {
    private static let pickKeys = ["Alt+1", "Alt+2", "Alt+3", "Alt+4", "Alt+5"]
    private static let commitSuffix = [".": "။", ",": "၊"]
    private static let swallowedKeys: Set<String> = ["ArrowLeft", "ArrowRight", "Home", "End", "Delete", "PageUp", "PageDown"]

    private let source: CandidateSource
    private var composition = ""
    private var candidates: [String] = []
    private var highlight = 0
    private var english = false

    public init(source: CandidateSource) {
        self.source = source
    }

    public var isComposing: Bool { !composition.isEmpty }

    public func handleKey(_ key: String) -> ComposerState {
        if key == "LanguageToggle" {
            let committedText = isComposing ? selected : ""
            composition = ""
            refresh()
            english.toggle()
            return state(committed: committedText)
        }
        if english { return state(passThrough: true) }
        if composition.isEmpty {
            if Self.isLiteral(key) && !Self.isDigit(key) {
                composition = key
                refresh()
                return state()
            }
            return state(passThrough: true)
        }
        if let pickIndex = Self.pickKeys.firstIndex(of: key) {
            return pickIndex < candidates.count ? commit(candidates[pickIndex]) : state()
        }
        if Self.isLiteral(key) || key == " " {
            composition += key
            refresh()
            return state()
        }
        if Self.swallowedKeys.contains(key) { return state() }
        switch key {
        case "Enter": return commit(selected)
        case "Tab": return commit(composition)
        case "Escape": return commit("")
        case "Backspace":
            composition.removeLast()
            refresh()
            return state()
        case "ArrowDown":
            highlight = min(highlight + 1, max(candidates.count - 1, 0))
            return state()
        case "ArrowUp":
            highlight = max(highlight - 1, 0)
            return state()
        default:
            if let suffix = Self.commitSuffix[key] { return commit(selected + suffix) }
            if key.count == 1 || key == "Shortcut" { return commit(selected, passThrough: true) }
            return state(passThrough: true)
        }
    }

    public func flush() -> ComposerState {
        isComposing ? commit(selected) : state()
    }

    public func reset() {
        composition = ""
        refresh()
    }

    private var selected: String {
        highlight < candidates.count ? candidates[highlight] : composition
    }

    private func refresh() {
        let trimmed = composition.trimmingCharacters(in: .whitespaces)
        candidates = trimmed.isEmpty ? [] : source.candidates(for: composition)
        highlight = 0
    }

    private func state(committed: String = "", passThrough: Bool = false) -> ComposerState {
        ComposerState(committed: committed, composition: composition, candidates: candidates, highlight: highlight, passThrough: passThrough, english: english)
    }

    private func commit(_ text: String, passThrough: Bool = false) -> ComposerState {
        composition = ""
        refresh()
        return state(committed: text, passThrough: passThrough)
    }

    private static func isLiteral(_ key: String) -> Bool {
        guard key.count == 1, let scalar = key.unicodeScalars.first, key.unicodeScalars.count == 1 else { return false }
        switch scalar {
        case "A"..."Z", "a"..."z", "0"..."9", "\\", "'": return true
        default: return false
        }
    }

    private static func isDigit(_ key: String) -> Bool {
        key.count == 1 && ("0"..."9").contains(key)
    }
}
