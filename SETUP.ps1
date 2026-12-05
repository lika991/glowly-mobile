$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  $paths = @('D:\soft\flutter_windows_3.41.6-stable\flutter\bin','D:\IT Folder\mobile\flutter\bin','D:\flutter\bin','C:\flutter\bin','C:\src\flutter\bin')
  $flutterPath = $paths | Where-Object { Test-Path "$_\flutter.bat" } | Select-Object -First 1
  if (-not $flutterPath) { throw 'Flutter SDK not found. Add its bin directory to PATH.' }
  $env:Path += ";$flutterPath"
}
# Generate platform scaffolding in a separate folder, then copy only platform files.
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ('glowly_' + [guid]::NewGuid().ToString('N'))
flutter create --project-name glowly_mobile --platforms=android,web,windows,ios --no-pub $temp
if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }
foreach ($p in @('android','web','windows','ios','.metadata')) { if (-not (Test-Path $p)) { Copy-Item (Join-Path $temp $p) -Destination . -Recurse } }
Remove-Item $temp -Recurse -Force
$manifest = 'android\app\src\main\AndroidManifest.xml'
if (Test-Path $manifest) {
  $xml = Get-Content $manifest -Raw
  if ($xml -notmatch 'android.permission.INTERNET') { $xml = $xml -replace '(<manifest[^>]*>)', '$1<uses-permission android:name="android.permission.INTERNET" />' }
  if ($xml -notmatch 'usesCleartextTraffic') { $xml = $xml -replace '<application', '<application android:usesCleartextTraffic="true"' }
  Set-Content $manifest $xml -Encoding UTF8
}
flutter pub get
if ($LASTEXITCODE -ne 0) { throw 'pub get failed' }
flutter analyze
flutter test
Write-Host 'Run: flutter run -d chrome --web-port=3006'
