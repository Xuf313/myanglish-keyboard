#include "TextService.h"
#include <vector>
#include "EditSession.h"
#include "KeyMap.h"
#include "Module.h"
#include "Text.h"

using Microsoft::WRL::ComPtr;

namespace {
constexpr LONG beforeCaretLength = 32;
constexpr unsigned capsLockKey = 0x14;

bool keyIsDown(int virtualKey) {
    return GetKeyState(virtualKey) < 0;
}

bool isModifierKey(WPARAM virtualKey) {
    return virtualKey == VK_SHIFT || virtualKey == VK_CONTROL || virtualKey == VK_MENU || virtualKey == VK_LWIN || virtualKey == VK_RWIN;
}

bool canStartTyping(const std::wstring& key) {
    if (key.size() > 1) return key.rfind(L"Alt+", 0) == 0;
    wchar_t character = key.front();
    bool letter = (character >= L'a' && character <= L'z') || (character >= L'A' && character <= L'Z');
    return letter || std::wstring(L"\\'.,").find(character) != std::wstring::npos;
}

bool focusedEditorIsEmpty() {
    HWND focused = GetFocus();
    wchar_t className[64] = {};
    if (focused == nullptr || GetClassNameW(focused, className, 64) == 0) return false;
    CharLowerW(className);
    return std::wstring(className).find(L"edit") != std::wstring::npos && SendMessageW(focused, WM_GETTEXTLENGTH, 0, 0) == 0;
}

void sendKeyAgain(WPARAM virtualKey) {
    INPUT input{};
    input.type = INPUT_KEYBOARD;
    input.ki.wVk = static_cast<WORD>(virtualKey);
    input.ki.wScan = static_cast<WORD>(MapVirtualKeyW(static_cast<UINT>(virtualKey), MAPVK_VK_TO_VSC));
    SendInput(1, &input, sizeof(INPUT));
}
}

TextService::TextService() {
    ++moduleReferences;
}

TextService::~TextService() {
    --moduleReferences;
}

STDMETHODIMP TextService::QueryInterface(REFIID interfaceId, void** object) {
    if (object == nullptr) return E_POINTER;
    *object = nullptr;
    if (interfaceId == IID_IUnknown || interfaceId == IID_ITfTextInputProcessor || interfaceId == IID_ITfTextInputProcessorEx) {
        *object = static_cast<ITfTextInputProcessorEx*>(this);
    } else if (interfaceId == IID_ITfThreadMgrEventSink) {
        *object = static_cast<ITfThreadMgrEventSink*>(this);
    } else if (interfaceId == IID_ITfKeyEventSink) {
        *object = static_cast<ITfKeyEventSink*>(this);
    } else if (interfaceId == IID_ITfCompositionSink) {
        *object = static_cast<ITfCompositionSink*>(this);
    } else {
        return E_NOINTERFACE;
    }
    AddRef();
    return S_OK;
}

STDMETHODIMP_(ULONG) TextService::AddRef() {
    return static_cast<ULONG>(InterlockedIncrement(&references));
}

STDMETHODIMP_(ULONG) TextService::Release() {
    LONG remaining = InterlockedDecrement(&references);
    if (remaining == 0) delete this;
    return static_cast<ULONG>(remaining);
}

STDMETHODIMP TextService::Activate(ITfThreadMgr* manager, TfClientId client) {
    return ActivateEx(manager, client, 0);
}

STDMETHODIMP TextService::ActivateEx(ITfThreadMgr* manager, TfClientId client, DWORD) {
    threadManager = manager;
    clientId = client;
    ComPtr<ITfSource> source;
    if (SUCCEEDED(threadManager.As(&source))) source->AdviseSink(IID_ITfThreadMgrEventSink, static_cast<ITfThreadMgrEventSink*>(this), &threadSinkCookie);
    ComPtr<ITfKeystrokeMgr> keystrokes;
    if (SUCCEEDED(threadManager.As(&keystrokes))) keySinkAdvised = SUCCEEDED(keystrokes->AdviseKeyEventSink(clientId, static_cast<ITfKeyEventSink*>(this), TRUE));
    candidateWindow = std::make_unique<CandidateWindow>([this](int index) { pickFromWindow(index); });
    engine.startEngineIfMissing();
    return S_OK;
}

