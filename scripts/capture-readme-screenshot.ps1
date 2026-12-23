# Tangkap screenshot asli UI Sorot untuk README.
# Menjalankan Sorot.exe hasil build, menunggu jendelanya muncul, lalu
# memotret area bar perekam dari layar. Bila potret layar kosong,
# dicoba PrintWindow. Gagal keras bila dua-duanya kosong, supaya README
# tidak pernah memakai gambar kosong atau gambar buatan.
param(
    [Parameter(Mandatory = $true)][string]$ExePath,
    [Parameter(Mandatory = $true)][string]$OutPath
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms

Add-Type @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class SorotWindowFinder
{
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);

    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);

    [DllImport("user32.dll")]
    public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdcBlt, uint flags);

    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int x, int y);

    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT
    {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    public static List<IntPtr> FindWindowsForProcesses(HashSet<uint> processIds)
    {
        var found = new List<IntPtr>();
        EnumWindows((hWnd, lParam) =>
        {
            if (!IsWindowVisible(hWnd)) return true;
            uint pid;
            GetWindowThreadProcessId(hWnd, out pid);
            if (processIds.Contains(pid)) found.Add(hWnd);
            return true;
        }, IntPtr.Zero);
        return found;
    }
}
"@

function Get-SorotWindow {
    $ids = New-Object 'System.Collections.Generic.HashSet[uint32]'
    Get-Process -Name "Sorot" -ErrorAction SilentlyContinue | ForEach-Object {
        [void]$ids.Add([uint32]$_.Id)
    }
    if ($ids.Count -eq 0) { return $null }
    $best = $null
    $bestArea = 0
    foreach ($hWnd in [SorotWindowFinder]::FindWindowsForProcesses($ids)) {
        $rect = New-Object SorotWindowFinder+RECT
        if (-not [SorotWindowFinder]::GetWindowRect($hWnd, [ref]$rect)) { continue }
        $w = $rect.Right - $rect.Left
        $h = $rect.Bottom - $rect.Top
        if ($w -lt 400 -or $h -lt 100) { continue }
        $area = $w * $h
        if ($area -gt $bestArea) {
            $bestArea = $area
            $best = [pscustomobject]@{
                Handle = $hWnd
                X = $rect.Left
                Y = $rect.Top
                Width = $w
                Height = $h
            }
        }
    }
    return $best
}

function Test-ImageHasContent {
    param([System.Drawing.Bitmap]$Bitmap)
    $colors = New-Object 'System.Collections.Generic.HashSet[int]'
    for ($y = 0; $y -lt $Bitmap.Height; $y += 5) {
        for ($x = 0; $x -lt $Bitmap.Width; $x += 5) {
            [void]$colors.Add($Bitmap.GetPixel($x, $y).ToArgb())
            if ($colors.Count -gt 60) { return $true }
        }
    }
    return $colors.Count -gt 60
}

function Test-ImageHasRecordButton {
    param([System.Drawing.Bitmap]$Bitmap)
    # Tombol rekam Sorot berwarna merah terang. Tanpa piksel merah ini,
    # gambar pasti bukan bar Sorot (mis. jendela konsol runner yang
    # menutupi layar), walau warnanya beragam.
    $red = 0
    for ($y = 0; $y -lt $Bitmap.Height; $y += 2) {
        for ($x = 0; $x -lt $Bitmap.Width; $x += 2) {
            $c = $Bitmap.GetPixel($x, $y)
            if ($c.R -gt 180 -and $c.G -lt 120 -and ($c.R - $c.G) -gt 80) {
                $red++
                if ($red -gt 30) { return $true }
            }
        }
    }
    return $false
}

function Get-BarCropRect {
    param($Window, [int]$OriginX, [int]$OriginY)
    # Bar perekam berada di tengah bawah jendela Sorot.
    $cropWidth = [Math]::Min(1280, $Window.Width)
    $cropHeight = [Math]::Min(130, $Window.Height)
    $x = $OriginX + [int](($Window.Width - $cropWidth) / 2)
    $y = $OriginY + $Window.Height - $cropHeight
    return New-Object System.Drawing.Rectangle($x, $y, $cropWidth, $cropHeight)
}

