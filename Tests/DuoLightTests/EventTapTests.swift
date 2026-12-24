import AppKit
import Testing
@testable import DuoLightCore

/// DuoLight must never hear what you type. These tests watch what it asks macOS for.
@MainActor
struct EventTapTests {
    final class Ear: Listening {
        let types: [CGEventType]
        var isOpen = true
        init(_ types: [CGEventType]) { self.types = types }
        func close() { isOpen = false }
    }
    final class Mac { var ears: [Ear] = [] }

    let mac = Mac()
    let desk = DragGestureTests.Desk()
    let tap: EventTap
    let titleBar = CGPoint(x: 150, y: 110)

    init() {
        let mac = mac, desk = desk
        let gesture = DragGesture(onScreen: { [desk.window] }, find: { _ in desk.window })
        tap = EventTap(for: gesture, handler: { gesture.handle($0) }, open: { types, _ in
            let ear = Ear(types)
            mac.ears.append(ear)
            return ear
        })
        #expect(tap.start())
    }

    private var hearsKeys: Bool {
        let asked = mac.ears.contains { $0.isOpen && !$0.types.filter(EventTap.keyEvents.contains).isEmpty }
        #expect(asked == tap.hearsKeys)
        return asked
    }

    private func mouse(_ type: CGEventType, at point: CGPoint? = nil) {
        _ = tap.receive(type, CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point ?? titleBar, mouseButton: .left)!)
    }
    private func space(down: Bool) -> Bool {
        tap.receive(down ? .keyDown : .keyUp, CGEvent(keyboardEventSource: nil, virtualKey: 49, keyDown: down)!)
    }
    private func aMoment() async throws { try await Task.sleep(for: .milliseconds(200)) }

    @Test func onlyTheMouseAtRest() async throws {
        try await aMoment()
        #expect(mac.ears.map(\.types) == [[.leftMouseDown, .leftMouseUp]])
        #expect(!hearsKeys)
    }

    @Test func notWhenAWindowIsOnlyPressed() async throws {
        mouse(.leftMouseDown)
        try await aMoment()
        #expect(!hearsKeys)
    }

    @Test func notWhenAWindowIsResized() async throws {
        mouse(.leftMouseDown)
        desk.bounds.size.width += 60
        try await aMoment()
        #expect(!hearsKeys)
    }

    @Test func notOutsideWindows() async throws {
        mouse(.leftMouseDown, at: CGPoint(x: 5, y: 5))
        desk.bounds.origin.x += 40
        try await aMoment()
        #expect(!hearsKeys)
    }

    @Test func onlyFromTheMoveToTheDrop() async throws {
        mouse(.leftMouseDown)
        desk.bounds.origin.x += 40
        try await aMoment()
        #expect(hearsKeys)
        #expect(space(down: true) && space(down: false))
        try await aMoment()
        #expect(hearsKeys, "still dragging: more presses may follow")
        mouse(.leftMouseUp)
        #expect(!hearsKeys, "closed at once")
    }

    @Test func aShortcutKeyStillDownIsWaitedFor() async throws {
        mouse(.leftMouseDown)
        desk.bounds.origin.x += 40
        try await aMoment()
        #expect(space(down: true))
        mouse(.leftMouseUp)
        #expect(hearsKeys)
        #expect(space(down: false), "the app must not see half a key press")
        try await aMoment()
        #expect(!hearsKeys)
    }

    @Test func butNotForever() async throws {
        mouse(.leftMouseDown)
        desk.bounds.origin.x += 40
        try await aMoment()
        #expect(space(down: true))
        mouse(.leftMouseUp)
        try await Task.sleep(for: .seconds(EventTap.longestWait + 0.3))
        #expect(!hearsKeys)
    }
}
