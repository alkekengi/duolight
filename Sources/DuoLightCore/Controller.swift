import AppKit

/// Wires gesture, toolbar and themes together.
@MainActor
public final class Controller {
    public let themes = ThemeSwitcher()
    public let toolbar = Toolbar()
    public let gesture = DragGesture()

    private var timer: Timer?
    private var mouseIsDown = false
    private var commands: Commands?

    /// `frontApp` is the app that owns the menu bar: Control Center never becomes it.
    public init(commandPrefix: String = Commands.appPrefix,
                frontApp: @escaping @MainActor () -> pid_t? = { NSWorkspace.shared.menuBarOwningApplication?.processIdentifier }) {
        gesture.onSwitch = { [weak self] window in
            guard let self else { return }
            toolbar.hide()
            themes.toggle(window.pid)
        }
        gesture.onToolbar = { [weak self] window in
            guard let self else { return }
            toolbar.show(for: window, choice: themes.choice(for: window.pid))
            if !mouseIsDown { toolbar.hide(after: 5) }
            followWindow()
        }
        toolbar.onPick = { [weak self] window, theme in self?.themes.set(theme, for: window.pid) }
        commands = Commands(prefix: commandPrefix, ["switch-front": { [weak self] in
            if let pid = frontApp() { self?.themes.toggle(pid) }
        }, "switch-system": { [weak self] in self?.themes.toggleSystem() },
           "reset": { [weak self] in self?.themes.reset() }])
    }

    /// Returns true when the event must be swallowed.
    public func handle(_ event: DragGesture.Event) -> Bool {
        switch event {
        case .mouseDown:
            mouseIsDown = true
            if toolbar.isVisible, !toolbar.frame.contains(NSEvent.mouseLocation) { toolbar.hide() }
        case .mouseUp:
            mouseIsDown = false
            if toolbar.isVisible { toolbar.hide(after: 5) }
        default: break
        }
        return gesture.handle(event)
    }

    /// The toolbar sticks to its window. The timer lives only while the toolbar is visible.
    private func followWindow() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self, self.toolbar.isVisible else {
                    self?.timer?.invalidate()
                    self?.timer = nil
                    return
                }
                self.toolbar.follow(Windows.onScreen())
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}
