import AppKit

/// Hears the mouse button, and the keyboard only while a window is being moved. Needs Accessibility.
///
/// The keyboard is not filtered, it is not listened to: macOS sends us no keys until a window follows the mouse,
/// and stops when it is dropped. Keys that are not the shortcut pass through untouched, and none is ever stored.
@MainActor
public final class EventTap {
    static let mouseEvents: [CGEventType] = [.leftMouseDown, .leftMouseUp]
    static let keyEvents: [CGEventType] = [.keyDown, .keyUp]
    /// A shortcut key still held after the drop is waited for, so that it does not start typing. Never longer than this.
    static let longestWait: TimeInterval = 2

    typealias Open = @MainActor ([CGEventType], @escaping @MainActor (CGEventType, CGEvent) -> Bool) -> Listening?

    private let gesture: DragGesture
    private let handler: (DragGesture.Event) -> Bool
    private let open: Open
    private var mouse: Listening?
    private var keys: Listening?
    private var watch: Timer?

    public convenience init(for gesture: DragGesture, handler: @escaping (DragGesture.Event) -> Bool) {
        self.init(for: gesture, handler: handler, open: { SystemTap($0, receive: $1) })
    }

    init(for gesture: DragGesture, handler: @escaping (DragGesture.Event) -> Bool, open: @escaping Open) {
        self.gesture = gesture
        self.handler = handler
        self.open = open
    }

    public var isRunning: Bool { mouse != nil }
    var hearsKeys: Bool { keys != nil }

    public func start() -> Bool {
        if mouse == nil { mouse = open(Self.mouseEvents) { [weak self] in self?.receive($0, $1) ?? false } }
        return mouse != nil
    }

    func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        switch type {
        case .leftMouseDown:
            closeKeys()
            let swallow = handler(.mouseDown(event.location))
            if gesture.isOverWindow { waitForMovement() }
            return swallow
        case .leftMouseUp:
            let swallow = handler(.mouseUp)
            stopWatching()
            if gesture.wantsKeys { closeKeysLater() } else { closeKeys() }
            return swallow
        case .keyDown:
            // CGEventFlags and NSEvent.ModifierFlags share the same bits.
            let key = Key(code: UInt16(event.getIntegerValueField(.keyboardEventKeycode)),
                          modifiers: NSEvent.ModifierFlags(rawValue: UInt(event.flags.rawValue)))
            return handler(.keyDown(key, isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0))
        case .keyUp:
            let swallow = handler(.keyUp(UInt16(event.getIntegerValueField(.keyboardEventKeycode))))
            // Not from inside its own event.
            if !gesture.wantsKeys { DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated { if let self, !self.gesture.wantsKeys { self.closeKeys() } }
            } }
            return swallow
        default: return false
        }
    }

    /// Selecting text, drawing or resizing never get past here.
    private func waitForMovement() {
        repeating(every: 1.0 / 30) { [weak self] in
            guard let self, gesture.wantsKeys else { return }
            stopWatching()
            keys = open(Self.keyEvents) { [weak self] in self?.receive($0, $1) ?? false }
        }
    }

    private func closeKeysLater() {
        repeating(every: Self.longestWait) { [weak self] in
            self?.gesture.forgetKeys()
            self?.closeKeys()
        }
    }

    private func repeating(every seconds: TimeInterval, _ action: @escaping @MainActor () -> Void) {
        stopWatching()
        let timer = Timer(timeInterval: seconds, repeats: true) { _ in MainActor.assumeIsolated { action() } }
        RunLoop.main.add(timer, forMode: .common)
        watch = timer
    }

    private func stopWatching() {
        watch?.invalidate()
        watch = nil
    }

    private func closeKeys() {
        stopWatching()
        keys?.close()
        keys = nil
    }
}

/// Something macOS sends events to, until it is closed.
@MainActor
protocol Listening: AnyObject {
    func close()
}

@MainActor
private final class SystemTap: Listening {
    private let receive: @MainActor (CGEventType, CGEvent) -> Bool
    private var port: CFMachPort?

    init?(_ types: [CGEventType], receive: @escaping @MainActor (CGEventType, CGEvent) -> Bool) {
        self.receive = receive
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, info in
            let tap = Unmanaged<SystemTap>.fromOpaque(info!).takeUnretainedValue()
            let swallow = MainActor.assumeIsolated { tap.handle(type, event) }
            return swallow ? nil : Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                           eventsOfInterest: mask, callback: callback,
                                           userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return nil }
        self.port = port
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, port, 0), .commonModes)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        guard type == .tapDisabledByTimeout || type == .tapDisabledByUserInput else { return receive(type, event) }
        if let port { CGEvent.tapEnable(tap: port, enable: true) }
        return false
    }

    /// Gone for macOS too, not just paused.
    func close() {
        if let port { CFMachPortInvalidate(port) }
        port = nil
    }
}
