param([Parameter(Mandatory = $true)][string]$DeviceId)

$ErrorActionPreference = 'Stop'
if ($env:GCLOUD_PROJECT -ne 'demo-atmadeepa' -or
    $env:FIRESTORE_EMULATOR_HOST -ne '127.0.0.1:8080' -or
    $env:FIREBASE_AUTH_EMULATOR_HOST -ne '127.0.0.1:9099') {
    throw 'This journey requires the isolated demo-atmadeepa Auth and Firestore emulators.'
}
$sanghaFlutterRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..\atmadeepa'))
$sanghaOriginalMappings = @(adb -s $DeviceId reverse --list)
$sanghaOwnedPorts = @()
foreach ($sanghaPort in @(8080, 9099)) {
    $sanghaExisting = $sanghaOriginalMappings | Where-Object { $_ -match "\stcp:$sanghaPort\s" }
    if ($sanghaExisting -and $sanghaExisting -notmatch "\stcp:$sanghaPort\stcp:$sanghaPort(?:\s|$)") {
        throw "An existing reverse mapping uses port $sanghaPort. It will not be overwritten."
    }
}
Push-Location -LiteralPath $sanghaFlutterRoot
try {
    foreach ($sanghaPort in @(8080, 9099)) {
        if (-not ($sanghaOriginalMappings | Where-Object { $_ -match "\stcp:$sanghaPort\s" })) {
            adb -s $DeviceId reverse "tcp:$sanghaPort" "tcp:$sanghaPort"
            if ($LASTEXITCODE -ne 0) { throw 'Could not connect the phone to the local emulators.' }
            $sanghaOwnedPorts += $sanghaPort
        }
    }
    flutter drive --no-pub --dart-define=SANGHA_EMULATOR_TEST=true --driver=test_driver/integration_test.dart --target=integration_test/sangha_backend_test.dart -d $DeviceId
    exit $LASTEXITCODE
} finally {
    foreach ($sanghaPort in $sanghaOwnedPorts) { adb -s $DeviceId reverse --remove "tcp:$sanghaPort" }
    Pop-Location
}
