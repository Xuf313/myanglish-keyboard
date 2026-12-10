#include <doctest/doctest.h>
#include "Placement.h"

namespace {
const RECT screen{0, 0, 1440, 900};
const SIZE size{200, 120};
}

TEST_CASE("below the word") {
    RECT placed = placeRow(RECT{100, 382, 101, 400}, size, screen, 4);
    CHECK(placed.left == 100);
    CHECK(placed.top == 404);
    CHECK(placed.right == 300);
    CHECK(placed.bottom == 524);
}
TEST_CASE("flips above at the bottom") { CHECK(placeRow(RECT{100, 842, 101, 860}, size, screen, 4).top == 718); }
TEST_CASE("clamps the right edge") { CHECK(placeRow(RECT{1400, 382, 1401, 400}, size, screen, 4).left == 1240); }
TEST_CASE("clamps the left edge on a second screen") { CHECK(placeRow(RECT{1430, 382, 1431, 400}, size, RECT{1440, 0, 3360, 1080}, 4).left == 1440); }
