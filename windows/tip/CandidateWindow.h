#pragma once
#include <windows.h>
#include <functional>
#include <string>
#include <vector>

class CandidateWindow {
public:
    explicit CandidateWindow(std::function<void(int)> onPick);
    ~CandidateWindow();
    CandidateWindow(const CandidateWindow&) = delete;
    CandidateWindow& operator=(const CandidateWindow&) = delete;

    void show(const std::vector<std::wstring>& candidates, int highlight, RECT wordRect);
    void hide();

private:
    static LRESULT CALLBACK windowProcedure(HWND window, UINT message, WPARAM wParam, LPARAM lParam);
    LRESULT handle(UINT message, WPARAM wParam, LPARAM lParam);
    void ensureWindow();
    void layout(HDC deviceContext);
    void paint(HDC deviceContext);
    int scaled(int value) const;
    void recreateFonts();

    HWND window = nullptr;
    HFONT wordFont = nullptr;
    HFONT numberFont = nullptr;
    UINT fontDpi = 0;
    std::vector<std::wstring> items;
    std::vector<RECT> cells;
    int highlighted = 0;
    SIZE rowSize{};
    bool darkMode = false;
    std::function<void(int)> pick;
};
