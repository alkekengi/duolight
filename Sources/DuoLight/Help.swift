import DuoLightCore
import SwiftUI

/// One page of help, written with the shortcuts currently in use.
struct HelpView: View {
    let model: SettingsModel

    var body: some View {
        let _ = model.language
        let toolbar = model.shortcuts.toolbar.label, toggle = model.shortcuts.toggle.label
        VStack(alignment: .leading, spacing: 16) {
            section(L("How it works"),
                    L("Drag a window and, while still holding the mouse button, press \(toolbar) to show the panel or \(toggle) to switch between light and dark right away. Only that app changes; the others keep the system appearance."))
            section(L("If the shortcut does nothing"),
                    L("Make sure DuoLight is turned on in System Settings → Privacy & Security → Accessibility. The window must have moved a little before you press the key.")
                        + " " + L("If DuoLight is already on there, or you have just updated it, remove it from the list with the minus button, then quit it and open it again."))
            section(L("If an app does not change"),
                    L("Some apps have an appearance setting of their own. In that app, choose the automatic or system option."))
            section(L("If the wrong app changes"),
                    L("Choose “All Apps Match System” from the DuoLight menu. This also clears the appearances you have chosen."))
            section(L("How long it lasts"),
                    L("Light and Dark in the panel stay even when the Mac changes, for example at sunset. Auto follows the Mac again. When you quit DuoLight or restart the Mac, all apps go back to the system appearance."))
        }
        .padding(24)
        .frame(width: 460, alignment: .leading)
        .inCurrentLanguage()
    }

    private func section(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            Text(text).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
        }
    }
}
