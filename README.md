<div align="center">
  <a href="#"><img src="assets/banner.svg" alt="live-web-wallpaper" width="100%"/></a>
</div>

<br/>

<div align="center">
  <a href="#"><img src="https://img.shields.io/badge/macOS-13%2B-black?style=flat-square&logo=apple&logoColor=white"/></a>
  &nbsp;
  <a href="#"><img src="https://img.shields.io/badge/Windows-10%20%2F%2011-0078D4?style=flat-square&logo=windows&logoColor=white"/></a>
  &nbsp;
  <a href="#"><img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift&logoColor=white"/></a>
  &nbsp;
  <a href="#"><img src="https://img.shields.io/badge/.NET-8-512BD4?style=flat-square&logo=dotnet&logoColor=white"/></a>
  &nbsp;
  <a href="#"><img src="https://img.shields.io/badge/license-MIT-22c55e?style=flat-square"/></a>
</div>

<br/>

<p align="center">
  A lightweight native app that renders any live website as your desktop background.<br/>
  Switches automatically between the live view and a static wallpaper based on your Wi-Fi connection.
</p>

---

## Features

- **Live browser rendering** — full WebKit (macOS) and WebView2 / Chromium (Windows) engine, so WebGL, Canvas, and JavaScript all work
- **Automatic Wi-Fi switching** — detects connection changes in real time and swaps between live and static wallpaper instantly
- **No flash on load** — stays on the static wallpaper until the page is fully rendered, then transitions cleanly
- **Multi-monitor** — creates an independent window per display
- **Menu bar / system tray** — a globe icon shows connection status with one-click Reload and Quit
- **Starts at login** — installs as a LaunchAgent (macOS) or registry startup entry (Windows) automatically
- **Single-file source** — the entire app lives in one `.swift` or `.cs` file, easy to read and customise

---

## Requirements

<table>
<tr>
<td width="50%" valign="top">

**macOS**
- macOS 13 Ventura or later
- Xcode Command Line Tools

```bash
xcode-select --install
```

</td>
<td width="50%" valign="top">

**Windows**
- Windows 10 or 11
- .NET 8 SDK
- Microsoft Edge / WebView2 Runtime *(pre-installed on Windows 10 21H2+ and all Windows 11)*

```powershell
winget install Microsoft.DotNet.SDK.8
```

</td>
</tr>
</table>

---

## Quick Start

<details>
<summary><b>macOS</b></summary>

<br/>

```bash
git clone https://github.com/Utegarden/live-web-wallpaper.git
cd live-web-wallpaper/mac
./start-webwallpaper.sh
```

This compiles the Swift source, registers a LaunchAgent so it starts at every login, and launches it immediately. A **globe icon** appears in your menu bar.

To stop and uninstall:

```bash
./stop-webwallpaper.sh
```

To apply changes after editing the source:

```bash
./start-webwallpaper.sh   # recompiles and restarts
```

</details>

<details>
<summary><b>Windows</b></summary>

<br/>

```powershell
git clone https://github.com/Utegarden/live-web-wallpaper.git
cd live-web-wallpaper\windows
.\start-webwallpaper.ps1
```

> **First-time setup** — if PowerShell blocks the script, run this once:
> ```powershell
> Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
> ```

This builds the project, adds it to your startup registry, and launches it. A **globe icon** appears in the system tray.

To stop and uninstall:

```powershell
.\stop-webwallpaper.ps1
```

To apply changes after editing the source:

```powershell
.\start-webwallpaper.ps1   # rebuilds and restarts
```

</details>

---

## Configuration

All options live at the top of the source file in a clearly marked `Config` block — the only section you'll ever need to edit.

| File | Platform |
|------|----------|
| `mac/WebWallpaper.swift` | macOS |
| `windows/WebWallpaper.cs` | Windows |

<br/>

| Option | Default | Description |
|--------|---------|-------------|
| `websiteURL` / `WebsiteUrl` | earth.nullschool.net | The URL rendered as the live wallpaper |
| `fallbackWallpapers` / `FallbackWallpapers` | macOS / Windows system wallpapers | Ordered list of paths — first one found on disk is used |
| `requireWiFi` / `RequireWifi` | `true` | `true` = Wi-Fi only · `false` = any internet connection |

After editing, re-run the start script to recompile and apply the changes.

---

## How it works

<table>
<tr>
<th>macOS</th>
<th>Windows</th>
</tr>
<tr>
<td valign="top">

Creates a borderless `NSWindow` per display at `kCGDesktopWindowLevel` — the layer between the raw wallpaper and the Finder icons. A `WKWebView` fills the window. `NWPathMonitor` detects connectivity changes and shows or hides the window instantly. On first launch, the static fallback is set via `NSWorkspace` so there is always something behind the icons.

</td>
<td valign="top">

Sends `0x052C` to `Progman` to expose a hidden `WorkerW` window layer that sits between the wallpaper and the desktop icons. A WinForms window containing a `WebView2` control is parented into that layer per display. A polling timer checks Wi-Fi state every two seconds and shows or hides the window accordingly. The fallback wallpaper is set via `SystemParametersInfo`.

</td>
</tr>
</table>

---

## Contributing

Pull requests are welcome. If you find a bug or want to suggest a feature, open an issue.

Ideas for future contributions:
- Linux support (X11 desktops via `_NET_WM_WINDOW_TYPE_DESKTOP`; Wayland support is currently too fragmented to ship reliably)
- A config file so you can change the URL without recompiling
- Per-Space wallpapers on macOS

---

## License

MIT
