#include "Pipe.h"
#include <sddl.h>
#include <memory>

std::wstring enginePipeName() {
    DWORD sessionId = 0;
    ProcessIdToSessionId(GetCurrentProcessId(), &sessionId);
    return L"\\\\.\\pipe\\Myanglish.Engine." + std::to_wstring(sessionId);
}

std::wstring currentUserSid() {
    HANDLE token = nullptr;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &token)) return {};
    DWORD size = 0;
    GetTokenInformation(token, TokenUser, nullptr, 0, &size);
    auto buffer = std::make_unique<BYTE[]>(size);
    std::wstring sidText;
    if (GetTokenInformation(token, TokenUser, buffer.get(), size, &size)) {
        LPWSTR text = nullptr;
        if (ConvertSidToStringSidW(reinterpret_cast<TOKEN_USER*>(buffer.get())->User.Sid, &text)) {
            sidText = text;
            LocalFree(text);
        }
    }
    CloseHandle(token);
    return sidText;
}

std::wstring enginePipeSecurity(const std::wstring& userSid) {
    return L"D:(A;;GRGW;;;" + userSid + L")(A;;GRGW;;;SY)(A;;GRGW;;;BA)(A;;GRGW;;;AC)S:(ML;;NW;;;LW)";
}

PipeClient::PipeClient(std::wstring pipeName) : name(std::move(pipeName)) {
    event = CreateEventW(nullptr, TRUE, FALSE, nullptr);
}

PipeClient::~PipeClient() {
    close();
    if (event != nullptr) CloseHandle(event);
}

void PipeClient::close() {
    if (pipe != INVALID_HANDLE_VALUE) CloseHandle(pipe);
    pipe = INVALID_HANDLE_VALUE;
    received.clear();
}

bool PipeClient::connect(DWORD timeoutMilliseconds) {
    if (connected()) return true;
    ULONGLONG deadline = GetTickCount64() + timeoutMilliseconds;
    while (true) {
        pipe = CreateFileW(name.c_str(), GENERIC_READ | GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, nullptr);
        if (pipe != INVALID_HANDLE_VALUE) return true;
        ULONGLONG now = GetTickCount64();
        if (now >= deadline) return false;
        DWORD error = GetLastError();
        if (error == ERROR_PIPE_BUSY) WaitNamedPipeW(name.c_str(), static_cast<DWORD>(deadline - now));
        else Sleep(20);
    }
}

bool PipeClient::waitFor(OVERLAPPED& overlapped, DWORD& transferred, ULONGLONG deadline) {
    ULONGLONG now = GetTickCount64();
    DWORD wait = now >= deadline ? 0 : static_cast<DWORD>(deadline - now);
    if (WaitForSingleObject(event, wait) != WAIT_OBJECT_0) {
        CancelIoEx(pipe, &overlapped);
        GetOverlappedResult(pipe, &overlapped, &transferred, TRUE);
        return false;
    }
    return GetOverlappedResult(pipe, &overlapped, &transferred, FALSE) != FALSE;
}

std::optional<std::string> PipeClient::roundTrip(const std::string& line, DWORD timeoutMilliseconds) {
    if (!connected() || event == nullptr) return std::nullopt;
    ULONGLONG deadline = GetTickCount64() + timeoutMilliseconds;
    std::string message = line + "\n";
    OVERLAPPED writing{};
    writing.hEvent = event;
    ResetEvent(event);
    DWORD transferred = 0;
    if (!WriteFile(pipe, message.data(), static_cast<DWORD>(message.size()), nullptr, &writing) && GetLastError() != ERROR_IO_PENDING) {
        close();
        return std::nullopt;
    }
    if (!waitFor(writing, transferred, deadline) || transferred != message.size()) {
        close();
        return std::nullopt;
    }
    while (received.find('\n') == std::string::npos) {
        char buffer[4096];
        OVERLAPPED reading{};
        reading.hEvent = event;
        ResetEvent(event);
        if (!ReadFile(pipe, buffer, sizeof(buffer), nullptr, &reading) && GetLastError() != ERROR_IO_PENDING) {
            close();
            return std::nullopt;
        }
        if (!waitFor(reading, transferred, deadline) || transferred == 0) {
            close();
            return std::nullopt;
        }
        received.append(buffer, transferred);
    }
    size_t end = received.find('\n');
    std::string reply = received.substr(0, end);
    received.erase(0, end + 1);
    return reply;
}
