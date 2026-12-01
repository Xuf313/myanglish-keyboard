import AppKit

public enum PanelPlacement {
    private static let gap: CGFloat = 4

    public static func origin(cursorRect: NSRect, panelSize: NSSize, screenFrame: NSRect) -> NSPoint {
        let belowY = cursorRect.minY - gap - panelSize.height
        let originY = belowY < screenFrame.minY ? cursorRect.maxY + gap : belowY
        let originX = min(max(cursorRect.minX, screenFrame.minX), screenFrame.maxX - panelSize.width)
        return NSPoint(x: originX, y: originY)
    }
}
