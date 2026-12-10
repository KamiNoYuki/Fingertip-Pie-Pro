param(
    [Parameter(Mandatory = $true)][int]$ProcessId,
    [int]$Width = 1280,
    [int]$Height = 900,
    [switch]$Continuous,
    [switch]$VaryHeight,
    [switch]$Inspect,
    [switch]$Restore,
    [int]$ClickX = -1,
    [int]$ClickY = -1,
    [string]$TypeText = '',
    [switch]$DragTitle
)
$ErrorActionPreference = 'Stop'
$targetProcess = Get-Process -Id $ProcessId
$buildRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../build/windows')).Path
if (-not $targetProcess.Path.StartsWith($buildRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Window test target must be the application built in this workspace.'
}
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class NativeActivityWindow {
    public delegate bool EnumProc(IntPtr h, IntPtr p);
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc callback, IntPtr p);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Rect r);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out Rect r);
    [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int height, bool repaint);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h, uint command);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int command);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [StructLayout(LayoutKind.Sequential)] public struct Point { public int X, Y; }
    [DllImport("user32.dll")] public static extern bool GetCursorPos(out Point point);
    [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(Point point);
    [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);
    [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint message, IntPtr wparam, IntPtr lparam);
    public static IntPtr Find(uint id) {
        IntPtr found = IntPtr.Zero;
        EnumWindows((h,p) => { uint windowId; GetWindowThreadProcessId(h,out windowId);
            if(windowId == id && IsWindowVisible(h) && GetWindow(h, 4) == IntPtr.Zero) { found = h; return false; } return true; }, IntPtr.Zero);
        return found;
    }
}
'@
$targetWindow = [NativeActivityWindow]::Find($ProcessId)
if ($targetWindow -eq [IntPtr]::Zero) { throw 'Application window not found.' }
if ($Restore) {
    [NativeActivityWindow]::ShowWindow($targetWindow, 9) | Out-Null
    [NativeActivityWindow]::SetForegroundWindow($targetWindow) | Out-Null
    Start-Sleep -Milliseconds 200
}
$windowRect = [NativeActivityWindow+Rect]::new()
$clientRect = [NativeActivityWindow+Rect]::new()
[NativeActivityWindow]::GetWindowRect($targetWindow, [ref]$windowRect) | Out-Null
[NativeActivityWindow]::GetClientRect($targetWindow, [ref]$clientRect) | Out-Null
$scale = [NativeActivityWindow]::GetDpiForWindow($targetWindow) / 96.0
$frameWidth = $windowRect.Right - $windowRect.Left - $clientRect.Right
$frameHeight = $windowRect.Bottom - $windowRect.Top - $clientRect.Bottom
if ($Inspect) {
    $hitPoint = (($windowRect.Top + 1) -shl 16) -bor ($windowRect.Left + 1)
    $hit = [NativeActivityWindow]::SendMessage($targetWindow, 0x84, [IntPtr]::Zero, [IntPtr]$hitPoint)
    ConvertTo-Json -Compress -InputObject @{
        minimized = [NativeActivityWindow]::IsIconic($targetWindow)
        maximized = [NativeActivityWindow]::IsZoomed($targetWindow)
        frameWidth = $frameWidth; frameHeight = $frameHeight
        cornerHit = $hit.ToInt64(); left = $windowRect.Left; top = $windowRect.Top
    }
    exit 0
}
if ($DragTitle -or ($ClickX -ge 0 -and $ClickY -ge 0)) {
    $savedCursor = [NativeActivityWindow+Point]::new()
    [NativeActivityWindow]::GetCursorPos([ref]$savedCursor) | Out-Null
    try {
        [NativeActivityWindow]::SetForegroundWindow($targetWindow) | Out-Null
        Start-Sleep -Milliseconds 200
        $startX = $windowRect.Left + [int]($(if ($DragTitle) { 220 } else { $ClickX }) * $scale)
        $startY = $windowRect.Top + [int]($(if ($DragTitle) { 23 } else { $ClickY }) * $scale)
        $hitPoint = [NativeActivityWindow+Point]::new()
        $hitPoint.X = $startX
        $hitPoint.Y = $startY
        [uint32]$hitProcessId = 0
        $hitWindow = [NativeActivityWindow]::WindowFromPoint($hitPoint)
        [NativeActivityWindow]::GetWindowThreadProcessId($hitWindow, [ref]$hitProcessId) | Out-Null
        if ($hitProcessId -ne $ProcessId) {
            throw 'Another window covers the test target; refusing to send mouse input to it.'
        }
        if (-not [NativeActivityWindow]::SetCursorPos($startX, $startY)) {
            throw 'The current Windows input desktop does not allow positioning the mouse.'
        }
        Start-Sleep -Milliseconds 100
        [NativeActivityWindow]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
        if ($DragTitle) {
            foreach ($step in 1..8) {
                [NativeActivityWindow]::SetCursorPos($startX + $step * 6, $startY + $step * 4) | Out-Null
                Start-Sleep -Milliseconds 40
            }
        } else {
            Start-Sleep -Milliseconds 100
        }
    } finally {
        [NativeActivityWindow]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        [NativeActivityWindow]::SetCursorPos($savedCursor.X, $savedCursor.Y) | Out-Null
    }
    if (-not $DragTitle -and $TypeText.Length -gt 0) {
        Start-Sleep -Milliseconds 200
        foreach ($character in $TypeText.ToCharArray()) {
            [NativeActivityWindow]::SendMessage($hitWindow, 0x102, [IntPtr][int]$character, [IntPtr]::Zero) | Out-Null
            Start-Sleep -Milliseconds 10
        }
    }
    $afterDrag = [NativeActivityWindow+Rect]::new()
    [NativeActivityWindow]::GetWindowRect($targetWindow, [ref]$afterDrag) | Out-Null
    ConvertTo-Json -Compress -InputObject @{ clicked = -not $DragTitle; deltaX = $afterDrag.Left - $windowRect.Left; deltaY = $afterDrag.Top - $windowRect.Top }
    exit 0
}
$widths = if ($Continuous) {
    @(320..1600 | Where-Object { ($_ - 320) % 40 -eq 0 }) +
    @(1600..320 | Where-Object { ($_ - 320) % 40 -eq 0 })
} else { @($Width) }
$observations = @()
foreach ($logicalWidth in $widths) {
    $logicalHeight = if ($VaryHeight) { 360 + ($logicalWidth - 320) * 720 / 1280 } else { $Height }
    $nativeWidth = [int]($logicalWidth * $scale) + $frameWidth
    $nativeHeight = [int]($logicalHeight * $scale) + $frameHeight
    if (-not [NativeActivityWindow]::MoveWindow($targetWindow, 30, 30, $nativeWidth, $nativeHeight, $true)) {
        throw "Window resize failed: $logicalWidth"
    }
    Start-Sleep -Milliseconds 100
    [NativeActivityWindow]::GetClientRect($targetWindow, [ref]$clientRect) | Out-Null
    $observations += @{ requested = $logicalWidth; actual = $clientRect.Right / $scale; requestedHeight = $logicalHeight; actualHeight = $clientRect.Bottom / $scale }
}
ConvertTo-Json -Compress -InputObject @{ count = $observations.Count; widths = $observations }
