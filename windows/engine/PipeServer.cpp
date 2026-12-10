#include "PipeServer.h"
#include <sddl.h>
#include <thread>

namespace {
long long nowTicks() {
    return static_cast<long long>(GetTickCount64());
}
}

PipeServer::PipeServer(std::wstring pipeName, std::wstring security, Handler handler, std::chrono::milliseconds idle)
    : name(std::move(pipeName)), securityText(std::move(security)), handle(std::move(handler)), idleLimit(idle) {
    lastActivityTicks = nowTicks();
}

HANDLE PipeServer::createInstance(bool first) {
    PSECURITY_DESCRIPTOR descriptor = nullptr;
    if (!ConvertStringSecurityDescriptorToSecurityDescriptorW(securityText.c_str(), SDDL_REVISION_1, &descriptor, nullptr)) return INVALID_HANDLE_VALUE;
    SECURITY_ATTRIBUTES attributes{sizeof(attributes), descriptor, FALSE};
    DWORD openMode = PIPE_ACCESS_DUPLEX | FILE_FLAG_OVERLAPPED | (first ? FILE_FLAG_FIRST_PIPE_INSTANCE : 0);
    HANDLE pipe = CreateNamedPipeW(name.c_str(), openMode, PIPE_TYPE_BYTE | PIPE_READMODE_BYTE | PIPE_WAIT | PIPE_REJECT_REMOTE_CLIENTS,
                                   PIPE_UNLIMITED_INSTANCES, 65536, 65536, 0, &attributes);
    LocalFree(descriptor);
    return pipe;
}

int PipeServer::run() {
    HANDLE connectedEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    bool first = true;
    while (true) {
        HANDLE pipe = createInstance(first);
        if (pipe == INVALID_HANDLE_VALUE) {
            CloseHandle(connectedEvent);
            return first ? 1 : 2;
        }
        first = false;
        OVERLAPPED connecting{};
        connecting.hEvent = connectedEvent;
        ResetEvent(connectedEvent);
        bool clientArrived = ConnectNamedPipe(pipe, &connecting) != FALSE || GetLastError() == ERROR_PIPE_CONNECTED;
        while (!clientArrived) {
            if (GetLastError() != ERROR_IO_PENDING && GetLastError() != ERROR_SUCCESS) break;
            if (WaitForSingleObject(connectedEvent, 1000) == WAIT_OBJECT_0) {
                DWORD ignored = 0;
                clientArrived = GetOverlappedResult(pipe, &connecting, &ignored, FALSE) != FALSE;
                break;
            }
            bool idle = activeClients == 0 && nowTicks() - lastActivityTicks > idleLimit.count();
            if (idle) {
                CancelIoEx(pipe, &connecting);
                CloseHandle(pipe);
                CloseHandle(connectedEvent);
                return 0;
            }
            SetLastError(ERROR_IO_PENDING);
        }
        if (!clientArrived) {
            CloseHandle(pipe);
            continue;
        }
        ++activeClients;
        std::thread([this, pipe] { serve(pipe); }).detach();
    }
}

void PipeServer::serve(HANDLE pipe) {
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    HANDLE ioEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    std::string pending;
    char buffer[4096];
    while (true) {
        OVERLAPPED reading{};
        reading.hEvent = ioEvent;
        ResetEvent(ioEvent);
        DWORD transferred = 0;
        if (!ReadFile(pipe, buffer, sizeof(buffer), nullptr, &reading) && GetLastError() != ERROR_IO_PENDING) break;
        if (!GetOverlappedResult(pipe, &reading, &transferred, TRUE) || transferred == 0) break;
        pending.append(buffer, transferred);
        size_t end;
        bool failed = false;
        while ((end = pending.find('\n')) != std::string::npos) {
            std::string reply = handle(pending.substr(0, end)) + "\n";
            pending.erase(0, end + 1);
            OVERLAPPED writing{};
            writing.hEvent = ioEvent;
            ResetEvent(ioEvent);
            if (!WriteFile(pipe, reply.data(), static_cast<DWORD>(reply.size()), nullptr, &writing) && GetLastError() != ERROR_IO_PENDING) {
                failed = true;
                break;
            }
            if (!GetOverlappedResult(pipe, &writing, &transferred, TRUE)) {
                failed = true;
                break;
            }
            lastActivityTicks = nowTicks();
        }
        if (failed) break;
    }
    DisconnectNamedPipe(pipe);
    CloseHandle(pipe);
    CloseHandle(ioEvent);
    lastActivityTicks = nowTicks();
    --activeClients;
    CoUninitialize();
}
