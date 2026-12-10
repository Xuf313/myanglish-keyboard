import Foundation
public struct ComposerState: Equatable {
    public let committed: String
    public let composition: String
    public let candidates: [String]
    public let highlight: Int
    public let passThrough: Bool
    public let reopened: String

    public init(committed: String, composition: String, candidates: [String], highlight: Int, passThrough: Bool, reopened: String = "") {
        self.committed = committed
        self.composition = composition
        self.candidates = candidates
        self.highlight = highlight
        self.passThrough = passThrough
        self.reopened = reopened
    }
}

private final class FinishedWord {
    let typed: String
    let text: String
    var trailing: String
    let history: [TypedWord]
    let before: FinishedWord?

    init(typed: String, text: String, history: [TypedWord], before: FinishedWord?) {
        self.typed = typed
        self.text = text
        self.trailing = ""
        self.history = history
        self.before = before
    }
}

public final class Composer {
    private static let pickKeys = ["1", "2", "3", "4", "5"]
    private static let literalDigitPrefix = "Alt+"
    private static let burmeseMarks = [".": "။", ",": "၊"]
    private static let endsTypingKeys: Set<String> = ["Shortcut", "Tab", "Escape"]
    private static let historyWords = 3
    private static let keepWordKey = "CapsLock"
    private static let swallowedKeys: Set<String> = ["Home", "End", "Delete", "PageUp", "PageDown"]

    private let source: CandidateSource
    public private(set) var composition = ""
    private var candidates: [String] = []
    private var highlight = 0
    private var justChoseBurmese = false
    private var history: [TypedWord] = []
    private var startedAfterBurmese = false
    private var finished: FinishedWord?
    private var finishedBeforeWord: FinishedWord?
    private var burmeseBeforeCursor: Bool?

    public init(source: CandidateSource) {
        self.source = source
    }

    public var isComposing: Bool { !composition.isEmpty }

    public func handleKey(_ key: String) -> ComposerState {
        let literalDigit = Self.literalDigit(in: key)
        if composition.isEmpty {
            let followsChoice = justChoseBurmese
            let followsBurmeseText = burmeseBeforeCursor
            let afterBurmese = followsBurmeseText ?? followsChoice
            justChoseBurmese = false
            burmeseBeforeCursor = nil
            if key == "Backspace", finished != nil { return backspaceIntoFinished() }
            if key == Self.keepWordKey {
                justChoseBurmese = followsChoice
                burmeseBeforeCursor = followsBurmeseText
                return state(passThrough: true)
            }
            if key == " " {
                addTrailing(" ")
                return state(passThrough: true)
            }
            if Self.isLiteral(key) && !Self.isDigit(key) {
                finishedBeforeWord = finished
                finished = nil
                startedAfterBurmese = afterBurmese
                composition = key
                refresh()
                return state()
            }
            history = []
            if let inserted = (afterBurmese ? Self.burmeseMarks[key] : nil) ?? literalDigit {
                addTrailing(inserted)
                return state(committed: inserted)
            }
            if key.count == 1 { addTrailing(key) } else { finished = nil }
            return state(passThrough: true)
        }
        if let literalDigit {
            composition += literalDigit
            refresh()
            return state()
        }
        if let pickIndex = Self.pickKeys.firstIndex(of: key), pickIndex < candidates.count, Self.endsWithLetter(composition) {
            return pick(pickIndex)
        }
        if key == " " { return finishWithSpace() }
        if Self.isLiteral(key) {
            composition += key
            refresh()
            return state()
        }
        if Self.swallowedKeys.contains(key) { return state() }
        if key == Self.keepWordKey { return keepTyped() }
        switch key {
        case "Enter":
            if !candidates.isEmpty { return keepTyped() }
            return forgetAfter(endWord(passThrough: true))
        case "Backspace":
            composition.removeLast()
            if composition.isEmpty {
                finished = finishedBeforeWord
                justChoseBurmese = startedAfterBurmese
            }
            refresh()
            return state()
        case "ArrowRight", "ArrowDown":
            highlight = min(highlight + 1, max(candidates.count - 1, 0))
            return state()
        case "ArrowLeft", "ArrowUp":
            highlight = max(highlight - 1, 0)
            return state()
        default:
            if key.count == 1 {
                let result = endWord(passThrough: true)
                addTrailing(key)
                return result
            }
            if Self.endsTypingKeys.contains(key) { return forgetAfter(endWord(passThrough: true)) }
            return state(passThrough: true)
        }
    }

    public func flush() -> ComposerState {
        let result = isComposing ? commit(composition) : state()
        history = []
        finished = nil
        return result
    }

    public var reopenText: String? {
        guard let finished, !deletesTrailingFirst(finished) else { return nil }
        return finished.text + finished.trailing
    }

    public func noteTextBeforeCursor(_ text: String) {
        burmeseBeforeCursor = Self.containsBurmese(text)
    }

    public func forgetFinishedWord() {
        finished = nil
    }

    public func pick(_ index: Int) -> ComposerState {
        index < candidates.count ? commit(candidates[index], chosen: Self.containsBurmese(candidates[index])) : state()
    }

    public func reset() {
        composition = ""
        history = []
        finished = nil
        refresh()
    }

    private func forgetAfter(_ result: ComposerState) -> ComposerState {
        finished = nil
        return result
    }

    private func addTrailing(_ text: String) {
        finished?.trailing += text
    }

    private func deletesTrailingFirst(_ word: FinishedWord) -> Bool {
        word.trailing.count > 1 || (!word.trailing.isEmpty && Self.containsBurmese(word.text))
    }

    private func backspaceIntoFinished() -> ComposerState {
        guard let word = finished else { return state(passThrough: true) }
        if deletesTrailingFirst(word) {
            word.trailing.removeLast()
            return state(passThrough: true)
        }
        composition = word.typed
        history = word.history
        finishedBeforeWord = word.before
        finished = nil
        startedAfterBurmese = false
        refresh()
        return state(reopened: word.text + word.trailing)
    }

    private func spacedAfterBurmese(_ text: String) -> String {
        startedAfterBurmese ? " " + text : text
    }

    private func keepTyped(passThrough: Bool = false) -> ComposerState {
        commit(spacedAfterBurmese(composition), passThrough: passThrough)
    }

    private func endWord(passThrough: Bool) -> ComposerState {
        let result = keepTyped(passThrough: passThrough)
        history = []
        return result
    }

    private func finishWithSpace() -> ComposerState {
        let chosen = candidates.indices.contains(highlight) ? candidates[highlight] : composition
        if Self.containsBurmese(chosen) { return commit(chosen, chosen: true) }
        let result = commit(spacedAfterBurmese(chosen), passThrough: true)
        addTrailing(" ")
        return result
    }

    private func refresh() {
        candidates = composition.isEmpty ? [] : source.candidates(for: composition, history: history)
        highlight = 0
    }

    private func state(committed: String = "", passThrough: Bool = false, reopened: String = "") -> ComposerState {
        ComposerState(committed: committed, composition: composition, candidates: candidates, highlight: highlight, passThrough: passThrough, reopened: reopened)
    }

    private func commit(_ text: String, passThrough: Bool = false, chosen: Bool = false) -> ComposerState {
        finished = FinishedWord(typed: composition, text: startedAfterBurmese && text.hasPrefix(" ") ? String(text.dropFirst()) : text, history: history, before: finishedBeforeWord)
        history = Array((history + [TypedWord(typed: composition, chosen: text.trimmingCharacters(in: .whitespaces))]).suffix(Self.historyWords))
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
