@echo off
rem Builds only "GH3 Brazucas.exe" (the launcher). Optional: build.ps1 already does this.
rem Needs CMake and Visual Studio 2022 Build Tools (see README).
setlocal
cd /d "%~dp0"
where cmake >nul 2>&1 || (echo CMake nao encontrado. Instale: winget install Kitware.CMake & pause & exit /b 1)
cmake -S launcher -B launcher\out -G "Visual Studio 17 2022" -A x64 || goto fail
cmake --build launcher\out --config Release || goto fail
copy /y "launcher\out\Release\GH3 Brazucas.exe" . >nul || goto fail
echo.
echo Pronto: "GH3 Brazucas.exe" criado nesta pasta.
pause
exit /b 0
:fail
echo.
echo Falhou. Veja a mensagem acima.
pause
exit /b 1
