Add-Type -AssemblyName System.Drawing

$sourcePath = Join-Path $PSScriptRoot '..\assets\images\app_logo.png'
$targetPath = Join-Path $PSScriptRoot '..\windows\runner\resources\app_icon.ico'
$sizes = @(16, 24, 32, 48, 64, 128, 256)
$source = [System.Drawing.Bitmap]::FromFile((Resolve-Path $sourcePath))
$images = @()

try {
  foreach ($size in $sizes) {
    $bitmap = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $graphics.DrawImage($source, 0, 0, $size, $size)
    $graphics.Dispose()
    $stream = New-Object System.IO.MemoryStream
    $bitmap.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
    $images += ,@($size, $stream.ToArray())
    $stream.Dispose()
    $bitmap.Dispose()
  }

  # Replace atomically: Explorer may still have the previous ICO memory-mapped.
  # File.Replace works on both .NET Framework (PowerShell 5.1) and .NET (PowerShell 7).
  $temporaryPath = [System.IO.Path]::GetFullPath("$targetPath.tmp")
  $output = New-Object System.IO.FileStream($temporaryPath, [System.IO.FileMode]::Create)
  $writer = New-Object System.IO.BinaryWriter($output)
  $writer.Write([UInt16]0)
  $writer.Write([UInt16]1)
  $writer.Write([UInt16]$sizes.Count)
  $offset = 6 + (16 * $sizes.Count)
  foreach ($image in $images) {
    $size = $image[0]
    $bytes = $image[1]
    $writer.Write([Byte]($(if ($size -eq 256) { 0 } else { $size })))
    $writer.Write([Byte]$(if ($size -eq 256) { 0 } else { $size }))
    $writer.Write([Byte]0)
    $writer.Write([Byte]0)
    $writer.Write([UInt16]1)
    $writer.Write([UInt16]32)
    $writer.Write([UInt32]$bytes.Length)
    $writer.Write([UInt32]$offset)
    $offset += $bytes.Length
  }
  foreach ($image in $images) {
    $writer.Write([Byte[]]$image[1])
  }
  $writer.Dispose()
  $output.Dispose()
  $finalPath = [System.IO.Path]::GetFullPath($targetPath)
  if (Test-Path -LiteralPath $finalPath) {
    [System.IO.File]::Replace($temporaryPath, $finalPath, [NullString]::Value)
  } else {
    [System.IO.File]::Move($temporaryPath, $finalPath)
  }
} finally {
  $source.Dispose()
}
