import AppKit
import MyanglishCore

final class CandidatePanel {
    static let shared = CandidatePanel()

    private let panel: NSPanel
    private let rowStack: NSStackView
    private let rowFont = NSFont.systemFont(ofSize: 16)
    private let indicatorDuration: TimeInterval = 0.8
    private var pendingHide: DispatchWorkItem?

    private init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .popUpMenu
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        let background = NSVisualEffectView()
        background.material = .menu
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 6
        background.layer?.masksToBounds = true
        rowStack = NSStackView()
        rowStack.orientation = .vertical
        rowStack.alignment = .leading
        rowStack.spacing = 0
        rowStack.edgeInsets = NSEdgeInsets(top: 4, left: 4, bottom: 4, right: 4)
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(rowStack)
        NSLayoutConstraint.activate([
            rowStack.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            rowStack.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            rowStack.topAnchor.constraint(equalTo: background.topAnchor),
            rowStack.bottomAnchor.constraint(equalTo: background.bottomAnchor)
        ])
        panel.contentView = background
    }

    func show(candidates: [String], highlight: Int, cursorRect: NSRect) {
        pendingHide?.cancel()
        layoutRows(candidates.enumerated().map { "\($0.offset + 1)  \($0.element)" }, highlight: highlight, cursorRect: cursorRect)
    }

    func showIndicator(text: String, cursorRect: NSRect) {
        pendingHide?.cancel()
        layoutRows([text], highlight: -1, cursorRect: cursorRect)
        let hideWork = DispatchWorkItem { [weak self] in self?.hide() }
        pendingHide = hideWork
        DispatchQueue.main.asyncAfter(deadline: .now() + indicatorDuration, execute: hideWork)
    }

    private func layoutRows(_ texts: [String], highlight: Int, cursorRect: NSRect) {
        rowStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, text) in texts.enumerated() {
            rowStack.addArrangedSubview(makeRow(text: text, isHighlighted: index == highlight))
        }
        for row in rowStack.arrangedSubviews {
            row.widthAnchor.constraint(equalTo: rowStack.widthAnchor, constant: -8).isActive = true
        }
        let panelSize = rowStack.fittingSize
        let screenFrame = screen(containing: cursorRect).visibleFrame
        let origin = PanelPlacement.origin(cursorRect: cursorRect, panelSize: panelSize, screenFrame: screenFrame)
        panel.setFrame(NSRect(origin: origin, size: panelSize), display: true)
        panel.orderFrontRegardless()
    }

    func hide() {
        panel.orderOut(nil)
    }

    private func makeRow(text: String, isHighlighted: Bool) -> NSView {
        let label = NSTextField(labelWithString: text)
        label.font = rowFont
        label.textColor = isHighlighted ? .alternateSelectedControlTextColor : .labelColor
        let row = NSView()
        row.wantsLayer = true
        row.layer?.cornerRadius = 4
        row.layer?.backgroundColor = isHighlighted ? NSColor.selectedContentBackgroundColor.cgColor : NSColor.clear.cgColor
        label.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor, constant: -8),
            label.topAnchor.constraint(equalTo: row.topAnchor, constant: 3),
            label.bottomAnchor.constraint(equalTo: row.bottomAnchor, constant: -3)
        ])
        return row
    }

    private func screen(containing rect: NSRect) -> NSScreen {
        NSScreen.screens.first { $0.frame.contains(rect.origin) } ?? NSScreen.main ?? NSScreen.screens[0]
    }
}
