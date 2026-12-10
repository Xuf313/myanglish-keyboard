#pragma once
#include <windows.h>
#include <atomic>

extern HINSTANCE moduleInstance;
extern std::atomic<long> moduleReferences;
