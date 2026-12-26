<#
.SYNOPSIS
    Unified build and packaging script for SnakeGame across all 11 language implementations.
.PARAMETER Target
    Target to build: all, cpp, csharp, c3, spice, pascalabc, rakupp, zig, lua, go, rust, python.
.PARAMETER Configuration
    Build configuration for C++ and C#: Release (default) or Debug.
.PARAMETER Package
    Collect built artifacts into dist/ and generate release .zip archives.
.PARAMETER Strict
    Fail if any compiler in "all" mode is missing on the system (by default missing optional compilers are marked SKIP).
#>
[CmdletBinding()]
param(
    [ValidateSet('all', 'cpp', 'csharp', 'c3', 'spice', 'pascalabc', 'rakupp', 'zig', 'lua', 'go', 'rust', 'python')]
    [string]$Target = 'all',

    [ValidateSet('Release', 'Debug')]
    [string]$Configuration = 'Release',

    [switch]$Package,
    [switch]$Strict
)

$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$SharedAssets = Join-Path $Root 'shared\assets'
$SharedRaylibInc = Join-Path $Root 'shared\raylib\include'
$SharedRaylibLib = Join-Path $Root 'shared\raylib\lib\x64'
$DistDir = Join-Path $Root 'dist'

$Results = [System.Collections.Generic.List[pscustomobject]]::new()

function Add-Result {
    param([string]$Lang, [string]$Status, [string]$Detail)
    $Results.Add([pscustomobject]@{ Language = $Lang; Status = $Status; Detail = $Detail })
    $color = switch ($Status) { 'PASS' { 'Green' } 'SKIP' { 'Yellow' } default { 'Red' } }
    Write-Host ("[{0}] {1}: {2}" -f $Status, $Lang, $Detail) -ForegroundColor $color
}

function Find-MSBuild {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path $vswhere) {
        $vsPath = & $vswhere -latest -requires Microsoft.Component.MSBuild -property installationPath 2>$null | Select-Object -First 1
        if ($vsPath) {
            $cand = Join-Path $vsPath 'MSBuild\Current\Bin\MSBuild.exe'
            if (Test-Path $cand) { return $cand }
        }
    }
    $cmd = Get-Command msbuild -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Resolve-ExePath {
    param([string]$CommandName, [string[]]$FallbackPaths)
    $cmd = Get-Command $CommandName -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($p in $FallbackPaths) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

function Find-VcVars64 {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path $vswhere) {
        $vsPath = & $vswhere -latest -property installationPath 2>$null | Select-Object -First 1
        if ($vsPath) {
            $cand = Join-Path $vsPath 'VC\Auxiliary\Build\vcvars64.bat'
            if (Test-Path $cand) { return $cand }
        }
    }
    return $null
}

function Stage-SharedResources {
    param([string]$ImplDir, [string]$ResSubdir = 'resources')
    $dest = Join-Path $ImplDir $ResSubdir
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Copy-Item "$SharedAssets\*" $dest -Force
}

function Stage-Raylib {
    param([string]$ImplDir, [switch]$IncludeHeader, [switch]$CopyDllToRoot)
    $libDir = Join-Path $ImplDir 'libs'
    New-Item -ItemType Directory -Force -Path $libDir | Out-Null
    Copy-Item "$SharedRaylibLib\*" $libDir -Force
    if ($IncludeHeader) {
        $incDir = Join-Path $ImplDir 'include'
        New-Item -ItemType Directory -Force -Path $incDir | Out-Null
        Copy-Item "$SharedRaylibInc\raylib.h" $incDir -Force
    }
    if ($CopyDllToRoot) {
        Copy-Item "$SharedRaylibLib\raylib.dll" $ImplDir -Force
    }
}

$targetsToRun = if ($Target -eq 'all') { @('cpp', 'csharp', 'c3', 'spice', 'pascalabc', 'rakupp', 'zig', 'lua', 'go', 'rust', 'python') } else { @($Target) }

