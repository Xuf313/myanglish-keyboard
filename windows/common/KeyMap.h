#pragma once
#include <string>

std::wstring composerKey(unsigned virtualKey, wchar_t character, bool control, bool alt, bool shift, bool capsLock);
wchar_t usCharacter(unsigned virtualKey, bool shift);
