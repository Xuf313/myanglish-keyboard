#include <windows.h>
#include <new>
#include "Guids.h"
#include "Module.h"
#include "Register.h"
#include "TextService.h"

HINSTANCE moduleInstance = nullptr;
std::atomic<long> moduleReferences{0};

namespace {
class ClassFactory final : public IClassFactory {
public:
    STDMETHODIMP QueryInterface(REFIID interfaceId, void** object) override {
        if (object == nullptr) return E_POINTER;
        if (interfaceId == IID_IUnknown || interfaceId == IID_IClassFactory) {
            *object = static_cast<IClassFactory*>(this);
            AddRef();
            return S_OK;
        }
        *object = nullptr;
        return E_NOINTERFACE;
    }
    STDMETHODIMP_(ULONG) AddRef() override { return 2; }
    STDMETHODIMP_(ULONG) Release() override { return 1; }
    STDMETHODIMP CreateInstance(IUnknown* outer, REFIID interfaceId, void** object) override {
        if (object == nullptr) return E_POINTER;
        *object = nullptr;
        if (outer != nullptr) return CLASS_E_NOAGGREGATION;
        auto* service = new (std::nothrow) TextService();
        if (service == nullptr) return E_OUTOFMEMORY;
        HRESULT result = service->QueryInterface(interfaceId, object);
        service->Release();
        return result;
    }
    STDMETHODIMP LockServer(BOOL lock) override {
        if (lock) ++moduleReferences;
        else --moduleReferences;
        return S_OK;
    }
};

ClassFactory factory;
}

BOOL WINAPI DllMain(HINSTANCE instance, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) {
        moduleInstance = instance;
        DisableThreadLibraryCalls(instance);
    }
    return TRUE;
}

STDAPI DllGetClassObject(REFCLSID classId, REFIID interfaceId, void** object) {
    if (object == nullptr) return E_POINTER;
    *object = nullptr;
    if (classId != CLSID_Myanglish) return CLASS_E_CLASSNOTAVAILABLE;
    return factory.QueryInterface(interfaceId, object);
}

STDAPI DllCanUnloadNow() {
    return moduleReferences == 0 ? S_OK : S_FALSE;
}

STDAPI DllRegisterServer() {
    return registerServer();
}

STDAPI DllUnregisterServer() {
    return unregisterServer();
}
