# win11-gruvvy-watermelon

Windows 11 shell dressed in the [gruvvy-watermelon](https://github.com/zacccharv/zebar-gruvvy-watermelon)
palette: Zebar on top, taskbar below it, and the start menu / notification
center / file explorer in the same colors and the same font.

## Screenshots

Full desktop — Zebar on top, taskbar at the bottom, wallpaper in between:

![desktop](docs/desktop.jpg)

The two bars, side by side. Same palette, same 36px pills, same 13px Cascadia
Mono, same 16px icons — the taskbar is matched to the bar, not the other way
around:

![zebar](docs/zebar-bar.png)
![taskbar](docs/taskbar.jpg)

Taskbar pieces, 3× — window labels (`taskbar-labels` + the styler), the start
chip that replaces the Windows logo, and the tray with its per-icon colors and
the network line from `taskbar-clock-customization`:

![labels](docs/taskbar-labels.png)
![start chip](docs/start-chip.png)
![tray](docs/tray.png)

Start menu and notification center, both from their styler mods:

![start menu](docs/start-menu.png)
![notification center](docs/notification-center.png)

File explorer — title bar, tabs, breadcrumb and toolbar are themed; the file
list and nav pane are DirectUI and stay as Windows draws them:

![explorer](docs/explorer.jpg)

Mosaicked regions are recent-file names and network share addresses, not part
of the theme.

Editor, same palette:

![vscode](docs/vscode.jpg)

Everything here is scripts that write settings — no forked mods, no patched
binaries checked in. The only file that gets modified in place is the Zebar
pack's compiled bundle, and that one keeps a `.orig` next to it.

| piece | what carries the theme |
|---|---|
| Zebar bar | `scripts/zebar-gruvvy-patch.ps1` patches the installed pack's bundle |
| taskbar | `scripts/windhawk-gruvvy-taskbar.ps1` writes the styler mod's settings |
| start menu, notification center, explorer | `scripts/windhawk-shell-style.ps1` |
| font | `scripts/install-font.ps1` (Cascadia Mono, machine-wide) |
| CPU temperature | `scripts/cpu-temp.ps1`, called by the bar through `shellExec` |
| editor | `vscode/gruvvy-watermelon/`, installed by `scripts/install-vscode-theme.ps1` |
| browser | `firefox/`, installed by `scripts/install-firefox-theme.ps1` |

## Requirements

Install these first — the installer refuses to run without them:

- [Windhawk](https://windhawk.net). Required — the scripts write their settings,
  so whatever is in them can stay default: `windows-11-taskbar-styler`,
  `windows-11-start-menu-styler`, `windows-11-notification-center-styler`,
  `windows-11-file-explorer-styler`, `taskbar-icon-size`, `taskbar-labels`,
  `taskbar-clock-customization`.
  Optional, not touched by any script but included in the snapshots so they
  travel with the setup: `taskbar-thumbnails` (list-mode previews),
  `explorer-details-better-file-sizes`.
- [Zebar](https://github.com/glzr-io/zebar) with the pack
  `zacccharv.bar-gruvvy-watermelon` installed from the marketplace
- [GlazeWM](https://github.com/glzr-io/glazewm) — the bar's workspace pills and
  the window title in the center pill come from its IPC

## Install

Elevated PowerShell (mod settings live under HKLM, the font is machine-wide):

```powershell
.\install.ps1                 # font + taskbar + shell + zebar
.\install.ps1 -ApplyConfigs   # also overwrite the GlazeWM / Zebar configs
.\install.ps1 -SkipFont       # font already installed
```

Explorer is restarted at the end: its XAML caches the DirectWrite font
collection at process start, so a fresh font is invisible until then.

## Knobs

Each script takes parameters instead of needing edits:

```powershell
.\scripts\zebar-gruvvy-patch.ps1 -PillStroke 0.8 -TempColor '#F2D398' -TitleMs 150
.\scripts\windhawk-shell-style.ps1 -Font 'JetBrainsMono NF'
.\scripts\install-font.ps1 -Name hack
```

`zebar-gruvvy-patch.ps1 -Revert` restores the pack from its `.orig` files.

The Zebar metrics include NVIDIA VRAM usage as a percentage after RAM, followed
by NVIDIA GPU temperature. The bar queries `nvidia-smi` every 10 seconds; if it
is unavailable, it displays `--`. These metrics cover the NVIDIA GPU, not CPU
temperature or integrated AMD graphics.

## Editor theme

`vscode/gruvvy-watermelon/` is a plain color-theme extension — no build step, no
marketplace. It reuses the exact hexes the shell uses, so the editor sits in the
same palette as the bars around it:

| role | color | where else it shows up |
|---|---|---|
| editor background | `#273030` | bar and pill background |
| sidebar / activity bar | `#1F2727` | — (one step darker, for separation) |
| raised surface, widgets | `#31413D` | hover state on the taskbar pills |
| selection | `#33564E` | active taskbar pill |
| accent, cursor, links | `#4FB094` | start chip, workspace pill |
| strings | `#80E5B3` | mint, clock icon in the bar |
| keywords, tags | `#DD5A8E` | raspberry, CPU icon and tray chevron |
| types, attributes | `#E5C76B` | the temperature icon |
| functions | `#C7B2FF` | lavender, keyboard layout and network line |
| numbers, constants | `#EEA48D` | peach, volume icon |
| errors | `#FF647D` | cherry, notification badge |
| comments, dim text | `#5C7F76` | muted |

```powershell
.\scripts\install-vscode-theme.ps1              # VS Code, VSCodium, Insiders, Cursor
.\scripts\install-vscode-theme.ps1 -Vibrancy    # + acrylic transparency
.\scripts\install-vscode-theme.ps1 -Uninstall
```

It copies the folder straight into the editor's extensions directory, so any
editor of the family that's installed picks it up. Then restart the editor and
pick it with `Ctrl+K Ctrl+T`.

### Transparency

Electron paints an opaque background, so there is no native way to make the
editor translucent — it takes an extension that patches the app shell.
`-Vibrancy` installs [Vibrancy Continued](https://open-vsx.org/extension/illixion/vscode-vibrancy-continued)
and writes its settings (`acrylic`, so the background blurs and the text stays
solid, matching the terminal).

One step stays manual, because only the extension can patch the app:
`Ctrl+Shift+P` → **Enable Vibrancy**. Two consequences worth knowing before
running it:

- the editor then reports a **corrupt installation** — that is the patch, not damage
- **every editor update undoes it**, so the command has to be run again

Both the blur and the transparency are tunable, from coarse to fine:

| setting | what it does |
|---|---|
| `vscode_vibrancy.type` | the effect itself: `acrylic` (strong blur), `mica` (wallpaper tint, almost no blur), `tabbed`, `transparent` (see-through, no blur), `auto` |
| `vscode_vibrancy.opacity` | how much shows through: `0` most transparent → `1` opaque, `-1` lets the effect decide |
| `vscode_vibrancy.backgroundOverride` | color the blur is tinted with — set to `#273030` so it stays in palette instead of grey |
| `vscode_vibrancy.theme` | which areas get the treatment: `Default Dark` (everything), `Dark (Only Subbar)` (sidebar and panels only, editor stays solid), `Dark (Exclude Tab Line)` |
| `workbench.colorCustomizations` | per-area alpha, the finest control: `…00` fully transparent, `…cc` ~80%, `…e6` ~90% |

```powershell
.\scripts\install-vscode-theme.ps1 -Vibrancy                          # tabby-like, no blur
.\scripts\install-vscode-theme.ps1 -Vibrancy -VibrancyType acrylic    # add blur
.\scripts\install-vscode-theme.ps1 -Vibrancy -SurfaceOpacity 0.8      # more see-through
```

The default matches the terminal on this machine rather than guessing: Tabby's
config is `appearance.opacity: 0.92` with no vibrancy, i.e. a 92% opaque window
and no blur at all. So the installer defaults to `type: transparent` and writes
`#273030` + alpha `EB` (= 0.92) on the editor surfaces.

One difference is worth knowing: Tabby fades the whole window, text included,
because it sets the window's opacity. Here only the backgrounds carry alpha, so
the text stays fully solid — same amount of see-through, better contrast.

Watch out for one thing after enabling it: the extension writes a
`workbench.colorCustomizations` block using `#1e1e1e` backgrounds, which
overrides the theme's own colors and leaves the editor grey. The installer
rewrites those to `#273030`, keeping the alphas — same translucency, palette
intact.

`Disable Vibrancy` reverts it. The alternative without any patching is
[GlassIt](https://open-vsx.org/extension/s-nlf-fh/glassit), which sets a window
alpha instead: no warnings, but it fades the text along with the background and
there is no blur.

## Browser theme

`firefox/` dresses Firefox in the same palette, and ships in two pieces because
Firefox release only keeps **signed** theme XPIs installed:

- `firefox/gruvvy-watermelon/` — a WebExtension theme (toolbar, tabs, popups,
  sidebar, new tab). The installer packs it into an `.xpi` for AMO upload, for
  `about:debugging` → *Load Temporary Add-on*, or for Developer Edition /
  Nightly with `xpinstall.signatures.required = false`.
- `firefox/userChrome.css` — needs no signature at all, applies straight from
  the profile, and reaches chrome the theme API has no key for: the find bar,
  the sidebar splitter, menu separators, tab hover states.

```powershell
.\scripts\install-firefox-theme.ps1
.\scripts\install-firefox-theme.ps1 -Uninstall
```

It writes the stylesheets into **every** profile in `profiles.ini`, not just the
default, and enables `toolkit.legacyUserProfileCustomizations.stylesheets` via
`user.js` — which wins over `prefs.js` on every start, so the pref cannot get
reverted by the browser. Restart Firefox afterwards.

Watch out when editing the installer: PowerShell 5.1's `-Encoding UTF8` writes a
BOM, and a BOM in `user.js` can make Firefox ignore the first pref. The script
appends with a BOM-less UTF8 encoder for that reason.

## Windows theme underneath

The window frames, title bars and system dialogs are **not** from this repo —
they come from [Andromeda 11 by niivu](https://www.deviantart.com/niivu/art/Andromeda-11-999859470),
a third-party visual style. Nothing of it is redistributed here; install it from
the author's page.

What this machine runs, for reference:

| | |
|---|---|
| visual style | `%SystemRoot%\resources\Themes\Andromeda\Andromeda NA.msstyles` (the "NA" variant, no window accent) |
| color / size | `NormalColor`, `NormalSize` |
| mode | `SystemMode=Dark`, `AppMode=Dark` |
| wallpaper | `%USERPROFILE%\Pictures\wallpaper.png` |

Third-party `.msstyles` don't load on stock Windows — `uxtheme.dll` only accepts
signed styles. You need a patcher first ([SecureUxTheme](https://github.com/namazso/SecureUxTheme)
or UltraUXThemePatcher); neither is bundled here, and installing one is a
separate decision from applying this repo.

The two dress different layers and don't overlap: Andromeda paints the Win32
window chrome, this repo paints the XAML shell (taskbar, start menu, notification
center, explorer's toolbar) plus the Zebar bar on top.

## Snapshots

`scripts/windhawk-theme-snapshot.ps1 -Name X [-Restore]` exports/imports the
settings of every Windhawk mod in this setup at once, into `snapshots/`. The
history of the theme is in there: `v1` through `v11` for how it got here, and
`v12-full` as the current state — the first one that also carries the two mods
no script writes to.

Snapshots are machine-specific: the start button chip references the generated
icon by absolute path (`file:///C:/Users/<you>/.glzr/start-icon.png`). On a new
machine run the scripts rather than importing someone else's snapshot.

## Things that cost a lot to find out

Written down so nobody re-derives them:

- **`Remove-ItemProperty -Name 'controlStyles[0].target'` removes nothing.** The
  brackets are wildcards. Needs `[WildcardPattern]::Escape()`, otherwise stale
  rules survive every "clean" rewrite.
- **Nerd Font patches break shell icons.** They fill the private use area
  (Devicons, E700–E7C5) exactly where Segoe Fluent Icons keeps ✕, ＋ and the
  calendar arrows, so those render as the *wrong glyph* — not as a box, which
  means font fallback can't save you. Hence Cascadia Mono, whose PUA is empty.
- **Font inheritance doesn't reach anything in the stylers.** Every control
  template sets its own `FontFamily`. A bare `TextBlock` rule does work, but it
  also repaints the icon TextBlocks, so the icon font has to be handed back with
  `FontIcon > TextBlock` rules afterwards.
- **The explorer's file list and nav pane are DirectUI, not XAML.** No styler
  reaches them. Probed with a magenta background on every surface target the
  mod's own themes use: none matched.
- **Theme style constants are overridable by name.** User `styleConstants` load
  after the theme's, so redefining `base`/`overlay` recolors ~30 theme rules at
  once. Themes with literal hex (Everblush) need the rules re-emitted instead —
  `windhawk-shell-style.ps1` reads them straight out of the mod source and
  remaps the colors.
- **GlazeWM has no title-changed event.** The center pill polls its IPC and only
  emits when the workspace tree actually differs.
- **`taskbar-start-button-position` is not part of this setup.** The start chip
  is moved to the middle with a `RenderTransform` on the button itself. The
  offset is not computed at apply time: a style variable captures the bar's live
  `ActualWidth` (`ActualWidth=>gwBarWidth`) and the transform reads it back as
  `{{gwBarWidth/2 + 12.5}}`, so it follows a resolution change with no reapply.
- **GlazeWM's `show_all_in_taskbar: false` does nothing on Windows 11.** It is
  implemented with `ITaskbarList::DeleteTab`, which the Windows 11 taskbar
  accepts with `S_OK` and then ignores (verified by calling it directly on a
  cloaked window - the button stayed). Upstream: glzr-io/glazewm#1394, #880.
  Per-workspace taskbar isolation needs `hide_method: 'hide'` instead, which
  removes the window with `ShowWindow(SW_HIDE)` - the taskbar drops hidden
  windows by itself. Costs a short animation on every workspace switch, and
  upstream warns of stability issues with some apps.

## Layout note

The taskbar is open windows on the left, start chip alone in the middle, tray on
the right. Start and the app buttons share one `ItemsRepeater`, so the split is
rendering-only: the repeater is left-aligned and the start button is translated
right. Hit-testing follows the transform, layout does not.
