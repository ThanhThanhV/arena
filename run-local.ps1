$ErrorActionPreference = "Stop"

$jdk21 = "C:\Users\ADMIN\.jdks\ms-21.0.11"
if (Test-Path $jdk21) {
    $env:JAVA_HOME = $jdk21
    $env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
}

$mvnCmd = Get-Command mvn -ErrorAction SilentlyContinue
if ($mvnCmd) {
    $mvn = $mvnCmd.Source
} else {
    $bundled = "C:\Program Files\JetBrains\IntelliJ IDEA 2024.1.2\plugins\maven\lib\maven3\bin\mvn.cmd"
    if (Test-Path $bundled) {
        $mvn = $bundled
    } else {
        Write-Error "Khong tim thay Maven (mvn). Vui long cai Maven hoac them vao PATH."
        exit 1
    }
}

# Chay cuc bo: tai khoan test (starter kit) + luon giu ~1 ty moi loai tai nguyen
$env:ACADEMY_STARTER_TEST_MODE = "true"
$env:ACADEMY_KEEP_RESOURCES = "true"
# Client classic (tai hien ban goc): thu muc assets cua APK goc da giai nen
$env:ACADEMY_CLASSIC_GAME_DIR = "C:\Users\ADMIN\Downloads\game\assets"

# Sinh bảng EffectPerfor (bao gồm mapping riêng 52517 của Gojo) trước khi mở client.
# effects.json nằm trong thư mục pack bị gitignore, vì vậy phải tạo lại ở máy local.
$pythonCmd = Get-Command python -ErrorAction SilentlyContinue
if (-not $pythonCmd) {
    throw "Khong tim thay Python. Can Python de sinh classic/effects.json tu APK assets."
}
$packDir = Join-Path $PSScriptRoot "src\main\resources\static\assets\hvbv-pack"
$effectsGenerator = Join-Path $PSScriptRoot "art-src\tools\hvbv_classic_effects.py"
Write-Host "Generating original TAB_EffectPerfor mapping..."
& $pythonCmd.Source -I $effectsGenerator $env:ACADEMY_CLASSIC_GAME_DIR $packDir
if ($LASTEXITCODE -ne 0) {
    throw "Khong the sinh effects.json tu APK assets; dung khoi dong de tranh dung fallback animation."
}

Write-Host "Using JAVA_HOME: $env:JAVA_HOME"
Write-Host "Using Maven: $mvn"
Set-Location $PSScriptRoot
& $mvn spring-boot:run
