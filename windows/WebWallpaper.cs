// WebWallpaper — live website as Windows desktop background
// When Wi-Fi is up: renders a website behind the desktop icons.
// When offline:     the system wallpaper shows through.

using System.Net.NetworkInformation;
using System.Runtime.InteropServices;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

// ─────────────────────────────────────────────────────────────────────────────
// Configuration — the only section you need to edit
// ─────────────────────────────────────────────────────────────────────────────
static class Config
{
    public const string WebsiteUrl =
        "https://earth.nullschool.net/#current/ocean/surface/currents/annot=fires/overlay=primary_waves/conic_equidistant=9.00,50.40,3011/loc=6.330,62.472";

    // First path that exists on disk is used as the static fallback wallpaper.
    public static readonly string[] FallbackWallpapers =
    {
        @"C:\Windows\Web\Wallpaper\Windows\img0.jpg",
        @"C:\Windows\Web\Wallpaper\Theme1\img1.jpg",
        @"C:\Windows\Web\Wallpaper\Theme2\img0.jpg",
    };

    // true  → only activates when a Wi-Fi interface is up.
    // false → activates on any internet connection (Ethernet, etc.).
    public const bool RequireWifi = true;
}
// ─────────────────────────────────────────────────────────────────────────────

internal static class Program
{
    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        new WallpaperApp().Start();
        Application.Run();
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// Win32 API bindings
// ─────────────────────────────────────────────────────────────────────────────
static class Win32
{
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")] public static extern IntPtr FindWindow(string cls, string? title);
    [DllImport("user32.dll")] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr childAfter, string cls, string? title);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumWindowsProc proc, IntPtr lParam);
    [DllImport("user32.dll")] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll")] public static extern IntPtr SetParent(IntPtr child, IntPtr newParent);
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr hWnd, int x, int y, int w, int h, bool repaint);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
    [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint action, uint param, string? pvParam, uint winIni);

    public const int SW_HIDE               = 0;
    public const int SW_SHOW               = 5;
    public const uint SPI_SETDESKWALLPAPER = 0x0014;
    public const uint SPIF_UPDATEINIFILE   = 0x01;
    public const uint SPIF_SENDCHANGE      = 0x02;
}

// ─────────────────────────────────────────────────────────────────────────────
// App controller
// ─────────────────────────────────────────────────────────────────────────────
sealed class WallpaperApp
{
    private readonly List<WallpaperWindow> windows = new();
    private bool isShowingWeb = false;

    private NotifyIcon? trayIcon;
    private ToolStripMenuItem? statusItem;

    public void Start()
    {
        ApplyStaticWallpaper();

        // The WorkerW trick: message Progman to expose a WorkerW layer that sits
        // between the raw desktop wallpaper and the icons, then parent our windows into it.
        IntPtr workerW = GetOrCreateWorkerW();

        foreach (Screen screen in Screen.AllScreens)
        {
            var w = new WallpaperWindow(screen);
            _ = w.Handle; // force handle creation → triggers WebView2 init

            if (workerW != IntPtr.Zero)
            {
                Win32.SetParent(w.Handle, workerW);
                Win32.MoveWindow(w.Handle,
                    screen.Bounds.X, screen.Bounds.Y,
                    screen.Bounds.Width, screen.Bounds.Height, true);
            }

            windows.Add(w);
        }

        SetupTray();

        // WinForms timer fires on the UI thread — no cross-thread marshalling needed.
        var timer = new System.Windows.Forms.Timer { Interval = 2000 };
        timer.Tick += (_, _) => Apply(IsConnected());
        timer.Start();

        Apply(IsConnected());
    }

    // MARK: System tray

    private void SetupTray()
    {
        statusItem = new ToolStripMenuItem("○ Offline") { Enabled = false };

        var menu = new ContextMenuStrip();
        var title = menu.Items.Add("WebWallpaper");
        title.Enabled = false;
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add(statusItem);
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add("Reload", null, (_, _) => Reload());
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add("Quit", null, (_, _) => { trayIcon?.Dispose(); Application.Exit(); });

        trayIcon = new NotifyIcon
        {
            Icon = CreateTrayIcon(),
            Text = "WebWallpaper",
            ContextMenuStrip = menu,
            Visible = true,
        };
    }

    private void Reload()
    {
        foreach (var w in windows) w.ReloadWallpaper();
    }

    private static Icon CreateTrayIcon()
    {
        var bmp = new Bitmap(16, 16);
        using (var g = Graphics.FromImage(bmp))
        {
            g.SmoothingMode = System.Drawing.Drawing2D.SmoothingMode.AntiAlias;
            g.Clear(Color.Transparent);
            g.FillEllipse(new SolidBrush(Color.FromArgb(30, 144, 255)), 1, 1, 14, 14);
        }
        return Icon.FromHandle(bmp.GetHicon());
    }

