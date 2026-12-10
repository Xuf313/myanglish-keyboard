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

add_library(myanglish_common STATIC common/KeyMap.cpp common/Pipe.cpp)
target_include_directories(myanglish_common PUBLIC common)

add_library(myanglish_engine_core STATIC engine/JsHost.cpp engine/EnglishSpellCheck.cpp)
target_include_directories(myanglish_engine_core PUBLIC engine)
target_link_libraries(myanglish_engine_core PUBLIC qjs ole32)

set(MYANGLISH_DIST "${CMAKE_SOURCE_DIR}/../dist" CACHE PATH "Built engine bundle and data")
add_executable(MyanglishEngine WIN32 engine/main.cpp engine/PipeServer.cpp)
target_link_libraries(MyanglishEngine PRIVATE myanglish_engine_core myanglish_common)
add_custom_command(TARGET MyanglishEngine POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different "${MYANGLISH_DIST}/myanglish-windows.js" "${MYANGLISH_DIST}/data.json" "$<TARGET_FILE_DIR:MyanglishEngine>")
file(GENERATE OUTPUT "${CMAKE_BINARY_DIR}/generated/$<CONFIG>/EnginePath.h"
    CONTENT "#pragma once\n#define MYANGLISH_ENGINE_EXE LR\"(\$<TARGET_FILE:MyanglishEngine>)\"\n")

enable_testing()
add_executable(myanglish_tests tests/main.cpp tests/KeyMapTests.cpp tests/JsHostTests.cpp tests/PipeTests.cpp)
target_link_libraries(myanglish_tests PRIVATE myanglish_common myanglish_engine_core doctest::doctest nlohmann_json::nlohmann_json)
target_include_directories(myanglish_tests PRIVATE "${CMAKE_BINARY_DIR}/generated/$<CONFIG>")
add_dependencies(myanglish_tests MyanglishEngine)
add_test(NAME myanglish_tests COMMAND myanglish_tests)
