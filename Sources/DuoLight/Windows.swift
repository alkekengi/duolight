import AppKit
import DuoLightCore
import SwiftUI

/// A small window with SwiftUI content, sized to fit it.
@MainActor
final class ContentWindow {
    let window: NSWindow

    init(_ content: some View) {
        let host = NSHostingController(rootView: AnyView(content))
        host.sizingOptions = .preferredContentSize
        window = NSWindow(contentViewController: host)
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
    }

    /// DuoLight has no Dock icon, except while one of its windows is open:
    /// only then can it have a menu bar, ⌘, ⌘W ⌘Q and Help.
    func show(title: String) {
        window.title = title
        if !window.isVisible {
            window.layoutIfNeeded()
            window.center()
        }
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    /// Call when any window closes.
    static func hideFromDockIfLast() {
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                let open = NSApp.windows.contains { $0.styleMask.contains(.titled) && ($0.isVisible || $0.isMiniaturized) }
                if !open { NSApp.setActivationPolicy(.accessory) }
            }
        }
    }
}

extension View {
    /// Text and layout in DuoLight's language, which may not be the system's.
    func inCurrentLanguage() -> some View {
        environment(\.layoutDirection, Language.isRightToLeft ? .rightToLeft : .leftToRight)
            .environment(\.locale, Locale(identifier: Language.current))
            .id(Language.current)
    }
}
