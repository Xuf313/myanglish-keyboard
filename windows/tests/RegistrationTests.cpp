#include <doctest/doctest.h>
#include <windows.h>
#include <msctf.h>
#include <wrl/client.h>
#include <cstdio>
#include <string>
#include <thread>
#include "Guids.h"
#include "TipPath.h"

using Microsoft::WRL::ComPtr;

namespace {
using RegisterFunction = HRESULT(STDAPICALLTYPE*)();

std::wstring guidText(const GUID& guid) {
    wchar_t text[64];
    StringFromGUID2(guid, text, 64);
    return text;
}

bool profileExists(std::string& details) {
    std::wstring key = L"SOFTWARE\\Microsoft\\CTF\\TIP\\" + guidText(CLSID_Myanglish) + L"\\LanguageProfile\\0x00000455\\" + guidText(GUID_MyanglishProfile);
    HKEY profileKey = nullptr;
    bool exists = RegOpenKeyExW(HKEY_LOCAL_MACHINE, key.c_str(), 0, KEY_READ, &profileKey) == ERROR_SUCCESS;
    if (profileKey != nullptr) RegCloseKey(profileKey);
    ComPtr<ITfInputProcessorProfileMgr> profiles;
    if (SUCCEEDED(CoCreateInstance(CLSID_TF_InputProcessorProfiles, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&profiles)))) {
        TF_INPUTPROCESSORPROFILE profile{};
        HRESULT found = profiles->GetProfile(TF_PROFILETYPE_INPUTPROCESSOR, MyanglishLanguage, CLSID_Myanglish, GUID_MyanglishProfile, nullptr, &profile);
        char text[96];
        snprintf(text, sizeof(text), "registry %d GetProfile 0x%08lx langid 0x%04x; ", exists ? 1 : 0, static_cast<unsigned long>(found), profile.langid);
        details += text;
    }
    return exists;
}
}

TEST_CASE("register adds the burmese profile and unregister removes it") {
    HRESULT registered = E_FAIL;
    HRESULT unregistered = E_FAIL;
    bool existedAfterRegister = false;
    bool existedAfterUnregister = true;
    std::string details;
    std::thread([&] {
        CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
        HMODULE tip = LoadLibraryW(MYANGLISH_TIP_DLL);
        if (tip != nullptr) {
            auto registerServer = reinterpret_cast<RegisterFunction>(GetProcAddress(tip, "DllRegisterServer"));
            auto unregisterServer = reinterpret_cast<RegisterFunction>(GetProcAddress(tip, "DllUnregisterServer"));
            if (registerServer != nullptr && unregisterServer != nullptr) {
                registered = registerServer();
                existedAfterRegister = profileExists(details);
                unregistered = unregisterServer();
                existedAfterUnregister = profileExists(details);
            }
        }
        CoUninitialize();
    }).join();
    MESSAGE(details);
    CHECK(registered == S_OK);
    CHECK(existedAfterRegister);
    CHECK(unregistered == S_OK);
    CHECK_FALSE(existedAfterUnregister);
}
