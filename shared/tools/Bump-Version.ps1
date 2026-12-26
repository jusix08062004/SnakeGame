param(
    [Parameter(Mandatory)][string]$Version
)
# Expected e.g. "1.2.0"
$parts = $Version.Split('.')
while ($parts.Count -lt 4) { $parts += '0' }
$ver4 = ($parts[0..3] -join '.')
$comma4 = ($parts[0..3] -join ',')
$shortV = "v$Version"

$searchRoots = @(
    'c:\Projects\SnakeGame\implementations',
    'c:\Projects\SnakeGame-CPlusPlus',
    'c:\Projects\SnakeGame-CSharp',
    'c:\Projects\SnakeGame-C3',
    'c:\Projects\SnakeGame-Spice',
    'c:\Projects\SnakeGame-PascalABC',
    'c:\Projects\SnakeGame-RakuPP',
    'c:\Projects\SnakeGame-Zig',
    'c:\Projects\SnakeGame-Lua',
    'c:\Projects\SnakeGame-Go',
    'c:\Projects\SnakeGame-Rust',
    'c:\Projects\SnakeGame-Python'
)

$files = Get-ChildItem $searchRoots -Recurse -File -Include *.cpp,*.hpp,*.cs,*.csproj,*.c3,*.spice,*.pas,*.raku,*.rakumod,*.zig,*.lua,*.go,*.rs,*.py,*.rc,*.toml,*.json |
    Where-Object { $_.FullName -notmatch '\\(target|bin|obj|packages|lib\\raylib-zig|lib\\raylib55\.c3l|build)\\' }

foreach ($f in $files) {
    $orig = [System.IO.File]::ReadAllText($f.FullName)
    $updated = $orig `
        -replace 'v\d+\.\d+(?:\.\d+)?(?=\s*\|\s*by JusiX)', $shortV `
        -replace 'FILEVERSION\s+\d+,\d+,\d+,\d+', "FILEVERSION $comma4" `
        -replace 'PRODUCTVERSION\s+\d+,\d+,\d+,\d+', "PRODUCTVERSION $comma4" `
        -replace '(VALUE\s+"(?:FileVersion|ProductVersion)",\s*")\d+\.\d+\.\d+\.\d+', "`${1}$ver4" `
        -replace '(<(?:Version|AssemblyVersion|FileVersion)>)\d+\.\d+\.\d+(?:\.\d+)?(</)', "`${1}$Version`${2}" `
        -replace '(\.set\("(?:FileVersion|ProductVersion)",\s*")\d+\.\d+\.\d+\.\d+(")', "`${1}$ver4`${2}" `
        -replace '(?m)^version = "\d+\.\d+\.\d+"', "version = `"$Version`""
    if ($f.Name -eq 'project.json') {
        $updated = $updated -replace '("version"\s*:\s*")\d+\.\d+\.\d+(")', "`${1}$Version`${2}"
    }
    if ($updated -ne $orig) {
        [System.IO.File]::WriteAllText($f.FullName, $updated, [System.Text.UTF8Encoding]::new($false))
        Write-Host "Updated: $($f.FullName)"
    }
}
Set-Content -Path 'c:\Projects\SnakeGame\VERSION' -Value $Version -NoNewline
