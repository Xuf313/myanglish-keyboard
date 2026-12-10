#include <doctest/doctest.h>
#include <windows.h>
#include <chrono>
#include <fstream>
#include <nlohmann/json.hpp>
#include "Dist.h"
#include "JsHost.h"
#include "EnglishSpellCheck.h"

namespace {
JsHost& plainHost() {
    static JsHost host(distPath("myanglish-windows.js"), distPath("data.json"), nullptr);
    return host;
}

nlohmann::json typeKey(JsHost& host, const std::string& session, const std::string& key) {
    nlohmann::json request = {{"op", "key"}, {"session", session}, {"key", key}, {"before", ""}};
    return nlohmann::json::parse(host.request(request.dump()));
}
}

TEST_CASE("parity with node for every dist/parity.json entry") {
    std::ifstream file(distPath("parity.json"));
    REQUIRE(file);
    nlohmann::json entries = nlohmann::json::parse(file);
    REQUIRE(entries.size() > 100);
    for (const auto& entry : entries) {
        std::string input = entry["input"];
        nlohmann::json candidates = nlohmann::json::parse(plainHost().convert(input));
        CHECK_MESSAGE(candidates == entry["candidates"], input);
    }
}

TEST_CASE("zay space picks the burmese word through request") {
    nlohmann::json response;
    for (const char* key : {"z", "a", "y", " "}) response = typeKey(plainHost(), "zay", key);
    REQUIRE(response["edits"].size() == 1);
    CHECK(response["edits"][0]["type"] == "replaceTyped");
    CHECK(response["edits"][0]["text"] == "\xe1\x80\x88\xe1\x80\xb1\xe1\x80\xb8");
    CHECK(response["keyToApp"] == false);
}

TEST_CASE("keystroke speed") {
    using namespace std::chrono;
    std::string script = "kyay zu tin bar dl hello how are you nga 5 yauk thu ngal chin twy nae thwar mal ";
    milliseconds slowest{0};
    for (char character : script) {
        auto started = steady_clock::now();
        typeKey(plainHost(), "speed", std::string(1, character));
        slowest = std::max(slowest, duration_cast<milliseconds>(steady_clock::now() - started));
    }
    MESSAGE("slowest keystroke ms: " << slowest.count());
    CHECK(slowest < milliseconds(50));
}

TEST_CASE("spell check says hello is english and zay is not") {
    CoInitializeEx(nullptr, COINIT_MULTITHREADED);
    SpellCheck spellCheck;
    if (!spellCheck.available()) {
        MESSAGE("en-US spell checker not available");
        return;
    }
    CHECK(spellCheck.isEnglishWord("hello"));
    CHECK_FALSE(spellCheck.isEnglishWord("zay"));
}
