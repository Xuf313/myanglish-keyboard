#pragma once
#include <windows.h>
#include <spellcheck.h>
#include <string>
#include <wrl/client.h>

class SpellCheck {
public:
    SpellCheck();
    bool available() const { return checker != nullptr; }
    bool isEnglishWord(const std::string& utf8Word) const;

private:
    Microsoft::WRL::ComPtr<ISpellChecker> checker;
};
