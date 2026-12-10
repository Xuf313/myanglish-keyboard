#include "CandidateWindow.h"
#include <dwmapi.h>
#include <windowsx.h>
#include "Module.h"
#include "Placement.h"

namespace {
constexpr wchar_t windowClassName[] = L"MyanglishCandidateRow";
constexpr int padding = 4;
constexpr int cellPadding = 8;
constexpr int numberGap = 4;
constexpr int rowGap = 4;
constexpr int wordPoints = 12;
constexpr int numberPoints = 8;

bool appsUseDarkTheme() {
    DWORD light = 1;
    DWORD size = sizeof(light);
    RegGetValueW(HKEY_CURRENT_USER, L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize", L"AppsUseLightTheme",
                 RRF_RT_REG_DWORD, nullptr, &light, &size);
    return light == 0;
}

RECT workAreaFor(RECT wordRect) {
    MONITORINFO monitor{sizeof(monitor)};
    GetMonitorInfoW(MonitorFromRect(&wordRect, MONITOR_DEFAULTTONEAREST), &monitor);
    return monitor.rcWork;
}

SIZE textSize(HDC deviceContext, HFONT font, const std::wstring& text) {
    HGDIOBJ previous = SelectObject(deviceContext, font);
    RECT bounds{0, 0, 0, 0};
    DrawTextW(deviceContext, text.c_str(), static_cast<int>(text.size()), &bounds, DT_CALCRECT | DT_SINGLELINE | DT_NOPREFIX);
    SelectObject(deviceContext, previous);
    return SIZE{bounds.right - bounds.left, bounds.bottom - bounds.top};
}
}

CandidateWindow::CandidateWindow(std::function<void(int)> onPick) : pick(std::move(onPick)) {}

CandidateWindow::~CandidateWindow() {
    if (window != nullptr) DestroyWindow(window);
    if (wordFont != nullptr) DeleteObject(wordFont);
    if (numberFont != nullptr) DeleteObject(numberFont);
}

void CandidateWindow::ensureWindow() {
    if (window != nullptr) return;
    WNDCLASSEXW windowClass{sizeof(windowClass)};
    if (!GetClassInfoExW(moduleInstance, windowClassName, &windowClass)) {
        windowClass.style = CS_DROPSHADOW;
        windowClass.lpfnWndProc = windowProcedure;
        windowClass.hInstance = moduleInstance;
        windowClass.hCursor = LoadCursorW(nullptr, IDC_ARROW);
        windowClass.lpszClassName = windowClassName;
        RegisterClassExW(&windowClass);
    }
    window = CreateWindowExW(WS_EX_TOOLWINDOW | WS_EX_TOPMOST | WS_EX_NOACTIVATE, windowClassName, L"", WS_POPUP,
                             0, 0, 1, 1, nullptr, nullptr, moduleInstance, this);
    if (window == nullptr) return;
    DWM_WINDOW_CORNER_PREFERENCE corners = DWMWCP_ROUNDSMALL;
    DwmSetWindowAttribute(window, DWMWA_WINDOW_CORNER_PREFERENCE, &corners, sizeof(corners));
}

int CandidateWindow::scaled(int value) const {
    return MulDiv(value, static_cast<int>(fontDpi == 0 ? 96 : fontDpi), 96);
}

void CandidateWindow::recreateFonts() {
    UINT dpi = window != nullptr ? GetDpiForWindow(window) : 96;
    if (dpi == fontDpi && wordFont != nullptr) return;
    fontDpi = dpi;
    if (wordFont != nullptr) DeleteObject(wordFont);
    if (numberFont != nullptr) DeleteObject(numberFont);
    wordFont = CreateFontW(-MulDiv(wordPoints, static_cast<int>(dpi), 72), 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
                           OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, L"Myanmar Text");
    numberFont = CreateFontW(-MulDiv(numberPoints, static_cast<int>(dpi), 72), 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, DEFAULT_CHARSET,
                             OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, L"Segoe UI");
}

void CandidateWindow::layout(HDC deviceContext) {
    cells.clear();
    int left = scaled(padding);
    int height = 0;
    for (size_t index = 0; index < items.size(); ++index) {
        SIZE number = textSize(deviceContext, numberFont, std::to_wstring(index + 1));
        SIZE word = textSize(deviceContext, wordFont, items[index]);
        int width = scaled(cellPadding) * 2 + number.cx + scaled(numberGap) + word.cx;
        height = std::max<int>(height, std::max<int>(number.cy, word.cy) + scaled(cellPadding));
        cells.push_back(RECT{left, scaled(padding), left + width, 0});
        left += width;
    }
    for (RECT& cell : cells) cell.bottom = cell.top + height;
    rowSize = SIZE{left + scaled(padding), height + scaled(padding) * 2};
}