if ($Package) {
    if ($Target -eq 'all' -and (Test-Path $DistDir)) { Remove-Item $DistDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
}

# 1. C++
if ($targetsToRun -contains 'cpp') {
    $cppDir = Join-Path $Root 'implementations\cpp'
    $msbuild = Find-MSBuild
    if (-not $msbuild) {
        Add-Result 'C++' ($(if ($Strict -or $Target -eq 'cpp') { 'FAIL' } else { 'SKIP' })) 'MSBuild.exe not found'
    } else {
        try {
            $pkgTarget = Join-Path $cppDir 'packages\raylib.5.5.0\build\native\raylib.targets'
            if (-not (Test-Path $pkgTarget)) {
                $nuget = Get-Command nuget -ErrorAction SilentlyContinue
                $localPkg = 'c:\Projects\SnakeGame-CPlusPlus\packages\raylib.5.5.0'
                if ($nuget) {
                    & $nuget.Source restore (Join-Path $cppDir 'SnakeGame\packages.config') -PackagesDirectory (Join-Path $cppDir 'packages') -NonInteractive | Out-Null
                } elseif (Test-Path $localPkg) {
                    New-Item -ItemType Directory -Force -Path (Join-Path $cppDir 'packages') | Out-Null
                    Copy-Item $localPkg (Join-Path $cppDir 'packages\raylib.5.5.0') -Recurse -Force
                }
            }
            Stage-SharedResources -ImplDir (Join-Path $cppDir 'SnakeGame') -ResSubdir '.'
            & $msbuild (Join-Path $cppDir 'SnakeGame\SnakeGame.vcxproj') "/p:Configuration=$Configuration" /p:Platform=x64 /m /nologo /v:minimal
            if ($LASTEXITCODE -ne 0) { throw "MSBuild exited with $LASTEXITCODE" }
            $exe = Join-Path $cppDir "SnakeGame\x64\$Configuration\SnakeGame.exe"
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-CPP'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
                Copy-Item $exe (Join-Path $pkgDir 'SnakeGame-CPP.exe') -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-CPP-win-x64.zip') -Force
            }
            Add-Result 'C++' 'PASS' $exe
        } catch {
            Add-Result 'C++' 'FAIL' $_.Exception.Message
        }
    }
}

# 2. C#
if ($targetsToRun -contains 'csharp') {
    $csDir = Join-Path $Root 'implementations\csharp'
    $dotnet = Get-Command dotnet -ErrorAction SilentlyContinue
    if (-not $dotnet) {
        Add-Result 'C#' ($(if ($Strict -or $Target -eq 'csharp') { 'FAIL' } else { 'SKIP' })) 'dotnet CLI not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $csDir -ResSubdir 'Resources'
            & $dotnet.Source build (Join-Path $csDir 'SnakeGame C#.csproj') -c $Configuration --nologo
            if ($LASTEXITCODE -ne 0) { throw "dotnet build exited with $LASTEXITCODE" }
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-CSharp'
                & $dotnet.Source publish (Join-Path $csDir 'SnakeGame C#.csproj') -c $Configuration -r win-x64 --self-contained false -o $pkgDir --nologo
                if ($LASTEXITCODE -ne 0) { throw "dotnet publish exited with $LASTEXITCODE" }
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-CSharp-win-x64.zip') -Force
            }
            Add-Result 'C#' 'PASS' (Join-Path $csDir "bin\$Configuration\net10.0\SnakeGame C#.exe")
        } catch {
            Add-Result 'C#' 'FAIL' $_.Exception.Message
        }
    }
}

# 3. C3
if ($targetsToRun -contains 'c3') {
    $c3Dir = Join-Path $Root 'implementations\c3'
    $c3c = Resolve-ExePath 'c3c' @("$env:USERPROFILE\.c3\c3c.exe")
    if (-not $c3c) {
        Add-Result 'C3' ($(if ($Strict -or $Target -eq 'c3') { 'FAIL' } else { 'SKIP' })) 'c3c not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $c3Dir -ResSubdir 'resources'
            Stage-Raylib -ImplDir $c3Dir
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            if ($windres -and (Test-Path (Join-Path $c3Dir 'resources\app.rc'))) {
                & $windres.Source -I (Join-Path $c3Dir 'resources') -i (Join-Path $c3Dir 'resources\app.rc') -O res -o (Join-Path $c3Dir 'resources\app.res')
            }
            Push-Location $c3Dir
            try {
                & $c3c build
                if ($LASTEXITCODE -ne 0) { throw "c3c exited with $LASTEXITCODE" }
            } finally { Pop-Location }
            $exe = Join-Path $c3Dir 'build\snake_c3.exe'
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-C3'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
                Copy-Item $exe (Join-Path $pkgDir 'SnakeGame-C3.exe') -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-C3-win-x64.zip') -Force
            }
            Add-Result 'C3' 'PASS' $exe
        } catch {
            Add-Result 'C3' 'FAIL' $_.Exception.Message
        }
    }
}

