#include "EngineClient.h"
#include <atomic>
#include "Module.h"

namespace {
constexpr DWORD connectMilliseconds = 300;
constexpr DWORD answerMilliseconds = 1500;
constexpr ULONGLONG retryDelayMilliseconds = 2000;

std::string newSessionName() {
    static std::atomic<unsigned> counter{0};
    return std::to_string(GetCurrentProcessId()) + "." + std::to_string(++counter);
}
}

EngineClient::EngineClient() : pipe(enginePipeName()), session(newSessionName()) {}

std::filesystem::path EngineClient::enginePath() const {
    wchar_t path[MAX_PATH];
    GetModuleFileNameW(moduleInstance, path, MAX_PATH);
    std::filesystem::path folder = std::filesystem::path(path).parent_path();
    std::filesystem::path sameFolder = folder / L"MyanglishEngine.exe";
    if (std::filesystem::exists(sameFolder)) return sameFolder;
    return folder.parent_path() / L"MyanglishEngine.exe";
}

void EngineClient::startEngineIfMissing() {
    if (pipe.connected() || WaitNamedPipeW(enginePipeName().c_str(), 0)) return;
    if (GetLastError() == ERROR_SEM_TIMEOUT) return;
    std::wstring commandLine = L"\"" + enginePath().wstring() + L"\"";
    STARTUPINFOW startup{sizeof(startup)};
    PROCESS_INFORMATION process{};
    if (CreateProcessW(nullptr, commandLine.data(), nullptr, nullptr, FALSE, CREATE_NO_WINDOW | DETACHED_PROCESS, nullptr, nullptr, &startup, &process)) {
        CloseHandle(process.hThread);
        CloseHandle(process.hProcess);
    }
}

bool EngineClient::ensureConnected() {
    if (pipe.connected()) return true;
    if (GetTickCount64() < retryAfter) return false;
    if (pipe.connect(connectMilliseconds)) return true;
    startEngineIfMissing();
    retryAfter = GetTickCount64() + retryDelayMilliseconds;
    return false;
}

std::optional<nlohmann::json> EngineClient::ask(nlohmann::json request) {
    if (!ensureConnected()) return std::nullopt;
    request["session"] = session;
    auto reply = pipe.roundTrip(request.dump(), answerMilliseconds);
    if (!reply) {
        retryAfter = GetTickCount64() + retryDelayMilliseconds;
        return std::nullopt;
    }
    nlohmann::json answer = nlohmann::json::parse(*reply, nullptr, false);
    if (answer.is_discarded()) return std::nullopt;
    return answer;
}
