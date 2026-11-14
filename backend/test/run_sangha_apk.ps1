param(
    [Parameter(Mandatory = $true)][string]$DeviceId,
    [Parameter(Mandatory = $true)][string]$ApkPath,
    [switch]$DemoBackend
)

$ErrorActionPreference = 'Stop'
if ($DemoBackend -and ($env:GCLOUD_PROJECT -ne 'demo-atmadeepa' -or
    $env:FIRESTORE_EMULATOR_HOST -ne '127.0.0.1:8080' -or
    $env:FIREBASE_AUTH_EMULATOR_HOST -ne '127.0.0.1:9099')) {
    throw 'Backend testing requires the isolated demo Auth and Firestore emulators.'
}
$sanghaApk = (Resolve-Path -LiteralPath $ApkPath).Path
$sanghaFlutterRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\atmadeepa'))
$sanghaStayAwake = (adb -s $DeviceId shell settings get global stay_on_while_plugged_in).Trim()
$sanghaOwnedPorts = @()
$sanghaForwardPort = $null
$sanghaOriginalMappings = @(adb -s $DeviceId reverse --list)
Push-Location -LiteralPath $sanghaFlutterRoot
try {
    if ($DemoBackend) {
        foreach ($sanghaPort in @(8080, 9099)) {
            $sanghaMapping = $sanghaOriginalMappings | Where-Object { $_ -match "\stcp:$sanghaPort\s" }
            if ($sanghaMapping -and $sanghaMapping -notmatch "\stcp:$sanghaPort\stcp:$sanghaPort(?:\s|$)") {
                throw 'An existing reverse mapping will not be overwritten.'
            }
            if (-not $sanghaMapping) {
                adb -s $DeviceId reverse "tcp:$sanghaPort" "tcp:$sanghaPort"
                if ($LASTEXITCODE -ne 0) { throw 'Could not connect the phone to the demo emulators.' }
                $sanghaOwnedPorts += $sanghaPort
            }
        }
    }
    adb -s $DeviceId shell svc power stayon true
    adb -s $DeviceId install -r $sanghaApk
    if ($LASTEXITCODE -ne 0) { throw 'Could not install the test APK.' }
    adb -s $DeviceId shell am start -S -n com.atmadeep.atmadeep/.MainActivity --ez enable-dart-profiling true --ez enable-checked-mode true --ez verify-entry-points true
    $sanghaVmLine = $null
    for ($sanghaAttempt = 0; $sanghaAttempt -lt 15; $sanghaAttempt++) {
        $sanghaAppPid = [string](adb -s $DeviceId shell pidof com.atmadeep.atmadeep)
        $sanghaAppPid = $sanghaAppPid.Trim()
        if (-not $sanghaAppPid) { Start-Sleep -Seconds 2; continue }
        $sanghaPidPattern = '\(\s*' + [regex]::Escape($sanghaAppPid) + '\)'
        $sanghaVmLine = adb -s $DeviceId shell logcat -d -v brief -s flutter |
            Select-String 'Dart VM service is listening' |
            Where-Object { $_.Line -match $sanghaPidPattern } | Select-Object -Last 1
        if ($sanghaVmLine) { break }
        Start-Sleep -Seconds 2
    }
    if (-not $sanghaVmLine) { throw 'No current test VM service was advertised; another phone session may have replaced this app.' }
    $sanghaVmMatch = [regex]::Match($sanghaVmLine.Line, 'http://127\.0\.0\.1:(\d+)/([^\s]+)')
    if (-not $sanghaVmMatch.Success) { throw 'The VM announcement was not recognised.' }
    $sanghaForwardPort = (adb -s $DeviceId forward tcp:0 ('tcp:' + $sanghaVmMatch.Groups[1].Value)).Trim()
    $sanghaVmUri = 'http://127.0.0.1:' + $sanghaForwardPort + '/' + $sanghaVmMatch.Groups[2].Value
    flutter drive --no-pub --no-dds --driver=test_driver/integration_test.dart --use-existing-app=$sanghaVmUri -d $DeviceId
    $sanghaResult = $LASTEXITCODE
} finally {
    if ($sanghaForwardPort) { adb -s $DeviceId forward --remove ('tcp:' + $sanghaForwardPort) }
    foreach ($sanghaPort in $sanghaOwnedPorts) { adb -s $DeviceId reverse --remove "tcp:$sanghaPort" }
    adb -s $DeviceId shell settings put global stay_on_while_plugged_in $sanghaStayAwake
    Pop-Location
}
exit $sanghaResult
