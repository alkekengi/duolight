import AppKit
import DuoLightCore

// End-to-end checks on real apps in other processes. Run: swift run DuoLightChecks
// What needs no windows is in Tests, run by: ./test.sh
// Mouse and key events are fed straight to the controller, so no permission is needed.
// The system theme is never announced as changed: other apps keep theirs.

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let report = Notification.Name("DuoLightChecks.theme")

// MARK: Child: a window that reports its own theme, moved by commands on stdin.

if let i = CommandLine.arguments.firstIndex(of: "--child") {
    let name = CommandLine.arguments[i + 1]
    let window = NSWindow(contentRect: NSRect(x: name == "a" ? 200 : 560, y: 250, width: 320, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
    window.title = name
    window.isReleasedWhenClosed = false
    window.orderFrontRegardless()
    let tell: @MainActor @Sendable () -> Void = {
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        DistributedNotificationCenter.default().postNotificationName(report, object: name, userInfo: ["dark": dark, "pid": getpid(), "window": window.windowNumber], deliverImmediately: true)
    }
    let watch = app.observe(\.effectiveAppearance) { _, _ in MainActor.assumeIsolated { tell() } }
    Task { tell() }
    if CommandLine.arguments.contains("--detached") {
        DispatchQueue.main.asyncAfter(deadline: .now() + 20) { exit(0) }
    } else {
        Thread.detachNewThread {
            while let command = readLine() {
                DispatchQueue.main.async { MainActor.assumeIsolated {
                    var frame = window.frame
                    if command != "resize" { frame.origin.x += 40; frame.origin.y += 30 }
                    if command != "move" { frame.size.width -= 30; frame.size.height -= 20 }
                    window.setFrame(frame, display: true)
                } }
            }
            exit(0)
        }
    }
    withExtendedLifetime(watch) { app.run() }
}

// MARK: Parent

struct Child { var dark: Bool; var pid: pid_t; var window: CGWindowID; var reports: Int }
var children: [String: Child] = [:]
let listener = DistributedNotificationCenter.default().addObserver(forName: report, object: nil, queue: .main) { note in
    guard let name = note.object as? String, let info = note.userInfo, let dark = info["dark"] as? Bool,
          let pid = info["pid"] as? Int, let window = info["window"] as? Int else { return }
    MainActor.assumeIsolated {
        children[name] = Child(dark: dark, pid: pid_t(pid), window: CGWindowID(window), reports: (children[name]?.reports ?? 0) + 1)
    }
}

@MainActor func spin(_ seconds: TimeInterval) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func wait(_ done: () -> Bool) { let end = Date().addingTimeInterval(5); while !done(), Date() < end { spin(0.05) } }
var failures = 0
@MainActor func check(_ name: String, _ ok: Bool) { print(ok ? "ok  " : "FAIL", name); if !ok { failures += 1 } }
/// For what other apps show: on a slow machine they may tell us a little later.
@MainActor func checkSoon(_ name: String, _ ok: @autoclosure () -> Bool) {
    let start = Date()
    while !ok(), Date().timeIntervalSince(start) < 3 { spin(0.05) }
    let late = Date().timeIntervalSince(start)
    check(late < 0.05 ? name : name + String(format: " (after %.2f s)", late), ok())
}

var inputs: [String: Pipe] = [:]
for name in ["a", "b"] {
    let process = Process(), input = Pipe()
    process.executableURL = Bundle.main.executableURL
    process.arguments = ["--child", name]
    process.standardInput = input
    try process.run()
    inputs[name] = input
}
wait { children.count == 2 }
spin(0.5) // the opening animation also changes the bounds

// Own prefix and front app, so that a running DuoLight and the user's apps are left alone.
let prefix = "local.duolight.checks"
let controller = Controller(commandPrefix: prefix, frontApp: { children["b"]?.pid })
let themes = controller.themes
// GitHub's virtual machines have no graphics card, and apps there take much longer to change.
if ProcessInfo.processInfo.environment["CI"] != nil { ThemeSwitcher.settle = .seconds(1) }
let system = themes.systemTheme
let normal = system == .dark
@MainActor func settle() { spin(0.05); wait { !themes.isBusy }; spin(0.3) }
@MainActor func dark(_ name: String) -> Bool { children[name]!.dark }
@MainActor func window(_ name: String) -> WindowInfo { Windows.find(children[name]!.window)! }
@MainActor func move(_ name: String, _ command: String = "move") {
    let before = window(name).bounds
    inputs[name]!.fileHandleForWriting.write(Data((command + "\n").utf8))
    wait { window(name).bounds != before }
}
@MainActor func grab(_ name: String) { let b = window(name).bounds; _ = controller.handle(.mouseDown(CGPoint(x: b.minX + 20, y: b.minY + 10))) }
@MainActor func release() { _ = controller.handle(.mouseUp) }
@discardableResult @MainActor func press(_ key: Key) -> Bool {
    let swallowed = controller.handle(.keyDown(key, isRepeat: false))
    return controller.handle(.keyUp(key.code)) && swallowed
}
@discardableResult @MainActor func space() -> Bool { press(Key(code: 49)) }

check("supported by this macOS", themes.isSupported)
check("space passes through without mouse", !space())
grab("a")
check("space passes through when window has not moved", !space())
move("a")
check("space swallowed while dragging", space())
check("toolbar waits for more presses", !controller.toolbar.isVisible)
spin(0.5)
check("one press shows toolbar", controller.toolbar.isVisible)
checkSoon("one press changes nothing", dark("a") == normal)

space(); spin(0.1); space(); spin(0.1); space(); settle()
checkSoon("three presses switch the app live", dark("a") != normal)
checkSoon("the other app keeps the system theme", dark("b") == normal)
check("system theme untouched", themes.systemTheme == system)
check("toolbar hidden", !controller.toolbar.isVisible)
release()
check("space passes through after drop", !space())

themes.set(system.opposite, for: children["b"]!.pid); settle()
checkSoon("second app switches, first one keeps its theme", dark("a") != normal && dark("b") != normal)

grab("a"); move("a", "resize")
check("space passes through while resizing", !space())
release()
grab("a"); move("a", "untile")
check("space swallowed when a tiled window shrinks as it is dragged", space())
spin(0.5); release(); controller.toolbar.hide()

// Custom shortcuts: ⌥D once for the toolbar, F6 twice to switch.
let optionD = Key(code: 2, modifiers: [.option, .capsLock]), f6 = Key(code: 97)
let custom = Shortcuts(toolbar: Shortcut(key: optionD, keyName: "D", presses: 1), toggle: Shortcut(key: f6, keyName: "F6", presses: 2))
controller.gesture.shortcuts = custom
grab("a"); move("a")
check("old shortcut passes through", !space())
check("same key without modifier passes through", !press(Key(code: 2)))
check("custom toolbar shortcut fires at once", press(optionD) && controller.toolbar.isVisible)
controller.toolbar.hide()
let beforeCustom = themes.theme(of: children["a"]!.pid)
press(f6); spin(0.5)
check("too few presses do nothing", themes.theme(of: children["a"]!.pid) == beforeCustom && !controller.toolbar.isVisible)
press(f6); press(f6)
check("custom switch shortcut", themes.theme(of: children["a"]!.pid) != beforeCustom)
press(f6); press(f6); release(); settle()
check("and back", themes.theme(of: children["a"]!.pid) == beforeCustom)
controller.gesture.shortcuts = .standard

// What a real change does to apps: they all go back to the system theme.
let center = DistributedNotificationCenter.default()
center.postNotificationName(.init("ApplePrivateInterfaceThemeChangedNotification"), object: nil, userInfo: nil, deliverImmediately: true)
spin(0.3)
checkSoon("(a real change resets apps)", dark("a") == normal)
center.postNotificationName(.init("AppleInterfaceThemeChangedNotification"), object: nil, userInfo: nil, deliverImmediately: true)
spin(0.8); settle()
checkSoon("themes applied again after a real change", dark("a") != normal && dark("b") != normal)

grab("a"); move("a"); space(); space(); space(); release(); settle()
checkSoon("three more presses go back", dark("a") == normal && dark("b") != normal)
themes.set(system, for: children["b"]!.pid); settle()
checkSoon("choosing the system's own theme is remembered", dark("b") == normal && themes.choice(for: children["b"]!.pid) == system)
themes.set(nil, for: children["b"]!.pid); settle()
checkSoon("automatic follows the system again", dark("b") == normal && themes.choice(for: children["b"]!.pid) == nil)
themes.set(system.opposite, for: children["b"]!.pid); settle()
themes.reset(); settle()
checkSoon("reset puts everyone back", dark("a") == normal && dark("b") == normal)

// Control Center buttons.
@MainActor func send(_ command: String) {
    center.postNotificationName(.init("\(prefix).\(command)"), object: nil, userInfo: nil, deliverImmediately: true)
    spin(0.2); settle()
}
send("switch-front")
checkSoon("control switches only the front app", dark("b") != normal && dark("a") == normal)
send("reset")
checkSoon("control resets everyone", dark("a") == normal && dark("b") == normal)

// An app with a bundle id keeps its theme when it is reopened.
let bundle = FileManager.default.temporaryDirectory.appendingPathComponent("DuoLightChecks-\(getpid()).app")
let macOS = bundle.appendingPathComponent("Contents/MacOS")
try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
try FileManager.default.copyItem(at: Bundle.main.executableURL!, to: macOS.appendingPathComponent("c"))
try (["CFBundleIdentifier": "local.duolight.checks", "CFBundleExecutable": "c", "CFBundlePackageType": "APPL"] as NSDictionary)
    .write(to: bundle.appendingPathComponent("Contents/Info.plist"))
@MainActor func openC() {
    children["c"] = nil
    let config = NSWorkspace.OpenConfiguration()
    config.arguments = ["--child", "c", "--detached"]
    config.activates = false
    NSWorkspace.shared.openApplication(at: bundle, configuration: config)
    wait { children["c"] != nil }
}
openC()
if let c = children["c"] {
    themes.set(system.opposite, for: c.pid); settle()
    checkSoon("bundled app switches", dark("c") != normal)
    kill(c.pid, SIGTERM); spin(1)
    openC(); spin(1.2); settle()
    checkSoon("theme survives reopening the app", children["c"].map { $0.dark != normal } ?? false)
    if let c = children["c"] { kill(c.pid, SIGTERM) }
} else { check("bundled app opens", false) }
themes.reset(); settle()
try? FileManager.default.removeItem(at: bundle)
check("system theme untouched at the end", themes.systemTheme == system)

print(failures == 0 ? "All checks passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
