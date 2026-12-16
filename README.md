<div align="center">

<img src="docs/icon.png" width="128" alt="Zones icon">

# Zones

**Every time zone you care about, in your Mac's menu bar.**

Live clocks for your people and places, a slider to plan calls across zones, and a native Liquid Glass interface.

[![Download](https://img.shields.io/badge/Download-Zones.zip-4F8BFF?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/coolstavo/Zones/releases/latest/download/Zones.zip)

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white)
![Apple silicon and Intel](https://img.shields.io/badge/Apple%20silicon%20%26%20Intel-universal-555)

<img src="docs/popover.png" width="470" alt="Zones showing São Paulo's live time and a list of other cities">

</div>

## Features

| | |
|---|---|
| 🌍 **Live in your menu bar** | The city you pin, or the first one in another zone, always in view |
| 🏙️ **Any city or zone** | Search 120 cities by name or country, any macOS time zone, or an abbreviation like JST or CET |
| 🗓️ **Plan a time** | Slide every clock up to 12 hours ahead or back; times outside working hours fade |
| ☀️ **Day and night** | A day strip and a ring show how far the day has gone in each city |
| 📋 **Copy all times** | One click puts every clock on the clipboard, ready for a chat or invite |
| ⚡️ **One shortcut away** | Press <kbd>⌥</kbd><kbd>⌘</kbd><kbd>G</kbd> anywhere |
| 💾 **Stays on your Mac** | Saved locally, with an automatic backup |

<table>
<tr>
<td align="center"><img src="docs/plan.png" width="400" alt="Plan mode sliding every clock 3 hours ahead"><br><sub>Slide the clocks to plan a call</sub></td>
<td align="center"><img src="docs/editor.png" width="400" alt="Adding London as a new city"><br><sub>Add or edit a city</sub></td>
</tr>
</table>

## Install

1. **[Download Zones.zip](https://github.com/coolstavo/Zones/releases/latest/download/Zones.zip)** and unzip it.
2. Move **Zones.app** to your **Applications** folder.
3. Open it once. macOS will warn that it can't verify the developer.
4. Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**.

The warning appears because the app is not notarized with a paid Apple Developer account. If you prefer the Terminal, this removes the download flag instead of steps 3 and 4:

```bash
xattr -dr com.apple.quarantine /Applications/Zones.app
```

Requires macOS 26 or newer.

## Using Zones

- **Click** the menu bar item, or press <kbd>⌥</kbd><kbd>⌘</kbd><kbd>G</kbd>, to open Zones.
- **Add** a city with **+** or <kbd>⌘</kbd><kbd>N</kbd>. Search, pick a place, and rename it if you like ("Mom", "Tokyo office").
- **Edit** with the ✏️ button, or click any city. Right-click for Pin, Edit, Move Up, Move Down and Delete.
- **Pin** a city to keep it in the menu bar.
- **Plan** opens the slider. Closing the popover snaps back to now.
- **Right-click** the menu bar item for every time at a glance, Settings, Launch at Login and Quit.

Clocks are saved in `~/Library/Application Support/Zones/`.

## Shortcuts

| Action | Shortcut |
|---|---|
| Open Zones | <kbd>⌥</kbd><kbd>⌘</kbd><kbd>G</kbd> |
| Add city | <kbd>⌘</kbd><kbd>N</kbd> |
| Save city | <kbd>⌘</kbd><kbd>↩</kbd> |
| Cancel editing | <kbd>esc</kbd> |
| Settings | <kbd>⌘</kbd><kbd>,</kbd> |

## Build from source

Requires Xcode with the macOS 26 SDK.

```bash
git clone https://github.com/coolstavo/Zones.git
cd Zones
./build.sh --install
```

`./release.sh` creates the universal zip used for releases.

To retake the README screenshots with demo cities (your own clocks are never touched):

```bash
ZONES_CAPTURE_DIR=/tmp/zones build/Zones.app/Contents/MacOS/Zones
```

## Author

**Gustavo Henrique Costa Araújo**

[Website](https://gustavoworks.com) · [GitHub](https://github.com/coolstavo) · [LinkedIn](https://www.linkedin.com/in/gustavocostaaraujo)
