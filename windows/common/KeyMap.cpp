#include "KeyMap.h"
#include <cwctype>
#include <unordered_map>

namespace {
constexpr unsigned capsLockKey = 0x14;
constexpr unsigned digitZero = 0x30;
constexpr unsigned digitNine = 0x39;

const std::unordered_map<unsigned, std::wstring>& namedKeys() {
    static const std::unordered_map<unsigned, std::wstring> names = {
        {0x0D, L"Enter"}, {0x09, L"Tab"}, {0x1B, L"Escape"}, {0x08, L"Backspace"}, {0x2E, L"Delete"},
        {0x25, L"ArrowLeft"}, {0x26, L"ArrowUp"}, {0x27, L"ArrowRight"}, {0x28, L"ArrowDown"},
        {0x24, L"Home"}, {0x23, L"End"}, {0x21, L"PageUp"}, {0x22, L"PageDown"}};
    return names;
}
}

std::wstring composerKey(unsigned virtualKey, wchar_t character, bool control, bool alt, bool shift, bool capsLock) {
    if (virtualKey == capsLockKey) return L"CapsLock";
    if (control) return L"Shortcut";
    if (alt && virtualKey >= digitZero && virtualKey <= digitNine) return L"Alt+" + std::wstring(1, static_cast<wchar_t>(L'0' + (virtualKey - digitZero)));
    if (alt) return L"Shortcut";
    if (auto named = namedKeys().find(virtualKey); named != namedKeys().end()) return named->second;
    if (character == 0) return L"Unidentified";
    if (capsLock && !shift) return std::wstring(1, static_cast<wchar_t>(std::towlower(character)));
    return std::wstring(1, character);
}

wchar_t usCharacter(unsigned virtualKey, bool shift) {
    static const std::unordered_map<unsigned, std::pair<wchar_t, wchar_t>> symbols = {
        {0x20, {L' ', L' '}}, {0xBA, {L';', L':'}}, {0xBB, {L'=', L'+'}}, {0xBC, {L',', L'<'}}, {0xBD, {L'-', L'_'}},
        {0xBE, {L'.', L'>'}}, {0xBF, {L'/', L'?'}}, {0xC0, {L'`', L'~'}}, {0xDB, {L'[', L'{'}}, {0xDC, {L'\\', L'|'}},
        {0xDD, {L']', L'}'}}, {0xDE, {L'\'', L'"'}}, {0x6A, {L'*', L'*'}}, {0x6B, {L'+', L'+'}}, {0x6D, {L'-', L'-'}},
        {0x6E, {L'.', L'.'}}, {0x6F, {L'/', L'/'}}};
    static const std::wstring shiftedDigits = L")!@#$%^&*(";
    if (virtualKey >= 'A' && virtualKey <= 'Z') return static_cast<wchar_t>(shift ? virtualKey : virtualKey + 32);
    if (virtualKey >= digitZero && virtualKey <= digitNine) return shift ? shiftedDigits[virtualKey - digitZero] : static_cast<wchar_t>(virtualKey);
    if (virtualKey >= 0x60 && virtualKey <= 0x69) return static_cast<wchar_t>(L'0' + (virtualKey - 0x60));
    if (auto symbol = symbols.find(virtualKey); symbol != symbols.end()) return shift ? symbol->second.second : symbol->second.first;
    return 0;
}
