<p align="center"><img src="design/icon-256.png" width="128" height="128" alt="RE-launchpad app icon"></p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="brand/wordmark-white.svg">
    <img src="brand/wordmark-black.svg" height="48" alt="RE-launchpad">
  </picture>
</p>

<p align="center"><b>Bring back your Launchpad folders as ordinary Finder folders</b><br>
For macOS 26 and later. Reads the old Launchpad record and rebuilds the same grouping with folders and aliases. Does not run in the background.</p>

<p align="center">
  <a href="https://github.com/kajisho5/RE-launchpad/releases/latest"><b>Download</b></a> ·
  <a href="#how-to-use">How to use</a> ·
  <a href="#troubleshooting">Troubleshooting</a> ·
  <a href="CHANGELOG.md">Changelog (Japanese)</a> ·
  <a href="README.md">日本語</a>
</p>

<p align="center">
  <a href="https://github.com/kajisho5/RE-launchpad/releases/latest"><img alt="Latest version" src="https://img.shields.io/github/v/release/kajisho5/RE-launchpad?label=version"></a>
  <a href="https://github.com/kajisho5/RE-launchpad/actions/workflows/test.yml"><img alt="Tests" src="https://github.com/kajisho5/RE-launchpad/actions/workflows/test.yml/badge.svg?branch=main"></a>
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue.svg"></a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/review-dark.png">
    <img src="docs/screenshots/review-light.png" width="720" alt="The list of folders read from the old record. Apps are grouped by folder, and apps that are no longer installed are shown as dashed outlines">
  </picture>
</p>

macOS 26 (Tahoe) removed Launchpad, and with it the folders you had arranged your apps into.
The old Launchpad record, however, is often still on your Mac.
RE-launchpad reads that record and rebuilds the same grouping as **Finder folders filled with aliases**.
Put the resulting folder in the Dock and you can open your apps from the same groups as before, using nothing but what macOS already provides.

The screenshots on this page were taken with the app in Japanese. The app itself is available in English and Japanese and follows your Mac's language.

## Install

