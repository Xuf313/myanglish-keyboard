#include <windows.h>
#include <msctf.h>
#include <richedit.h>
#include <wrl/client.h>
#include <cstdio>
#include <string>
#include <vector>
#include "Guids.h"
#include "Pipe.h"
#include "Text.h"

using Microsoft::WRL::ComPtr;

namespace {
struct TypingCase {
    const char* name;
    std::wstring keys;
    std::wstring expected;
};

constexpr wchar_t backspace = L'\b';
constexpr wchar_t enter = L'\r';
constexpr wchar_t capsLock = L'\x14';
constexpr wchar_t arrowRight = L'\x27';
HWND editor = nullptr;

void pumpFor(DWORD milliseconds) {
    ULONGLONG until = GetTickCount64() + milliseconds;
    MSG message;
    while (GetTickCount64() < until) {
        while (PeekMessageW(&message, nullptr, 0, 0, PM_REMOVE)) {
            TranslateMessage(&message);
            DispatchMessageW(&message);
        }
        Sleep(5);
    }
}

void pressKey(WORD virtualKey, bool shift) {
    std::vector<INPUT> inputs;
    auto add = [&](WORD key, DWORD flags) {
        INPUT input{};
        input.type = INPUT_KEYBOARD;
        input.ki.wVk = key;
        input.ki.dwFlags = flags;
        inputs.push_back(input);
    };
    if (shift) add(VK_SHIFT, 0);
    add(virtualKey, 0);
    add(virtualKey, KEYEVENTF_KEYUP);
    if (shift) add(VK_SHIFT, KEYEVENTF_KEYUP);
    SendInput(static_cast<UINT>(inputs.size()), inputs.data(), sizeof(INPUT));
    pumpFor(60);
}

void typeKeys(const std::wstring& keys) {
    for (wchar_t key : keys) {
        if (key == backspace || key == enter || key == capsLock || key == arrowRight) {
            WORD virtualKey = key == backspace ? VK_BACK : key == enter ? VK_RETURN : key == capsLock ? VK_CAPITAL : VK_RIGHT;
            pressKey(virtualKey, false);
            continue;
        }
        SHORT scan = VkKeyScanW(key);
        pressKey(static_cast<WORD>(LOBYTE(scan)), (HIBYTE(scan) & 1) != 0);
    }
}

std::wstring editorText() {
    int length = GetWindowTextLengthW(editor);
    std::wstring text(static_cast<size_t>(length) + 1, L'\0');
    GetWindowTextW(editor, text.data(), length + 1);
    text.resize(static_cast<size_t>(length));
    return text;
}

int runCases(const char* editorName, const std::vector<TypingCase>& cases) {
    int failures = 0;
    for (const TypingCase& typingCase : cases) {
        SetWindowTextW(editor, L"");
        SetFocus(editor);
        pumpFor(200);
        typeKeys(typingCase.keys);
        pumpFor(300);
        std::wstring actual = editorText();
        bool passed = actual == typingCase.expected;
        failures += passed ? 0 : 1;
        std::printf("%s: %s: %s (got \"%s\")\n", passed ? "PASS" : "FAIL", editorName, typingCase.name, utf8FromWide(actual).c_str());
    }
    return failures;
}

bool activateMyanglish() {
    ComPtr<ITfInputProcessorProfileMgr> profiles;
    if (FAILED(CoCreateInstance(CLSID_TF_InputProcessorProfiles, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&profiles)))) return false;
    HRESULT result = profiles->ActivateProfile(TF_PROFILETYPE_INPUTPROCESSOR, MyanglishLanguage, CLSID_Myanglish, GUID_MyanglishProfile, nullptr,
                                               TF_IPPMF_FORPROCESS | TF_IPPMF_DONTCARECURRENTINPUTLANGUAGE);
    std::printf("ActivateProfile 0x%08lx\n", static_cast<unsigned long>(result));
    return SUCCEEDED(result);
}

void printFocusedContext(const char* editorName) {
    ComPtr<ITfInputProcessorProfileMgr> profiles;
    TF_INPUTPROCESSORPROFILE active{};
    bool myanglishActive = SUCCEEDED(CoCreateInstance(CLSID_TF_InputProcessorProfiles, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&profiles))) &&
                           profiles->GetActiveProfile(GUID_TFCAT_TIP_KEYBOARD, &active) == S_OK && IsEqualCLSID(active.clsid, CLSID_Myanglish);
    ComPtr<ITfThreadMgr> threadManager;
    ComPtr<ITfDocumentMgr> document;
    ComPtr<ITfContext> context;
    TF_STATUS status{};
    bool hasContext = SUCCEEDED(CoCreateInstance(CLSID_TF_ThreadMgr, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&threadManager))) &&
                      threadManager->GetFocus(&document) == S_OK && document && SUCCEEDED(document->GetTop(&context)) && context &&
                      SUCCEEDED(context->GetStatus(&status));
    std::printf("%s: myanglish active %d, text context %d, forgets text %d\n", editorName, myanglishActive ? 1 : 0, hasContext ? 1 : 0,
                (status.dwStaticFlags & TF_SS_TRANSITORY) != 0 ? 1 : 0);
}