# 4. Spice
if ($targetsToRun -contains 'spice') {
    $spiceDir = Join-Path $Root 'implementations\spice'
    $spice = Resolve-ExePath 'spice' @("${env:ProgramFiles(x86)}\Spice\spice.exe", "${env:ProgramFiles}\Spice\spice.exe")
    if (-not $spice) {
        Add-Result 'Spice' ($(if ($Strict -or $Target -eq 'spice') { 'FAIL' } else { 'SKIP' })) 'spice compiler not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $spiceDir -ResSubdir 'resources'
            Stage-Raylib -ImplDir $spiceDir -IncludeHeader -CopyDllToRoot
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            if ($windres -and (Test-Path (Join-Path $spiceDir 'resources\app.rc'))) {
                & $windres.Source -I (Join-Path $spiceDir 'resources') -i (Join-Path $spiceDir 'resources\app.rc') -O coff -o (Join-Path $spiceDir 'resources\app.o')
            }
            Push-Location $spiceDir
            try {
                & $spice build -m release 'src\main.spice' -o 'SnakeGame-Spice.exe'
                if ($LASTEXITCODE -ne 0) { throw "spice exited with $LASTEXITCODE" }
            } finally { Pop-Location }
            $exe = Join-Path $spiceDir 'SnakeGame-Spice.exe'
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-Spice'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
                Copy-Item $exe $pkgDir -Force
                Copy-Item (Join-Path $spiceDir 'raylib.dll') $pkgDir -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-Spice-win-x64.zip') -Force
            }
            Add-Result 'Spice' 'PASS' $exe
        } catch {
            Add-Result 'Spice' 'FAIL' $_.Exception.Message
        }
    }
}

# 5. PascalABC.NET
if ($targetsToRun -contains 'pascalabc') {
    $pasDir = Join-Path $Root 'implementations\pascalabc'
    $pabc = Resolve-ExePath 'pabcnetcclear' @("${env:ProgramFiles(x86)}\PascalABC.NET\pabcnetcclear.exe")
    if (-not $pabc) {
        Add-Result 'PascalABC.NET' ($(if ($Strict -or $Target -eq 'pascalabc') { 'FAIL' } else { 'SKIP' })) 'pabcnetcclear.exe not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $pasDir -ResSubdir 'resources'
            Stage-Raylib -ImplDir $pasDir -CopyDllToRoot
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            if ($windres -and (Test-Path (Join-Path $pasDir 'resources\app.rc'))) {
                & $windres.Source -I (Join-Path $pasDir 'resources') -i (Join-Path $pasDir 'resources\app.rc') -O res -o (Join-Path $pasDir 'resources\app.res')
            }
            Push-Location $pasDir
            try {
                & $pabc /Debug:0 'SnakeGame.pas'
                if ($LASTEXITCODE -ne 0) { throw "pabcnetcclear exited with $LASTEXITCODE" }
            } finally { Pop-Location }
            $exe = Join-Path $pasDir 'SnakeGame.exe'
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-PascalABC'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
                Copy-Item $exe (Join-Path $pkgDir 'SnakeGame-PascalABC.exe') -Force
                Copy-Item (Join-Path $pasDir 'raylib.dll') $pkgDir -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-PascalABC-win-x64.zip') -Force
            }
            Add-Result 'PascalABC.NET' 'PASS' $exe
        } catch {
            Add-Result 'PascalABC.NET' 'FAIL' $_.Exception.Message
        }
    }
}

