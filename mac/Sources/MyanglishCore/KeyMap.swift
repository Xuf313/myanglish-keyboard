import AppKit

public enum KeyMap {
    private static let namedKeys: [UInt16: String] = [
        36: "Enter", 76: "Enter", 48: "Tab", 53: "Escape", 51: "Backspace", 117: "Delete",
        123: "ArrowLeft", 124: "ArrowRight", 125: "ArrowDown", 126: "ArrowUp",
        115: "Home", 119: "End", 116: "PageUp", 121: "PageDown"
    ]

    private static let digitKeys: [UInt16: Int] = [29: 0, 18: 1, 19: 2, 20: 3, 21: 4, 23: 5, 22: 6, 26: 7, 28: 8, 25: 9]

    private static let capsLockKeyCode: UInt16 = 57

    public static func isLanguageKeyPress(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) -> Bool {
        keyCode == capsLockKeyCode && modifiers.contains(.capsLock)
    }

    public static func composerKey(keyCode: UInt16, characters: String?, modifiers: NSEvent.ModifierFlags) -> String {
        if !modifiers.intersection([.command, .control]).isEmpty { return "Shortcut" }
        if let name = namedKeys[keyCode] { return name }
        if modifiers.contains(.option), let digit = digitKeys[keyCode] { return "Alt+\(digit)" }
        if let characters, characters.count == 1 {
            if modifiers.contains(.capsLock) && !modifiers.contains(.shift) { return characters.lowercased() }
            return characters
        }
        return "Unidentified"
    }
}
