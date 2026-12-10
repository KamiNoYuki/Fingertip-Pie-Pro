param([switch]$BuiltArtifacts)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$project = Split-Path -Parent $PSScriptRoot
$checks = 0
function Get-StreamSha256([IO.Stream]$stream) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-', '') }
    finally { $sha.Dispose() }
}
function Assert([bool]$condition, [string]$message) {
    if (-not $condition) { throw $message }
    $script:checks++
}
function Test-Png([string]$path, [int]$size, [bool]$opaque = $false) {
    Assert (Test-Path -LiteralPath $path) "Missing $path"
    $image = [Drawing.Bitmap]::new($path)
    try {
        Assert ($image.Width -eq $size -and $image.Height -eq $size) "Wrong dimensions: $path"
        if ($opaque) {
            Assert ($image.PixelFormat -eq [Drawing.Imaging.PixelFormat]::Format24bppRgb) "Expected RGB without alpha: $path"
        }
    } finally { $image.Dispose() }
}
# The supplied artwork already combines the mascot and background. Within the
# original tile, the platform PNG must match a regular resize pixel for pixel.
function Test-CenteredArtwork([string]$path, [int]$artSize) {
    $artwork = [Drawing.Bitmap]::new((Join-Path $project 'assets/images/app_logo.png'))
    $icon = [Drawing.Bitmap]::new($path)
    $reference = [Drawing.Bitmap]::new($artSize, $artSize, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
    try {
        $g = [Drawing.Graphics]::FromImage($reference)
        $attr = [Drawing.Imaging.ImageAttributes]::new()
        try {
            $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $attr.SetWrapMode([Drawing.Drawing2D.WrapMode]::TileFlipXY)
            $g.DrawImage($artwork, [Drawing.Rectangle]::new(0, 0, $artSize, $artSize), 0, 0, $artwork.Width, $artwork.Height, [Drawing.GraphicsUnit]::Pixel, $attr)
        } finally { $attr.Dispose(); $g.Dispose() }
        $offset = [int](($icon.Width - $artSize) / 2)
        $center = $artSize / 2 - 0.5
        $innerRadiusSquared = [Math]::Pow($artSize * 0.475, 2)
        for ($y = 0; $y -lt $artSize; $y++) {
            for ($x = 0; $x -lt $artSize; $x++) {
                $dx = $x - $center
                $dy = $y - $center
                if ($dx * $dx + $dy * $dy -gt $innerRadiusSquared) { continue }
                if ($reference.GetPixel($x, $y).ToArgb() -ne $icon.GetPixel($x + $offset, $y + $offset).ToArgb()) {
                    throw "Supplied artwork pixels changed: $path"
                }
            }
        }
        Assert ($true) "Preserved artwork and background: $path"
    } finally { $reference.Dispose(); $icon.Dispose(); $artwork.Dispose() }
}
$appLogo = Join-Path $project 'assets/images/app_logo.png'
Test-Png $appLogo 1024
$logo = [Drawing.Bitmap]::new($appLogo)
try {
    $edge = $logo.Width - 1
    foreach ($corner in @(@(0, 0), @($edge, 0), @(0, $edge), @($edge, $edge))) {
        Assert ($logo.GetPixel($corner[0], $corner[1]).A -eq 0) 'AppLogo corner must be transparent'
    }
    Assert ($logo.GetPixel(512, 512).A -eq 255) 'AppLogo artwork must be opaque'
} finally { $logo.Dispose() }
$res = Join-Path $project 'android/app/src/main/res'
foreach ($entry in @(@('mdpi',48,108), @('hdpi',72,162), @('xhdpi',96,216), @('xxhdpi',144,324), @('xxxhdpi',192,432))) {
    $density, $size, $layerSize = $entry
    Test-Png "$res/mipmap-$density/ic_launcher.png" $size
    Test-Png "$res/drawable-$density/brand_splash.png" $size
    Test-Png "$res/drawable-$density/ic_launcher_background.png" $layerSize $true
    Test-CenteredArtwork "$res/drawable-$density/ic_launcher_background.png" ($layerSize * 2/3)
    $path = "$res/drawable-$density/ic_launcher_foreground.png"
    Test-Png $path $layerSize
    $image = [Drawing.Bitmap]::new($path)
    try {
        for ($y = 0; $y -lt $layerSize; $y++) {
            for ($x = 0; $x -lt $layerSize; $x++) {
                if ($image.GetPixel($x, $y).A -ne 0) {
                    throw "Adaptive foreground must be transparent to preserve the supplied composite: $path"
                }
            }
        }
        Assert ($true) "Transparent adaptive foreground: $density"
    } finally { $image.Dispose() }
}
$androidNamespace = [Xml.XmlNamespaceManager]::new([Xml.NameTable]::new())
$androidNamespace.AddNamespace('android','http://schemas.android.com/apk/res/android')
[xml]$adaptive = Get-Content -LiteralPath "$res/mipmap-anydpi-v26/ic_launcher.xml" -Raw
foreach ($layer in @('background', 'foreground')) {
    Assert ($adaptive.SelectSingleNode("/adaptive-icon/$layer/@android:drawable", $androidNamespace).Value -eq "@drawable/ic_launcher_$layer") "Wrong adaptive $layer reference"
}
[xml]$manifest = Get-Content -LiteralPath (Join-Path $project 'android/app/src/main/AndroidManifest.xml') -Raw
Assert ($manifest.SelectSingleNode('/manifest/application/@android:icon', $androidNamespace).Value -eq '@mipmap/ic_launcher') 'Wrong Android launcher reference'
foreach ($drawable in @('drawable','drawable-v21')) {
    [xml]$launch = Get-Content -LiteralPath "$res/$drawable/launch_background.xml" -Raw
    Assert ($launch.SelectSingleNode('//bitmap/@android:src', $androidNamespace).Value -eq '@drawable/brand_splash') 'Splash must reference a bitmap, not AdaptiveIconDrawable'
}
$catalog = Join-Path $project 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
$contents = Get-Content -LiteralPath "$catalog/Contents.json" -Raw | ConvertFrom-Json
Assert ($contents.images.Count -eq 19) 'All 19 existing iPhone/iPad/marketing slots must remain'
Assert (@($contents.images | Where-Object { $_.appearances }).Count -eq 0) 'Review alternate iOS appearances if enabled'
foreach ($entry in $contents.images) {
    $size = [int]([double]($entry.size -split 'x')[0] * [double]($entry.scale -replace 'x', ''))
    Test-Png "$catalog/$($entry.filename)" $size $true
}
foreach ($scale in 1..3) {
    $suffix = if ($scale -eq 1) { '' } else { "@${scale}x" }
    Test-Png (Join-Path $project "ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage$suffix.png") (168 * $scale)
}
$web = Join-Path $project 'web'
$webManifest = Get-Content -LiteralPath "$web/manifest.json" -Raw | ConvertFrom-Json
Assert ($webManifest.id -eq 'com.sho.fingertip.pie.pro') 'Web identity changed'
foreach ($entry in $webManifest.icons) {
    Test-Png "$web/$($entry.src)" ([int]($entry.sizes -split 'x')[0]) $true
    if ($entry.purpose -eq 'maskable') {
        $artSize = @{ '192x192' = 156; '512x512' = 416 }[$entry.sizes]
        Test-CenteredArtwork "$web/$($entry.src)" $artSize
    }
}
Test-Png "$web/favicon.png" 32
Test-Png "$web/icons/apple-touch-icon.png" 180 $true
Assert ((Get-Content "$web/index.html" -Raw) -match 'href="icons/apple-touch-icon.png"') 'Apple touch icon reference missing'
# Verify every Windows ICO frame can be decoded and has its advertised size.
$icoPath = Join-Path $project 'windows/runner/resources/app_icon.ico'
$ico = [IO.File]::ReadAllBytes($icoPath)
Assert ([BitConverter]::ToUInt16($ico, 2) -eq 1) 'Invalid ICO header'
Assert ([BitConverter]::ToUInt16($ico, 4) -eq 7) 'Expected seven ICO frames'
$expectedSizes = @(16, 24, 32, 48, 64, 128, 256)
for ($i = 0; $i -lt 7; $i++) {
    $start = 6 + $i * 16
    $size = if ($ico[$start] -eq 0) { 256 } else { [int]$ico[$start] }
    Assert ($size -eq $expectedSizes[$i]) 'Unexpected ICO frame size'
    $length = [BitConverter]::ToUInt32($ico, $start + 8)
    $offset = [BitConverter]::ToUInt32($ico, $start + 12)
    $stream = [IO.MemoryStream]::new($ico, $offset, $length)
    $frame = [Drawing.Bitmap]::new($stream)
    try { Assert ($frame.Width -eq $size -and $frame.Height -eq $size) 'ICO frame size mismatch' }
    finally { $frame.Dispose(); $stream.Dispose() }
}
Assert ((Get-Content (Join-Path $project 'windows/runner/Runner.rc') -Raw) -match 'IDI_APP_ICON\s+ICON\s+"resources\\\\app_icon.ico"') 'Runner icon reference changed'
if ($BuiltArtifacts) {
    # Resource compiler embeds each ICO PNG verbatim; byte search checks the EXE without Shell's icon cache.
    $latin1 = [Text.Encoding]::GetEncoding(28591)
    $exe = $latin1.GetString([IO.File]::ReadAllBytes((Join-Path $project 'build/windows/x64/runner/Release/fingertip_pie.exe')))
    for ($i = 0; $i -lt 7; $i++) {
        $start = 6 + $i * 16
        $length = [BitConverter]::ToUInt32($ico, $start + 8)
        $offset = [BitConverter]::ToUInt32($ico, $start + 12)
        $frame = $latin1.GetString($ico, $offset, $length)
        Assert ($exe.IndexOf($frame, [StringComparison]::Ordinal) -ge 0) "EXE missing ICO frame $i"
    }
    foreach ($relative in @('favicon.png','icons/Icon-192.png','icons/Icon-512.png','icons/Icon-maskable-192.png','icons/Icon-maskable-512.png','icons/apple-touch-icon.png','manifest.json')) {
        $a = (Get-FileHash -LiteralPath "$web/$relative").Hash
        $b = (Get-FileHash -LiteralPath (Join-Path $project "build/web/$relative")).Hash
        Assert ($a -eq $b) "Built Web asset differs: $relative"
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $apk = [IO.Compression.ZipFile]::OpenRead((Join-Path $project 'build/app/outputs/flutter-apk/app-debug.apk'))
    try {
        Assert ($null -ne $apk.GetEntry('res/mipmap-anydpi-v26/ic_launcher.xml')) 'APK missing Adaptive Icon XML'
        $resFull = (Resolve-Path -LiteralPath $res).ProviderPath.TrimEnd('\')
        foreach ($file in Get-ChildItem -LiteralPath $res -Filter '*.png' -Recurse) {
            $relative = $file.FullName.Substring($resFull.Length + 1).Replace('\', '/')
            $entryPath = 'res/' + [regex]::new('/').Replace($relative, '-v4/', 1)
            $entry = $apk.GetEntry($entryPath)
            Assert ($null -ne $entry) "APK missing $entryPath"
            $stream = $entry.Open()
            try { $hash = Get-StreamSha256 $stream }
            finally { $stream.Dispose() }
            Assert ($hash -eq (Get-FileHash -LiteralPath $file.FullName).Hash) "APK icon differs: $entryPath"
        }
        # 只验仍在打包的 app_logo.png；登录 artwork 已随批 7 删除（登录背景纯 Flutter），不再验。
        foreach ($name in @('app_logo.png')) {
            $hash = (Get-FileHash -LiteralPath (Join-Path $project "assets/images/$name")).Hash
            foreach ($platformPath in @("build/windows/x64/runner/Release/data/flutter_assets/assets/images/$name", "build/web/assets/assets/images/$name")) {
                Assert ($hash -eq (Get-FileHash -LiteralPath (Join-Path $project $platformPath)).Hash) "Stale bundled logo: $platformPath"
            }
            $stream = $apk.GetEntry("assets/flutter_assets/assets/images/$name").Open()
            try { $apkHash = Get-StreamSha256 $stream }
            finally { $stream.Dispose() }
            Assert ($hash -eq $apkHash) "Stale APK artwork: $name"
        }
    } finally { $apk.Dispose() }
}
Write-Output "PASS: $checks resource/configuration checks, including the preserved source pixels and adaptive transparency."