STDMETHODIMP TextService::Deactivate() {
    endWord();
    engine.ask({{"op", "close"}});
    if (threadManager) {
        ComPtr<ITfSource> source;
        if (threadSinkCookie != TF_INVALID_COOKIE && SUCCEEDED(threadManager.As(&source))) source->UnadviseSink(threadSinkCookie);
        ComPtr<ITfKeystrokeMgr> keystrokes;
        if (keySinkAdvised && SUCCEEDED(threadManager.As(&keystrokes))) keystrokes->UnadviseKeyEventSink(clientId);
    }
    threadSinkCookie = TF_INVALID_COOKIE;
    keySinkAdvised = false;
    candidateWindow.reset();
    threadManager.Reset();
    clientId = TF_CLIENTID_NULL;
    return S_OK;
}

STDMETHODIMP TextService::OnSetFocus(ITfDocumentMgr*, ITfDocumentMgr*) {
    endWord();
    return S_OK;
}

std::optional<std::wstring> TextService::keyName(WPARAM virtualKey) const {
    unsigned key = static_cast<unsigned>(virtualKey);
    if (key == capsLockKey && !composing) return std::nullopt;
    bool shift = keyIsDown(VK_SHIFT);
    bool control = keyIsDown(VK_CONTROL) || keyIsDown(VK_LWIN) || keyIsDown(VK_RWIN);
    bool alt = keyIsDown(VK_MENU);
    bool capsLock = (GetKeyState(VK_CAPITAL) & 1) != 0;
    std::wstring name = composerKey(key, usCharacter(key, shift), control, alt, shift, capsLock);
    if (name == L"Unidentified") return std::nullopt;
    return name;
}

STDMETHODIMP TextService::OnTestKeyDown(ITfContext* context, WPARAM wParam, LPARAM, BOOL* eaten) {
    if (eaten == nullptr) return E_INVALIDARG;
    auto key = keyName(wParam);
    *eaten = key.has_value() ? TRUE : FALSE;
    if (!key || context == nullptr || composing || keepsTextBetweenKeys(context) || canStartTyping(*key)) return S_OK;
    engine.ask(keyRequest(context, *key));
    *eaten = FALSE;
    return S_OK;
}

STDMETHODIMP TextService::OnTestKeyUp(ITfContext*, WPARAM, LPARAM, BOOL* eaten) {
    if (eaten != nullptr) *eaten = FALSE;
    return S_OK;
}

STDMETHODIMP TextService::OnKeyUp(ITfContext*, WPARAM, LPARAM, BOOL* eaten) {
    if (eaten != nullptr) *eaten = FALSE;
    return S_OK;
}

STDMETHODIMP TextService::OnPreservedKey(ITfContext*, REFGUID, BOOL* eaten) {
    if (eaten != nullptr) *eaten = FALSE;
    return S_OK;
}

STDMETHODIMP TextService::OnKeyDown(ITfContext* context, WPARAM wParam, LPARAM, BOOL* eaten) {
    if (eaten == nullptr) return E_INVALIDARG;
    *eaten = FALSE;
    auto key = keyName(wParam);
    if (!key || context == nullptr) return S_OK;
    bool wasComposing = composing;
    if (composing && (typedContext.Get() != context || !caretAtTypedEnd(context))) endWord();
    bool appDropsPassedKeys = composition || !keepsTextBetweenKeys(context);
    auto answer = engine.ask(keyRequest(context, *key));
    if (!answer && !appDropsPassedKeys) {
        forgetTyping();
        return S_OK;
    }
    nlohmann::json reply = answer ? *answer : nlohmann::json{{"edits", nlohmann::json::array()}, {"keyToApp", true}, {"composition", ""}};
    bool passKey = reply.value("keyToApp", true);
    bool typeKey = passKey && appDropsPassedKeys && key->size() == 1 && reply.value("composition", std::string()).empty();
    if (typeKey) reply["edits"].push_back({{"type", "insert"}, {"text", utf8FromWide(*key)}});
    if (!applyAnswer(context, reply, TF_ES_SYNC | TF_ES_READWRITE)) {
        endWord();
        return S_OK;
    }
    bool sendAgain = passKey && !typeKey && appDropsPassedKeys && wasComposing && !composing && !isModifierKey(wParam);
    if (sendAgain) sendKeyAgain(wParam);
    *eaten = !passKey || typeKey || sendAgain ? TRUE : FALSE;
    return S_OK;
}

