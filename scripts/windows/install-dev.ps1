<#
.SYNOPSIS
    Installs the Architectural MCP extension and Python server for development on Windows.

.DESCRIPTION
    1. Refuses to run while SketchUp or LayOut is open (unless -Force).
    2. Runs `uv sync` in the repository.
    3. Removes any previous install of this project's extension files from the Plugins folder.
    4. Copies extension\architectural_mcp.rb and extension\architectural_mcp\ into the Plugins
       folder and writes build_info.json there with the current git commit.
       With -Rbz it copies nothing and prints how to install build\*.rbz through the
       Extension Manager instead.
    5. Optionally registers the MCP server with Claude Code and/or Codex.

    Idempotent: running it twice leaves the same state. Every path it touches is printed.
    It never downloads or installs software; uv and git must already be installed.

    UNVERIFIED: the default Plugins folder, the client registration commands and the syntax of
    this script were not checked on a Windows machine (docs/windows-testing.md).

.PARAMETER RepoDir
    Repository checkout. Defaults to the checkout that contains this script.

.PARAMETER PluginsDir
    SketchUp Plugins folder. UNVERIFIED default:
    %APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins

.PARAMETER Rbz
    Do not copy files. Print the steps to install build\*.rbz with the Extension Manager.

.PARAMETER RegisterClaude
    Register the server with Claude Code (`claude mcp add`). Replaces an existing registration.

.PARAMETER RegisterCodex
    Register the server with Codex (`codex mcp add`). Replaces an existing registration.

.PARAMETER Force
    Continue while SketchUp or LayOut is running. Prints a loud warning.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\windows\install-dev.ps1 -RegisterClaude
#>
[CmdletBinding()]
param(
    [string]$RepoDir,
    [string]$PluginsDir,
    [switch]$Rbz,
    [switch]$RegisterClaude,
    [switch]$RegisterCodex,
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'ArchMcp.Common.psm1') -Force

$paths = Get-ArchMcpPaths -RepoDir $RepoDir -PluginsDir $PluginsDir
Write-Host 'install-dev: Architectural MCP development install'
Write-PathHeader -Paths $paths

Confirm-SketchUpClosed -Force:$Force

# Preconditions. Nothing is installed on the user's behalf.
if (-not (Test-Path -LiteralPath $paths.SourceLoader) -or -not (Test-Path -LiteralPath $paths.SourceFolder)) {
    throw ('Not a repository checkout (missing extension\ files): {0}' -f $paths.RepoDir)
}
if (-not (Test-Path -LiteralPath (Join-Path $paths.RepoDir 'pyproject.toml'))) {
    throw ('Not a repository checkout (missing pyproject.toml): {0}' -f $paths.RepoDir)
}
if (-not (Test-CommandAvailable -Name 'uv')) {
    throw 'uv is not on PATH. Install uv first (see docs/windows-testing.md, Prerequisites), then run this script again.'
}

# 1. Python environment.
Write-Touch -Action RUN -Path ('uv sync (in {0}; creates or updates {1})' -f $paths.RepoDir, $paths.VenvDir)
$sync = Invoke-Native -FilePath 'uv' -Arguments @('sync') -WorkingDirectory $paths.RepoDir
if ($sync.ExitCode -ne 0) {
    throw ('uv sync failed (exit {0}): {1}' -f $sync.ExitCode, $sync.Output)
}

$git = Get-RepoGitInfo -RepoDir $paths.RepoDir -PathSpec 'extension'
$version = Get-ExtensionVersion -RepoDir $paths.RepoDir

# 2. Remove the previous extension install, then install the new one.
Remove-ArchMcpExtension -Paths $paths

