import AppKit
import Testing
@testable import DuoLightCore

/// The rule that matters most: a key is only caught while a window is being dragged.
@MainActor
struct DragGestureTests {
    /// One pretend window, so that nothing appears on screen.
    final class Desk {
        var bounds = CGRect(x: 100, y: 100, width: 400, height: 300)
        var layer = 0
        var pid: pid_t = 1

        var window: WindowInfo {
            WindowInfo([kCGWindowNumber as String: 7 as NSNumber, kCGWindowOwnerPID as String: pid as NSNumber,
                        kCGWindowLayer as String: layer as NSNumber, kCGWindowOwnerName as String: "App",
                        kCGWindowBounds as String: bounds.dictionaryRepresentation])!
        }
    }

    let desk = Desk()
    let gesture: DragGesture
    let space = Key(code: 49)
    let titleBar = CGPoint(x: 150, y: 110)

    init() {
        let desk = desk
        gesture = DragGesture(onScreen: { [desk.window] }, find: { _ in desk.window })
    }

    /// True when the key did not reach the app.
    private func press(_ key: Key) -> Bool {
        let caught = gesture.handle(.keyDown(key, isRepeat: false))
        #expect(gesture.handle(.keyUp(key.code)) == caught, "press and release must go the same way")
        return caught
    }

    private func drag() {
        _ = gesture.handle(.mouseDown(titleBar))
        desk.bounds.origin.x += 40
    }

    @Test func typingIsLeftAlone() {
        #expect(!press(space))
    }

    @Test func aClickIsNotADrag() {
        _ = gesture.handle(.mouseDown(titleBar))
        #expect(!press(space))
    }

    @Test func spaceIsCaughtWhileDragging() {
        drag()
        #expect(press(space))
    }

    @Test func spaceTypesAgainAfterTheDrop() {
        drag()
        #expect(press(space))
        _ = gesture.handle(.mouseUp)
        #expect(!press(space))
    }

    @Test func otherKeysPassWhileDragging() {
        drag()
        #expect(!press(Key(code: 2)))
        #expect(!press(Key(code: 49, modifiers: .command)))
    }

    @Test func resizingIsNotDragging() {
        _ = gesture.handle(.mouseDown(titleBar))
        desk.bounds.size.width += 60
        desk.bounds.size.height += 40
        #expect(!press(space))
    }

    @Test func aTiledWindowThatShrinksIsDragged() {
        _ = gesture.handle(.mouseDown(titleBar))
        desk.bounds = CGRect(x: 130, y: 140, width: 300, height: 200)
        #expect(press(space))
    }

    @Test func draggingSomethingElseIsIgnored() {
        _ = gesture.handle(.mouseDown(CGPoint(x: 5, y: 5)))
        desk.bounds.origin.x += 40
        #expect(!press(space))
    }

    @Test func menusAndOurOwnWindowsAreIgnored() {
        desk.layer = 25
        drag()
        #expect(!press(space))
        _ = gesture.handle(.mouseUp)
        desk.layer = 0
        desk.pid = getpid()
        drag()
        #expect(!press(space))
    }

    @Test func threePressesSwitchAtOnce() {
        var switched = 0, panels = 0
        gesture.onSwitch = { _ in switched += 1 }
        gesture.onToolbar = { _ in panels += 1 }
        drag()
        for _ in 1...3 { _ = press(space) }
        #expect(switched == 1 && panels == 0)
    }

    @Test func holdingTheKeyCountsOnce() {
        var switched = 0
        gesture.onSwitch = { _ in switched += 1 }
        drag()
        _ = gesture.handle(.keyDown(space, isRepeat: false))
        for _ in 1...5 { #expect(gesture.handle(.keyDown(space, isRepeat: true))) }
        #expect(switched == 0)
    }

    @Test func onePressShowsThePanelAfterAPause() async throws {
        var panels = 0
        gesture.onToolbar = { _ in panels += 1 }
        drag()
        _ = press(space)
        #expect(panels == 0, "more presses may follow")
        try await Task.sleep(for: .seconds(DragGesture.pause * 3))
        #expect(panels == 1)
    }
}
