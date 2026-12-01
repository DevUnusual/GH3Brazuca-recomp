@echo off
rem Builds only "GH3 Brazucas.exe" (the launcher). Optional: build.ps1 already does this.
rem Downloads a portable compiler, CMake and Ninja if needed (see toolchain.ps1).
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1 -LauncherOnly || goto fail
echo.
echo Pronto: "GH3 Brazucas.exe" criado nesta pasta.
pause
exit /b 0
:fail
echo.
echo Falhou. Veja a mensagem acima.
pause
exit /b 1
