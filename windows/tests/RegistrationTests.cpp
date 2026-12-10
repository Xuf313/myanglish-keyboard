#include <doctest/doctest.h>
#include <windows.h>
#include <msctf.h>
#include <wrl/client.h>
#include <thread>
#include "Guids.h"
#include "TipPath.h"

using Microsoft::WRL::ComPtr;

namespace {
using RegisterFunction = HRESULT(STDAPICALLTYPE*)();

bool profileExists() {
    ComPtr<ITfInputProcessorProfileMgr> profiles;
    if (FAILED(CoCreateInstance(CLSID_TF_InputProcessorProfiles, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&profiles)))) return false;
    TF_INPUTPROCESSORPROFILE profile{};
    return SUCCEEDED(profiles->GetProfile(TF_PROFILETYPE_INPUTPROCESSOR, MyanglishLanguage, CLSID_Myanglish, GUID_MyanglishProfile, nullptr, &profile)) &&
           profile.langid == MyanglishLanguage;
}
}

TEST_CASE("register adds the burmese profile and unregister removes it") {
    HRESULT registered = E_FAIL;
    HRESULT unregistered = E_FAIL;
    bool existedAfterRegister = false;
    bool existedAfterUnregister = true;
    std::thread([&] {
        CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
        HMODULE tip = LoadLibraryW(MYANGLISH_TIP_DLL);
        if (tip != nullptr) {
            auto registerServer = reinterpret_cast<RegisterFunction>(GetProcAddress(tip, "DllRegisterServer"));
            auto unregisterServer = reinterpret_cast<RegisterFunction>(GetProcAddress(tip, "DllUnregisterServer"));
            if (registerServer != nullptr && unregisterServer != nullptr) {
                registered = registerServer();
                existedAfterRegister = profileExists();
                unregistered = unregisterServer();
                existedAfterUnregister = profileExists();
            }
        }
        CoUninitialize();
    }).join();
    CHECK(registered == S_OK);
    CHECK(existedAfterRegister);
    CHECK(unregistered == S_OK);
    CHECK_FALSE(existedAfterUnregister);
}
