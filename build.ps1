# Builds GH3 Brazucas 1 for PC from your own disc image.
# Usage: powershell -ExecutionPolicy Bypass -File build.ps1 -Iso "C:\path\GH3 Brazucas 1.iso"
# "GH3 Brazucas.exe" runs this itself on first start (it asks for the .iso) and passes -SkipLauncher.
param([Parameter(Mandatory)][string]$Iso, [int]$Jobs = 4, [switch]$SkipLauncher)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$base = 'e5636981a1c9de368f6b71e819c3dc188dfedbf4'
$runtime = Join-Path $root 'ps2recomp'
$sevenZip = 'C:\Program Files\7-Zip\7z.exe'

function Invoke-Step([string]$exe) {
    & $exe @args
    if ($LASTEXITCODE -ne 0) { throw "Failed ($LASTEXITCODE): $exe $args" }
}

foreach ($tool in 'git', 'cmake', 'python') {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { throw "$tool not found in PATH" }
}
if (-not (Test-Path $sevenZip)) { throw "7-Zip not found: $sevenZip" }
if (-not (Test-Path -LiteralPath $Iso -PathType Leaf)) { throw "ISO not found: $Iso" }
foreach ($file in 'recomp\gh3.toml', 'recomp\gh3_ghidra.csv', 'recomp\make_memcard.py', 'patches\ps2recomp-gh3.patch') {
    if (-not (Test-Path (Join-Path $root $file))) { throw "Missing repository file: $file (download the repository again)" }
}

Set-Location $root

# 1. ps2recomp runtime at the tested revision + GH3 changes
if (-not (Test-Path $runtime)) {
    Invoke-Step git clone --recursive https://github.com/ran-j/ps2recomp $runtime
    Invoke-Step git -C $runtime checkout -b gh3-runtime $base
    Invoke-Step git -C $runtime submodule update --init --recursive
    Invoke-Step git -C $runtime apply --whitespace=nowarn (Join-Path $root 'patches\ps2recomp-gh3.patch')
}

# 2. Extract the disc (UDF headers are broken, force ISO9660)
$elf = Join-Path $root 'gh3\iso\SLUS_216.72'
if (-not (Test-Path $elf)) { Invoke-Step $sevenZip x -tiso $Iso "-o$(Join-Path $root 'gh3\iso')" -y }

# 3. Recompiler tools, then translate the game ELF to C++
Invoke-Step cmake -S $runtime -B "$runtime\out\tools" -G 'Visual Studio 17 2022' -A x64 `
    -DPS2X_BUILD_RUNTIME=OFF -DPS2X_BUILD_TEST=OFF -DPS2X_BUILD_STUDIO=OFF
Invoke-Step cmake --build "$runtime\out\tools" --config Release --parallel $Jobs
Invoke-Step "$runtime\out\tools\ps2xRecomp\Release\ps2_recomp.exe" recomp\gh3.toml
Move-Item -Force "$runtime\ps2xRuntime\src\runner\ps2_recompiled_*.h" "$runtime\ps2xRuntime\include\"

# 4. Game executable (long: ~9.5k generated files)
Invoke-Step cmake -S $runtime -B "$runtime\out\game" -G 'Visual Studio 17 2022' -A x64 `
    -DPS2X_BUILD_RECOMP=OFF -DPS2X_BUILD_ANALYZER=OFF -DPS2X_BUILD_TEST=OFF -DPS2X_BUILD_STUDIO=OFF `
    -DPS2X_ENABLE_AGRESSIVE_LOGS=OFF
Invoke-Step cmake --build "$runtime\out\game" --config Release --parallel $Jobs

# 5. Empty memory card for saves
New-Item -ItemType Directory -Force (Join-Path $root 'mc0') | Out-Null
$card = Join-Path $root 'mc0\gh3_card.ps2'
if (-not (Test-Path $card)) { Invoke-Step python recomp\make_memcard.py $card }

# 6. "GH3 Brazucas.exe" in the repo root: starts the game (replaces the old .bat files)
if (-not $SkipLauncher) {
    Invoke-Step cmake -S (Join-Path $root 'launcher') -B (Join-Path $root 'launcher\out') -G 'Visual Studio 17 2022' -A x64
    Invoke-Step cmake --build (Join-Path $root 'launcher\out') --config Release
    Copy-Item -Force (Join-Path $root 'launcher\out\Release\GH3 Brazucas.exe') $root
}

Write-Host 'Done. Run "GH3 Brazucas.exe"'
