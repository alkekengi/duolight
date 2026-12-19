import AppKit

/// Turns raw mouse and key events into "shortcut while dragging a window".
@MainActor
public final class DragGesture {
    public enum Event {
        case mouseDown(CGPoint)
        case mouseUp
        case keyDown(Key, isRepeat: Bool)
        case keyUp(UInt16)
    }

    /// Longest pause between two presses of the same burst.
    public static let pause: TimeInterval = 0.3

    public var shortcuts = Shortcuts.standard
    public var onToolbar: ((WindowInfo) -> Void)?
    public var onSwitch: ((WindowInfo) -> Void)?

    private var pressed: [WindowInfo] = []   // windows under the cursor at mouse down
    private var dragged: CGWindowID?
    private var lastKey: Key?
    private var presses = 0
    private var pending: DispatchWorkItem?
    private var swallowed: Set<UInt16> = []

    private let onScreen: () -> [WindowInfo]
    private let find: (CGWindowID) -> WindowInfo?

    public init(onScreen: @escaping () -> [WindowInfo] = Windows.onScreen, find: @escaping (CGWindowID) -> WindowInfo? = Windows.find) {
        self.onScreen = onScreen
        self.find = find
    }

    /// The mouse button went down on a window, which may start to move.
    var isOverWindow: Bool { !pressed.isEmpty }

    /// Keys only matter while a window is moving, or until a shortcut key is released.
    var wantsKeys: Bool { !swallowed.isEmpty || draggedWindow() != nil }

    func forgetKeys() { swallowed = [] }

    /// Returns true when the event must not reach the app being dragged.
    public func handle(_ event: Event) -> Bool {
        switch event {
        case .mouseDown(let point):
            let me = getpid()
            pressed = onScreen().filter { $0.layer == 0 && $0.pid != me && $0.bounds.contains(point) }
            dragged = nil
            return false
        case .mouseUp:
            pressed = []
            dragged = nil
            return false
        case .keyDown(let key, let isRepeat):
            if isRepeat { return swallowed.contains(key.code) }
            guard key == shortcuts.toolbar.key || key == shortcuts.toggle.key,
                  let window = draggedWindow() else { return false }
            swallowed.insert(key.code)
            press(key, on: window)
            return true
        case .keyUp(let code):
            return swallowed.remove(code) != nil
        }
    }

    /// Dragged = it was under the cursor at mouse down and has moved since.
    /// So keys keep working normally while selecting text, drawing or dragging files.
    private func draggedWindow() -> WindowInfo? {
        guard !pressed.isEmpty else { return nil }
        if let id = dragged { return find(id) }
        for old in pressed {
            if let now = find(old.id), Self.moved(from: old.bounds, to: now.bounds) {
                dragged = old.id
                return now
            }
        }
        return nil
    }

    /// Resizing keeps one edge still in each direction; moving shifts both edges in at least one.
    /// The size may change too: tiled and zoomed windows shrink back as soon as they are dragged.
    private static func moved(from a: CGRect, to b: CGRect) -> Bool {
        (a.minX != b.minX && a.maxX != b.maxX) || (a.minY != b.minY && a.maxY != b.maxY)
    }

    private func press(_ key: Key, on window: WindowInfo) {
        pending?.cancel()
        pending = nil
        presses = key == lastKey ? presses + 1 : 1
        lastKey = key

        // Shortcuts on this key, fewest presses first.
        let choices = [(shortcuts.toolbar, onToolbar), (shortcuts.toggle, onSwitch)]
            .filter { $0.0.key == key }.sorted { $0.0.presses < $1.0.presses }
        guard let longest = choices.last else { return }
        if presses >= longest.0.presses {
            presses = 0
            longest.1?(window)
            return
        }
        // More presses may follow: decide after a short pause.
        let reached = choices.last { $0.0.presses <= presses }
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                self?.presses = 0
                reached?.1?(window)
            }
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.pause, execute: work)
    }
}
