#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Baseline,
    [Parameter(Mandatory)][string]$SourcePack,
    [Parameter(Mandatory)][string]$Texconv,
    [Parameter(Mandatory)][string]$Output
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$workspace = Split-Path -Parent $PSScriptRoot
. (Join-Path $workspace 'scripts/Deployment.Common.ps1')
$resolvedOutput = [IO.Path]::GetFullPath($Output)
$resolvedOutput = Resolve-ScopedPath $workspace ([IO.Path]::GetRelativePath($workspace, $resolvedOutput))
if (Test-Path -LiteralPath $resolvedOutput) { throw "Output already exists: $resolvedOutput" }
$converter = (Get-Command $Texconv -CommandType Application).Source
$build = Resolve-ScopedPath $workspace ('.local/hd-build-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($build)
$base = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Baseline).Path)
try {
    $source = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $SourcePack).Path)
    try {
        $entries = [Collections.Generic.Dictionary[string,IO.Compression.ZipArchiveEntry]]::new(
            [StringComparer]::OrdinalIgnoreCase)
        foreach ($entry in $source.Entries) {
            if ($entry.Name) { $entries.Add($entry.FullName, $entry) }
        }

        $basePaths = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        foreach ($entry in $base.Entries) {
            if (!$entry.Name) { continue }
            [void]$basePaths.Add($entry.FullName)
            if (!$entries.ContainsKey($entry.FullName) -or
                $entries[$entry.FullName].Crc32 -ne $entry.Crc32 -or
                $entries[$entry.FullName].Length -ne $entry.Length) {
                throw "Source changes a baseline file: $($entry.FullName)"
            }
        }

        $converted = @{}
        $materials = @{}
        $excluded = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
        $pngEntries = @($entries.Values | Where-Object {
            !$basePaths.Contains($_.FullName) -and $_.FullName -like 'fam/*.png'
        })
        foreach ($entry in $pngEntries) {
            $dds = [IO.Path]::ChangeExtension($entry.FullName, '.dds')
            $mtl = [IO.Path]::ChangeExtension($entry.FullName, '.mtl')
            if (!$entries.ContainsKey($mtl) -or $basePaths.Contains($mtl)) {
                throw "Expected a custom scale material for $($entry.FullName)"
            }
            $material = $entries[$mtl]
            $reader = [IO.StreamReader]::new($material.Open())
            try { $scale = $reader.ReadToEnd().Trim() } finally { $reader.Dispose() }
            if ($scale -notmatch '^terrain_scale\s+[1-9]\d*\s+[1-9]\d*$') {
                throw "Expected terrain_scale as the only directive: $mtl"
            }

            if ($dds -match '^fam/(sky|skyhw)/') {
                # Keep the stable pack's sky resources on the native sky path.
                [void]$excluded.Add($entry.FullName)
                [void]$excluded.Add($material.FullName)
                continue
            }

            if ($entries.ContainsKey($dds)) { throw "DDS path already exists: $dds" }
            $texturePath = 'fam/_T2AI/' + $dds.Substring(4)
            if ($entries.ContainsKey($texturePath)) { throw "Custom DDS path already exists: $texturePath" }
            $materialTexture = $texturePath.Substring(0, $texturePath.Length - 4)
            if ($materialTexture -match '\s') { throw "Material texture path contains spaces: $materialTexture" }
            $materials.Add($material.FullName, (@(
                $scale
                'render_material_only 1'
                'render_pass'
                '{'
                "    texture $materialTexture"
                '    shaded 1'
                '}'
                ''
            ) -join "`n"))

            $imagePath = Resolve-ScopedPath $build $entry.FullName
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($imagePath))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $imagePath)
            $converted.Add($entry.FullName, @{
                LocalPath = [IO.Path]::ChangeExtension($imagePath, '.dds')
                ArchivePath = $texturePath
            })
        }
        $terrainEntries = @($pngEntries | Where-Object { $converted.ContainsKey($_.FullName) })
        if (!$terrainEntries.Count) { throw 'No added non-sky terrain PNG textures found.' }

        $groupCount = 0
        $conversionLog = Join-Path $build 'texconv.log'
        foreach ($group in $terrainEntries | Group-Object { [IO.Path]::GetDirectoryName($_.FullName) }) {
            $folder = Resolve-ScopedPath $build $group.Name
            $list = Join-Path $folder 'file-list.txt'
            $group.Group | ForEach-Object { [IO.Path]::GetFileName($_.FullName) } |
                Set-Content -LiteralPath $list -Encoding ascii
            Push-Location $folder
            try {
                & $converter -nologo -f BC7_UNORM -m 0 -o . --file-list $list >> $conversionLog
            } finally {
                Pop-Location
            }
            if ((++$groupCount % 10) -eq 0) { Write-Output "Converted $groupCount terrain families." }
        }

        $temporary = "$resolvedOutput.$([guid]::NewGuid().ToString('N')).part"
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($resolvedOutput))
        $outputFile = [IO.File]::Open($temporary, [IO.FileMode]::CreateNew)
        try {
            $archive = [IO.Compression.ZipArchive]::new($outputFile, [IO.Compression.ZipArchiveMode]::Create, $true)
            try {
                foreach ($entry in $entries.Values) {
                    $name = $entry.FullName
                    if ($excluded.Contains($name)) { continue }
                    if ($converted.ContainsKey($name)) {
                        $texture = $converted[$name]
                        $path = $texture.LocalPath
                        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Conversion missing: $name" }
                        $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                            $archive, $path, $texture.ArchivePath,
                            [IO.Compression.CompressionLevel]::NoCompression)
                    } elseif ($materials.ContainsKey($name)) {
                        $copy = $archive.CreateEntry($name, [IO.Compression.CompressionLevel]::NoCompression)
                        $writer = [IO.StreamWriter]::new($copy.Open())
                        try { $writer.Write($materials[$name]) } finally { $writer.Dispose() }
                    } else {
                        $copy = $archive.CreateEntry($name, [IO.Compression.CompressionLevel]::NoCompression)
                        $reader = $entry.Open()
                        try {
                            $writer = $copy.Open()
                            try { $reader.CopyTo($writer) } finally { $writer.Dispose() }
                        } finally {
                            $reader.Dispose()
                        }
                    }
                }
            } finally {
                $archive.Dispose()
            }
        } catch {
            $outputFile.Dispose()
            [IO.File]::Delete($temporary)
            throw
        } finally {
            $outputFile.Dispose()
        }
        [IO.File]::Move($temporary, $resolvedOutput)
        Write-Output "Rebuilt $($terrainEntries.Count) custom terrain textures and skipped $($pngEntries.Count - $terrainEntries.Count) custom sky textures. Output $resolvedOutput"
    } finally {
        $source.Dispose()
    }
} finally {
    $base.Dispose()
}
