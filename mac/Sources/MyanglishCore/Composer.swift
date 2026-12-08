import Foundation
public struct ComposerState: Equatable {
    public let committed: String
    public let composition: String
    public let candidates: [String]
    public let highlight: Int
    public let passThrough: Bool

    public init(committed: String, composition: String, candidates: [String], highlight: Int, passThrough: Bool) {
        self.committed = committed
        self.composition = composition
        self.candidates = candidates
        self.highlight = highlight
        self.passThrough = passThrough
    }
}

public final class Composer {
    private static let pickKeys = ["1", "2", "3", "4", "5"]
    private static let literalDigitPrefix = "Alt+"
    private static let burmeseMarks = [".": "။", ",": "၊"]
    private static let endsTypingKeys: Set<String> = ["Shortcut", "Tab", "Escape"]
    private static let swallowedKeys: Set<String> = ["Home", "End", "Delete", "PageUp", "PageDown"]

    private let source: CandidateSource
    public private(set) var composition = ""
    private var candidates: [String] = []
    private var highlight = 0
    private var justChoseBurmese = false

    public init(source: CandidateSource) {
        self.source = source
    }

    public var isComposing: Bool { !composition.isEmpty }

    public func handleKey(_ key: String) -> ComposerState {
        let literalDigit = Self.literalDigit(in: key)
        if composition.isEmpty {
            let followsChoice = justChoseBurmese
            justChoseBurmese = false
            if followsChoice, let mark = Self.burmeseMarks[key] { return state(committed: mark) }
            if let literalDigit { return state(committed: literalDigit) }
            if Self.isLiteral(key) && !Self.isDigit(key) {
                composition = key
                refresh()
                return state()
            }
            return state(passThrough: true)
        }
        if let literalDigit {
            composition += literalDigit
            refresh()
            return state()
        }
        if let pickIndex = Self.pickKeys.firstIndex(of: key), Self.endsWithLetter(composition) {
            return pick(pickIndex)
        }
        if Self.isLiteral(key) || key == " " {
            composition += key
            refresh()
            return state()
        }
        if Self.swallowedKeys.contains(key) { return state() }
        switch key {
        case "Enter":
            if candidates.isEmpty || candidates[highlight] == composition.trimmingCharacters(in: .whitespaces) { return keepTyped(passThrough: true) }
            return pick(highlight)
        case "Backspace":
            composition.removeLast()
            refresh()
            return state()
        case "ArrowRight", "ArrowDown":
            highlight = min(highlight + 1, max(candidates.count - 1, 0))
            return state()
        case "ArrowLeft", "ArrowUp":
            highlight = max(highlight - 1, 0)
            return state()
        default:
            if key.count == 1 || Self.endsTypingKeys.contains(key) { return keepTyped(passThrough: true) }
            return state(passThrough: true)
        }
    }

    public func flush() -> ComposerState {
        isComposing ? keepTyped() : state()
    }

    public func pick(_ index: Int) -> ComposerState {
        index < candidates.count ? commit(candidates[index], chosen: Self.containsBurmese(candidates[index])) : state()
    }

    public func reset() {
        composition = ""
        refresh()
    }

    private func keepTyped(passThrough: Bool = false) -> ComposerState {
        commit(composition, passThrough: passThrough)
    }

    private func refresh() {
        let trimmed = composition.trimmingCharacters(in: .whitespaces)
        candidates = trimmed.isEmpty ? [] : source.candidates(for: composition)
        highlight = 0
    }

    private func state(committed: String = "", passThrough: Bool = false) -> ComposerState {
        ComposerState(committed: committed, composition: composition, candidates: candidates, highlight: highlight, passThrough: passThrough)
    }

    private func commit(_ text: String, passThrough: Bool = false, chosen: Bool = false) -> ComposerState {
        composition = ""
        refresh()
        justChoseBurmese = chosen
        return state(committed: text, passThrough: passThrough)
    }

    private static func isLiteral(_ key: String) -> Bool {
        guard key.count == 1, let scalar = key.unicodeScalars.first, key.unicodeScalars.count == 1 else { return false }
        switch scalar {
        case "A"..."Z", "a"..."z", "0"..."9", "\\", "'": return true
        default: return false
        }
    }

    private static func literalDigit(in key: String) -> String? {
        guard key.hasPrefix(literalDigitPrefix) else { return nil }
        let digit = String(key.dropFirst(literalDigitPrefix.count))
        return isDigit(digit) ? digit : nil
    }

    private static func containsBurmese(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x1000...0x109F).contains($0.value) }
    }

    private static func endsWithLetter(_ text: String) -> Bool {
        guard let last = text.unicodeScalars.last else { return false }
        return ("A"..."Z").contains(last) || ("a"..."z").contains(last)
    }

    private static func isDigit(_ key: String) -> Bool {
        key.count == 1 && ("0"..."9").contains(key)
    }
}