nlohmann::json TextService::keyRequest(ITfContext* context, const std::wstring& key) {
    nlohmann::json request = {{"op", "key"}, {"key", utf8FromWide(key)}};
    if (composing) return request;
    if (!keepsTextBetweenKeys(context)) {
        if (focusedEditorIsEmpty()) request["before"] = "";
    } else if (auto before = textBeforeCaret(context)) {
        request["before"] = utf8FromWide(*before);
    }
    return request;
}

STDMETHODIMP TextService::OnCompositionTerminated(TfEditCookie, ITfComposition*) {
    composition.Reset();
    if (composing) engine.ask({{"op", "end"}});
    forgetTyping();
    return S_OK;
}

bool TextService::keepsTextBetweenKeys(ITfContext* context) const {
    TF_STATUS status{};
    return FAILED(context->GetStatus(&status)) || (status.dwStaticFlags & TF_SS_TRANSITORY) == 0;
}

bool TextService::caretAtTypedEnd(ITfContext* context) {
    if (!typedRange) return false;
    bool atEnd = false;
    runEditSession(context, clientId, TF_ES_SYNC | TF_ES_READ, [&](TfEditCookie cookie) {
        TF_SELECTION selection{};
        ULONG fetched = 0;
        if (FAILED(context->GetSelection(cookie, TF_DEFAULT_SELECTION, 1, &selection, &fetched)) || fetched == 0) return E_FAIL;
        ComPtr<ITfRange> caret;
        caret.Attach(selection.range);
        LONG comparison = 1;
        BOOL empty = FALSE;
        caret->IsEmpty(cookie, &empty);
        caret->CompareStart(cookie, typedRange.Get(), TF_ANCHOR_END, &comparison);
        wchar_t buffer[256] = {};
        ULONG count = 0;
        bool sameText = SUCCEEDED(typedRange->GetText(cookie, 0, buffer, 255, &count)) && std::wstring(buffer, count) == typedText;
        atEnd = empty && comparison == 0 && sameText;
        return S_OK;
    });
    return atEnd;
}

std::optional<std::wstring> TextService::textBeforeCaret(ITfContext* context) {
    std::optional<std::wstring> before;
    runEditSession(context, clientId, TF_ES_SYNC | TF_ES_READ, [&](TfEditCookie cookie) {
        TF_SELECTION selection{};
        ULONG fetched = 0;
        if (FAILED(context->GetSelection(cookie, TF_DEFAULT_SELECTION, 1, &selection, &fetched)) || fetched == 0) return E_FAIL;
        ComPtr<ITfRange> range;
        range.Attach(selection.range);
        range->Collapse(cookie, TF_ANCHOR_START);
        LONG shifted = 0;
        range->ShiftStart(cookie, -beforeCaretLength, &shifted, nullptr);
        wchar_t buffer[beforeCaretLength + 1] = {};
        ULONG count = 0;
        if (SUCCEEDED(range->GetText(cookie, 0, buffer, beforeCaretLength, &count))) before = std::wstring(buffer, count);
        return S_OK;
    });
    return before;
}

