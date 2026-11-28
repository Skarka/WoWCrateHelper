[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$manifest = 'CrateScout.toc'
$lines = Get-Content -LiteralPath (Join-Path $PSScriptRoot $manifest)
$versionLine = $lines | Where-Object { $_ -match '^## Version:' }
if ($versionLine -isnot [string] -or $versionLine -notmatch '^## Version:\s*(\d+\.\d+\.\d+)\s*$') {
    throw "Expected one release version in $manifest"
}
$version = $Matches[1]
$root = $PSScriptRoot + '\'
$files = @($manifest)
$files += $lines | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }
$files += Get-ChildItem -LiteralPath (Join-Path $root 'Media') -File -Recurse |
    ForEach-Object { $_.FullName.Substring($root.Length) }

$outputDir = Join-Path $root 'dist'
[IO.Directory]::CreateDirectory($outputDir) | Out-Null
$destination = Join-Path $outputDir "CrateScout-$version.zip"
$temp = Join-Path $outputDir ([guid]::NewGuid().ToString() + '.tmp')
try {
    $zip = [IO.Compression.ZipFile]::Open($temp, 'Create')
    try {
        foreach ($file in ($files | Sort-Object -Unique)) {
            $source = [IO.Path]::GetFullPath((Join-Path $root $file))
            if (-not $source.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
                throw "Addon file outside the project: $file"
            }
            $entry = 'CrateScout/' + $source.Substring($root.Length).Replace('\', '/')
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $source, $entry, 'Optimal') | Out-Null
        }
    } finally {
        $zip.Dispose()
    }
    if ([IO.File]::Exists($destination)) {
        [IO.File]::Replace($temp, $destination, $temp + '.bak')
        [IO.File]::Delete($temp + '.bak')
    } else {
        [IO.File]::Move($temp, $destination)
    }
    Write-Output $destination
} finally {
    [IO.File]::Delete($temp)
}
