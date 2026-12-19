import AppKit

/// A key with its modifiers, such as ⌥D.
public struct Key: Codable, Equatable, Hashable, Sendable {
    public let code: UInt16
    public let modifiers: UInt
    public static let relevant: NSEvent.ModifierFlags = [.command, .control, .option, .shift]

    /// Ignores caps lock, fn and the like.
    public init(code: UInt16, modifiers: NSEvent.ModifierFlags = []) {
        self.code = code
        self.modifiers = modifiers.intersection(Self.relevant).rawValue
    }

    /// Looked up each time, so that it follows the system language.
    public var specialName: String? {
        let symbols: [UInt16: String] = [
            36: "↩", 76: "⌤", 48: "⇥", 51: "⌫", 117: "⌦", 53: "⎋", 123: "←", 124: "→", 125: "↓", 126: "↑",
            115: "↖", 119: "↘", 116: "⇞", 121: "⇟",
            122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8", 101: "F9", 109: "F10", 103: "F11", 111: "F12",
        ]
        return code == 49 ? L("Space") : symbols[code]
    }
}

/// A key pressed one, two or three times in a row while dragging a window.
public struct Shortcut: Codable, Equatable, Sendable {
    public var key: Key
    /// The character on the key. Keys without one are named by `Key.specialName`.
    public var keyName: String
    public var presses: Int

    public init(key: Key, keyName: String, presses: Int) {
        self.key = key
        self.keyName = keyName
        self.presses = presses
    }

    /// Left to right even inside Hebrew text, so that ⌥D and ×3 are not mirrored.
    private static func leftToRight(_ text: String) -> String { "\u{2066}\(text)\u{2069}" }
    public static func times(_ presses: Int) -> String { leftToRight("×\(presses)") }

    public var keyLabel: String {
        let flags = NSEvent.ModifierFlags(rawValue: key.modifiers)
        let symbols: [(NSEvent.ModifierFlags, String)] = [(.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
        return Self.leftToRight(symbols.filter { flags.contains($0.0) }.map(\.1).joined() + (key.specialName ?? (keyName.isEmpty ? L("Key \(Int(key.code))") : keyName)))
    }

    /// The key comes first in reading order, also inside a Hebrew sentence.
    public var label: String {
        (Language.isRightToLeft ? "\u{2067}" : "\u{2066}") + "\(keyLabel) \(Self.times(presses))\u{2069}"
    }
}

public struct Shortcuts: Codable, Equatable, Sendable {
    public var toolbar: Shortcut
    public var toggle: Shortcut

    public init(toolbar: Shortcut, toggle: Shortcut) {
        self.toolbar = toolbar
        self.toggle = toggle
    }

    public static let standard = Shortcuts(
        toolbar: Shortcut(key: Key(code: 49), keyName: "Space", presses: 1),
        toggle: Shortcut(key: Key(code: 49), keyName: "Space", presses: 3))

    /// The same key is fine, as long as the number of presses tells them apart.
    public var isValid: Bool {
        (toolbar.key != toggle.key || toolbar.presses != toggle.presses)
            && [toolbar, toggle].allSatisfy { (1...3).contains($0.presses) }
    }

    public static func load(from defaults: UserDefaults = .standard) -> Shortcuts {
        guard let data = defaults.data(forKey: "shortcuts"),
              let saved = try? JSONDecoder().decode(Shortcuts.self, from: data), saved.isValid else { return .standard }
        return saved
    }

    public func save(to defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: "shortcuts")
    }
}
