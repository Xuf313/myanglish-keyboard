cmake_minimum_required(VERSION 3.22)
project(Myanglish LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
add_compile_definitions(UNICODE _UNICODE NOMINMAX)
add_compile_options("$<$<COMPILE_LANGUAGE:CXX>:/utf-8;/W4;/permissive-;/EHsc>")

include(FetchContent)
FetchContent_Declare(doctest GIT_REPOSITORY https://github.com/doctest/doctest.git GIT_TAG v2.5.3 GIT_SHALLOW TRUE)
FetchContent_MakeAvailable(doctest)

add_library(myanglish_common STATIC common/KeyMap.cpp)
target_include_directories(myanglish_common PUBLIC common)

enable_testing()
add_executable(myanglish_tests tests/main.cpp tests/KeyMapTests.cpp)
target_link_libraries(myanglish_tests PRIVATE myanglish_common doctest::doctest)
add_test(NAME myanglish_tests COMMAND myanglish_tests)
