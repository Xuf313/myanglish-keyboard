import AppKit
import MyanglishCore

final class CandidatePanel {
    static let shared = CandidatePanel()

    private let panel: NSPanel
    private let cellStack: NSStackView
    private let wordFont = NSFont.systemFont(ofSize: 14)
    private let numberFont = NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .medium)
    private var onPick: ((Int) -> Void)?

    private init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .popUpMenu
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        let background = NSVisualEffectView()
        background.material = .popover
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 7
        background.layer?.masksToBounds = true
        cellStack = NSStackView()
        cellStack.orientation = .horizontal
        cellStack.alignment = .centerY
        cellStack.spacing = 2
        cellStack.edgeInsets = NSEdgeInsets(top: 3, left: 3, bottom: 3, right: 3)
        cellStack.translatesAutoresizingMaskIntoConstraints = false
        background.addSubview(cellStack)
        NSLayoutConstraint.activate([
            cellStack.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            cellStack.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            cellStack.topAnchor.constraint(equalTo: background.topAnchor),
            cellStack.bottomAnchor.constraint(equalTo: background.bottomAnchor)
        ])
        panel.contentView = background
    }

    func show(candidates: [String], highlight: Int, cursorRect: NSRect, onPick: @escaping (Int) -> Void) {
        self.onPick = onPick
        cellStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, candidate) in candidates.enumerated() {
            cellStack.addArrangedSubview(makeCell(number: index + 1, word: candidate, index: index, isHighlighted: index == highlight))
        }
        let panelSize = cellStack.fittingSize
        let screenFrame = screen(containing: cursorRect).visibleFrame
        let origin = PanelPlacement.origin(cursorRect: cursorRect, panelSize: panelSize, screenFrame: screenFrame)
        panel.setFrame(NSRect(origin: origin, size: panelSize), display: true)
        panel.orderFrontRegardless()
    }

    func hide() {
        onPick = nil
        panel.orderOut(nil)
    }

    private func makeCell(number: Int, word: String, index: Int, isHighlighted: Bool) -> NSView {
        let text = NSMutableAttributedString(string: "\(number) ", attributes: [.font: numberFont, .foregroundColor: NSColor.tertiaryLabelColor, .baselineOffset: 1])
        text.append(NSAttributedString(string: word, attributes: [.font: wordFont, .foregroundColor: NSColor.labelColor]))
        let label = NSTextField(labelWithAttributedString: text)
        let cell = CandidateCell(index: index) { [weak self] pickedIndex in self?.onPick?(pickedIndex) }
        cell.wantsLayer = true
        cell.layer?.cornerRadius = 5
        cell.layer?.backgroundColor = isHighlighted ? NSColor.controlAccentColor.withAlphaComponent(0.18).cgColor : NSColor.clear.cgColor
        label.translatesAutoresizingMaskIntoConstraints = false
        cell.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 7),
            label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -7),
            label.topAnchor.constraint(equalTo: cell.topAnchor, constant: 1),
            label.bottomAnchor.constraint(equalTo: cell.bottomAnchor, constant: -1)
        ])
        return cell
    }

    private func screen(containing rect: NSRect) -> NSScreen {
        NSScreen.screens.first { $0.frame.contains(rect.origin) } ?? NSScreen.main ?? NSScreen.screens[0]
    }
}

private final class CandidateCell: NSView {
    private let index: Int
    private let onClick: (Int) -> Void

    init(index: Int, onClick: @escaping (Int) -> Void) {
        self.index = index
        self.onClick = onClick
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil
    }

    override func mouseDown(with event: NSEvent) {
        onClick(index)
    }
}