# 6. Raku++
if ($targetsToRun -contains 'rakupp') {
    $rakuDir = Join-Path $Root 'implementations\rakupp'
    $vcvars = Find-VcVars64
    $rakupp = Resolve-ExePath 'rakupp' @("$env:LOCALAPPDATA\Programs\rakupp\bin\rakupp.exe")
    if (-not $vcvars) {
        Add-Result 'Raku++' ($(if ($Strict -or $Target -eq 'rakupp') { 'FAIL' } else { 'SKIP' })) 'MSVC vcvars64.bat not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $rakuDir -ResSubdir 'resources'
            Stage-Raylib -ImplDir $rakuDir -IncludeHeader
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            if ($windres -and (Test-Path (Join-Path $rakuDir 'bridge\app.rc'))) {
                & $windres.Source -I (Join-Path $rakuDir 'bridge') -i (Join-Path $rakuDir 'bridge\app.rc') -O res -o (Join-Path $rakuDir 'bridge\app.res')
            }
            cmd /c "call `"$vcvars`" >nul && cd /d `"$rakuDir`" && cl /nologo /O2 /MD /LD bridge\raylib_bridge.c bridge\assets_data.c bridge\app.res /Fe:raylib_raku_bridge.dll /Fo:bridge\ /link libs\raylib.lib winmm.lib kernel32.lib user32.lib gdi32.lib shell32.lib && cl /nologo /O2 /D_UNICODE /DUNICODE `"$Root\shared\tools\raku_launcher.c`" bridge\app.res /Fe:SnakeGame-RakuPP.exe /Fo:bridge\ /link user32.lib /SUBSYSTEM:WINDOWS"
            if ($LASTEXITCODE -ne 0) { throw "cl.exe exited with $LASTEXITCODE" }
            if ($rakupp) {
                Push-Location $rakuDir
                try {
                    & $rakupp -I lib -c SnakeGame.raku
                    if ($LASTEXITCODE -ne 0) { throw "rakupp syntax check exited with $LASTEXITCODE" }
                } finally { Pop-Location }
            }
            $dll = Join-Path $rakuDir 'raylib_raku_bridge.dll'
            $rakuExe = Join-Path $rakuDir 'SnakeGame-RakuPP.exe'
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-RakuPP'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path (Join-Path $pkgDir 'lib\Snake') | Out-Null
                Copy-Item $rakuExe $pkgDir -Force
                Copy-Item (Join-Path $rakuDir 'SnakeGame.raku') $pkgDir -Force
                Copy-Item (Join-Path $rakuDir 'run.bat') $pkgDir -Force
                Copy-Item $dll $pkgDir -Force
                Copy-Item (Join-Path $rakuDir 'lib\Snake\*') (Join-Path $pkgDir 'lib\Snake\') -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-RakuPP-win-x64.zip') -Force
            }
            Add-Result 'Raku++' 'PASS' $dll
        } catch {
            Add-Result 'Raku++' 'FAIL' $_.Exception.Message
        }
    }
}

