$ErrorActionPreference = 'Stop'

$temporaryArchive = $null
Push-Location $PSScriptRoot
try {
    dotnet run --project ./tests/PolicyTests.csproj -c Release
    if ($LASTEXITCODE -ne 0) { throw 'Command policy checks failed.' }

    dotnet build ./src/FakeCheats.csproj -c Release --nologo
    if ($LASTEXITCODE -ne 0) { throw 'Plugin build failed.' }

    [xml]$projectDefinition = Get-Content -LiteralPath './src/FakeCheats.csproj' -Raw
    $pluginVersion = $projectDefinition.Project.PropertyGroup.Version
    $targetFramework = $projectDefinition.Project.PropertyGroup.TargetFramework
    $distFolder = Join-Path $PSScriptRoot 'dist'
    New-Item -ItemType Directory -Path $distFolder -Force | Out-Null

    $outputFolder = "src/bin/Release/$targetFramework"
    $pluginFolder = 'addons/counterstrikesharp/plugins/FakeCheats'
    $configFolder = 'addons/counterstrikesharp/configs/plugins/FakeCheats'
    # Package only the expected binaries and example configs so local files and
    # leftovers from earlier builds cannot end up in the install ZIP.
    $entries = [ordered]@{
        "$pluginFolder/FakeCheats.dll" = "$outputFolder/FakeCheats.dll"
        "$pluginFolder/FakeCheats.deps.json" = "$outputFolder/FakeCheats.deps.json"
        "$pluginFolder/FakeCheats.runtimeconfig.json" = "$outputFolder/FakeCheats.runtimeconfig.json"
        "$configFolder/FakeCheats.example.json" = 'FakeCheats.example.json'
        "$configFolder/messages.example.json" = 'messages.example.json'
    }

    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $archive = Join-Path $distFolder "FakeCheats-$pluginVersion.zip"
    $temporaryArchive = Join-Path $distFolder "$([Guid]::NewGuid().ToString('N')).zip"
    $zip = [System.IO.Compression.ZipFile]::Open($temporaryArchive, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($entry in $entries.GetEnumerator()) {
            $source = Join-Path $PSScriptRoot $entry.Value
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $source, $entry.Key) | Out-Null
        }
    } finally {
        $zip.Dispose()
    }

    Move-Item -LiteralPath $temporaryArchive -Destination $archive -Force
    Get-Item -LiteralPath $archive | Select-Object FullName, Length
} finally {
    if ($temporaryArchive -and (Test-Path -LiteralPath $temporaryArchive -PathType Leaf)) {
        Remove-Item -LiteralPath $temporaryArchive
    }
    Pop-Location
}