$process = $null
try {
    if (-not (Test-Path $ExePath)) { throw "Sorot.exe tidak ditemukan: $ExePath" }

    # Bar Sorot secara bawaan disembunyikan dari tangkapan layar supaya
    # tidak ikut terekam. Untuk screenshot README, pakai pengaturan resmi
    # "tampilkan bar di rekaman" sebelum aplikasi dibuka.
    foreach ($appName in @("Sorot", "sorot")) {
        $userDataDir = Join-Path $env:APPDATA $appName
        New-Item -ItemType Directory -Force $userDataDir | Out-Null
        '{"hiddenFromCapture": false}' |
            Out-File -Encoding utf8 (Join-Path $userDataDir "hud-overlay-settings.json")
    }

    $process = Start-Process -FilePath $ExePath -PassThru

    $window = $null
    $deadline = (Get-Date).AddSeconds(45)
    while ((Get-Date) -lt $deadline) {
        if ($process.HasExited) {
            throw "Sorot.exe berhenti sebelum jendela muncul (exit $($process.ExitCode))"
        }
        $window = Get-SorotWindow
        if ($window) { break }
        Start-Sleep -Milliseconds 500
    }
    if (-not $window) { throw "Jendela Sorot tidak muncul dalam 45 detik" }
    Write-Host "Jendela Sorot: $($window.Width)x$($window.Height) di $($window.X),$($window.Y)"

    # Beri waktu renderer menggambar bar, dan jauhkan penunjuk dari bar.
    [void][SorotWindowFinder]::SetCursorPos(8, 8)
    [void][SorotWindowFinder]::SetForegroundWindow($window.Handle)
    Start-Sleep -Seconds 8
    $window = Get-SorotWindow
    if (-not $window) { throw "Jendela Sorot hilang sebelum dipotret" }

    $outDir = Split-Path -Parent $OutPath
    if ($outDir) { New-Item -ItemType Directory -Force $outDir | Out-Null }

    # Cara 1: PrintWindow langsung dari jendela Sorot. Ini tidak peduli
    # jendela lain (mis. konsol runner) menutupi layar.
    $windowBitmap = New-Object System.Drawing.Bitmap($window.Width, $window.Height)
    $windowGraphics = [System.Drawing.Graphics]::FromImage($windowBitmap)
    $hdc = $windowGraphics.GetHdc()
    # 2 = PW_RENDERFULLCONTENT, perlu untuk jendela Chromium/Electron.
    $printed = [SorotWindowFinder]::PrintWindow($window.Handle, $hdc, 2)
    $windowGraphics.ReleaseHdc($hdc)
    $windowGraphics.Dispose()
    if ($printed) {
        $printCropRect = Get-BarCropRect -Window $window -OriginX 0 -OriginY 0
        $printCropped = $windowBitmap.Clone($printCropRect, $windowBitmap.PixelFormat)
        if ((Test-ImageHasContent -Bitmap $printCropped) -and (Test-ImageHasRecordButton -Bitmap $printCropped)) {
            $printCropped.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
            $printCropped.Dispose()
            $windowBitmap.Dispose()
            Write-Host "Screenshot PrintWindow tersimpan: $OutPath"
            return
        }
        $printCropped.Save("screenshot-debug-printwindow.png", [System.Drawing.Imaging.ImageFormat]::Png)
        $printCropped.Dispose()
        Write-Host "PrintWindow tidak menunjukkan bar Sorot, mencoba potret layar"
    }
    $windowBitmap.Dispose()

    # Cara 2: potret layar sungguhan, dipotong ke area bar.
    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $screenBitmap = New-Object System.Drawing.Bitmap($screen.Width, $screen.Height)
    $graphics = [System.Drawing.Graphics]::FromImage($screenBitmap)
    $graphics.CopyFromScreen($screen.X, $screen.Y, 0, 0, $screenBitmap.Size)
    $graphics.Dispose()

    $cropRect = Get-BarCropRect -Window $window -OriginX ($window.X - $screen.X) -OriginY ($window.Y - $screen.Y)
    $cropRect.Intersect((New-Object System.Drawing.Rectangle(0, 0, $screenBitmap.Width, $screenBitmap.Height)))
    $cropped = $screenBitmap.Clone($cropRect, $screenBitmap.PixelFormat)
    $screenBitmap.Dispose()

    if ((Test-ImageHasContent -Bitmap $cropped) -and (Test-ImageHasRecordButton -Bitmap $cropped)) {
        $cropped.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
        $cropped.Dispose()
        Write-Host "Screenshot layar tersimpan: $OutPath"
        return
    }
    $cropped.Save("screenshot-debug-screen.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $cropped.Dispose()
    throw "Bar Sorot tidak terlihat dari PrintWindow maupun potret layar"
}
finally {
    Get-Process -Name "Sorot" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}
