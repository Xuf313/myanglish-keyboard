#pragma once
#include <filesystem>
#include <functional>
#include <string>

struct JSRuntime;
struct JSContext;

class JsHost {
public:
    using EnglishCheck = std::function<bool(const std::string&)>;

    JsHost(const std::filesystem::path& bundle, const std::filesystem::path& data, EnglishCheck isEnglishWord);
    ~JsHost();
    JsHost(const JsHost&) = delete;
    JsHost& operator=(const JsHost&) = delete;

    std::string request(const std::string& json);
    std::string convert(const std::string& text);
    bool isEnglishWord(const std::string& word) const;

private:
    std::string callExport(const char* name, const std::string& argument);
    void evaluate(const std::string& source, const char* fileName);
    std::string takeException();

    JSRuntime* runtime = nullptr;
    JSContext* context = nullptr;
    EnglishCheck englishCheck;
};