bool engineReady(const wchar_t* enginePath) {
    std::wstring commandLine = L"\"" + std::wstring(enginePath) + L"\"";
    STARTUPINFOW startup{sizeof(startup)};
    PROCESS_INFORMATION process{};
    if (CreateProcessW(nullptr, commandLine.data(), nullptr, nullptr, FALSE, 0, nullptr, nullptr, &startup, &process)) {
        CloseHandle(process.hThread);
        CloseHandle(process.hProcess);
    }
    PipeClient client(enginePipeName());
    return client.connect(60000);
}
}

int wmain(int argumentCount, wchar_t** arguments) {
    if (argumentCount < 2) return 2;
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    if (!engineReady(arguments[1])) {
        std::printf("engine not reachable\n");
        return 3;
    }
    LoadLibraryW(L"msftedit.dll");
    HWND frame = CreateWindowExW(0, L"STATIC", L"Myanglish typing test", WS_OVERLAPPEDWINDOW | WS_VISIBLE, 100, 100, 800, 300, nullptr, nullptr, nullptr, nullptr);
    editor = CreateWindowExW(0, MSFTEDIT_CLASS, L"", WS_CHILD | WS_VISIBLE | ES_MULTILINE, 10, 10, 760, 240, frame, nullptr, nullptr, nullptr);
    SendMessageW(editor, EM_SETEDITSTYLE, SES_USECTF | SES_CTFALLOWEMBED | SES_CTFALLOWSMARTTAG | SES_CTFALLOWPROOFING, SES_USECTF | SES_CTFALLOWEMBED | SES_CTFALLOWSMARTTAG | SES_CTFALLOWPROOFING);
    SetForegroundWindow(frame);
    SetFocus(editor);
    pumpFor(500);
    if (!activateMyanglish()) return 4;
    pumpFor(500);
    std::printf("foreground is test window: %d\n", GetForegroundWindow() == frame ? 1 : 0);

    std::vector<TypingCase> cases = {
        {"zay kya tl", L"zay kya tl ", L"ဈေးကျတယ်"},
        {"english keeps its space", L"hello ", L"hello "},
        {"backspace after a pick brings back letters", std::wstring(L"zay ") + backspace, L"zay"},
        {"backspace after kyanor= reopens it", std::wstring(L"kyanor=") + backspace, L"kyanor"},
        {"digit after english is typed", L"hello1", L"hello1"},
        {"english after burmese gets a space", L"tl hello ", L"တယ် hello "},
        {"typo fixed with backspace", std::wstring(L"zayy") + backspace + L" ", L"\u1008\u1031\u1038"},
        {"enter keeps the letters", std::wstring(L"zay") + enter, L"zay"},
        {"caps lock keeps the letters", std::wstring(L"zay") + capsLock + capsLock, L"zay"},
        {"period after a pick", L"zay .", L"\u1008\u1031\u1038\u104B"},
        {"arrow then space picks the second", std::wstring(L"bite") + arrowRight + L" ", L"\u1018\u102D\u102F\u1000\u103A"},
        {"digit picks", L"bite2", L"\u1018\u102D\u102F\u1000\u103A"},
    };
    printFocusedContext("rich edit");
    int failures = runCases("rich edit", cases);

    HWND richEditor = editor;
    editor = CreateWindowExW(0, L"EDIT", L"", WS_CHILD | WS_VISIBLE | ES_MULTILINE | ES_AUTOVSCROLL, 10, 10, 760, 240, frame, nullptr, nullptr, nullptr);
    ShowWindow(richEditor, SW_HIDE);
    SetFocus(editor);
    pumpFor(500);
    printFocusedContext("plain edit before switching");
    if (!activateMyanglish()) return 5;
    pumpFor(500);
    printFocusedContext("plain edit");
    std::vector<TypingCase> plainEditorCases = {
        {"dar stays one word", L"dar ", L"\u1012\u102B"},
        {"zay kya tl", L"zay kya tl ", L"\u1008\u1031\u1038\u1000\u103B\u1010\u101A\u103A"},
        {"english keeps its space", L"hello ", L"hello "},
        {"english after burmese gets a space", L"tl hello ", L"\u1010\u101A\u103A hello "},
        {"typo fixed with backspace", std::wstring(L"zayy") + backspace + L" ", L"\u1008\u1031\u1038"},
        {"enter keeps the letters", std::wstring(L"zay") + enter, L"zay"},
        {"enter after english comes after the word", std::wstring(L"hello") + enter, L"hello\r\n"},
        {"space and digit on their own", L"zay  5 ", L"\u1008\u1031\u1038 5 "},
        {"backspace after a finished word", std::wstring(L"hello ") + backspace, L"hello"},
        {"comma comes after the letters", L"zay,", L"zay,"},
        {"period after a pick", L"zay .", L"\u1008\u1031\u1038\u104B"},
        {"arrow then space picks the second", std::wstring(L"bite") + arrowRight + L" ", L"\u1018\u102D\u102F\u1000\u103A"},
        {"digit picks", L"bite2", L"\u1018\u102D\u102F\u1000\u103A"},
    };
    failures += runCases("plain edit", plainEditorCases);
    DestroyWindow(frame);
    return failures == 0 ? 0 : 1;
}
