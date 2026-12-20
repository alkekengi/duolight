import AppKit
import DuoLightCore

/// The standard menus. They show up, with their shortcuts, while a DuoLight window is open.
@MainActor
enum MainMenu {
    static func install(target: AnyObject, about: Selector, updates: Selector, settings: Selector, reset: Selector, help: Selector) {
        let app = NSMenu()
        app.addItem(withTitle: L("About DuoLight"), action: about, keyEquivalent: "").target = target
        app.addItem(withTitle: L("Check for Updates…"), action: updates, keyEquivalent: "").target = target
        app.addItem(.separator())
        app.addItem(withTitle: L("Settings…"), action: settings, keyEquivalent: ",").target = target
        app.addItem(withTitle: L("All Apps Match System"), action: reset, keyEquivalent: "").target = target
        app.addItem(.separator())
        app.addItem(withTitle: L("Hide DuoLight"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: L("Hide Others"), action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
            .keyEquivalentModifierMask = [.command, .option]
        app.addItem(withTitle: L("Show All"), action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: L("Quit DuoLight"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let window = NSMenu(title: L("Window"))
        window.addItem(withTitle: L("Close"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        window.addItem(withTitle: L("Minimize"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        window.addItem(.separator())
        window.addItem(withTitle: L("Bring All to Front"), action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")

        let helpMenu = NSMenu(title: L("Help"))
        helpMenu.addItem(withTitle: L("DuoLight Help"), action: help, keyEquivalent: "?").target = target

        let main = NSMenu()
        for menu in [app, window, helpMenu] {
            let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
            item.submenu = menu
            menu.userInterfaceLayoutDirection = Language.isRightToLeft ? .rightToLeft : .leftToRight
            main.addItem(item)
        }
        NSApp.mainMenu = main
        NSApp.windowsMenu = window
        NSApp.helpMenu = helpMenu
    }
}
