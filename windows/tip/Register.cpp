#include "Register.h"
#include <msctf.h>
#include <wrl/client.h>
#include <string>
#include "Guids.h"
#include "Module.h"

using Microsoft::WRL::ComPtr;

namespace {
const GUID* const categories[] = {&GUID_TFCAT_TIP_KEYBOARD, &GUID_TFCAT_TIPCAP_IMMERSIVESUPPORT, &GUID_TFCAT_TIPCAP_SYSTRAYSUPPORT};
constexpr ULONG_PTR usSubstituteLayout = 0x04090409;

std::wstring clsidText() {
    wchar_t text[64];
    StringFromGUID2(CLSID_Myanglish, text, 64);
    return text;
}

std::wstring modulePath() {
    wchar_t path[MAX_PATH];
    GetModuleFileNameW(moduleInstance, path, MAX_PATH);
    return path;
}

HRESULT writeComServer() {
    std::wstring key = L"CLSID\\" + clsidText() + L"\\InprocServer32";
    HKEY server = nullptr;
    if (RegCreateKeyExW(HKEY_CLASSES_ROOT, key.c_str(), 0, nullptr, 0, KEY_WRITE, nullptr, &server, nullptr) != ERROR_SUCCESS) return E_FAIL;
    std::wstring path = modulePath();
    const wchar_t threading[] = L"Apartment";
    LONG pathResult = RegSetValueExW(server, nullptr, 0, REG_SZ, reinterpret_cast<const BYTE*>(path.c_str()), static_cast<DWORD>((path.size() + 1) * sizeof(wchar_t)));
    LONG threadingResult = RegSetValueExW(server, L"ThreadingModel", 0, REG_SZ, reinterpret_cast<const BYTE*>(threading), sizeof(threading));
    RegCloseKey(server);
    return pathResult == ERROR_SUCCESS && threadingResult == ERROR_SUCCESS ? S_OK : E_FAIL;
}

HRESULT registerProfile() {
    ComPtr<ITfInputProcessorProfileMgr> profiles;
    HRESULT result = CoCreateInstance(CLSID_TF_InputProcessorProfiles, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&profiles));
    if (FAILED(result)) return result;
    std::wstring path = modulePath();
    return profiles->RegisterProfile(CLSID_Myanglish, MyanglishLanguage, GUID_MyanglishProfile, MyanglishDisplayName,
                                     static_cast<ULONG>(wcslen(MyanglishDisplayName)), path.c_str(), static_cast<ULONG>(path.size()), 0,
                                     reinterpret_cast<HKL>(usSubstituteLayout), 0, TRUE, 0);
}

HRESULT registerCategories() {
    ComPtr<ITfCategoryMgr> categoryManager;
    HRESULT result = CoCreateInstance(CLSID_TF_CategoryMgr, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&categoryManager));
    if (FAILED(result)) return result;
    for (const GUID* category : categories) {
        result = categoryManager->RegisterCategory(CLSID_Myanglish, *category, CLSID_Myanglish);
        if (FAILED(result)) return result;
    }
    return S_OK;
}
}

HRESULT registerServer() {
    HRESULT result = writeComServer();
    if (SUCCEEDED(result)) result = registerProfile();
    if (SUCCEEDED(result)) result = registerCategories();
    if (FAILED(result)) unregisterServer();
    return result;
}

HRESULT unregisterServer() {
    ComPtr<ITfCategoryMgr> categoryManager;
    if (SUCCEEDED(CoCreateInstance(CLSID_TF_CategoryMgr, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&categoryManager)))) {
        for (const GUID* category : categories) categoryManager->UnregisterCategory(CLSID_Myanglish, *category, CLSID_Myanglish);
    }
    ComPtr<ITfInputProcessorProfileMgr> profiles;
    if (SUCCEEDED(CoCreateInstance(CLSID_TF_InputProcessorProfiles, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&profiles)))) {
        profiles->UnregisterProfile(CLSID_Myanglish, MyanglishLanguage, GUID_MyanglishProfile, 0);
    }
    RegDeleteTreeW(HKEY_CLASSES_ROOT, (L"CLSID\\" + clsidText()).c_str());
    return S_OK;
}