bool TextService::applyAnswer(ITfContext* context, const nlohmann::json& answer, DWORD sessionFlags) {
    std::vector<std::wstring> candidates;
    for (const auto& candidate : answer.value("candidates", nlohmann::json::array())) candidates.push_back(wideFromUtf8(candidate.get<std::string>()));
    int highlight = answer.value("highlight", 0);
    std::wstring compositionAfter = wideFromUtf8(answer.value("composition", std::string()));
    bool composingAfter = !compositionAfter.empty();
    ComPtr<ITfContext> target = context;
    HRESULT result = runEditSession(context, clientId, sessionFlags, [this, target, answer, composingAfter, compositionAfter, candidates, highlight](TfEditCookie cookie) {
        HRESULT editResult = applyEdits(cookie, target.Get(), answer.value("edits", nlohmann::json::array()));
        std::optional<RECT> wordRect;
        if (composingAfter && typedRange) {
            ComPtr<ITfContextView> view;
            RECT rect{};
            BOOL clipped = FALSE;
            if (SUCCEEDED(target->GetActiveView(&view)) && SUCCEEDED(view->GetTextExt(cookie, typedRange.Get(), &rect, &clipped))) wordRect = rect;
        } else {
            finishTyping(cookie);
        }
        composing = composingAfter && typedRange != nullptr;
        typedText = composing ? compositionAfter : std::wstring();
        if (candidateWindow) {
            if (composing && !candidates.empty() && wordRect) candidateWindow->show(candidates, highlight, *wordRect);
            else candidateWindow->hide();
        }
        return editResult;
    });
    return SUCCEEDED(result) || (sessionFlags & TF_ES_SYNC) == 0;
}

HRESULT TextService::applyEdits(TfEditCookie cookie, ITfContext* context, const nlohmann::json& edits) {
    for (const auto& edit : edits) {
        std::string type = edit.value("type", std::string());
        std::wstring text = wideFromUtf8(edit.value("text", std::string()));
        HRESULT result = S_OK;
        if (type == "insert") {
            result = insertText(cookie, context, text);
        } else if (type == "replaceTyped") {
            if (!typedRange) continue;
            result = typedRange->SetText(cookie, 0, text.c_str(), static_cast<LONG>(text.size()));
            if (SUCCEEDED(result)) {
                typedText = text;
                moveCaretToTypedEnd(cookie, context);
            }
        } else if (type == "replaceBeforeCaret") {
            result = replaceBeforeCaret(cookie, context, edit.value("count", 0), text);
        }
        if (FAILED(result)) return result;
    }
    return S_OK;
}

void TextService::adoptTypedRange(TfEditCookie cookie, ITfContext* context, ITfRange* range) {
    typedRange.Reset();
    range->Clone(&typedRange);
    typedRange->SetGravity(cookie, TF_GRAVITY_BACKWARD, TF_GRAVITY_FORWARD);
    typedContext = context;
}

HRESULT TextService::insertText(TfEditCookie cookie, ITfContext* context, const std::wstring& text) {
    if (composition || (!typedRange && !keepsTextBetweenKeys(context))) return insertInComposition(cookie, context, text);
    if (typedRange) {
        ComPtr<ITfRange> insertion;
        HRESULT result = typedRange->Clone(&insertion);
        if (FAILED(result)) return result;
        insertion->Collapse(cookie, TF_ANCHOR_END);
        result = insertion->SetText(cookie, 0, text.c_str(), static_cast<LONG>(text.size()));
        if (FAILED(result)) return result;
        typedRange->ShiftEndToRange(cookie, insertion.Get(), TF_ANCHOR_END);
        moveCaretToTypedEnd(cookie, context);
        return S_OK;
    }
    ComPtr<ITfInsertAtSelection> insertAtSelection;
    ComPtr<ITfRange> inserted;
    if (SUCCEEDED(context->QueryInterface(IID_PPV_ARGS(&insertAtSelection))) &&
        SUCCEEDED(insertAtSelection->InsertTextAtSelection(cookie, 0, text.c_str(), static_cast<LONG>(text.size()), &inserted)) && inserted) {
        adoptTypedRange(cookie, context, inserted.Get());
        moveCaretToTypedEnd(cookie, context);
        return S_OK;
    }
    return insertInComposition(cookie, context, text);
}

