
<img src="docs/brand/icon.svg" width="80" alt="The DuoLight icon">

**A lamp in a dark room.** Above the shade it is night, below it is day: light and dark together, side by side.
That is what DuoLight does to your windows.

It is a small tool with a friendly face. It should feel **warm**, **simple** and a little **playful**, and never technical for its own sake.

## Name

**DuoLight**: one word, capital D and capital L. Not *Duolight*, *Duo Light* or *DUOLIGHT*.
Lowercase is only for code and addresses, such as `github.com/alkekengi/duolight`.

The name is the same in every language.

**In one line:** Dark mode for one app, light mode for the rest.

## Lamp

| | File | Use it for |
|---|---|---|
| <img src="docs/brand/icon.svg" width="64" alt="Icon"> | [`icon.svg`](docs/brand/icon.svg) | The app, and wherever there is room for colour |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/brand/mark-cream.svg"><img src="docs/brand/mark-indigo.svg" width="64" alt="Mark"></picture> | [`mark-indigo.svg`](docs/brand/mark-indigo.svg), [`mark-cream.svg`](docs/brand/mark-cream.svg) | Small sizes and single colours: indigo on light, cream on dark |

The lamp is **chubby**: a wide shade with very round corners, a short stem, a thick base. The **pull cord hangs on the left**,
with a ball big enough to see in the menu bar.

- Leave free space around it, at least as wide as the ball of the cord.
- Do not use the icon below 32 pixels, nor the mark below 16.
- In the menu bar, in the panel and in Control Center the mark takes the colour macOS gives it.
- In Control Center the lamp is only for switching the app in front. The other buttons use system symbols, so that nobody mixes them up.

**Please do not** mirror it, tilt it, stretch it, remove the cord, change its colours, add effects, or put the icon inside another shape.

## Colours

<img src="docs/brand/palette.svg" width="820" alt="The seven DuoLight colours">

| Name | Hex | Where it comes from |
|---|---|---|
| Room | `#453CA0` | The top of the dark room |
| Night | `#1F1A55` | The bottom of it, and text on light |
| Stand | `#2B2468` | The stem, the base and the cord |
| Shade | `#FF9678` | The top of the lampshade |
| Coral | `#F0563D` | The bottom of it, and the accent |
| Glow | `#FFF4EC` | The light under the lamp, and text on dark |
| Peach | `#FFD3C0` | Where the light fades |

Indigo is the background, cream the light, coral the accent: use it little. **Never black and yellow.**

| Text | Contrast | |
|---|---|---|
| Glow on Night | 14.5 : 1 | Any size |
| Stand on Glow | 12.5 : 1 | Any size |
| Glow on Room | 8.1 : 1 | Any size |
| Shade on Night | 7.4 : 1 | Any size |
| Coral on Glow | 3.2 : 1 | Only large titles, never small text |

These colours are for the icon and for pages about DuoLight. **Inside the app there are none:** windows and buttons use the colours of macOS
and the accent colour each person has chosen.

## Type

**In the app,** the system font everywhere, San Francisco on a Mac. Semibold for titles, regular for the rest.

**On the website,** titles, buttons and the space bar use Apfel Grotezk Mittel, by Collletttivo, free under the SIL Open Font License. It has no Cyrillic or Hebrew: Russian and Hebrew use Google Sans Medium, under the same license. Everything
else stays in the system font.

There is no special lettering for the name.

## Words

Short sentences, everyday words, no jargon. Say what happens, not how clever it is.

| Say | Rather than |
|---|---|
| appearance | theme, skin |
| light, dark | day mode, night mode |
| the app switches | the app is inverted, forced or hacked |
| panel | toolbar, HUD, popup |
| shortcut | hotkey, trigger |

Be honest about the limits. DuoLight is an independent project, not affiliated with Apple: do not suggest that it is, and do not put its icon next to Apple's logo.

## Using it

Writing an article, a video or a review? Use the name, the icon and the images in [`docs`](docs) freely.
If you publish your own version of DuoLight, give it another name and another icon, so that nobody mixes them up.

## Changing it

The shape is in [`Lamp.swift`](Sources/DuoLightCore/Lamp.swift), the colours of the icon in [`make-icon.swift`](Tools/make-icon.swift).
Run `./make-icon.sh` to redraw the app icon and the Control Center symbol, then update the files in `docs/brand` to match.

The installer has the lamp too, drawn by [`background.swift`](Installer/background.swift). `<folder>` is any empty folder:

```bash
swift Installer/background.swift <folder>
tiffutil -cathidpicheck <folder>/background.png <folder>/background@2x.png -out Installer/background.tiff
```

If the icons must move, [`layout.py`](Installer/layout.py) explains how.
