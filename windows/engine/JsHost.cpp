#include "JsHost.h"
#include <fstream>
#include <sstream>
#include <stdexcept>

extern "C" {
#include <quickjs.h>
}

namespace {
std::string readFile(const std::filesystem::path& path) {
    std::ifstream file(path, std::ios::binary);
    if (!file) throw std::runtime_error("cannot read " + path.string());
    std::ostringstream contents;
    contents << file.rdbuf();
    return contents.str();
}

JSValue isEnglishWordNative(JSContext* context, JSValueConst, int argumentCount, JSValueConst* arguments) {
    auto* host = static_cast<JsHost*>(JS_GetContextOpaque(context));
    if (argumentCount < 1 || host == nullptr) return JS_NewBool(context, false);
    size_t length = 0;
    const char* word = JS_ToCStringLen(context, &length, arguments[0]);
    if (word == nullptr) return JS_NewBool(context, false);
    bool english = host->isEnglishWord(std::string(word, length));
    JS_FreeCString(context, word);
    return JS_NewBool(context, english);
}
}

JsHost::JsHost(const std::filesystem::path& bundle, const std::filesystem::path& data, EnglishCheck isEnglishWord)
    : englishCheck(std::move(isEnglishWord)) {
    runtime = JS_NewRuntime();
    context = JS_NewContext(runtime);
    if (runtime == nullptr || context == nullptr) throw std::runtime_error("cannot start QuickJS");
    JS_SetContextOpaque(context, this);
    evaluate(readFile(bundle), "myanglish-windows.js");
    JSValue global = JS_GetGlobalObject(context);
    std::string dataText = readFile(data);
    JS_SetPropertyStr(context, global, "myanglishDataText", JS_NewStringLen(context, dataText.data(), dataText.size()));
    JS_SetPropertyStr(context, global, "myanglishIsEnglishWord", JS_NewCFunction(context, isEnglishWordNative, "myanglishIsEnglishWord", 1));
    JS_FreeValue(context, global);
    evaluate("MyanglishWindows.start(myanglishDataText, word => myanglishIsEnglishWord(word)); delete globalThis.myanglishDataText;", "start.js");
}

JsHost::~JsHost() {
    if (context != nullptr) JS_FreeContext(context);
    if (runtime != nullptr) JS_FreeRuntime(runtime);
}

bool JsHost::isEnglishWord(const std::string& word) const {
    return englishCheck && englishCheck(word);
}

std::string JsHost::request(const std::string& json) {
    return callExport("request", json);
}

std::string JsHost::convert(const std::string& text) {
    return callExport("convert", text);
}

void JsHost::evaluate(const std::string& source, const char* fileName) {
    JSValue result = JS_Eval(context, source.c_str(), source.size(), fileName, JS_EVAL_TYPE_GLOBAL);
    if (JS_IsException(result)) throw std::runtime_error(takeException());
    JS_FreeValue(context, result);
}

std::string JsHost::takeException() {
    JSValue exception = JS_GetException(context);
    const char* message = JS_ToCString(context, exception);
    std::string text = message != nullptr ? message : "unknown JavaScript error";
    if (message != nullptr) JS_FreeCString(context, message);
    JS_FreeValue(context, exception);
    return text;
}

std::string JsHost::callExport(const char* name, const std::string& argument) {
    JSValue global = JS_GetGlobalObject(context);
    JSValue exports = JS_GetPropertyStr(context, global, "MyanglishWindows");
    JSValue function = JS_GetPropertyStr(context, exports, name);
    JSValue input = JS_NewStringLen(context, argument.data(), argument.size());
    JSValue result = JS_Call(context, function, exports, 1, &input);
    JS_FreeValue(context, input);
    JS_FreeValue(context, function);
    JS_FreeValue(context, exports);
    JS_FreeValue(context, global);
    if (JS_IsException(result)) throw std::runtime_error(takeException());
    size_t length = 0;
    const char* text = JS_ToCStringLen(context, &length, result);
    std::string output = text != nullptr ? std::string(text, length) : std::string();
    if (text != nullptr) JS_FreeCString(context, text);
    JS_FreeValue(context, result);
    return output;
}
