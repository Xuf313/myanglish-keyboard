#include <doctest/doctest.h>
#include <windows.h>
#include <nlohmann/json.hpp>
#include "EnginePath.h"
#include "Pipe.h"

namespace {
PROCESS_INFORMATION startEngine(const std::wstring& arguments) {
    std::wstring commandLine = L"\"" + std::wstring(MYANGLISH_ENGINE_EXE) + L"\" " + arguments;
    STARTUPINFOW startup{sizeof(startup)};
    PROCESS_INFORMATION process{};
    CreateProcessW(nullptr, commandLine.data(), nullptr, nullptr, FALSE, 0, nullptr, nullptr, &startup, &process);
    return process;
}

nlohmann::json typeText(PipeClient& client, const std::string& session, const std::string& text) {
    nlohmann::json response;
    for (char character : text) {
        nlohmann::json request = {{"op", "key"}, {"session", session}, {"key", std::string(1, character)}, {"before", ""}};
        auto reply = client.roundTrip(request.dump(), 5000);
        REQUIRE(reply.has_value());
        response = nlohmann::json::parse(*reply);
    }
    return response;
}

DWORD waitForExit(const PROCESS_INFORMATION& process, DWORD milliseconds) {
    DWORD exitCode = STILL_ACTIVE;
    if (WaitForSingleObject(process.hProcess, milliseconds) == WAIT_OBJECT_0) GetExitCodeProcess(process.hProcess, &exitCode);
    return exitCode;
}
}

TEST_CASE("pipe name has session id") {
    DWORD sessionId = 0;
    ProcessIdToSessionId(GetCurrentProcessId(), &sessionId);
    CHECK(enginePipeName() == L"\\\\.\\pipe\\Myanglish.Engine." + std::to_wstring(sessionId));
}

TEST_CASE("security string has user and app containers") {
    std::wstring security = enginePipeSecurity(L"S-1-5-21-7");
    CHECK(security.find(L"(A;;GRGW;;;S-1-5-21-7)") != std::wstring::npos);
    CHECK(security.find(L"(A;;GRGW;;;AC)") != std::wstring::npos);
    CHECK(security.find(L"S:(ML;;NW;;;LW)") != std::wstring::npos);
    CHECK(currentUserSid().rfind(L"S-1-", 0) == 0);
}

TEST_CASE("helper self test passes") {
    PROCESS_INFORMATION process = startEngine(L"--selftest");
    REQUIRE(process.hProcess != nullptr);
    CHECK(waitForExit(process, 60000) == 0);
    CloseHandle(process.hThread);
    CloseHandle(process.hProcess);
}

TEST_CASE("helper serves separate sessions over the pipe") {
    PROCESS_INFORMATION engine = startEngine(L"");
    REQUIRE(engine.hProcess != nullptr);
    PipeClient first(enginePipeName());
    PipeClient second(enginePipeName());
    REQUIRE(first.connect(60000));
    REQUIRE(second.connect(10000));

    nlohmann::json picked = typeText(first, "first", "zay ");
    REQUIRE(picked["edits"].size() == 1);
    CHECK(picked["edits"][0]["text"] == "\xe1\x80\x88\xe1\x80\xb1\xe1\x80\xb8");

    typeText(first, "first", "za");
    typeText(second, "second", "hel");
    CHECK(typeText(first, "first", "y")["composition"] == "zay");
    CHECK(typeText(second, "second", "lo")["composition"] == "hello");

    PROCESS_INFORMATION duplicate = startEngine(L"");
    CHECK(waitForExit(duplicate, 10000) == 0);
    CloseHandle(duplicate.hThread);
    CloseHandle(duplicate.hProcess);

    TerminateProcess(engine.hProcess, 0);
    CloseHandle(engine.hThread);
    CloseHandle(engine.hProcess);
}
