import AppKit
import DuoLightCore
import ServiceManagement
import WidgetKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let controller = Controller()
    private lazy var tap = EventTap(for: controller.gesture) { [controller] in controller.handle($0) }
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var state = NSMenuItem(), grant = NSMenuItem(), background = NSMenuItem()

    private lazy var settings = SettingsModel(shortcuts: controller.gesture.shortcuts)
    private let about = AboutModel()
    private lazy var settingsWindow = ContentWindow(SettingsView(model: settings))
    private lazy var helpWindow = ContentWindow(HelpView(model: settings))
    private lazy var aboutWindow = ContentWindow(AboutView(model: about))
    private var commands: Commands?

    /// Background = opens at login.
    private var inBackground: Bool {
        get { UserDefaults.standard.bool(forKey: "background") && SMAppService.mainApp.status == .enabled }
        set { UserDefaults.standard.set(newValue, forKey: "background") }
    }

    private var inMenuBar: Bool {
        get { UserDefaults.standard.object(forKey: "showInMenuBar") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: "showInMenuBar")
            item.isVisible = newValue
            redrawControl("menubar")
        }
    }

    /// Opening DuoLight again shows the settings: the way in when there is no icon.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        controller.gesture.shortcuts = .load()
        item.button?.image = Lamp.image()
        item.isVisible = inMenuBar
        connectSettings()
        buildMenus()
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { ContentWindow.hideFromDockIfLast() }
        }

        if !AXIsProcessTrusted() {
            showSettings()
            _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        }
        startTap()
        commands = Commands(["background-on": { [weak self] in self?.setBackground(true) },
                             "background-off": { [weak self] in self?.setBackground(false) },
                             "menubar-on": { [weak self] in self?.inMenuBar = true },
                             "menubar-off": { [weak self] in self?.inMenuBar = false }])
    }

    private func connectSettings() {
        settings.onShortcuts = { [weak self] in
            self?.controller.gesture.shortcuts = $0
            $0.save()
        }
        settings.onBackground = { [weak self] in self?.setBackground($0) }
        settings.onMenuBar = { [weak self] in self?.inMenuBar = $0 }
        settings.onLanguage = { [weak self] in self?.setLanguage($0) }
        settings.onPermission = { [weak self] in self?.openAccessibility() }
        settings.onHelp = { [weak self] in self?.showHelp() }
        settings.refresh = { [weak self] in self?.refreshSettings() }
    }

    /// Writes only what changed, so that nothing is redrawn for no reason.
    private func refreshSettings() {
        if settings.isSupported != controller.themes.isSupported { settings.isSupported = controller.themes.isSupported }
        if settings.hasPermission != tap.isRunning { settings.hasPermission = tap.isRunning }
        if settings.inBackground != inBackground { settings.inBackground = inBackground }
        if settings.inMenuBar != inMenuBar { settings.inMenuBar = inMenuBar }
    }

    /// Takes effect at once, without reopening DuoLight.
    private func setLanguage(_ code: String?) {
        Language.chosen = code
        settings.language = code
        about.language = Language.current
        settingsWindow.window.title = L("DuoLight Settings")
        helpWindow.window.title = L("DuoLight Help")
        aboutWindow.window.title = L("About DuoLight")
        buildMenus()
    }

    private func buildMenus() {
        MainMenu.install(target: self, about: #selector(showAbout), updates: #selector(checkForUpdates),
                         settings: #selector(showSettings), reset: #selector(reset), help: #selector(showHelp))
        let menu = NSMenu()
        menu.delegate = self
        menu.userInterfaceLayoutDirection = Language.isRightToLeft ? .rightToLeft : .leftToRight
        func add(_ title: String, _ action: Selector?, key: String = "") -> NSMenuItem {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            item.target = self
            return item
        }
        add("DuoLight", nil).image = Lamp.image()
        state = add("", nil)
        grant = add(L("Open Accessibility Settings…"), #selector(openAccessibility))
        menu.addItem(.separator())
        _ = add(L("All Apps Match System"), #selector(reset))
        menu.addItem(.separator())
        _ = add(L("Settings…"), #selector(showSettings), key: ",")
        background = add(L("Open at Login"), #selector(toggleBackground))
        menu.addItem(.separator())
        _ = add(L("About DuoLight"), #selector(showAbout))
        _ = add(L("DuoLight Help"), #selector(showHelp))
        menu.addItem(withTitle: L("Quit DuoLight"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
    }

    /// Retries until Accessibility is granted, so no restart is needed.
    private func startTap() {
        if AXIsProcessTrusted(), tap.start() { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            MainActor.assumeIsolated { self?.startTap() }
        }
    }

    /// Leave no app behind with a forced theme, and never quit halfway through a switch.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        controller.themes.reset()
        Task {
            while controller.themes.isBusy { try? await Task.sleep(for: .milliseconds(50)) }
            try? await Task.sleep(for: .milliseconds(100))
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    func menuWillOpen(_ menu: NSMenu) {
        grant.isHidden = tap.isRunning
        background.state = inBackground ? .on : .off
        if !controller.themes.isSupported { state.title = L("Not supported by this version of macOS") }
        else if tap.isRunning { state.title = L("Drag a window + \(controller.gesture.shortcuts.toolbar.label) or \(controller.gesture.shortcuts.toggle.label)") }
        else { state.title = L("Accessibility permission needed") }
    }

    @objc private func toggleBackground() { setBackground(!inBackground) }

    private func setBackground(_ on: Bool) {
        let service = SMAppService.mainApp
        do {
            if on, service.status != .enabled { try service.register() }
            if !on, service.status != .notRegistered { try service.unregister() }
            inBackground = on
            // macOS may want the user to allow it by hand.
            if on, service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch {
            NSApp.activate()
            NSAlert(error: error).runModal()
        }
        redrawControl("background")
    }

    /// Keeps the Control Center switches in step.
    private func redrawControl(_ name: String) {
        if #available(macOS 26, *) { ControlCenter.shared.reloadControls(ofKind: "local.duolight.app.\(name)") }
    }

    @objc private func reset() { controller.themes.reset() }
    @objc private func showSettings() {
        refreshSettings()
        settingsWindow.show(title: L("DuoLight Settings"))
    }
    @objc private func showHelp() { helpWindow.show(title: L("DuoLight Help")) }
    @objc private func showAbout() {
        about.check()
        aboutWindow.show(title: L("About DuoLight"))
    }
    @objc private func checkForUpdates() { showAbout() }
    @objc private func openAccessibility() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