HRESULT TextService::insertInComposition(TfEditCookie cookie, ITfContext* context, const std::wstring& text) {
    std::wstring wholeText = text;
    if (composition) {
        wholeText = typedText + text;
    } else {
        ComPtr<ITfInsertAtSelection> insertAtSelection;
        HRESULT result = context->QueryInterface(IID_PPV_ARGS(&insertAtSelection));
        if (FAILED(result)) return result;
        ComPtr<ITfContextComposition> compositions;
        result = context->QueryInterface(IID_PPV_ARGS(&compositions));
        if (FAILED(result)) return result;
        ComPtr<ITfRange> point;
        result = insertAtSelection->InsertTextAtSelection(cookie, TF_IAS_QUERYONLY, nullptr, 0, &point);
        if (FAILED(result)) return result;
        result = compositions->StartComposition(cookie, point.Get(), static_cast<ITfCompositionSink*>(this), &composition);
        if (FAILED(result)) return result;
        if (!composition) return E_FAIL;
    }
    ComPtr<ITfRange> compositionRange;
    HRESULT result = composition->GetRange(&compositionRange);
    if (FAILED(result)) return result;
    result = compositionRange->SetText(cookie, 0, wholeText.c_str(), static_cast<LONG>(wholeText.size()));
    if (FAILED(result)) return result;
    adoptTypedRange(cookie, context, compositionRange.Get());
    moveCaretToTypedEnd(cookie, context);
    return S_OK;
}

HRESULT TextService::replaceBeforeCaret(TfEditCookie cookie, ITfContext* context, LONG count, const std::wstring& text) {
    TF_SELECTION selection{};
    ULONG fetched = 0;
    HRESULT result = context->GetSelection(cookie, TF_DEFAULT_SELECTION, 1, &selection, &fetched);
    if (FAILED(result) || fetched == 0) return E_FAIL;
    ComPtr<ITfRange> range;
    range.Attach(selection.range);
    range->Collapse(cookie, TF_ANCHOR_END);
    LONG shifted = 0;
    range->ShiftStart(cookie, -count, &shifted, nullptr);
    if (shifted != -count) return E_FAIL;
    result = range->SetText(cookie, 0, text.c_str(), static_cast<LONG>(text.size()));
    if (FAILED(result)) return result;
    adoptTypedRange(cookie, context, range.Get());
    moveCaretToTypedEnd(cookie, context);
    return S_OK;
}

void TextService::moveCaretToTypedEnd(TfEditCookie cookie, ITfContext* context) {
    if (!typedRange) return;
    ComPtr<ITfRange> caret;
    if (FAILED(typedRange->Clone(&caret))) return;
    caret->Collapse(cookie, TF_ANCHOR_END);
    TF_SELECTION selection{};
    selection.range = caret.Get();
    selection.style.ase = TF_AE_NONE;
    selection.style.fInterimChar = FALSE;
    context->SetSelection(cookie, 1, &selection);
}

void TextService::finishTyping(TfEditCookie cookie) {
    if (composition) {
        composition->EndComposition(cookie);
        composition.Reset();
    }
    typedRange.Reset();
    typedContext.Reset();
}

void TextService::forgetTyping() {
    composing = false;
    typedRange.Reset();
    if (!composition) typedContext.Reset();
    if (candidateWindow) candidateWindow->hide();
}

void TextService::endWord() {
    if (!composing && !typedRange) return;
    engine.ask({{"op", "end"}});
    if (composition && typedContext) {
        ComPtr<ITfComposition> ending = composition;
        runEditSession(typedContext.Get(), clientId, TF_ES_ASYNCDONTCARE | TF_ES_READWRITE, [ending](TfEditCookie cookie) {
            return ending->EndComposition(cookie);
        });
        composition.Reset();
    }
    forgetTyping();
    typedContext.Reset();
}

void TextService::pickFromWindow(int index) {
    if (!composing || !typedContext) return;
    auto answer = engine.ask({{"op", "pick"}, {"index", index}});
    if (!answer) return;
    ComPtr<ITfContext> context = typedContext;
    applyAnswer(context.Get(), *answer, TF_ES_ASYNCDONTCARE | TF_ES_READWRITE);
}
