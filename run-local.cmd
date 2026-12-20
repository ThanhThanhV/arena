@echo off
rem Chay Academy Arena (cong 8080) khong can IntelliJ — goi run-local.ps1 cung thu muc.
rem Yeu cau: MySQL dang chay (root / 123456, hoac dat DB_USERNAME / DB_PASSWORD), cong 8080 dang trong.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run-local.ps1"
echo.
echo Server da dung (ma thoat %ERRORLEVEL%).
pause
