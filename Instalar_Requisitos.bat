@echo off
rem Opcional: instala de uma vez o que o build precisa (Git, Python, 7-Zip). O que ja estiver
rem instalado e ignorado. Compilador, CMake e Ninja NAO estao aqui: o build.ps1 baixa portateis (toolchain.ps1).
setlocal
where winget >nul 2>&1 || (echo winget nao encontrado. Atualize o "App Installer" na Microsoft Store, ou instale a mao: veja o README. & pause & exit /b 1)
for %%P in (Git.Git Python.Python.3.12 7zip.7zip) do (
    echo.
    echo === %%P ===
    winget install --id %%P --exact --silent --accept-package-agreements --accept-source-agreements
)
echo.
echo Pronto. FECHE esta janela e abra "GH3 Brazucas.exe" de novo (o PATH so atualiza em programas novos).
pause
