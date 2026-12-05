$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$api = Join-Path $root 'api'
$mobile = Join-Path $root 'glowly_mobile'
$admin = Join-Path $root 'glowly-admin-owner-web'
$flutter = 'D:\IT Folder\mobile\flutter\bin\flutter.bat'

foreach ($path in @($api, $mobile, $admin)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Project folder not found: $path"
    }
}
if (-not (Test-Path (Join-Path $api '.env'))) {
    throw 'API .env is missing. Configure the API project first.'
}
if (-not (Test-Path (Join-Path $admin '.env'))) {
    throw 'Admin .env is missing. Run setup for the admin/owner website first.'
}
if (-not (Test-Path (Join-Path $admin 'vendor/autoload.php'))) {
    throw 'Admin PHP packages are missing. Run composer install in glowly-admin-owner-web.'
}
if (-not (Test-Path (Join-Path $admin 'node_modules/.bin/vite.cmd'))) {
    throw 'Admin frontend packages are missing. Run npm ci in glowly-admin-owner-web.'
}
if (-not (Test-Path -LiteralPath $flutter)) {
    throw "Flutter was not found at $flutter"
}

function Test-GlowlyPort($port) {
    return [bool](Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue | Select-Object -First 1)
}

function Wait-GlowlyUrl($url, $label) {
    for ($attempt = 0; $attempt -lt 60; $attempt++) {
        try {
            $null = Invoke-WebRequest -Uri $url -TimeoutSec 2 -UseBasicParsing
            return $true
        } catch {
            Start-Sleep -Seconds 1
        }
    }
    Write-Warning "$label did not respond at $url. Check its terminal window."
    return $false
}

function Start-GlowlyTerminal($title, $folder, $command) {
    $innerCommand = "`$Host.UI.RawUI.WindowTitle = '$title'; Set-Location -LiteralPath '$folder'; Write-Host '$title'; $command"
    $encodedCommand = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($innerCommand))
    Start-Process -FilePath 'powershell.exe' -ArgumentList @('-NoExit', '-EncodedCommand', $encodedCommand) -WindowStyle Normal | Out-Null
}

if (-not (Test-GlowlyPort 3306)) {
    throw 'MySQL is not running. Start MySQL from Laragon, then run this script again.'
}

if (-not (Test-GlowlyPort 8000)) {
    Start-GlowlyTerminal 'Glowly API - port 8000' $api 'php artisan serve --host=0.0.0.0 --port=8000'
} else {
    Write-Host 'API already running on port 8000.'
}
if (-not (Wait-GlowlyUrl 'http://127.0.0.1:8000/api/v1/salons' 'Glowly API')) {
    throw 'The API is not ready. Fix the API terminal error, then try again.'
}

if (-not (Test-GlowlyPort 8001)) {
    Start-GlowlyTerminal 'Glowly Admin - port 8001' $admin 'php artisan serve --host=127.0.0.1 --port=8001'
} else {
    Write-Host 'Admin website already running on port 8001.'
}

if (-not (Test-GlowlyPort 5173)) {
    $hotFile = Join-Path $admin 'public/hot'
    if (Test-Path -LiteralPath $hotFile) {
        Remove-Item -LiteralPath $hotFile -Force
    }
    Start-GlowlyTerminal 'Glowly Admin Vite - port 5173' $admin 'npm run dev'
} else {
    Write-Host 'Admin assets already served on port 5173.'
}

$hotFile = Join-Path $admin 'public/hot'
for ($attempt = 0; $attempt -lt 60 -and -not (Test-Path -LiteralPath $hotFile); $attempt++) {
    Start-Sleep -Seconds 1
}
if (-not (Test-Path -LiteralPath $hotFile)) {
    Write-Warning 'Vite did not create public/hot yet. Check the Glowly Admin Vite terminal.'
}
if (Wait-GlowlyUrl 'http://127.0.0.1:8001/login' 'Admin/Owner website') {
    Start-Process 'http://127.0.0.1:8001/login'
}
Write-Host ''
Write-Host 'Glowly API:       http://127.0.0.1:8000/api/v1'
Write-Host 'Admin/Owner web:  http://127.0.0.1:8001'
Write-Host 'Mobile:           launching in Chrome'
Write-Host 'Close the API, Admin, and Vite terminal windows to stop those services.'
Write-Host ''

Set-Location -LiteralPath $mobile
& $flutter run -d chrome

