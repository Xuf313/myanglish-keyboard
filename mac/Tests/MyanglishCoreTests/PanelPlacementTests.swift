import AppKit
import Testing
@testable import MyanglishCore

private let screen = NSRect(x: 0, y: 0, width: 1440, height: 900)
private let size = NSSize(width: 200, height: 120)

@Test func belowCursor() { #expect(PanelPlacement.origin(cursorRect: NSRect(x: 100, y: 500, width: 1, height: 18), panelSize: size, screenFrame: screen) == NSPoint(x: 100, y: 376)) }
@Test func flipsAboveAtBottom() { #expect(PanelPlacement.origin(cursorRect: NSRect(x: 100, y: 40, width: 1, height: 18), panelSize: size, screenFrame: screen) == NSPoint(x: 100, y: 62)) }
@Test func clampsRightEdge() { #expect(PanelPlacement.origin(cursorRect: NSRect(x: 1400, y: 500, width: 1, height: 18), panelSize: size, screenFrame: screen).x == 1240) }
@Test func clampsLeftEdgeOnSecondScreen() { #expect(PanelPlacement.origin(cursorRect: NSRect(x: 1430, y: 500, width: 1, height: 18), panelSize: size, screenFrame: NSRect(x: 1440, y: 0, width: 1920, height: 1080)).x == 1440) }
