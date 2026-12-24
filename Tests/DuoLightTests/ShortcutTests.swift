import AppKit
import Testing
@testable import DuoLightCore

struct ShortcutTests {
    let custom = Shortcuts(toolbar: Shortcut(key: Key(code: 2, modifiers: .option), keyName: "D", presses: 1),
                           toggle: Shortcut(key: Key(code: 97), keyName: "F6", presses: 2))

    @Test func capsLockIsIgnored() {
        #expect(Key(code: 2, modifiers: [.option, .capsLock]) == Key(code: 2, modifiers: .option))
    }

    @Test func labels() {
        // Without the invisible marks that keep them in order inside Hebrew text.
        func plain(_ text: String) -> String { text.filter { !"\u{2066}\u{2067}\u{2069}".contains($0) } }
        #expect(plain(custom.toolbar.label) == "⌥D ×1")
        #expect(plain(custom.toggle.label) == "F6 ×2")
    }

    @Test func theTwoShortcutsMustDiffer() {
        var same = Shortcuts.standard
        #expect(same.isValid)
        same.toggle.presses = same.toolbar.presses
        #expect(!same.isValid)
        same.toggle.presses = 4
        #expect(!same.isValid)
    }

    @Test func savedAndLoaded() throws {
        let name = "local.duolight.tests.\(UUID().uuidString)"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        #expect(Shortcuts.load(from: store) == .standard)
        custom.save(to: store)
        #expect(Shortcuts.load(from: store) == custom)
        Shortcuts(toolbar: custom.toggle, toggle: custom.toggle).save(to: store)
        #expect(Shortcuts.load(from: store) == .standard, "two identical shortcuts are refused")
        store.set(Data("nonsense".utf8), forKey: "shortcuts")
        #expect(Shortcuts.load(from: store) == .standard)
    }
}
