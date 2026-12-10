#pragma once
#include <windows.h>
#include <atomic>
#include <chrono>
#include <functional>
#include <string>

class PipeServer {
public:
    using Handler = std::function<std::string(const std::string&)>;

    PipeServer(std::wstring pipeName, std::wstring security, Handler handler, std::chrono::milliseconds idleLimit);
    int run();

private:
    void serve(HANDLE pipe);
    HANDLE createInstance(bool first);

    std::wstring name;
    std::wstring securityText;
    Handler handle;
    std::chrono::milliseconds idleLimit;
    std::atomic<int> activeClients{0};
    std::atomic<long long> lastActivityTicks{0};
};
