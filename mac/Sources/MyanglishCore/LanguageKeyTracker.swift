import Foundation

public enum LanguageKeyAction: Equatable {
    case none
    case switchSource
    case capsLockOn
    case capsLockOff
}

public struct LanguageKeyTracker {
    public static let holdThreshold: TimeInterval = 0.5

    private var pressedAt: TimeInterval?
    private var capsLockLatched = false

    public init() {}

    public mutating func keyDown(at time: TimeInterval) {
        pressedAt = time
    }

    public mutating func keyUp(at time: TimeInterval) -> LanguageKeyAction {
        guard let pressedAt else { return .none }
        self.pressedAt = nil
        if time - pressedAt >= Self.holdThreshold {
            capsLockLatched = true
            return .capsLockOn
        }
        if capsLockLatched {
            capsLockLatched = false
            return .capsLockOff
        }
        return .switchSource
    }
}

public struct SwitchHistory {
    private var lastLatin: String
    private var lastNonLatin: String

    public init(defaultLatin: String, defaultNonLatin: String) {
        lastLatin = defaultLatin
        lastNonLatin = defaultNonLatin
    }

    public mutating func record(sourceID: String, isLatin: Bool) {
        if isLatin { lastLatin = sourceID } else { lastNonLatin = sourceID }
    }

    public func target(fromLatin isLatin: Bool) -> String {
        isLatin ? lastNonLatin : lastLatin
    }
}
