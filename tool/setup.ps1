$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$base = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
flutter create --no-pub --org my.simpan --project-name simpanqr --platforms=android,ios $base
if ($LASTEXITCODE -ne 0) { throw 'Flutter scaffold generation failed' }
foreach ($platform in 'android','ios') {
    $source = Join-Path $base $platform
    $destination = Join-Path $PWD $platform
    robocopy $source $destination /E /XC /XN /XO /R:1 /W:1
    if ($LASTEXITCODE -ge 8) { throw 'Platform setup failed' }
}
# Draws the sliding cards of the Android 16 widget.
$gradle = Join-Path $PWD 'android/app/build.gradle.kts'
if (-not (Select-String -Quiet 'remote-creation-core' $gradle)) {
    Add-Content $gradle "`ndependencies {`n    implementation(`"androidx.compose.remote:remote-creation-core:1.0.0-alpha26`")`n}"
}
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'Unable to resolve packages' }
