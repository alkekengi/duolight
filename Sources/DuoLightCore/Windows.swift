import AppKit

/// A window on screen. `bounds` has its origin at the top left, like CGEvent locations.
/// Reading id, pid, layer and bounds needs no Screen Recording permission.
public struct WindowInfo {
    public let id: CGWindowID
    public let pid: pid_t
    public let layer: Int
    public let bounds: CGRect
    public let app: String

    init?(_ d: [String: Any]) {
        guard let id = d[kCGWindowNumber as String] as? NSNumber,
              let pid = d[kCGWindowOwnerPID as String] as? NSNumber,
              let layer = d[kCGWindowLayer as String] as? NSNumber,
              let raw = d[kCGWindowBounds as String] as? NSDictionary,
              let bounds = CGRect(dictionaryRepresentation: raw) else { return nil }
        self.id = id.uint32Value
        self.pid = pid.int32Value
        self.layer = layer.intValue
        self.bounds = bounds
        self.app = d[kCGWindowOwnerName as String] as? String ?? ""
    }
}

public enum Windows {
    /// Front to back.
    public static func onScreen() -> [WindowInfo] {
        parse(CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID))
    }

    public static func find(_ id: CGWindowID) -> WindowInfo? {
        var values: [UnsafeRawPointer?] = [UnsafeRawPointer(bitPattern: UInt(id))]
        return parse(CGWindowListCreateDescriptionFromArray(CFArrayCreate(nil, &values, 1, nil))).first
    }

    private static func parse(_ raw: CFArray?) -> [WindowInfo] {
        (raw as? [[String: Any]] ?? []).compactMap(WindowInfo.init)
    }

    /// Top-left origin (CGWindowList, CGEvent) to AppKit's bottom-left origin.
    /// Both are anchored to the primary screen, which is always `screens[0]`.
    public static func toAppKit(_ r: CGRect) -> NSRect {
        let height = NSScreen.screens.first?.frame.height ?? 0
        return NSRect(x: r.minX, y: height - r.maxY, width: r.width, height: r.height)
    }
}
