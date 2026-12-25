<div align="center">

<img src="docs/brand/icon.svg" width="112" alt="DuoLight icon: a chubby table lamp, switched on">

# DuoLight

**Dark mode for one app, light mode for the rest.**

[![Tests](https://img.shields.io/github/actions/workflow/status/alkekengi/duolight/ci.yml?branch=main&label=tests&style=flat-square&labelColor=1F1A55)](https://github.com/alkekengi/duolight/actions/workflows/ci.yml)
[![Downloads](https://img.shields.io/github/downloads/alkekengi/duolight/total?label=downloads&color=453CA0&style=flat-square&labelColor=1F1A55)](https://github.com/alkekengi/duolight/releases)
[![License: Apache 2.0](https://img.shields.io/badge/license-Apache_2.0-453CA0?style=flat-square&labelColor=1F1A55)](LICENSE)

[Install](#install) · [Use it](#use-it) · [How it works](#how-it-works) · [Contribute](CONTRIBUTING.md)

<img src="docs/hero.svg" width="820" alt="Two light windows. One is dragged, Space is pressed three times, and only that window turns dark.">

</div>

macOS has one appearance for everything. With DuoLight you drag a window, tap the space bar three times,
and that app alone turns dark, or light.

- **It is real dark mode.** The app uses its own dark design: nothing is inverted or tinted.
- **It is live.** Nothing is reopened, and your work stays where it is.
- **It stays out of the way.** A lamp in the menu bar, or not even that.
- **It speaks your language.** English, Italian, French, German, Russian, Hebrew, Croatian and Neapolitan.

## Install

You need macOS 14 or later and a Mac with Apple silicon. With [Homebrew](https://brew.sh):

```bash
brew tap alkekengi/duolight https://github.com/alkekengi/duolight
brew install --cask alkekengi/duolight/duolight
```

Or download the zip from [Releases](https://github.com/alkekengi/duolight/releases) and move DuoLight to Applications.

The first time:

1. Open DuoLight. macOS blocks it, because it is not notarized by Apple: close the message, without moving DuoLight to the Trash.
2. In **System Settings → Privacy & Security**, choose **Open Anyway**.
3. In the same place, turn on DuoLight under **Accessibility**. It needs this to notice the shortcut while you drag.

If you prefer the Terminal, this command replaces the first two steps. macOS marks what you download as in quarantine,
and this removes the mark from DuoLight only. It also skips the check by macOS, so use it only if you downloaded DuoLight from here:

```bash
xattr -dr com.apple.quarantine /Applications/DuoLight.app
```

<details>
<summary><b>Build it yourself</b></summary>

You need the Xcode Command Line Tools (`xcode-select --install`), or Xcode if you also want the Control Center buttons.

```bash
git clone https://github.com/alkekengi/duolight.git
cd duolight
./install.sh
```

The script builds DuoLight, puts it in Applications and opens it. An app you build yourself is not blocked,
so you only need to turn on Accessibility. On an Intel Mac this is the only way, and nobody has tested it yet.
</details>

<details>
<summary><b>Update</b></summary>

**About DuoLight** tells you when there is a new version. With Homebrew, run `brew upgrade --cask duolight`.

DuoLight has no Apple certificate, so to macOS each version is a new app and needs the permission again.
Remove the old DuoLight from the Accessibility list with the minus button, then turn on the new one.
</details>

<details>
<summary><b>Uninstall</b></summary>

Turn off **Open at Login**, then run `brew uninstall --cask duolight`, or quit DuoLight and move it to the Trash.
To remove its settings and permission too:

```bash
defaults delete local.duolight.app
tccutil reset Accessibility local.duolight.app
```
</details>

## Use it

Start dragging a window and, **with the mouse button still down**:

| Press | What happens |
|---|---|
| **Space** three times, quickly | The app switches between light and dark. Do it again to go back. |
| **Space** once | A small panel appears over the window. Let go of the mouse and choose **Light**, **Dark** or **Auto**. |

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/panel-dark.png">
  <img src="docs/panel-light.png" width="299" alt="The panel: a lamp, the name of the app, Light, Dark and Auto">
</picture>

When you are not dragging a window, the space bar just types spaces.

To undo everything, choose **All Apps Match System** from the lamp in the menu bar.

### Settings

Pick your own shortcuts, with any key and ⌃ ⌥ ⇧ ⌘, and your language.
If you hide the menu bar icon, open DuoLight again to get back here.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/settings-dark.png">
  <img src="docs/settings-light.png" width="520" alt="DuoLight settings: shortcuts, login, menu bar, language and permission">
</picture>

### Control Center

On macOS 26, click **Edit Controls** in Control Center and search for DuoLight. There are buttons to switch the app
in front, switch the whole Mac, reset every app, open DuoLight at login and show its icon.

## Good to know

- The whole app changes, not a single window.
- An app with its own light or dark setting ignores DuoLight. Set it to automatic, or to follow the system.
- Your choices last until you quit DuoLight, log out or restart. Then every app goes back to the system appearance.
- **Light** and **Dark** in the panel stay even when the Mac changes, for example at sunset. **Auto** follows the Mac again,
  and so does going back with three presses.
- If an app ends up with the wrong appearance, **All Apps Match System** puts it right. It can happen to one
  that opens, or is stuck, at the very moment of a switch.
- So far it has only been tested on macOS 26.
- It relies on private parts of macOS. It cannot be on the App Store, and a macOS update may break it.
  If that happens, look at the [open issues](https://github.com/alkekengi/duolight/issues) first: a fix may take time, or may not be possible.

## Privacy

DuoLight collects nothing, and **it cannot see what you type**. At rest macOS sends it only mouse clicks.
It starts to listen to the keyboard when a window follows the mouse, to notice your shortcut, and stops when you drop the window.
If you are still holding the shortcut key it waits for that, two seconds at most. Nothing is stored or sent.

You can check it in [`EventTap.swift`](Sources/DuoLightCore/EventTap.swift), and [these tests](Tests/DuoLightTests/EventTapTests.swift) keep it that way.
The Accessibility permission would allow more, but no smaller one lets an app keep its shortcut from being typed.

It goes online only when you open **About DuoLight**, to ask GitHub for the latest version.

## How it works

Apps do not need to be reopened when the Mac goes dark: they read the appearance again when macOS announces a change.
DuoLight uses that announcement, in about half a second:

1. It pauses the chosen app and sends the announcement. All the others read the real appearance, so nothing changes for them.
2. It sets the opposite appearance without announcing it, and wakes the app, which is the only one to read it.
3. It puts the real appearance back, again without announcing it.

When the system itself changes, for example at sunset, DuoLight does this again for the apps you chose.
The code is in [`ThemeSwitcher.swift`](Sources/DuoLightCore/ThemeSwitcher.swift).

**Before DuoLight** there was [Gray](https://github.com/zenangst/Gray), by Christoffer Winterkvist, which also gives each app its own appearance.
Gray restarts the app to change it, and the choice stays. DuoLight changes it while you use the app, until you quit DuoLight.
The two projects are not related.

## Contribute

Translations, bug reports and code are all welcome: start from [CONTRIBUTING.md](CONTRIBUTING.md).
Writing about DuoLight? The icon, the colours and the words are in [BRANDING.md](BRANDING.md).

## License

[Apache 2.0](LICENSE)
