#pragma once
#include <windows.h>
#include <optional>
#include <string>

std::wstring enginePipeName();
std::wstring currentUserSid();
std::wstring enginePipeSecurity(const std::wstring& userSid);

class PipeClient {
public:
    explicit PipeClient(std::wstring pipeName);
    ~PipeClient();
    PipeClient(const PipeClient&) = delete;
    PipeClient& operator=(const PipeClient&) = delete;

    bool connect(DWORD timeoutMilliseconds);
    std::optional<std::string> roundTrip(const std::string& line, DWORD timeoutMilliseconds);
    bool connected() const { return pipe != INVALID_HANDLE_VALUE; }
    void close();

private:
    bool waitFor(OVERLAPPED& overlapped, DWORD& transferred, ULONGLONG deadline);

    std::wstring name;
    HANDLE pipe = INVALID_HANDLE_VALUE;
    HANDLE event = nullptr;
    std::string received;
};
