#include "EditSession.h"

STDMETHODIMP EditSession::QueryInterface(REFIID interfaceId, void** object) {
    if (object == nullptr) return E_POINTER;
    if (interfaceId == IID_IUnknown || interfaceId == IID_ITfEditSession) {
        *object = static_cast<ITfEditSession*>(this);
        AddRef();
        return S_OK;
    }
    *object = nullptr;
    return E_NOINTERFACE;
}

STDMETHODIMP_(ULONG) EditSession::Release() {
    LONG remaining = InterlockedDecrement(&references);
    if (remaining == 0) delete this;
    return static_cast<ULONG>(remaining);
}

HRESULT runEditSession(ITfContext* context, TfClientId clientId, DWORD flags, std::function<HRESULT(TfEditCookie)> work) {
    if (context == nullptr) return E_INVALIDARG;
    auto* session = new EditSession(std::move(work));
    HRESULT sessionResult = E_FAIL;
    HRESULT result = context->RequestEditSession(clientId, session, flags, &sessionResult);
    session->Release();
    return FAILED(result) ? result : sessionResult;
}
