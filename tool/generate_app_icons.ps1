$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
if (-not ('BrandIcon' -as [type])) {
    # Windows PowerShell 5.1 (.NET Framework) and PowerShell 7 (.NET) need different references.
    $references = if ($PSVersionTable.PSEdition -eq 'Core') {
        @('System.Drawing.Common', 'System.Drawing.Primitives', 'System.Private.Windows.GdiPlus', 'System.Private.Windows.Core')
    } else { @('System.Drawing') }
    Add-Type -Path (Join-Path $PSScriptRoot 'brand_icon.cs') -ReferencedAssemblies $references
}
$project = Split-Path -Parent $PSScriptRoot
$sourcePath = Join-Path $project 'assets/brand/source/mascot.png'
$expectedHash = '942417182BD642E9A7F7628B678430C07B992941F56167705AC9EA13D6E99F6C'
if ((Get-FileHash -LiteralPath $sourcePath).Hash -ne $expectedHash) {
    throw 'Source changed: inspect its boundaries and update the source-specific matte before generating.'
}
function Save-Icon($bitmap, [string]$relativePath) {
    try { [BrandIcon]::Save($bitmap, (Join-Path $project $relativePath)) }
    finally { $bitmap.Dispose() }
}
$source = [Drawing.Bitmap]::new($sourcePath)
# M2 (2026-11-25): original mascot, blue cap/background recoloured to warm ivory + amber.
$mascot = [BrandIcon]::Extract($source)
$full = [BrandIcon]::Compose($mascot, 1064, 0.49, $false)
try {
    Save-Icon ([BrandIcon]::Resize($full, 1024, $true)) 'assets/images/app_logo.png'
    Save-Icon ([BrandIcon]::Resize($mascot, 1254, $true)) 'build/logo/mascot-matte.png'
    foreach ($entry in @(@('mdpi', 48, 108), @('hdpi', 72, 162), @('xhdpi', 96, 216), @('xxhdpi', 144, 324), @('xxxhdpi', 192, 432))) {
        $density, $size, $layerSize = $entry
        Save-Icon ([BrandIcon]::Resize($full, $size, $true)) "android/app/src/main/res/mipmap-$density/ic_launcher.png"
        Save-Icon ([BrandIcon]::Resize($full, $size, $true)) "android/app/src/main/res/drawable-$density/brand_splash.png"
        Save-Icon ([BrandIcon]::Compose($mascot, $layerSize, 0.29, $true)) "android/app/src/main/res/drawable-$density/ic_launcher_foreground.png"
        Save-Icon ([BrandIcon]::Background($layerSize)) "android/app/src/main/res/drawable-$density/ic_launcher_background.png"
    }
    $catalog = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    $contents = Get-Content -LiteralPath (Join-Path $project "$catalog/Contents.json") -Raw | ConvertFrom-Json
    $written = @{}
    foreach ($entry in $contents.images) {
        $size = [int]([double]($entry.size -split 'x')[0] * [double]($entry.scale -replace 'x', ''))
        if (-not $written.ContainsKey($entry.filename)) {
            Save-Icon ([BrandIcon]::Resize($full, $size, $false)) "$catalog/$($entry.filename)"
            $written[$entry.filename] = $true
        }
    }
    foreach ($scale in 1..3) {
        $suffix = if ($scale -eq 1) { '' } else { "@${scale}x" }
        Save-Icon ([BrandIcon]::Resize($full, (168 * $scale), $true)) "ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage$suffix.png"
    }
    foreach ($size in @(192, 512)) {
        Save-Icon ([BrandIcon]::Resize($full, $size, $false)) "web/icons/Icon-$size.png"
        Save-Icon ([BrandIcon]::Compose($mascot, $size, 0.38, $false)) "web/icons/Icon-maskable-$size.png"
    }
    Save-Icon ([BrandIcon]::Resize($full, 32, $true)) 'web/favicon.png'
    Save-Icon ([BrandIcon]::Resize($full, 180, $false)) 'web/icons/apple-touch-icon.png'
    # 登录 artwork 已退役（批 7，2026-11-20）：登录背景按批 2 决定用纯 Flutter（不用图片），
    # 不再往登录图上盖品牌章；对应的 Stamp 工具已于 2026-11-25 随 M2 图标改版移除。
    & (Join-Path $PSScriptRoot 'generate_windows_icon.ps1')
    [BrandIcon]::Preview($project)
} finally {
    $full.Dispose()
    $mascot.Dispose()
    $source.Dispose()
}
Write-Output 'Generated Android, iOS, Windows, Web and in-app mascot icons.'
