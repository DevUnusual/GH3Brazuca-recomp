# Dot-sourced by build.ps1. Initialize-Toolchain downloads a portable clang (llvm-mingw), CMake and Ninja into
# toolchain\ (about 250 MB download, 500 MB on disk; no installer, no admin rights, no Visual Studio, no Vulkan SDK)
# and puts them first on this session's PATH.

# Third-party pieces are pinned and checked, never "latest":
$script:ToolchainPackages = @(
    @{ Name = 'llvm-mingw-20261117-ucrt-x86_64'; Sha256 = '4d002e330a0f703625aa5ccbc37e96f8f824413e163bfc7336774aabd2c3a412'
       Url = 'https://github.com/mstorsjo/llvm-mingw/releases/download/20261117/llvm-mingw-20261117-ucrt-x86_64.zip'
       Bin = 'llvm-mingw-20261117-ucrt-x86_64\bin'
       Prune = 'armv7-w64-mingw32', 'i686-w64-mingw32', 'aarch64-w64-mingw32', 'python', 'lib\clang\23\lib\linux' },
    @{ Name = 'cmake-4.5.1-windows-x86_64'; Sha256 = 'bfe6eadb245dc8213e0d3feea316b520cb2aae92f5667ffd76059ba6b05c430c'
       Url = 'https://github.com/Kitware/CMake/releases/download/v4.5.1/cmake-4.5.1-windows-x86_64.zip'
       Bin = 'cmake-4.5.1-windows-x86_64\bin'; Prune = 'doc', 'man' },
    @{ Name = 'ninja-1.13.2'; Sha256 = '07fc8261b42b20e71d1720b39068c2e14ffcee6396b76fb7a795fb460b78dc65'
       Url = 'https://github.com/ninja-build/ninja/releases/download/v1.13.2/ninja-win.zip'; Bin = '.' }
)

# CMake options for a new build dir made with this toolchain.
$script:ToolchainCMakeOptions = @('-DCMAKE_C_COMPILER=clang', '-DCMAKE_CXX_COMPILER=clang++', '-DCMAKE_RC_COMPILER=llvm-windres')

function Get-ToolchainPackage($Package) {
    $tc = Join-Path $PSScriptRoot 'toolchain'
    $dir = Join-Path $tc $Package.Name
    if (-not (Test-Path -LiteralPath (Join-Path $dir '.extracted'))) {
        if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
        New-Item -ItemType Directory -Force $dir | Out-Null
        $zip = Join-Path $tc ($Package.Name + '.zip')
        if (-not (Test-Path -LiteralPath $zip) -or (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $Package.Sha256) {
            Write-Host "Downloading $($Package.Url)"
            & curl.exe -L --fail --retry 3 -o $zip $Package.Url
            if ($LASTEXITCODE -ne 0) { throw "Download failed: $($Package.Url)" }
        }
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $Package.Sha256) {
            Remove-Item -LiteralPath $zip -Force
            throw "Hash mismatch for $($Package.Url) (download deleted)"
        }
        & tar.exe -xf $zip -C $dir
        if ($LASTEXITCODE -ne 0) { throw "Could not extract $zip" }
        # Other CPU targets, lldb's Python, Linux runtimes and docs: unused by this x86_64 Windows build.
        $top = Join-Path $dir (Split-Path $Package.Bin)
        foreach ($path in @($Package.Prune)) { if ($path) { Remove-Item -LiteralPath (Join-Path $top $path) -Recurse -Force } }
        Remove-Item -LiteralPath $zip -Force
        Set-Content -LiteralPath (Join-Path $dir '.extracted') -Value $Package.Sha256
    }
    (Resolve-Path -LiteralPath (Join-Path $dir $Package.Bin)).Path
}

function Initialize-Toolchain {
    New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot 'toolchain') | Out-Null
    $bins = foreach ($package in $script:ToolchainPackages) { Get-ToolchainPackage $package }
    $env:PATH = (@($bins) + $env:PATH) -join ';'
    # Under MinGW the runtime takes Vulkan from Vulkan-Headers + the driver's vulkan-1.dll; an SDK is never used.
    Remove-Item Env:VULKAN_SDK -ErrorAction SilentlyContinue
}

# The CMake generator a build dir was configured with, or nothing for a new dir. A dir an older run made with the
# Visual Studio generator keeps it (nothing is rebuilt from scratch, no toolchain needed).
function Get-CachedGenerator([string]$BuildDir) {
    $cache = Join-Path $BuildDir 'CMakeCache.txt'
    if (-not (Test-Path $cache)) { return $null }
    $m = Select-String -Path $cache -Pattern '^CMAKE_GENERATOR:INTERNAL=(.*)$' | Select-Object -First 1
    if ($m) { $m.Matches[0].Groups[1].Value }
}
