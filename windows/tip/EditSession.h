#pragma once
#include <msctf.h>
#include <functional>

class EditSession final : public ITfEditSession {
public:
    explicit EditSession(std::function<HRESULT(TfEditCookie)> work) : body(std::move(work)) {}
    STDMETHODIMP QueryInterface(REFIID interfaceId, void** object) override;
    STDMETHODIMP_(ULONG) AddRef() override { return InterlockedIncrement(&references); }
    STDMETHODIMP_(ULONG) Release() override;
    STDMETHODIMP DoEditSession(TfEditCookie cookie) override { return body(cookie); }

private:
    std::function<HRESULT(TfEditCookie)> body;
    LONG references = 1;
};

HRESULT runEditSession(ITfContext* context, TfClientId clientId, DWORD flags, std::function<HRESULT(TfEditCookie)> work);
