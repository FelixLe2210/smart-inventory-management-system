# Export the current working tree without dependencies, secrets or local output.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$stageRoot = Join-Path $repoRoot ('output/SmartInventory-Source-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$zipPath = $stageRoot + '.zip'
Push-Location $repoRoot
try {
    $files = @(git -c core.quotepath=false ls-files --cached --others --exclude-standard)
    if ($LASTEXITCODE -ne 0) { throw 'Cannot enumerate source files.' }
    $files = @($files | Sort-Object -Unique | Where-Object {
        (Test-Path -LiteralPath (Join-Path $repoRoot $_) -PathType Leaf) -and
        $_ -notmatch '(^|/)(output|node_modules|target|dist|build|\.git|\.venv|__pycache__|\.pytest_cache|\.review|\.demo-backups)(/|$)' -and
        $_ -notmatch '(^|/)\.env($|\.(?!example$))' -and
        $_ -notmatch '\.(log|bak|joblib|pkl|pyc|zip)$'
    })
    if ($files.Count -eq 0) { throw 'No source files found.' }
    if (Test-Path -LiteralPath $stageRoot) { throw 'Package already exists.' }
    New-Item -ItemType Directory -Path $stageRoot | Out-Null
    foreach ($file in $files) {
        $destination = [IO.Path]::GetFullPath((Join-Path $stageRoot $file))
        if (-not $destination.StartsWith($stageRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) { throw 'Invalid source path.' }
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $repoRoot $file) -Destination $destination
    }
    # Preserve dotfiles needed by Maven, CI and Codespaces.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($stageRoot, $zipPath)
    $archive = [IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        if ($archive.Entries.Count -ne $files.Count) { throw 'Archive file count mismatch.' }
        foreach ($required in @('README.md', 'backend/.mvn/wrapper/maven-wrapper.properties', '.devcontainer/devcontainer.json', 'docker-compose.yml', 'frontend/package-lock.json')) {
            if (-not $archive.GetEntry($required)) { throw ('Missing required file: ' + $required) }
        }
    } finally { $archive.Dispose() }
    $hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
    ($hash + '  ' + [IO.Path]::GetFileName($zipPath)) | Set-Content -LiteralPath ($zipPath + '.sha256') -Encoding ascii
    Write-Output ('Source files: ' + $files.Count)
    Write-Output ('Package: ' + $zipPath)
    Write-Output ('SHA256: ' + $hash)
} finally { Pop-Location }
