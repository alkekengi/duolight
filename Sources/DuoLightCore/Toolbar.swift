import AppKit

/// Small floating switch shown over the top edge of a window.
@MainActor
public final class Toolbar: NSObject {
    public private(set) var window: WindowInfo?
    public var onPick: ((WindowInfo, Theme?) -> Void)?

    private let panel: NSPanel
    private let name = NSTextField(labelWithString: "")
    /// Nil follows the system.
    private static let choices: [(theme: Theme?, symbol: String)] = [(.light, "sun.max"), (.dark, "moon"), (nil, "circle.lefthalf.filled")]
    private let choice = NSSegmentedControl(labels: choices.map { _ in "" }, trackingMode: .selectOne, target: nil, action: nil)
    private let row = NSStackView()
    private var hiding: DispatchWorkItem?

    public override init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.level = .statusBar
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .transient, .ignoresCycle]

        name.font = .systemFont(ofSize: 12, weight: .medium)
        name.lineBreakMode = .byTruncatingTail
        name.widthAnchor.constraint(lessThanOrEqualToConstant: 140).isActive = true
        for (i, choice) in Self.choices.enumerated() {
            self.choice.setImage(NSImage(systemSymbolName: choice.symbol, accessibilityDescription: nil), forSegment: i)
        }
        choice.target = self
        choice.action = #selector(pick)

        let lamp = NSImageView(image: Lamp.image(size: 20))
        lamp.contentTintColor = .labelColor
        row.setViews([lamp, name, choice], in: .leading)
        row.spacing = 10
        row.edgeInsets = NSEdgeInsets(top: 8, left: 12, bottom: 8, right: 10)
        row.translatesAutoresizingMaskIntoConstraints = false
        let background = NSVisualEffectView()
        background.material = .popover
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 14
        background.layer?.masksToBounds = true
        background.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: background.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            row.topAnchor.constraint(equalTo: background.topAnchor),
            row.bottomAnchor.constraint(equalTo: background.bottomAnchor),
        ])
        panel.contentView = background
    }

    public var isVisible: Bool { panel.isVisible }
    public var frame: NSRect { panel.frame }

    public func show(for window: WindowInfo, choice theme: Theme?) {
        self.window = window
        name.stringValue = window.app
        choice.setLabel(L("Light"), forSegment: 0)
        choice.setLabel(L("Dark"), forSegment: 1)
        choice.setLabel(L("Auto"), forSegment: 2)
        choice.setAccessibilityLabel(L("Appearance"))
        for view in [row, choice] { view.userInterfaceLayoutDirection = Language.isRightToLeft ? .rightToLeft : .leftToRight }
        choice.selectedSegment = Self.choices.firstIndex { $0.theme == theme } ?? -1
        panel.setContentSize(panel.contentView!.fittingSize)
        place(over: window.bounds)
        panel.orderFrontRegardless()
        hiding?.cancel()
    }

    public func follow(_ windows: [WindowInfo]) {
        guard isVisible, let id = window?.id else { return }
        guard let now = windows.first(where: { $0.id == id }) else { return hide() }
        place(over: now.bounds)
    }

    public func hide(after delay: TimeInterval = 0) {
        hiding?.cancel()
        guard delay > 0 else { return panel.orderOut(nil) }
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.panel.orderOut(nil) } }
        hiding = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    private func place(over bounds: CGRect) {
        let target = Windows.toAppKit(bounds)
        let size = panel.frame.size
        var origin = NSPoint(x: target.midX - size.width / 2, y: target.maxY + 8)
        let top = NSPoint(x: target.midX, y: target.maxY - 1)
        if let area = (NSScreen.screens.first { $0.frame.contains(top) } ?? NSScreen.main)?.visibleFrame {
            origin.x = min(max(origin.x, area.minX + 8), area.maxX - size.width - 8)
            origin.y = min(max(origin.y, area.minY + 8), area.maxY - size.height - 8)
        }
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
    }

    @objc private func pick() {
        guard let window else { return }
        onPick?(window, Self.choices[choice.selectedSegment].theme)
        hide(after: 1)
    }
}
