#include <windows.h>
#include <chrono>
#include <filesystem>
#include <mutex>
#include "JsHost.h"
#include "Pipe.h"
#include "PipeServer.h"
#include "EnglishSpellCheck.h"

namespace {
std::filesystem::path programFolder() {
    wchar_t path[MAX_PATH];
    GetModuleFileNameW(nullptr, path, MAX_PATH);
    return std::filesystem::path(path).parent_path();
}
}

int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR commandLine, int) {
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    std::wstring arguments = commandLine != nullptr ? commandLine : L"";
    bool selfTest = arguments.find(L"--selftest") != std::wstring::npos;
    HANDLE singleInstance = nullptr;
    if (!selfTest) {
        singleInstance = CreateMutexW(nullptr, TRUE, L"Local\\Myanglish.Engine");
        if (singleInstance == nullptr || GetLastError() == ERROR_ALREADY_EXISTS) return 0;
    }
    SpellCheck spellCheck;
    std::filesystem::path folder = programFolder();
    try {
        JsHost host(folder / L"myanglish-windows.js", folder / L"data.json",
                    [&spellCheck](const std::string& word) { return spellCheck.isEnglishWord(word); });
        if (selfTest) return host.convert("bite").find("\xe1\x80\x97") != std::string::npos ? 0 : 3;
        std::mutex engineLock;
        PipeServer server(enginePipeName(), enginePipeSecurity(currentUserSid()),
                          [&](const std::string& line) {
                              std::lock_guard<std::mutex> guard(engineLock);
                              try {
                                  return host.request(line);
                              } catch (...) {
                                  return std::string(R"({"edits":[],"keyToApp":true,"composition":"","candidates":[],"highlight":0,"error":"engine"})");
                              }
                          },
                          std::chrono::minutes(10));
        return server.run();
    } catch (...) {
        return 4;
    }
}
