cmake_minimum_required(VERSION 3.28)
project(Myanglish LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
add_compile_definitions(UNICODE _UNICODE NOMINMAX)
add_compile_options("$<$<COMPILE_LANGUAGE:CXX>:/utf-8;/W4;/permissive-;/EHsc>")

include(FetchContent)
FetchContent_Declare(doctest GIT_REPOSITORY https://github.com/doctest/doctest.git GIT_TAG v2.5.3 GIT_SHALLOW TRUE EXCLUDE_FROM_ALL)
FetchContent_Declare(json URL https://github.com/nlohmann/json/releases/download/v3.12.0/json.tar.xz EXCLUDE_FROM_ALL)
set(QJS_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
FetchContent_Declare(quickjs GIT_REPOSITORY https://github.com/quickjs-ng/quickjs.git GIT_TAG v0.18.0 GIT_SHALLOW TRUE EXCLUDE_FROM_ALL)
FetchContent_MakeAvailable(doctest json quickjs)

add_library(myanglish_common STATIC common/KeyMap.cpp)
target_include_directories(myanglish_common PUBLIC common)

add_library(myanglish_engine_core STATIC engine/JsHost.cpp engine/SpellCheck.cpp)
target_include_directories(myanglish_engine_core PUBLIC engine)
target_link_libraries(myanglish_engine_core PUBLIC qjs ole32)

enable_testing()
add_executable(myanglish_tests tests/main.cpp tests/KeyMapTests.cpp tests/JsHostTests.cpp)
target_link_libraries(myanglish_tests PRIVATE myanglish_common myanglish_engine_core doctest::doctest nlohmann_json::nlohmann_json)
add_test(NAME myanglish_tests COMMAND myanglish_tests)
