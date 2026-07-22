# AppSwitcher

Apptivate-style global hotkeys for macOS apps. Assign shortcuts like Control+1 to an application — if it’s running, AppSwitcher brings it forward; if not, it launches it.

Native SwiftUI menu-bar app (no Electron). Built for Apple Silicon and current macOS.

## Why this exists

Huge props to **[Apptivate](http://www.apptivateapp.com/)** by Cocoabeans Software. For years it was the cleanest answer to “hit ⌃1 and land in the app I mean.” Tiny, focused, delightful — the kind of utility that quietly becomes muscle memory.

Apptivate still works for a lot of people, but it looks effectively abandoned for the modern Mac: last meaningful updates are old, it’s Intel/Rosetta-era software, and there’s a real risk it simply won’t run on some future macOS. That shouldn’t take the *idea* with it.

AppSwitcher is a from-scratch, native rewrite of the part we couldn’t live without: **global hotkeys that activate an app if it’s open and launch it if it isn’t**, plus a menu bar to manage them. If you still have an Apptivate config, you can import it. This isn’t a takeover — it’s a thank-you and a lifeboat.

## Install (prebuilt)

1. Download **AppSwitcher.zip** from the [latest release](https://github.com/sponrad/appswitcher/releases/latest).
2. Unzip it.
3. Drag **AppSwitcher.app** into **Applications**.
4. Clear the download quarantine (needed until the app is notarized), then open it:

```bash
xattr -cr /Applications/AppSwitcher.app
open /Applications/AppSwitcher.app
```

You should see an **AS** / switch icon in the menu bar (no Dock icon).

### macOS 26 (Tahoe): allow the menu bar icon

Tahoe can run the app but **hide** the icon until you allow it:

1. Open **System Settings → Menu Bar** (listed with Control Center), or wait for AppSwitcher’s prompt and click **Open Menu Bar Settings**.
2. Find **AppSwitcher** and turn it **on** under “Allow in the Menu Bar”.

Hotkeys can work even before the icon appears.

If macOS still complains on first open, right‑click the app → **Open** → **Open**.

Optional: if a hotkey never fires, allow AppSwitcher under **Privacy & Security → Input Monitoring**.

## Requirements

- macOS 13 Ventura or later
- Swift 5.9+ / Xcode 15+ (or Command Line Tools with a recent Swift toolchain)

## Build

```bash
chmod +x Scripts/build-app.sh
./Scripts/build-app.sh
```

This produces `dist/AppSwitcher.app`. Open it:

```bash
open dist/AppSwitcher.app
```

For **Launch at Login** to work reliably, move the app into `/Applications`:

```bash
cp -R dist/AppSwitcher.app /Applications/
open /Applications/AppSwitcher.app
```

Debug build:

```bash
./Scripts/build-app.sh debug
```

Or open `Package.swift` in Xcode and run the `AppSwitcher` scheme after pointing the run destination at macOS. Prefer the build script for a proper `.app` bundle (`LSUIElement`, no Dock icon).

## Usage

1. Click the menu bar icon (`app.badge.checkmark`).
2. Choose **Add Shortcut…**.
3. Pick an app from `/Applications`.
4. Record a hotkey (for example **⌃1**).
5. Save.

Pressing that hotkey anywhere activates the app if it’s open, or launches it if it isn’t. The menu lists every shortcut with the app’s icon. Use **Remove Shortcut** to delete one.

## Import from Apptivate

If you already use Apptivate, choose **Import from Apptivate…** in the menu bar menu. AppSwitcher reads:

`~/Library/Application Support/Apptivate/hotkeys`

It opens a preview of apps and shortcuts so you can select what to import. Multi-step hotkey sequences are reduced to the first chord; files/scripts/Automator items are listed under skipped. Existing AppSwitcher shortcuts (same bundle id) are unchecked.

## Permissions


Global hotkeys use the [KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) package. If a shortcut never fires, check **System Settings → Privacy & Security → Input Monitoring** (and Accessibility on some macOS versions) and allow AppSwitcher.

This app is **not** Mac App Store–sandboxed; distribute as a local or Developer ID–notarized build.

KeyboardShortcuts is **vendored** under `Vendor/KeyboardShortcuts` (upstream `#Preview` macros do not compile with Command Line Tools alone).

## How it stores data

- Shortcut metadata (app path, bundle id, name): `UserDefaults` key `appShortcuts`
- Key combos: managed by KeyboardShortcuts (also `UserDefaults`)

## v1 scope

Included: activate-or-launch, Applications picker, app icons, menu bar list, add/remove, launch at login.

Not included (Apptivate extras): hotkey sequences, quick peek, hide-when-frontmost, scripts/files/folders.

## License

[MIT](LICENSE) — free to use, fork, and ship.

That openness doesn’t stop a paid thing later (notarized builds, tips, support, a polished release channel, whatever). MIT just means the code itself stays free to use; charging for convenience or extras is still on the table.
