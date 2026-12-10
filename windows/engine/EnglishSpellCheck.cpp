#include "EnglishSpellCheck.h"
#include <windows.h>
#include <spellcheck.h>

namespace {
std::wstring wideFromUtf8(const std::string& text) {
    if (text.empty()) return {};
    int length = MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()), nullptr, 0);
    std::wstring wide(static_cast<size_t>(length), L'\0');
    MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()), wide.data(), length);
    return wide;
}
}

SpellCheck::SpellCheck() {
    Microsoft::WRL::ComPtr<ISpellCheckerFactory> factory;
    if (FAILED(CoCreateInstance(__uuidof(SpellCheckerFactory), nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&factory)))) return;
    BOOL supported = FALSE;
    if (FAILED(factory->IsSupported(L"en-US", &supported)) || !supported) return;
    factory->CreateSpellChecker(L"en-US", &checker);
}

bool SpellCheck::isEnglishWord(const std::string& utf8Word) const {
    if (!checker || utf8Word.empty()) return false;
    std::wstring word = wideFromUtf8(utf8Word);
    Microsoft::WRL::ComPtr<IEnumSpellingError> errors;
    if (FAILED(checker->Check(word.c_str(), &errors)) || !errors) return false;
    Microsoft::WRL::ComPtr<ISpellingError> error;
    return errors->Next(&error) == S_FALSE;
}
