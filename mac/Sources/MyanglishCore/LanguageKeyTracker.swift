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

public enum SourceCycle {
    public static func next(after currentID: String, in orderedIDs: [String]) -> String? {
        guard orderedIDs.count > 1 else { return nil }
        guard let currentIndex = orderedIDs.firstIndex(of: currentID) else { return orderedIDs.first }
        return orderedIDs[(currentIndex + 1) % orderedIDs.count]
    }
}
