import AppKit
import DuoLightCore
import SwiftUI

@MainActor @Observable
final class AboutModel {
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    var status = UpdateStatus.checking
    /// Changes with the language, to redraw.
    var language = Language.current

    func check() {
        status = .checking
        Task { status = await UpdateStatus.check(installed: Self.version) }
    }
}

struct AboutView: View {
    let model: AboutModel
    private static let page = URL(string: "https://github.com/alkekengi/duolight")!

    var body: some View {
        let _ = model.language
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 112, height: 112)
                .accessibilityHidden(true)
            Text(verbatim: "DuoLight").font(.title.bold())
            Text(L("Version \(AboutModel.version)")).foregroundStyle(.secondary).textSelection(.enabled)
            status.frame(minHeight: 24).padding(.vertical, 4)
            Link(destination: Self.page) { Text(verbatim: "github.com/alkekengi/duolight") }
                .environment(\.layoutDirection, .leftToRight)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
        .padding(.top, 12)
        .padding(.bottom, 28)
        .frame(width: 320)
        .inCurrentLanguage()
    }

    @ViewBuilder private var status: some View {
        switch model.status {
        case .checking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L("Checking for updates…")).foregroundStyle(.secondary)
            }
        case .latest:
            Label(L("Latest"), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        case .available(let version):
            VStack {
                Text(L("Version \(version.trimmingCharacters(in: ["v", "V"])) is available"))
                Link(L("Download"), destination: Self.page.appending(path: "releases/latest")).buttonStyle(.borderedProminent)
            }
        case .noReleases:
            Text(L("No releases published yet")).foregroundStyle(.secondary)
        case .failed:
            VStack {
                Text(L("Couldn’t check for updates")).foregroundStyle(.secondary)
                Button(L("Try Again"), action: model.check).controlSize(.small)
            }
        }
    }
}