# 7. Zig
if ($targetsToRun -contains 'zig') {
    $zigDir = Join-Path $Root 'implementations\zig'
    $zig = Resolve-ExePath 'zig' @("$env:LOCALAPPDATA\Microsoft\WinGet\Links\zig.exe")
    if (-not $zig) {
        Add-Result 'Zig' ($(if ($Strict -or $Target -eq 'zig') { 'FAIL' } else { 'SKIP' })) 'zig not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $zigDir -ResSubdir 'resources'
            Stage-Raylib -ImplDir $zigDir -CopyDllToRoot
            $resObj = Join-Path $zigDir 'resources\app.obj'
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            if ($windres -and (Test-Path (Join-Path $zigDir 'resources\app.rc'))) {
                & $windres.Source -I (Join-Path $zigDir 'resources') -i (Join-Path $zigDir 'resources\app.rc') -O coff -o $resObj
                if ($LASTEXITCODE -ne 0) { throw "windres exited with $LASTEXITCODE" }
            } elseif ((Get-Command rc -ErrorAction SilentlyContinue) -and (Get-Command cvtres -ErrorAction SilentlyContinue)) {
                $resTmp = Join-Path $zigDir 'resources\app.res'
                & rc /nologo /i (Join-Path $zigDir 'resources') /fo $resTmp (Join-Path $zigDir 'resources\app.rc')
                if ($LASTEXITCODE -ne 0) { throw "rc.exe exited with $LASTEXITCODE" }
                & cvtres /NOLOGO /MACHINE:X64 "/OUT:$resObj" $resTmp
                if ($LASTEXITCODE -ne 0) { throw "cvtres.exe exited with $LASTEXITCODE" }
            }
            $zigArgs = @('build-exe', 'SnakeGame.zig')
            if (Test-Path $resObj) { $zigArgs += 'resources\app.obj' }
            $zigArgs += @('libs\raylibdll.lib', '-lc', '-OReleaseFast', '--subsystem', 'windows', '--name', 'SnakeGame-Zig')
            Push-Location $zigDir
            try {
                & $zig @zigArgs
                if ($LASTEXITCODE -ne 0) { throw "zig build-exe exited with $LASTEXITCODE" }
            } finally { Pop-Location }
            $exe = Join-Path $zigDir 'SnakeGame-Zig.exe'
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-Zig'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
                Copy-Item $exe $pkgDir -Force
                Copy-Item (Join-Path $zigDir 'raylib.dll') $pkgDir -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-Zig-win-x64.zip') -Force
            }
            Add-Result 'Zig' 'PASS' $exe
        } catch {
            Add-Result 'Zig' 'FAIL' $_.Exception.Message
        }
    }
}

# 8. Lua (ReiLua)
if ($targetsToRun -contains 'lua') {
    $luaDir = Join-Path $Root 'implementations\lua'
    try {
        Stage-SharedResources -ImplDir $luaDir -ResSubdir 'resources'
        $luaExe = Join-Path $luaDir 'SnakeGame-Lua.exe'
        if (-not (Test-Path $luaExe)) {
            $candidates = @($env:REILUA_EXE, 'c:\Projects\SnakeGame-Lua\SnakeGame-Lua.exe')
            foreach ($cand in $candidates) {
                if ($cand -and (Test-Path $cand)) {
                    Copy-Item $cand $luaExe -Force
                    break
                }
            }
        }
        if (-not (Test-Path $luaExe)) {
            $msg = 'SnakeGame-Lua.exe (ReiLua) not found (set REILUA_EXE or run ReiLua install)'
            Add-Result 'Lua' ($(if ($Strict -or $Target -eq 'lua') { 'FAIL' } else { 'SKIP' })) $msg
        } else {
            $resPath = Join-Path $luaDir 'resources\app.res'
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            if ($windres -and (Test-Path (Join-Path $luaDir 'resources\app.rc'))) {
                & $windres.Source -I (Join-Path $luaDir 'resources') -i (Join-Path $luaDir 'resources\app.rc') -O res -o $resPath
                if ($LASTEXITCODE -ne 0) { throw "windres exited with $LASTEXITCODE" }
            } elseif ((Get-Command rc -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $luaDir 'resources\app.rc'))) {
                & rc /nologo /i (Join-Path $luaDir 'resources') /fo $resPath (Join-Path $luaDir 'resources\app.rc')
                if ($LASTEXITCODE -ne 0) { throw "rc.exe exited with $LASTEXITCODE" }
            }
            if (Test-Path $resPath) {
                & (Join-Path $Root 'shared\tools\Stamp-ExeResources.ps1') -ExePath $luaExe -ResPath $resPath
            }
            $luac = Get-Command luac -ErrorAction SilentlyContinue
            if ($luac) {
                Get-ChildItem (Join-Path $luaDir 'main.lua'), (Join-Path $luaDir 'src\*.lua') | ForEach-Object {
                    & $luac.Source -p $_.FullName
                    if ($LASTEXITCODE -ne 0) { throw "luac check failed on $($_.Name)" }
                }
            }
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-Lua'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path (Join-Path $pkgDir 'src'), (Join-Path $pkgDir 'resources') | Out-Null
                Copy-Item $luaExe $pkgDir -Force
                Copy-Item (Join-Path $luaDir 'main.lua'), (Join-Path $luaDir 'run.bat') $pkgDir -Force
                Copy-Item (Join-Path $luaDir 'src\*.lua') (Join-Path $pkgDir 'src\') -Force
                Copy-Item (Join-Path $luaDir 'resources\*') (Join-Path $pkgDir 'resources\') -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-Lua-win-x64.zip') -Force
            }
            Add-Result 'Lua' 'PASS' $luaExe
        }
    } catch {
        Add-Result 'Lua' 'FAIL' $_.Exception.Message
    }
}

