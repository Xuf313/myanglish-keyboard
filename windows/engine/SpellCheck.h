#pragma once
#include <string>
#include <wrl/client.h>

struct ISpellChecker;

class SpellCheck {
public:
    SpellCheck();
    bool available() const { return checker != nullptr; }
    bool isEnglishWord(const std::string& utf8Word) const;

private:
    Microsoft::WRL::ComPtr<ISpellChecker> checker;
};
