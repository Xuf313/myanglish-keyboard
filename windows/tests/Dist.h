#pragma once
#include <cstdlib>
#include <filesystem>

inline std::filesystem::path distPath(const char* name) {
    const char* directory = std::getenv("MYANGLISH_DIST");
    return std::filesystem::path(directory != nullptr ? directory : "dist") / name;
}
