import AppKit

/// Commands from the Control Center buttons (see Controls/Sources).
/// They carry no data, and at worst another program could switch a theme or the background mode.
@MainActor
public final class Commands {
    public static let appPrefix = "local.duolight.app"
    private var observers: [NSObjectProtocol] = []

    public init(prefix: String = appPrefix, _ actions: [String: @MainActor () -> Void]) {
        for (name, action) in actions {
            observers.append(DistributedNotificationCenter.default().addObserver(
                forName: .init("\(prefix).\(name)"), object: nil, queue: .main
            ) { _ in MainActor.assumeIsolated { action() } })
        }
    }
}
