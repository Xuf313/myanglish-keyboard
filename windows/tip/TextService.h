#pragma once
#include <msctf.h>
#include <wrl/client.h>
#include <memory>
#include <optional>
#include <string>
#include <nlohmann/json.hpp>
#include "CandidateWindow.h"
#include "EngineClient.h"

class TextService final : public ITfTextInputProcessorEx, public ITfThreadMgrEventSink, public ITfKeyEventSink, public ITfCompositionSink {
public:
    TextService();
    ~TextService();

    STDMETHODIMP QueryInterface(REFIID interfaceId, void** object) override;
    STDMETHODIMP_(ULONG) AddRef() override;
    STDMETHODIMP_(ULONG) Release() override;

    STDMETHODIMP Activate(ITfThreadMgr* threadManager, TfClientId client) override;
    STDMETHODIMP ActivateEx(ITfThreadMgr* threadManager, TfClientId client, DWORD flags) override;
    STDMETHODIMP Deactivate() override;

    STDMETHODIMP OnInitDocumentMgr(ITfDocumentMgr*) override { return S_OK; }
    STDMETHODIMP OnUninitDocumentMgr(ITfDocumentMgr*) override { return S_OK; }
    STDMETHODIMP OnSetFocus(ITfDocumentMgr* focused, ITfDocumentMgr* previous) override;
    STDMETHODIMP OnPushContext(ITfContext*) override { return S_OK; }
    STDMETHODIMP OnPopContext(ITfContext*) override { return S_OK; }

    STDMETHODIMP OnSetFocus(BOOL) override { return S_OK; }
    STDMETHODIMP OnTestKeyDown(ITfContext* context, WPARAM wParam, LPARAM lParam, BOOL* eaten) override;
    STDMETHODIMP OnTestKeyUp(ITfContext*, WPARAM, LPARAM, BOOL* eaten) override;
    STDMETHODIMP OnKeyDown(ITfContext* context, WPARAM wParam, LPARAM lParam, BOOL* eaten) override;
    STDMETHODIMP OnKeyUp(ITfContext*, WPARAM, LPARAM, BOOL* eaten) override;
    STDMETHODIMP OnPreservedKey(ITfContext*, REFGUID, BOOL* eaten) override;

    STDMETHODIMP OnCompositionTerminated(TfEditCookie cookie, ITfComposition* composition) override;

private:
    std::optional<std::wstring> keyName(WPARAM virtualKey) const;
    nlohmann::json keyRequest(ITfContext* context, const std::wstring& key);
    bool keepsTextBetweenKeys(ITfContext* context) const;
    bool caretAtTypedEnd(ITfContext* context);
    std::optional<std::wstring> textBeforeCaret(ITfContext* context);
    bool applyAnswer(ITfContext* context, const nlohmann::json& answer, DWORD sessionFlags);
    HRESULT applyEdits(TfEditCookie cookie, ITfContext* context, const nlohmann::json& edits);
    HRESULT insertText(TfEditCookie cookie, ITfContext* context, const std::wstring& text);
    HRESULT insertInComposition(TfEditCookie cookie, ITfContext* context, const std::wstring& text);
    HRESULT replaceBeforeCaret(TfEditCookie cookie, ITfContext* context, LONG count, const std::wstring& text);
    void adoptTypedRange(TfEditCookie cookie, ITfContext* context, ITfRange* range);
    void moveCaretToTypedEnd(TfEditCookie cookie, ITfContext* context);
    void finishTyping(TfEditCookie cookie);
    void endWord();
    void forgetTyping();
    void pickFromWindow(int index);

    LONG references = 1;
    Microsoft::WRL::ComPtr<ITfThreadMgr> threadManager;
    TfClientId clientId = TF_CLIENTID_NULL;
    DWORD threadSinkCookie = TF_INVALID_COOKIE;
    bool keySinkAdvised = false;
    Microsoft::WRL::ComPtr<ITfContext> typedContext;
    Microsoft::WRL::ComPtr<ITfRange> typedRange;
    Microsoft::WRL::ComPtr<ITfComposition> composition;
    bool composing = false;
    std::wstring typedText;
    EngineClient engine;
    std::unique_ptr<CandidateWindow> candidateWindow;
};