if ($Rbz) {
    Write-Host ''
    Write-Host '-Rbz: no extension files were copied into Plugins.'
    $rbzFiles = @()
    if (Test-Path -LiteralPath $paths.BuildDir) {
        $rbzFiles = @(Get-ChildItem -LiteralPath $paths.BuildDir -Filter 'architectural_mcp-*.rbz' -File)
    }
    if ($rbzFiles.Count -eq 0) {
        Write-Warning ('No .rbz found in {0}.' -f $paths.BuildDir)
        Write-Host 'Build it in the devcontainer with `make rbz`, or on Windows with:'
        Write-Host ('  uv run --directory "{0}" python scripts\build_rbz.py' -f $paths.RepoDir)
    }
    else {
        foreach ($file in $rbzFiles) {
            Write-Touch -Action READ -Path $file.FullName
        }
    }
    Write-Host 'Then in SketchUp: Extensions > Extension Manager > Install Extension, pick the .rbz, restart SketchUp.'
    Write-Host 'Note: a .rbz built in the devcontainer carries the commit of that checkout in build_info.json.'
}
else {
    if (-not (Test-Path -LiteralPath $paths.PluginsDir)) {
        New-Item -ItemType Directory -Path $paths.PluginsDir -Force | Out-Null
        Write-Touch -Action CREATE -Path $paths.PluginsDir
    }
    Copy-Item -LiteralPath $paths.SourceLoader -Destination $paths.ExtensionLoader -Force
    Write-Touch -Action COPY -Path ('{0} -> {1}' -f $paths.SourceLoader, $paths.ExtensionLoader)

    New-Item -ItemType Directory -Path $paths.ExtensionFolder -Force | Out-Null
    Write-Touch -Action CREATE -Path $paths.ExtensionFolder
    Copy-Item -Path (Join-Path $paths.SourceFolder '*') -Destination $paths.ExtensionFolder -Recurse -Force
    Write-Touch -Action COPY -Path ('{0}\* -> {1}' -f $paths.SourceFolder, $paths.ExtensionFolder)

    $info = [ordered]@{
        version  = $version
        commit   = $git.Commit
        dirty    = $git.Dirty
        built_at = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    }
    Write-Utf8NoBom -Path $paths.BuildInfoFile -Text (($info | ConvertTo-Json) + "`n")
    Write-Touch -Action WRITE -Path $paths.BuildInfoFile
}

# 3. Optional client registration (UNVERIFIED commands, forms from docs/research/mcp-sdk-choice.md).
if ($RegisterClaude -or $RegisterCodex) {
    $serverArgs = @('uv', 'run', '--directory', $paths.RepoDir, 'architectural-mcp')
    Write-Host ''
    if ($RegisterClaude) {
        if (-not (Test-CommandAvailable -Name 'claude')) {
            throw 'The claude CLI is not on PATH; cannot register with Claude Code.'
        }
        Write-Touch -Action RUN -Path 'claude mcp remove architectural-mcp (ignore not found)'
        Invoke-Native -FilePath 'claude' -Arguments @('mcp', 'remove', 'architectural-mcp') -WorkingDirectory $paths.RepoDir | Out-Null
        $claudeArgs = @('mcp', 'add', '--transport', 'stdio', 'architectural-mcp', '--') + $serverArgs
        Write-Touch -Action RUN -Path ('claude {0}' -f ($claudeArgs -join ' '))
        $add = Invoke-Native -FilePath 'claude' -Arguments $claudeArgs -WorkingDirectory $paths.RepoDir
        if ($add.ExitCode -ne 0) {
            throw ('claude mcp add failed (exit {0}): {1}' -f $add.ExitCode, $add.Output)
        }
        Write-Host ('  registered with Claude Code in local scope for {0}; start claude from that folder.' -f $paths.RepoDir)
    }
    if ($RegisterCodex) {
        if (-not (Test-CommandAvailable -Name 'codex')) {
            throw 'The codex CLI is not on PATH; cannot register with Codex.'
        }
        Write-Touch -Action RUN -Path 'codex mcp remove architectural-mcp (UNVERIFIED command; ignore failure)'
        $removed = Invoke-Native -FilePath 'codex' -Arguments @('mcp', 'remove', 'architectural-mcp') -WorkingDirectory $paths.RepoDir
        if ($removed.ExitCode -ne 0) {
            Write-Host '  codex mcp remove did not succeed. If add fails because the server already exists,'
            Write-Host '  delete the [mcp_servers.architectural-mcp] table from the Codex config.toml by hand.'
        }
        $codexArgs = @('mcp', 'add', 'architectural-mcp', '--') + $serverArgs
        Write-Touch -Action RUN -Path ('codex {0}' -f ($codexArgs -join ' '))
        $add = Invoke-Native -FilePath 'codex' -Arguments $codexArgs -WorkingDirectory $paths.RepoDir
        if ($add.ExitCode -ne 0) {
            throw ('codex mcp add failed (exit {0}): {1}' -f $add.ExitCode, $add.Output)
        }
        Write-Host '  registered with Codex.'
    }
}

Write-Host ''
Write-Host ('Done. Extension version {0}, commit {1}{2}.' -f $version, $git.Commit, $(if ($git.Dirty) { ' (dirty)' } else { '' }))
Write-Host ('{0} path operations were printed above.' -f (Get-TouchLog).Count)
Write-Host 'Next: start SketchUp, then run scripts\windows\status.ps1 and compare the commits.'
