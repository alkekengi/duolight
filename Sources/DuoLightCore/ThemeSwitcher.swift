import AppKit

public enum Theme: Int32, Sendable {
    case light = 0, dark = 1
    public var opposite: Theme { self == .dark ? .light : .dark }
}

/// The system theme. The tests use a pretend one.
@MainActor
struct SystemTheme {
    let read: () -> Theme
    /// Changes the value without telling anyone. Leaves automatic switching as it is.
    let setQuietly: (Theme) -> Void
    /// Changes the whole Mac, as System Settings does.
    let change: (Theme) -> Void
    /// Makes every app read the theme again, as if it had just changed.
    let announce: () -> Void

    var current: Theme { read() }

    /// The real one, through SkyLight's private calls.
    static func real() -> SystemTheme? {
        guard let lib = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_NOW),
              let get = dlsym(lib, "SLSGetAppearanceThemeLegacy"),
              let set = dlsym(lib, "SLSSetAppearanceThemeNotifying"),
              let change = dlsym(lib, "SLSSetAppearanceThemeLegacy") else { return nil }
        let value = unsafeBitCast(get, to: (@convention(c) () -> Int32).self)
        let write = unsafeBitCast(set, to: (@convention(c) (Int32, Bool) -> Void).self)
        let switchAll = unsafeBitCast(change, to: (@convention(c) (Int32) -> Void).self)
        return SystemTheme(read: { Theme(rawValue: value()) ?? .light }, setQuietly: { write($0.rawValue, false) },
                           change: { switchAll($0.rawValue) }, announce: {
            DistributedNotificationCenter.default().postNotificationName(
                .init("ApplePrivateInterfaceThemeChangedNotification"), object: nil, userInfo: nil, deliverImmediately: true)
        })
    }
}

/// Makes single running apps believe the whole system is dark, or light. No relaunch.
///
/// macOS has one theme for everybody, and apps read it when told that it changed. So:
///  1. pause the chosen apps and announce a change: all others read the real theme, nothing happens;
///  2. quietly set the other theme and resume the chosen apps: only they read it;
///  3. quietly put the real theme back.
@MainActor
public final class ThemeSwitcher {
    private let system: SystemTheme?
    private var wanted: [String: Theme] = [:]
    private var applying = false
    private var again = false
    private var switched: Set<pid_t> = []
    private var realChange: NSObjectProtocol?
    private var running: NSKeyValueObservation?

    /// Time for the other apps, then for the chosen ones, to read the theme.
    private static let settle: Duration = .milliseconds(250)

    public convenience init() { self.init(system: .real()) }

    init(system: SystemTheme?) {
        self.system = system
        // A real change (sunset, Settings) makes every app follow the system: apply ours again.
        // We only ever post the private notification, so this public one is never our own.
        realChange = DistributedNotificationCenter.default().addObserver(
            forName: .init("AppleInterfaceThemeChangedNotification"), object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.systemChanged() } }

        // Not didLaunchApplicationNotification: it skips apps without a Dock icon.
        running = NSWorkspace.shared.observe(\.runningApplications) { [weak self] _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.runningAppsChanged() } }
        }
    }

    public var isSupported: Bool { system != nil }
    public var isBusy: Bool { applying }
    public var systemTheme: Theme { system?.current ?? .light }

    public func theme(of pid: pid_t) -> Theme { wanted[Self.key(pid)] ?? systemTheme }

    /// The theme chosen for an app, or nil when it follows the system.
    public func choice(for pid: pid_t) -> Theme? { wanted[Self.key(pid)] }

    /// The choice lasts when the system changes, also if today it is the same as the system's. Nil follows the system again.
    public func set(_ theme: Theme?, for pid: pid_t) {
        guard system != nil, pid != getpid() else { return }
        wanted[Self.key(pid)] = theme
        apply()
    }

    /// Going back to how the Mac is means following it again.
    public func toggle(_ pid: pid_t) {
        let theme = theme(of: pid).opposite
        set(theme == systemTheme ? nil : theme, for: pid)
    }

    /// Switches the whole Mac. Apps with a theme of their own keep it: see `realChange`.
    public func toggleSystem() {
        guard let system else { return }
        Task {
            // Halfway through a switch the system theme is not the real one.
            while applying { try? await Task.sleep(for: .milliseconds(50)) }
            system.change(system.current.opposite)
        }
    }

    public func reset() {
        wanted.removeAll()
        apply()
    }

    /// Remember apps by bundle id, so that the choice survives closing and reopening them.
    private static func key(_ pid: pid_t) -> String {
        NSRunningApplication(processIdentifier: pid)?.bundleIdentifier ?? "pid \(pid)"
    }

    private func processes(wanting theme: Theme) -> [pid_t] {
        let apps = NSWorkspace.shared.runningApplications.map(\.processIdentifier)
            .filter { $0 > 0 && wanted[Self.key($0)] == theme }
        // Processes without a bundle are not always listed.
        let others = wanted.filter { $0.key.hasPrefix("pid ") && $0.value == theme }.compactMap { pid_t($0.key.dropFirst(4)) }
        return Array(Set(apps + others))
    }

    func systemChanged() { reapply(after: 0.5) }

    private func runningAppsChanged() {
        guard !wanted.isEmpty else { return }
        for key in wanted.keys where key.hasPrefix("pid ") {
            if let pid = pid_t(key.dropFirst(4)), kill(pid, 0) != 0 { wanted[key] = nil }
        }
        // A chosen app was reopened: give it a moment to start.
        if !switched.isSuperset(of: processes(wanting: systemTheme.opposite)) { reapply(after: 1) }
    }

    private func reapply(after delay: TimeInterval) {
        guard !wanted.isEmpty else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            MainActor.assumeIsolated { self?.apply() }
        }
    }

    private func apply() {
        guard let system else { return }
        again = true
        guard !applying else { return }
        applying = true
        Task {
            while again {
                again = false
                await run(system)
            }
            applying = false
        }
    }

    private func run(_ system: SystemTheme) async {
        let real = system.current
        // Every announcement resets all apps, so all the chosen ones go through together.
        let pids = processes(wanting: real.opposite)
        switched = Set(pids)
        guard !pids.isEmpty else { return system.announce() }

        // If DuoLight died right here the apps would stay frozen: a separate process wakes them anyway.
        guard wakeLater(pids) else { return }
        pids.forEach { kill($0, SIGSTOP) }
        system.announce()
        try? await Task.sleep(for: Self.settle)

        let unchanged = system.current == real
        if unchanged { system.setQuietly(real.opposite) } else { again = true }
        pids.forEach { kill($0, SIGCONT) }
        guard unchanged else { return }
        try? await Task.sleep(for: Self.settle)
        system.setQuietly(real)
    }

    private func wakeLater(_ pids: [pid_t]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "sleep 2; kill -CONT \"$@\"", "sh"] + pids.map(String.init)
        process.standardError = FileHandle.nullDevice
        return (try? process.run()) != nil
    }
}
