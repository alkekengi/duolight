import AppIntents
import AppKit
import SwiftUI
import WidgetKit

// Control Center buttons. The extension is sandboxed and does nothing by itself:
// it sends a command to the app, opening it first if needed.
// Names must match the ones DuoLight listens to.

private let appID = "local.duolight.app"

private func send(_ command: String) async throws {
    if NSRunningApplication.runningApplications(withBundleIdentifier: appID).isEmpty {
        // DuoLight.app/Contents/PlugIns/DuoLightControls.appex
        let app = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        _ = try await NSWorkspace.shared.openApplication(at: app, configuration: configuration)
        try await Task.sleep(for: .seconds(1))
    }
    DistributedNotificationCenter.default().postNotificationName(
        .init("\(appID).\(command)"), object: nil, userInfo: nil, deliverImmediately: true)
}

/// Written by the app, readable here thanks to an entitlement.
private func isInBackground() -> Bool { preference("background") ?? false }
private func isInMenuBar() -> Bool { preference("showInMenuBar") ?? true }

private func preference(_ key: String) -> Bool? {
    CFPreferencesAppSynchronize(appID as CFString)
    return CFPreferencesCopyAppValue(key as CFString, appID as CFString) as? Bool
}

/// A switch is redrawn right after its action: wait for the app to answer.
private func wait(until done: () -> Bool) async throws {
    for _ in 0..<30 where !done() { try await Task.sleep(for: .milliseconds(100)) }
}

struct SwitchFrontApp: AppIntent {
    static let title: LocalizedStringResource = "Switch App Appearance"
    static let description = IntentDescription("Switches the app in front between light and dark.")
    func perform() async throws -> some IntentResult {
        try await send("switch-front")
        return .result()
    }
}

struct SwitchSystem: AppIntent {
    static let title: LocalizedStringResource = "Switch System Appearance"
    static let description = IntentDescription("Switches the whole Mac between light and dark.")
    func perform() async throws -> some IntentResult {
        try await send("switch-system")
        return .result()
    }
}

struct ResetAllApps: AppIntent {
    static let title: LocalizedStringResource = "All Apps Match System"
    func perform() async throws -> some IntentResult {
        try await send("reset")
        return .result()
    }
}

struct KeepInBackground: SetValueIntent {
    static let title: LocalizedStringResource = "Open at Login"
    static let description = IntentDescription("Opens DuoLight when you log in.")
    @Parameter(title: "On") var value: Bool

    func perform() async throws -> some IntentResult {
        try await send(value ? "background-on" : "background-off")
        try await wait { isInBackground() == value }
        return .result()
    }
}

struct ShowInMenuBar: SetValueIntent {
    static let title: LocalizedStringResource = "Show in Menu Bar"
    static let description = IntentDescription("Shows or hides the DuoLight icon in the menu bar.")
    @Parameter(title: "On") var value: Bool

    func perform() async throws -> some IntentResult {
        try await send(value ? "menubar-on" : "menubar-off")
        try await wait { isInMenuBar() == value }
        return .result()
    }
}

// Each button has its own symbol: at the smallest size Control Center shows no names.
struct SwitchFrontAppControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "local.duolight.app.switch-front") {
            ControlWidgetButton(action: SwitchFrontApp()) { Label("Switch App Appearance", image: "duolight") }
        }
        .displayName("Switch App Appearance")
        .description("Switches the app in front between light and dark.")
    }
}

struct SwitchSystemControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "local.duolight.app.switch-system") {
            ControlWidgetButton(action: SwitchSystem()) { Label("Switch System Appearance", systemImage: "circle.lefthalf.filled") }
        }
        .displayName("Switch System Appearance")
        .description("Switches the whole Mac between light and dark.")
    }
}

struct ResetAllAppsControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "local.duolight.app.reset") {
            ControlWidgetButton(action: ResetAllApps()) { Label("Match System", systemImage: "arrow.counterclockwise") }
        }
        .displayName("All Apps Match System")
        .description("Puts all apps back to the system appearance.")
    }
}

struct KeepInBackgroundControl: ControlWidget {
    struct Provider: ControlValueProvider {
        let previewValue = true
        func currentValue() async throws -> Bool { isInBackground() }
    }

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "local.duolight.app.background", provider: Provider()) { isOn in
            ControlWidgetToggle("Open at Login", isOn: isOn, action: KeepInBackground()) { isOn in
                Label(isOn ? "On" : "Off", systemImage: "door.left.hand.open")
            }
        }
        .displayName("Open at Login")
        .description("Opens DuoLight when you log in.")
    }
}

struct ShowInMenuBarControl: ControlWidget {
    struct Provider: ControlValueProvider {
        let previewValue = true
        func currentValue() async throws -> Bool { isInMenuBar() }
    }

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "local.duolight.app.menubar", provider: Provider()) { isOn in
            ControlWidgetToggle("Show in Menu Bar", isOn: isOn, action: ShowInMenuBar()) { isOn in
                Label(isOn ? "On" : "Off", systemImage: "menubar.rectangle")
            }
        }
        .displayName("Show in Menu Bar")
        .description("Shows or hides the DuoLight icon in the menu bar.")
    }
}

@main
struct DuoLightControls: WidgetBundle {
    var body: some Widget {
        SwitchFrontAppControl()
        SwitchSystemControl()
        ResetAllAppsControl()
        KeepInBackgroundControl()
        ShowInMenuBarControl()
    }
}
