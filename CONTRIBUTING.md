# Contributing to DuoLight

Thank you for being here. You do not need to write code to help: a better translation or a clear bug report is worth just as much.

One person makes DuoLight in their spare time. Replies can take a while, and some good ideas will be turned down to keep it small.
Be kind: comments that attack people are removed.

## Report a bug

[Open an issue](https://github.com/alkekengi/duolight/issues/new/choose). The form asks for:

- the versions of macOS and DuoLight (menu bar lamp → **About DuoLight**)
- the app you were switching, and whether it has a light or dark setting of its own
- what you did, what you expected and what happened
- whether **All Apps Match System** puts it right

Screenshots help. Check that they show nothing private.

## Improve a translation

Each language is one file, `Resources/<language>.lproj/Localizable.strings`. On the left is the English text, which must not change.
On the right is the translation:

```
"Show the panel" = "Mostra il pannello";
```

- **Use the words macOS uses** in your language for menus, settings and permissions. In Italian, for example, it is *aspetto*, not *tema*.
- **Keep the placeholders.** `%@` and `%lld` become a name or a number.
- **Keep it short.** Menus and buttons have little room.

You can edit the file on GitHub, without installing anything. Or [tell us what sounds wrong](https://github.com/alkekengi/duolight/issues/new/choose) and we will change it.

**To add a language**, copy `Resources/en.lproj` to a folder with the code of your language and translate it.
It then appears in Settings, and in the tests, by itself.

**The website** has its own texts, in `Tools/site/<language>.json`. Edit only that file, on GitHub if you like: the pages are made when the website is published. To see them on your Mac run `./make-site.sh`, which needs [Node](https://nodejs.org).
Leave `fit` alone, it sizes the titles. For a new language, translate the app first, then copy `en.json`: we add it to the list.

## Change the code

You need a Mac with macOS 14 or later and the Xcode Command Line Tools. For the Control Center buttons you also need Xcode, and macOS 26 to try them.

```bash
./install.sh              # build, install and open; then turn on Accessibility again
./test.sh                 # quick tests: gesture, shortcuts, updates, translations
swift run DuoLightChecks  # the real thing, on windows it opens itself
```

The tests take a second. The checks take under a minute, need no permission and leave your other apps alone.

<details>
<summary><b>Keep the permission between builds</b></summary>

Without a certificate, macOS takes each build for a new app and asks for the Accessibility permission again.
If you have a development certificate, the permission is kept:

```bash
SIGN_ID="Apple Development: …" ./make-app.sh
```

Then move `DuoLight.app` to Applications yourself: `install.sh` clears the permission every time.
</details>

| Where | What |
|---|---|
| `Sources/DuoLightCore` | Switching, dragging, shortcuts and the panel |
| `Sources/DuoLight` | The app: menus, settings, help and About |
| `Tests` | The quick tests |
| `Sources/DuoLightChecks` | The end-to-end checks |
| `Controls` | The Control Center buttons |
| `Resources` | The translations |
| `Tools`, `Assets` | The icon, the texts of the website and the scripts that use them |
| `Installer` | The look of the installer that `./make-dmg.sh` makes |
| `site` | The website. The pages are not in git: `./make-site.sh` makes them, here and on Cloudflare |
| `wrangler.jsonc` | Tells Cloudflare to publish `site` |

### What matters here

- **Never touch the other apps.** They must not flash, change or restart, and the system setting must stay as it is.
- **Always leave the Mac as you found it.** If DuoLight quits or crashes, no app may stay paused.
- **Never hear what people type.** The keyboard is listened to only while a window is moving. `EventTapTests` must keep passing.
- **Collect nothing.** No tracking, and no connections the user did not ask for.
- **Keep it small.** No dependencies, and as few settings as possible.
- **Every text goes through `L("…")`** and exists in every language. If you cannot translate it, say so in the pull request.

### Send it

For something big, open an issue first, so that we can agree before you spend your time. Then open a pull request that:

- does one thing, and says why
- passes `./test.sh` and `swift run DuoLightChecks`
- has a screenshot, light and dark, if it changes something you can see

Nobody pushes straight to `main`, maintainers included: every change goes through a pull request, and GitHub lets it in only when
**Tests** passes. Its **End to end** step does not block, it only leaves a warning: it depends on private parts of macOS that may differ on GitHub's machines.

Commit titles say what the commit does, like an order: `Translate into Spanish`, `Add Control Center buttons`.

## Publish a release

For maintainers:

1. Run `./make-release.sh 0.2.0`. It makes the zip and the installer. If you have [`homebrew-tap`](https://github.com/alkekengi/homebrew-tap) next to this folder it also updates the cask there, otherwise it prints what to write in it.
2. Publish a GitHub release tagged `v0.2.0` with that same zip, `DuoLight.zip` and `DuoLight.dmg`: the website and the README link to the installer.
3. Push the cask in `homebrew-tap`. Not before the release: Homebrew could not download it.

Older versions offer the new one in **About DuoLight**.

The rules for `main` are in [`main-ruleset.json`](.github/main-ruleset.json). To put them back after a change, import that file
in the repository settings, under **Rules → Rulesets**.

## Be kind

Assume good intentions, talk about the work and not the person, and remember that many of us are not writing in our first language.

## License

DuoLight is under the [Apache 2.0](LICENSE) license, and what you contribute will be too.