    // MARK: Network

    private void Apply(bool online)
    {
        if (online == isShowingWeb) return;
        isShowingWeb = online;
        foreach (var w in windows)
            if (online) w.ShowWallpaper(); else w.HideWallpaper();
        if (statusItem is not null)
            statusItem.Text = online ? "● Connected" : "○ Offline";
    }

    private static bool IsConnected()
    {
        if (!NetworkInterface.GetIsNetworkAvailable()) return false;
        if (!Config.RequireWifi) return true;

        foreach (var ni in NetworkInterface.GetAllNetworkInterfaces())
        {
            if (ni.NetworkInterfaceType == NetworkInterfaceType.Wireless80211
                && ni.OperationalStatus == OperationalStatus.Up)
                return true;
        }
        return false;
    }

    // MARK: Static wallpaper

    private static void ApplyStaticWallpaper()
    {
        string? path = Array.Find(Config.FallbackWallpapers, File.Exists);
        if (path is null) return;
        Win32.SystemParametersInfo(Win32.SPI_SETDESKWALLPAPER, 0, path,
            Win32.SPIF_UPDATEINIFILE | Win32.SPIF_SENDCHANGE);
    }

    private static IntPtr GetOrCreateWorkerW()
    {
        // Sending 0x052C to Progman makes Windows spawn a WorkerW window layer.
        IntPtr progman = Win32.FindWindow("Progman", null);
        Win32.SendMessageTimeout(progman, 0x052C, IntPtr.Zero, IntPtr.Zero, 0, 1000, out _);

        IntPtr workerW = IntPtr.Zero;
        Win32.EnumWindows((hWnd, _) =>
        {
            // The target WorkerW is the sibling of the window that owns SHELLDLL_DefView.
            if (Win32.FindWindowEx(hWnd, IntPtr.Zero, "SHELLDLL_DefView", null) != IntPtr.Zero)
                workerW = Win32.FindWindowEx(IntPtr.Zero, hWnd, "WorkerW", null);
            return true;
        }, IntPtr.Zero);

        return workerW;
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// Per-screen window with WebView2
// ─────────────────────────────────────────────────────────────────────────────
sealed class WallpaperWindow : Form
{
    private readonly WebView2 webView = new() { Dock = DockStyle.Fill };
    private bool pendingShow = false;
    private bool navDone = false;

    public WallpaperWindow(Screen screen)
    {
        Controls.Add(webView);
        FormBorderStyle = FormBorderStyle.None;
        Bounds = screen.Bounds;
        ShowInTaskbar = false;
        BackColor = Color.Black;
    }

    protected override async void OnHandleCreated(EventArgs e)
    {
        base.OnHandleCreated(e);

        await webView.EnsureCoreWebView2Async();

        webView.CoreWebView2.Settings.IsStatusBarEnabled = false;
        webView.CoreWebView2.Settings.AreDefaultContextMenusEnabled = false;
        webView.CoreWebView2.Settings.IsZoomControlEnabled = false;
        webView.CoreWebView2.NewWindowRequested += (_, ev) => ev.Handled = true;
        webView.CoreWebView2.NavigationCompleted += OnNavCompleted;

        // If ShowWallpaper() was called before init finished, start the navigation now.
        if (pendingShow)
            webView.CoreWebView2.Navigate(Config.WebsiteUrl);
    }

    public void ShowWallpaper()
    {
        if (navDone)
        {
            Win32.ShowWindow(Handle, Win32.SW_SHOW);
        }
        else
        {
            pendingShow = true;
            if (webView.CoreWebView2 is not null)
                webView.CoreWebView2.Navigate(Config.WebsiteUrl);
        }
    }

    public void HideWallpaper()
    {
        pendingShow = false;
        Win32.ShowWindow(Handle, Win32.SW_HIDE);
    }

    public void ReloadWallpaper()
    {
        navDone = false;
        pendingShow = true;
        if (webView.CoreWebView2 is not null)
            webView.CoreWebView2.Navigate(Config.WebsiteUrl);
    }

    private void OnNavCompleted(object? sender, CoreWebView2NavigationCompletedEventArgs e)
    {
        if (!pendingShow) return;
        pendingShow = false;
        if (e.IsSuccess)
        {
            navDone = true;
            Win32.ShowWindow(Handle, Win32.SW_SHOW);
        }
    }

    // Block Alt+F4 and other user-driven close events.
    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        if (e.CloseReason == CloseReason.UserClosing) e.Cancel = true;
        else base.OnFormClosing(e);
    }
}
