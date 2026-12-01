import AppKit
import Testing
@testable import MyanglishCore

@Test func commandIsShortcut() { #expect(KeyMap.composerKey(keyCode: 0, characters: "a", modifiers: .command) == "Shortcut") }
@Test func controlIsShortcut() { #expect(KeyMap.composerKey(keyCode: 0, characters: "a", modifiers: .control) == "Shortcut") }
@Test func returnAndKeypadEnter() {
    #expect(KeyMap.composerKey(keyCode: 36, characters: "\r", modifiers: []) == "Enter")
    #expect(KeyMap.composerKey(keyCode: 76, characters: "\u{3}", modifiers: .numericPad) == "Enter")
}
@Test func arrowsWithFunctionFlag() { #expect(KeyMap.composerKey(keyCode: 125, characters: "\u{F701}", modifiers: [.function, .numericPad]) == "ArrowDown") }
@Test func shiftLetter() { #expect(KeyMap.composerKey(keyCode: 4, characters: "H", modifiers: .shift) == "H") }
@Test func punctuation() { #expect(KeyMap.composerKey(keyCode: 47, characters: ".", modifiers: []) == ".") }
@Test func namedKeys() {
    let expected: [UInt16: String] = [48: "Tab", 53: "Escape", 51: "Backspace", 117: "Delete", 123: "ArrowLeft", 124: "ArrowRight", 126: "ArrowUp", 115: "Home", 119: "End", 116: "PageUp", 121: "PageDown"]
    for (keyCode, name) in expected { #expect(KeyMap.composerKey(keyCode: keyCode, characters: "", modifiers: []) == name) }
}
@Test func unidentifiedWhenNoSingleCharacter() { #expect(KeyMap.composerKey(keyCode: 96, characters: "\u{F708}x", modifiers: []) == "Unidentified") }
@Test func optionDigitIsPick() {
    #expect(KeyMap.composerKey(keyCode: 19, characters: "™", modifiers: .option) == "Alt+2")
    #expect(KeyMap.composerKey(keyCode: 23, characters: "∞", modifiers: .option) == "Alt+5")
}
@Test func optionDigitSixAndZeroAreLiteral() {
    #expect(KeyMap.composerKey(keyCode: 22, characters: "§", modifiers: .option) == "Alt+6")
    #expect(KeyMap.composerKey(keyCode: 29, characters: "º", modifiers: .option) == "Alt+0")
}
@Test func capsLockDoesNotUppercaseLetters() { #expect(KeyMap.composerKey(keyCode: 11, characters: "B", modifiers: .capsLock) == "b") }
@Test func shiftStillUppercasesWithCapsLock() { #expect(KeyMap.composerKey(keyCode: 11, characters: "B", modifiers: [.capsLock, .shift]) == "B") }
@Test func everyLanguageKeyEventIsAPress() {
    #expect(KeyMap.isLanguageKeyPress(keyCode: 57, modifiers: .capsLock))
    #expect(KeyMap.isLanguageKeyPress(keyCode: 57, modifiers: []))
    #expect(!KeyMap.isLanguageKeyPress(keyCode: 255, modifiers: .capsLock))
    #expect(!KeyMap.isLanguageKeyPress(keyCode: 56, modifiers: [.shift, .capsLock]))
}
