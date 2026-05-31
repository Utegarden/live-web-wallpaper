# live-web-wallpaper

**Turn any website into your desktop wallpaper — live, behind your icons.**

When you're connected to Wi-Fi, a website renders directly as your desktop background using the native browser engine. The moment you go offline, it automatically switches to a clean static wallpaper. No Dock icon. No clutter. Just a globe icon sitting quietly in your menu bar (macOS) or system tray (Windows).

![macOS](https://img.shields.io/badge/macOS-13%2B-black?logo=apple&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-10%2F11-blue?logo=windows&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange?logo=swift&logoColor=white)
![C#](https://img.shields.io/badge/C%23-.NET%208-purple?logo=dotnet&logoColor=white)

---

## Features

- **Live website rendering** — full WebKit (macOS) / WebView2 / Chromium (Windows) engine, so WebGL, Canvas, and JavaScript all work
- **Automatic Wi-Fi switching** — switches between live and static wallpaper in real time as your connection changes
- **No flash on load** — the static wallpaper stays visible until the page is fully rendered, then swaps cleanly
- **Multi-monitor support** — independent window per display
- **Menu bar / system tray** — globe icon shows connection status; one-click Reload and Quit
- **Runs at login** — installs as a LaunchAgent (macOS) or registry startup entry (Windows)
- **Single-file source** — the entire app lives in one `.swift` or `.cs` file; easy to read and modify

---

## Requirements

### macOS
- macOS 13 Ventura or later
- Xcode Command Line Tools — install once with:
  ```bash
  xcode-select --install
  ```

### Windows
- Windows 10 or 11
- [.NET 8 SDK](https://dotnet.microsoft.com/download/dotnet/8.0) — install with:
  ```powershell
  winget install Microsoft.DotNet.SDK.8
  ```
- Microsoft Edge / WebView2 Runtime (included by default on Windows 10 21H2+ and all Windows 11)

---

## Installation

### macOS

```bash
git clone https://github.com/Utegarden/live-web-wallpaper.git
cd live-web-wallpaper/mac
./start-webwallpaper.sh
```

This compiles the Swift source, registers a LaunchAgent so it starts at login, and launches it immediately. A globe icon appears in your menu bar.

### Windows

```powershell
git clone https://github.com/Utegarden/live-web-wallpaper.git
cd live-web-wallpaper\windows
.\start-webwallpaper.ps1
```

> **First time only:** if PowerShell blocks the script, run this once:
> ```powershell
> Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
> ```

This builds the project, adds it to your startup registry, and launches it. A globe icon appears in your system tray.

---

## Uninstall

### macOS
```bash
cd live-web-wallpaper/mac
./stop-webwallpaper.sh
```

### Windows
```powershell
cd live-web-wallpaper\windows
.\stop-webwallpaper.ps1
```

---

## Configuration

All options are at the top of the source file in the `Config` block — the only section you'll ever need to edit.

**macOS** → `mac/WebWallpaper.swift`  
**Windows** → `windows/WebWallpaper.cs`

| Option | Description |
|--------|-------------|
| `websiteURL` / `WebsiteUrl` | The URL to render as the live wallpaper |
| `fallbackWallpapers` / `FallbackWallpapers` | Ordered list of static image paths; first one found on disk is used |
| `requireWiFi` / `RequireWifi` | `true` = only activate on Wi-Fi; `false` = activate on any internet connection |

After editing, re-run `./start-webwallpaper.sh` (macOS) or `.\start-webwallpaper.ps1` (Windows) to recompile and restart.

---

## How it works

### macOS
The app creates a borderless `NSWindow` per display at `kCGDesktopWindowLevel` — the layer between the raw desktop wallpaper and the Finder icons. A `WKWebView` fills the window. `NWPathMonitor` watches for connectivity changes and shows or hides the window instantly. When the app starts offline, it sets a static image as the system wallpaper via `NSWorkspace`, so there's always something clean behind the icons.

### Windows
The app sends a `0x052C` message to `Progman` to expose a hidden `WorkerW` window layer that sits between the wallpaper and the desktop icons. A WinForms window containing a `WebView2` control is parented into that layer per display. A polling timer checks Wi-Fi state every two seconds and shows or hides the window accordingly. The static fallback is set via `SystemParametersInfo`.

---

## Contributing

Pull requests are welcome. If you find a bug or want to suggest a feature, open an issue.

Some ideas for contributions:
- Linux support (Qt WebEngine + `feh`/`nitrogen` for the static fallback)
- Per-Space wallpapers on macOS
- A config file so you don't have to recompile to change the URL

---

## License

MIT