# 9. Go (raylib-go)
if ($targetsToRun -contains 'go') {
    $goDir = Join-Path $Root 'implementations\go'
    $go = Resolve-ExePath 'go' @('C:\Program Files\Go\bin\go.exe')
    if (-not $go) {
        Add-Result 'Go' ($(if ($Strict -or $Target -eq 'go') { 'FAIL' } else { 'SKIP' })) 'go not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $goDir -ResSubdir 'resources'
            $syso = Join-Path $goDir 'app_windows_amd64.syso'
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            if ($windres -and (Test-Path (Join-Path $goDir 'resources\app.rc'))) {
                & $windres.Source -I (Join-Path $goDir 'resources') -i (Join-Path $goDir 'resources\app.rc') -O coff -o $syso
                if ($LASTEXITCODE -ne 0) { throw "windres exited with $LASTEXITCODE" }
            } elseif ((Get-Command rc -ErrorAction SilentlyContinue) -and (Get-Command cvtres -ErrorAction SilentlyContinue) -and (Test-Path (Join-Path $goDir 'resources\app.rc'))) {
                $resTmp = Join-Path $goDir 'resources\app.res'
                & rc /nologo /i (Join-Path $goDir 'resources') /fo $resTmp (Join-Path $goDir 'resources\app.rc')
                if ($LASTEXITCODE -ne 0) { throw "rc.exe exited with $LASTEXITCODE" }
                & cvtres /NOLOGO /MACHINE:X64 "/OUT:$syso" $resTmp
                if ($LASTEXITCODE -ne 0) { throw "cvtres.exe exited with $LASTEXITCODE" }
            }
            Push-Location $goDir
            try {
                & $go build -ldflags="-s -w -H=windowsgui" -o 'SnakeGame-Go.exe' .
                if ($LASTEXITCODE -ne 0) { throw "go build exited with $LASTEXITCODE" }
            } finally { Pop-Location }
            $exe = Join-Path $goDir 'SnakeGame-Go.exe'
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-Go'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
                Copy-Item $exe $pkgDir -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-Go-win-x64.zip') -Force
            }
            Add-Result 'Go' 'PASS' $exe
        } catch {
            Add-Result 'Go' 'FAIL' $_.Exception.Message
        }
    }
}

# 10. Rust (raylib-rs)
if ($targetsToRun -contains 'rust') {
    $rustDir = Join-Path $Root 'implementations\rust'
    $cargo = Resolve-ExePath 'cargo' @("$env:USERPROFILE\.cargo\bin\cargo.exe")
    if (-not $cargo) {
        Add-Result 'Rust' ($(if ($Strict -or $Target -eq 'rust') { 'FAIL' } else { 'SKIP' })) 'cargo not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $rustDir -ResSubdir 'resources'
            if (-not $env:LIBCLANG_PATH -and (Test-Path 'C:\Program Files\LLVM\bin')) {
                $env:LIBCLANG_PATH = 'C:\Program Files\LLVM\bin'
            }
            Push-Location $rustDir
            try {
                & $cargo build --release
                if ($LASTEXITCODE -ne 0) { throw "cargo build exited with $LASTEXITCODE" }
            } finally { Pop-Location }
            $exe = Join-Path $rustDir 'target\release\SnakeGame-Rust.exe'
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-Rust'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path $pkgDir | Out-Null
                Copy-Item $exe $pkgDir -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-Rust-win-x64.zip') -Force
            }
            Add-Result 'Rust' 'PASS' $exe
        } catch {
            Add-Result 'Rust' 'FAIL' $_.Exception.Message
        }
    }
}

