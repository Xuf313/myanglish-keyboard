#include "Placement.h"
#include <algorithm>

RECT placeRow(RECT wordRect, SIZE rowSize, RECT workArea, int gap) {
    LONG top = wordRect.bottom + gap;
    if (top + rowSize.cy > workArea.bottom) top = wordRect.top - gap - rowSize.cy;
    top = std::max(top, workArea.top);
    LONG left = std::min(std::max(wordRect.left, workArea.left), workArea.right - rowSize.cx);
    return RECT{left, top, left + rowSize.cx, top + rowSize.cy};
}
