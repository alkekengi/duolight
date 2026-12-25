import AppKit
import Testing
@testable import DuoLightCore

/// What DuoLight remembers, with a pretend Mac: nothing real changes.
@MainActor
struct ThemeSwitcherTests {
    @MainActor final class Mac {
        var theme = Theme.light
        var quiet: [Theme] = []
        var system: SystemTheme {
            SystemTheme(read: { self.theme }, setQuietly: { self.quiet.append($0) }, change: { self.theme = $0 }, announce: {})
        }
    }

    let mac = Mac()
    let themes: ThemeSwitcher
    let app: Process

    init() throws {
        themes = ThemeSwitcher(system: mac.system)
        app = Process()
        app.executableURL = URL(fileURLWithPath: "/bin/sleep")
        app.arguments = ["20"]
        try app.run()
    }

    private var pid: pid_t { app.processIdentifier }
    private func done() async throws { while themes.isBusy { try await Task.sleep(for: .milliseconds(20)) } }
    private func sunset() async throws {
        mac.theme = mac.theme.opposite
        mac.quiet = []
        themes.systemChanged()
        try await Task.sleep(for: .milliseconds(700))
        try await done()
    }

    @Test func lightStaysLightAtSunset() async throws {
        defer { app.terminate() }
        themes.set(.light, for: pid)
        try await done()
        #expect(mac.quiet.isEmpty, "it is light already")
        try await sunset()
        #expect(themes.theme(of: pid) == .light)
        // More than once if a program opens or closes on this Mac meanwhile: DuoLight then checks its apps again.
        let times = mac.quiet.count / 2
        #expect(times > 0 && mac.quiet == Array(repeating: [.light, .dark], count: times).flatMap { $0 }, "shown light to the app, then dark again")
    }

    @Test func automaticFollowsTheMac() async throws {
        defer { app.terminate() }
        themes.set(.light, for: pid)
        themes.set(nil, for: pid)
        try await done()
        try await sunset()
        #expect(themes.theme(of: pid) == .dark && themes.choice(for: pid) == nil)
        #expect(mac.quiet.isEmpty)
    }

    @Test func switchingBackFollowsTheMac() async throws {
        defer { app.terminate() }
        themes.toggle(pid)
        #expect(themes.choice(for: pid) == .dark)
        themes.toggle(pid)
        #expect(themes.choice(for: pid) == nil)
        try await done()
    }
}