# 11. Python (raylib-python-cffi)
if ($targetsToRun -contains 'python') {
    $pyDir = Join-Path $Root 'implementations\python'
    $py = Resolve-ExePath 'python' @('C:\Python314\python.exe')
    if (-not $py) {
        Add-Result 'Python' ($(if ($Strict -or $Target -eq 'python') { 'FAIL' } else { 'SKIP' })) 'python not found'
    } else {
        try {
            Stage-SharedResources -ImplDir $pyDir -ResSubdir 'resources'
            $pyFiles = @((Join-Path $pyDir 'main.py'), (Join-Path $pyDir 'SnakeGame-Python.pyw')) + (Get-ChildItem (Join-Path $pyDir 'src\*.py')).FullName
            & $py -m py_compile @pyFiles
            if ($LASTEXITCODE -ne 0) { throw "py_compile exited with $LASTEXITCODE" }
            & $py -c "import pyray" 2>$null
            if ($LASTEXITCODE -ne 0) { throw "raylib package not installed in Python" }
            $pyExe = Join-Path $pyDir 'SnakeGame-Python.exe'
            $resFile = Join-Path $pyDir 'resources\app.res'
            $objFile = Join-Path $pyDir 'resources\app.obj'
            $gcc = Get-Command gcc -ErrorAction SilentlyContinue
            $windres = Get-Command windres -ErrorAction SilentlyContinue
            $vcvars = Find-VcVars64
            if ($vcvars -and (Get-Command rc -ErrorAction SilentlyContinue)) {
                & rc /nologo /i (Join-Path $pyDir 'resources') /fo $resFile (Join-Path $pyDir 'resources\app.rc')
                if ($LASTEXITCODE -ne 0) { throw "rc.exe exited with $LASTEXITCODE" }
                cmd /c "call `"$vcvars`" >nul && cl /nologo /O2 /D_UNICODE /DUNICODE `"$Root\shared\tools\py_launcher.c`" `"$resFile`" /Fe:`"$pyExe`" /link user32.lib /SUBSYSTEM:WINDOWS"
                if ($LASTEXITCODE -ne 0) { throw "cl.exe py_launcher exited with $LASTEXITCODE" }
                Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path $Root 'py_launcher.obj')
            } elseif ($gcc -and $windres) {
                & $windres.Source -I (Join-Path $pyDir 'resources') -i (Join-Path $pyDir 'resources\app.rc') -O coff -o $objFile
                if ($LASTEXITCODE -ne 0) { throw "windres exited with $LASTEXITCODE" }
                & $gcc.Source -O2 -municode -mwindows (Join-Path $Root 'shared\tools\py_launcher.c') $objFile -o $pyExe
                if ($LASTEXITCODE -ne 0) { throw "gcc py_launcher exited with $LASTEXITCODE" }
            }
            if ($Package) {
                $pkgDir = Join-Path $DistDir 'SnakeGame-Python'
                if (Test-Path $pkgDir) { Remove-Item $pkgDir -Recurse -Force }
                New-Item -ItemType Directory -Force -Path (Join-Path $pkgDir 'src'), (Join-Path $pkgDir 'resources') | Out-Null
                if (Test-Path $pyExe) { Copy-Item $pyExe $pkgDir -Force }
                Copy-Item (Join-Path $pyDir 'main.py'), (Join-Path $pyDir 'SnakeGame-Python.pyw'), (Join-Path $pyDir 'run.bat'), (Join-Path $pyDir 'requirements.txt') $pkgDir -Force
                Copy-Item (Join-Path $pyDir 'src\*.py') (Join-Path $pkgDir 'src\') -Force
                Copy-Item (Join-Path $pyDir 'resources\*') (Join-Path $pkgDir 'resources\') -Force
                Compress-Archive -Path "$pkgDir\*" -DestinationPath (Join-Path $DistDir 'SnakeGame-Python-win-x64.zip') -Force
            }
            Add-Result 'Python' 'PASS' ($(if (Test-Path $pyExe) { $pyExe } else { Join-Path $pyDir 'main.py' }))
        } catch {
            Add-Result 'Python' 'FAIL' $_.Exception.Message
        }
    }
}

Write-Host "`n=== Build Summary ===" -ForegroundColor Cyan
$Results | Format-Table -AutoSize

if ($Results.Where({ $_.Status -eq 'FAIL' }).Count -gt 0) {
    exit 1
}
