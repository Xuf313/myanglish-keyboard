#include <doctest/doctest.h>
#include "KeyMap.h"

TEST_CASE("enter") { CHECK(composerKey(0x0D, L'\r', false, false, false, false) == L"Enter"); }
TEST_CASE("backspace") { CHECK(composerKey(0x08, L'\b', false, false, false, false) == L"Backspace"); }
TEST_CASE("arrows") {
    CHECK(composerKey(0x25, 0, false, false, false, false) == L"ArrowLeft");
    CHECK(composerKey(0x27, 0, false, false, false, false) == L"ArrowRight");
}
TEST_CASE("ctrl is shortcut") { CHECK(composerKey('A', L'a', true, false, false, false) == L"Shortcut"); }
TEST_CASE("alt digit") { CHECK(composerKey('2', L'2', false, true, false, false) == L"Alt+2"); }
TEST_CASE("alt letter is shortcut") { CHECK(composerKey('F', L'f', false, true, false, false) == L"Shortcut"); }
TEST_CASE("caps lock key") { CHECK(composerKey(0x14, 0, false, false, false, true) == L"CapsLock"); }
TEST_CASE("caps lock lowercases letters") { CHECK(composerKey('Z', L'Z', false, false, false, true) == L"z"); }
TEST_CASE("shift keeps capitals") { CHECK(composerKey('H', L'H', false, false, true, false) == L"H"); }
TEST_CASE("space and punctuation are characters") {
    CHECK(composerKey(0x20, L' ', false, false, false, false) == L" ");
    CHECK(composerKey(0xBE, L'.', false, false, false, false) == L".");
}
TEST_CASE("unknown is unidentified") { CHECK(composerKey(0x10, 0, false, false, true, false) == L"Unidentified"); }
TEST_CASE("us characters") {
    CHECK(usCharacter('A', false) == L'a');
    CHECK(usCharacter('A', true) == L'A');
    CHECK(usCharacter('2', false) == L'2');
    CHECK(usCharacter('2', true) == L'@');
    CHECK(usCharacter(0xBE, false) == L'.');
    CHECK(usCharacter(0xDC, false) == L'\\');
    CHECK(usCharacter(0xDE, false) == L'\'');
    CHECK(usCharacter(0x20, false) == L' ');
    CHECK(usCharacter(0x63, false) == L'3');
    CHECK(usCharacter(0x10, false) == 0);
}
