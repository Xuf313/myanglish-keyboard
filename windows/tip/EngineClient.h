#pragma once
#include <windows.h>
#include <filesystem>
#include <optional>
#include <string>
#include <nlohmann/json.hpp>
#include "Pipe.h"

class EngineClient {
public:
    EngineClient();
    std::optional<nlohmann::json> ask(nlohmann::json request);
    void startEngineIfMissing();
    const std::string& sessionName() const { return session; }

private:
    bool ensureConnected();
    std::filesystem::path enginePath() const;

    PipeClient pipe;
    std::string session;
    ULONGLONG retryAfter = 0;
};
