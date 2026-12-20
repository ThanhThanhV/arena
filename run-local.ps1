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
$env:PYTHONUTF8 = "1"
$env:PYTHONIOENCODING = "utf-8"
$packDir = Join-Path $PSScriptRoot "src\main\resources\static\assets\hvbv-pack"
$effectsGenerator = Join-Path $PSScriptRoot "art-src\tools\hvbv_classic_effects.py"
$realPython = $null
foreach ($cmd in (Get-Command python, python3 -All -ErrorAction SilentlyContinue)) {
    if ($cmd.Source -and ($cmd.Source -notlike "*\WindowsApps\*")) {
        $realPython = $cmd.Source
        break
    }
}
Write-Host "Generating original TAB_EffectPerfor mapping..."
if ($realPython) {
    & $realPython -I $effectsGenerator $env:ACADEMY_CLASSIC_GAME_DIR $packDir
} elseif (Get-Command uv -ErrorAction SilentlyContinue) {
    uv run python -I $effectsGenerator $env:ACADEMY_CLASSIC_GAME_DIR $packDir
} else {
    throw "Khong tim thay Python that (hoac uv). Can Python de sinh classic/effects.json tu APK assets."
}
if ($LASTEXITCODE -ne 0) {
    throw "Khong the sinh effects.json tu APK assets; dung khoi dong de tranh dung fallback animation."
}

Write-Host "Using JAVA_HOME: $env:JAVA_HOME"
Write-Host "Using Maven: $mvn"
Set-Location $PSScriptRoot
& $mvn spring-boot:run
