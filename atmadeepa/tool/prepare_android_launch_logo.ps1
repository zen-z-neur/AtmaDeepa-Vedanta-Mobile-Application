$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$projectDirectory = Split-Path -Parent $PSScriptRoot
$sourcePath = Join-Path $projectDirectory 'assets\branding\logo_round.png'
$targetDirectory = Join-Path $projectDirectory 'android\app\src\main\res\drawable-nodpi'
New-Item -ItemType Directory -Path $targetDirectory -Force | Out-Null

# Android 12+ supplies a 160dp splash icon container. At 512x512 canvas,
# the original 512x512 Aum-and-diya logo exactly matches Flutter's 160dp logo,
# ensuring 0px size discrepancy during the splash screen transition.
$source = [System.Drawing.Bitmap]::FromFile($sourcePath)
$canvasSize = 512
$canvas = [System.Drawing.Bitmap]::new(
    $canvasSize, $canvasSize,
    [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
)
try {
    $offsetX = ($canvasSize - $source.Width) / 2
    $offsetY = ($canvasSize - $source.Height) / 2
    # Copy raw pixel rows. GDI drawing can round colors on translucent edges,
    # even with SourceCopy, so no drawing/resampling operation is used here.
    $sourceData = $source.LockBits(
        [System.Drawing.Rectangle]::new(0, 0, $source.Width, $source.Height),
        [System.Drawing.Imaging.ImageLockMode]::ReadOnly,
        [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
    )
    $targetData = $canvas.LockBits(
        [System.Drawing.Rectangle]::new(0, 0, $canvasSize, $canvasSize),
        [System.Drawing.Imaging.ImageLockMode]::WriteOnly,
        [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
    )
    try {
        $rowBytes = [byte[]]::new($source.Width * 4)
        for ($row = 0; $row -lt $source.Height; $row++) {
            $sourceRow = [IntPtr]::Add($sourceData.Scan0, $row * $sourceData.Stride)
            $targetRow = [IntPtr]::Add(
                $targetData.Scan0,
                ($row + $offsetY) * $targetData.Stride + $offsetX * 4
            )
            [System.Runtime.InteropServices.Marshal]::Copy(
                $sourceRow, $rowBytes, 0, $rowBytes.Length
            )
            [System.Runtime.InteropServices.Marshal]::Copy(
                $rowBytes, 0, $targetRow, $rowBytes.Length
            )
        }
    } finally {
        $source.UnlockBits($sourceData)
        $canvas.UnlockBits($targetData)
    }
    $canvas.Save(
        (Join-Path $targetDirectory 'launch_logo_padded.png'),
        [System.Drawing.Imaging.ImageFormat]::Png
    )
} finally {
    $canvas.Dispose()
    $source.Dispose()
}