1. Download the `.dmg` from the [latest release](https://github.com/kajisho5/RE-launchpad/releases/latest) and open it.
2. Drag “RE-launchpad” to Applications.

Requires macOS 26 or later. Runs on both Apple silicon and Intel. Notarized by Apple.
From version 1.2.0 on, the app tells you when a new version is out and installs it when you click.

## How to use

1. **Open it.** It finds and reads the old record and shows the folders it found. Apps that are no longer installed are shown as dashed outlines.
2. **Review, then click “Create Folders”.** A folder for each group, filled with aliases, is created at the destination (inside your home folder by default). You can change the destination in the bar at the bottom.
3. **Put the folder in the Dock.** The final screen shows how: drag it between the divider and the Trash.
4. **From then on, opening the app shows your folders full screen** (the launcher screen). Click a folder to open it in place; click an app to launch it and close the screen.
5. **When you install or remove apps**, a notice appears at the bottom of the launcher screen. Click “Update Folders” to add new apps to “Unsorted” and move aliases of removed apps to the Trash. You always see what will be added and removed before anything happens.

To regroup apps, just drag the aliases to another folder in Finder. Adding folders and renaming them is done in Finder too.

## What you get

In Finder, there is one folder per group. Each folder holds aliases to your apps; they show the apps' own icons and launch the apps when opened.

<p>
  <img src="docs/screenshots/finder-root.png" width="420" alt="The folder of groups opened in Finder, showing five folders">
  <img src="docs/screenshots/finder-folder.png" width="420" alt="Inside one folder: aliases with the apps' icons">
</p>

In the Dock, clicking the folder opens your groups.

<p>
  <img src="docs/screenshots/dock-open.png" width="560" alt="The folder of groups clicked in the Dock">
</p>

Once the folders exist, opening RE-launchpad shows them full screen. Click a folder to open it in place.

<p>
  <img src="docs/screenshots/launcher.png" width="420" alt="The launcher screen: folder tiles and unsorted apps">
  <img src="docs/screenshots/launcher-folder.png" width="420" alt="The launcher screen with a folder open">
</p>

The screenshots were taken on a GitHub-hosted Mac with made-up apps (the background is black because that Mac's wallpaper is black).

## What it does

- Finds and reads the old Launchpad record automatically. If none is found, you can choose a file yourself, including one restored from Time Machine.
- Shows the folders it read, and whether each app is still installed.
- Creates the folders and aliases where you choose. Apps that were not in any folder go into “Unsorted”.
- Updates the folders whenever you ask: new apps are added to “Unsorted”, and aliases of removed apps are moved to the Trash. It always shows what it will do first.
- Shows how to put the folder in the Dock.
- **Once the folders exist, opening the app shows them full screen.** Click a folder to open it; click an app to launch it. Clicking empty space, pressing Esc, or switching to another app closes the screen. Arrow keys and Return work too.
- **Updates itself.** It tells you when a new version is out and installs it when you click (from version 1.2.0).

## What it does not do

- It is not a Launchpad clone. The launcher screen only shows your Finder folders, sorted by name. There is no rearranging on screen, no search and no pinch gesture. If you want those, another app will suit you better.
- It does not run in the background. It works only while it is open. You bring up the launcher screen by clicking RE-launchpad in the Dock.
- It has no editing screen. Move things in Finder.
- It does not change your Dock. Dragging the folder there is up to you.
- It does not sync between Macs.

## It leaves your files alone

- **The old record is never modified.** The app makes a temporary copy and reads the copy.
- **Your apps are never touched.** Only aliases (shortcuts) are created.
- **Existing folders are never overwritten.** If a folder with the same name is already at the destination, the app stops and tells you without creating anything.
- **Cleaning up means moving to the Trash.** Nothing is deleted for good. Only aliases of removed apps, inside the folders this app created, are affected.
- Neither the record nor your list of apps leaves your Mac. The only network use is asking GitHub whether a new version exists and downloading the update.
- Updates are accepted only when signed with this project's key (using [Sparkle](https://sparkle-project.org/)).

## Where the old record is

It is normally here, under a folder that differs for each user:

```
/private$(getconf DARWIN_USER_DIR)com.apple.dock.launchpad/db/db
```

It often survives a macOS upgrade, but there are reports of it being gone.
If it is missing, restore the file above from Time Machine or another backup and choose it in the app.

## How it is built and tested

- Swift and SwiftUI. The record is read with the SQLite that ships with macOS. The only external library is [Sparkle](https://sparkle-project.org/), for updates.
- The core (reading the record, planning the export, creating aliases, updating) lives in `Sources/PadCore`, separate from the interface and covered by automated tests.
- Test records are made-up data generated by `scripts/make_fixture.py`.
- On GitHub Actions Macs, the built app is actually run, and the folders and alias targets it creates are verified.
- Updating is also tested end to end on every run: an old version is replaced by a new one, and an update signed with a different key is rejected.
- Changing `VERSION` on main releases a signed, notarized `.dmg` and the update feed automatically.

The design documents are in Japanese: [docs/design.md](docs/design.md), [docs/design-launcher.md](docs/design-launcher.md), [docs/design-update.md](docs/design-update.md) and [DESIGN.md](DESIGN.md).

### Build it yourself

On a Mac with Xcode 26 or later:

```
swift test
scripts/build_app.sh --native
```

This produces `dist/RE-launchpad.app`.

## Troubleshooting

**“No old Launchpad record was found on this Mac”.**
The record may have been removed when macOS was upgraded. If a backup such as Time Machine still has the file described in “Where the old record is”, restore it and pick it with “Choose File”. Without a backup, the grouping cannot be recovered.

**“Stopped: a folder with the same name exists”.**
A folder with the same name is already at the destination. The app will not overwrite it, so rename that folder or choose another destination in the bar at the bottom.

**An app is shown as a dashed outline.**
It is in the record but not installed on this Mac, so no alias is created. If you install it later, it goes into “Unsorted” the next time you update.

**I want to start over.**
Rename or delete the folder the app created, then open the app again.

**I want the first window instead of the launcher screen.**
Click “Update Folders…” at the bottom right of the launcher screen.

**Something else is wrong.**
Open an [issue](https://github.com/kajisho5/RE-launchpad/issues) with your macOS version and the text shown on screen.

## License

MIT License. Launchpad is a trademark of Apple Inc. This app is not affiliated with Apple.