void CandidateWindow::show(const std::vector<std::wstring>& candidates, int highlight, RECT wordRect) {
    if (candidates.empty()) {
        hide();
        return;
    }
    ensureWindow();
    if (window == nullptr) return;
    items = candidates;
    highlighted = highlight;
    darkMode = appsUseDarkTheme();
    recreateFonts();
    HDC deviceContext = GetDC(window);
    layout(deviceContext);
    ReleaseDC(window, deviceContext);
    RECT placed = placeRow(wordRect, rowSize, workAreaFor(wordRect), scaled(rowGap));
    SetWindowPos(window, HWND_TOPMOST, placed.left, placed.top, rowSize.cx, rowSize.cy, SWP_NOACTIVATE | SWP_SHOWWINDOW);
    InvalidateRect(window, nullptr, TRUE);
}

void CandidateWindow::hide() {
    if (window != nullptr) ShowWindow(window, SW_HIDE);
}

void CandidateWindow::paint(HDC deviceContext) {
    RECT client;
    GetClientRect(window, &client);
    COLORREF background = darkMode ? RGB(43, 43, 43) : RGB(249, 249, 249);
    COLORREF border = darkMode ? RGB(70, 70, 70) : RGB(220, 220, 220);
    COLORREF highlight = darkMode ? RGB(38, 79, 120) : RGB(204, 228, 247);
    COLORREF wordColor = darkMode ? RGB(240, 240, 240) : RGB(20, 20, 20);
    COLORREF numberColor = darkMode ? RGB(150, 150, 150) : RGB(130, 130, 130);
    HBRUSH backgroundBrush = CreateSolidBrush(background);
    FillRect(deviceContext, &client, backgroundBrush);
    DeleteObject(backgroundBrush);
    HBRUSH borderBrush = CreateSolidBrush(border);
    FrameRect(deviceContext, &client, borderBrush);
    DeleteObject(borderBrush);
    SetBkMode(deviceContext, TRANSPARENT);
    for (size_t index = 0; index < items.size() && index < cells.size(); ++index) {
        RECT cell = cells[index];
        if (static_cast<int>(index) == highlighted) {
            HBRUSH highlightBrush = CreateSolidBrush(highlight);
            FillRect(deviceContext, &cell, highlightBrush);
            DeleteObject(highlightBrush);
        }
        std::wstring number = std::to_wstring(index + 1);
        RECT numberRect = cell;
        numberRect.left += scaled(cellPadding);
        SelectObject(deviceContext, numberFont);
        SetTextColor(deviceContext, numberColor);
        DrawTextW(deviceContext, number.c_str(), static_cast<int>(number.size()), &numberRect, DT_SINGLELINE | DT_VCENTER | DT_NOPREFIX);
        SIZE numberSize = textSize(deviceContext, numberFont, number);
        RECT wordRect = cell;
        wordRect.left = numberRect.left + numberSize.cx + scaled(numberGap);
        SelectObject(deviceContext, wordFont);
        SetTextColor(deviceContext, wordColor);
        DrawTextW(deviceContext, items[index].c_str(), static_cast<int>(items[index].size()), &wordRect, DT_SINGLELINE | DT_VCENTER | DT_NOPREFIX);
    }
}

LRESULT CALLBACK CandidateWindow::windowProcedure(HWND window, UINT message, WPARAM wParam, LPARAM lParam) {
    if (message == WM_NCCREATE) {
        auto* created = reinterpret_cast<CREATESTRUCTW*>(lParam);
        SetWindowLongPtrW(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(created->lpCreateParams));
    }
    auto* self = reinterpret_cast<CandidateWindow*>(GetWindowLongPtrW(window, GWLP_USERDATA));
    if (self == nullptr || self->window != window) return DefWindowProcW(window, message, wParam, lParam);
    return self->handle(message, wParam, lParam);
}

LRESULT CandidateWindow::handle(UINT message, WPARAM wParam, LPARAM lParam) {
    switch (message) {
    case WM_MOUSEACTIVATE:
        return MA_NOACTIVATE;
    case WM_PAINT: {
        PAINTSTRUCT paintStruct;
        HDC deviceContext = BeginPaint(window, &paintStruct);
        paint(deviceContext);
        EndPaint(window, &paintStruct);
        return 0;
    }
    case WM_LBUTTONUP: {
        POINT point{GET_X_LPARAM(lParam), GET_Y_LPARAM(lParam)};
        for (size_t index = 0; index < cells.size(); ++index) {
            if (PtInRect(&cells[index], point)) {
                if (pick) pick(static_cast<int>(index));
                return 0;
            }
        }
        return 0;
    }
    case WM_DPICHANGED:
        recreateFonts();
        return 0;
    default:
        return DefWindowProcW(window, message, wParam, lParam);
    }
}
