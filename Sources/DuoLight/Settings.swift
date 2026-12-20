import AppKit
import DuoLightCore
import SwiftUI

/// What the settings window shows and changes. Every change applies at once.
@MainActor @Observable
final class SettingsModel {
    var shortcuts: Shortcuts
    var isSupported = true
    var hasPermission = false
    var inBackground = false
    var inMenuBar = true
    var language = Language.chosen
    private(set) var recording: WritableKeyPath<Shortcuts, Shortcut>?
    private(set) var conflict = false

    @ObservationIgnored var onShortcuts: (Shortcuts) -> Void = { _ in }
    @ObservationIgnored var onBackground: (Bool) -> Void = { _ in }
    @ObservationIgnored var onMenuBar: (Bool) -> Void = { _ in }
    @ObservationIgnored var onLanguage: (String?) -> Void = { _ in }
    @ObservationIgnored var onPermission: () -> Void = {}
    @ObservationIgnored var onHelp: () -> Void = {}
    /// Permission and switches can change elsewhere while the window is open.
    @ObservationIgnored var refresh: () -> Void = {}
    @ObservationIgnored private var monitor: Any?

    init(shortcuts: Shortcuts) { self.shortcuts = shortcuts }

    func apply(_ new: Shortcuts) {
        conflict = !new.isValid
        guard new.isValid else { return }
        shortcuts = new
        onShortcuts(new)
    }

    func record(_ which: WritableKeyPath<Shortcuts, Shortcut>) {
        let again = recording == which
        stopRecording()
        guard !again else { return }
        recording = which
        conflict = false
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            MainActor.assumeIsolated { self?.recorded(event) }
            return nil
        }
    }

    func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = nil
    }

    private func recorded(_ event: NSEvent) {
        guard let which = recording, !event.isARepeat else { return }
        stopRecording()
        let key = Key(code: event.keyCode, modifiers: event.modifierFlags)
        guard key != Key(code: 53) else { return }
        var new = shortcuts
        new[keyPath: which].key = key
        new[keyPath: which].keyName = (event.characters(byApplyingModifiers: []) ?? "").uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        apply(new)
    }
}

struct SettingsView: View {
    @Bindable var model: SettingsModel

    var body: some View {
        // Read here so that everything is redrawn in the new language.
        let language = model.language
        Form {
            Section {
                row(L("Show the panel"), \.toolbar)
                row(L("Switch between light and dark"), \.toggle)
            } header: {
                Text(L("While dragging a window"))
            } footer: {
                hint.font(.callout).frame(maxWidth: .infinity, alignment: .leading)
            }

            Section(L("General")) {
                Toggle(isOn: Binding { model.inBackground } set: { model.onBackground($0); model.refresh() }) {
                    Text(L("Open at Login"))
                }
                Toggle(isOn: Binding { model.inMenuBar } set: { model.onMenuBar($0); model.refresh() }) {
                    Text(L("Show in Menu Bar"))
                    Text(L("When the icon is hidden, open DuoLight again to come back here."))
                }
                Picker(L("Language"), selection: Binding { language } set: { model.onLanguage($0) }) {
                    Text(L("System Language")).tag(String?.none)
                    Divider()
                    ForEach(Language.supported.sorted { Language.name($0) < Language.name($1) }, id: \.self) {
                        Text(Language.name($0)).tag(Optional($0))
                    }
                }
            }

            Section {
                LabeledContent {
                    if !model.hasPermission { Button(L("Open System Settings…"), action: model.onPermission) }
                } label: {
                    Label(model.hasPermission ? L("Accessibility permission granted") : L("Accessibility permission needed"),
                          systemImage: model.hasPermission ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(model.hasPermission ? .green : .red)
                    Text(L("Lets DuoLight notice the shortcut while you drag."))
                    if !model.hasPermission { Text(L("If DuoLight is already on there, or you have just updated it, remove it from the list with the minus button, then quit it and open it again.")) }
                }
                if !model.isSupported {
                    Label(L("Not supported by this version of macOS"), systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red)
                }
            } header: {
                Text(L("Accessibility"))
            } footer: {
                HStack {
                    Spacer()
                    HelpLink(action: model.onHelp)
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 600)
        .inCurrentLanguage()
        .task {
            while !Task.isCancelled {
                model.refresh()
                try? await Task.sleep(for: .seconds(1))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in model.stopRecording() }
    }

    private func row(_ title: String, _ which: WritableKeyPath<Shortcuts, Shortcut> & Sendable) -> some View {
        // Not LabeledContent: it moves the controls below longer titles.
        HStack {
            Text(title).fixedSize()
            Spacer()
            Button { model.record(which) } label: {
                Text(model.recording == which ? L("Press a key…") : model.shortcuts[keyPath: which].keyLabel)
                    .frame(width: 120)
            }
            Picker(L("Number of presses"), selection: Binding { model.shortcuts[keyPath: which].presses } set: {
                var new = model.shortcuts
                new[keyPath: which].presses = $0
                model.apply(new)
            }) {
                ForEach(1...3, id: \.self) { Text(Shortcut.times($0)).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }

    private var hint: Text {
        if model.conflict { return Text(L("The two shortcuts must be different. Change the key or the number of presses.")).foregroundStyle(.red) }
        if model.recording != nil { return Text(L("Press a key, with or without ⌃ ⌥ ⇧ ⌘. Esc cancels.")).foregroundStyle(.secondary) }
        return Text(L("Click a key to change it.")).foregroundStyle(.secondary)
    }
}
