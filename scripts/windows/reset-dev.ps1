<#
.SYNOPSIS
    Removes every install artefact of Architectural MCP from this Windows machine, so the next
    test starts clean. Lists exactly what it removes in docs/windows-testing.md.

.DESCRIPTION
    Removes, in this order:
      - architectural_mcp.rb and architectural_mcp\ from the SketchUp Plugins folder (only our
        files; no other plugin is touched)
      - the runtime directory (%LOCALAPPDATA%\ArchitecturalMCP, which holds bridge.json)
      - the config directory (%APPDATA%\ArchitecturalMCP) unless -KeepConfig
      - the architectural-mcp registration in Claude Code and Codex (not found is ignored)
      - the repository .venv unless -KeepVenv
      - build\architectural_mcp-*.rbz in the repository
      - archmcp_exp_* files in -ExperimentsOutDir, only when that parameter is given
    It refuses to run while SketchUp or LayOut is open (unless -Force), refuses any path that is
    empty or a drive root, and deletes nothing outside the paths listed above. Idempotent.
    Prints every path and a final summary. It never downloads or installs software.

    Close Claude Code and Codex sessions that use the server first; a running Python server can
    lock files in .venv.

    UNVERIFIED: the default Plugins folder, the registration removal commands and the syntax of
    this script were not checked on a Windows machine (docs/windows-testing.md).

.PARAMETER KeepConfig
    Keep %APPDATA%\ArchitecturalMCP (the user's config.json).

.PARAMETER KeepVenv
    Keep the repository .venv.

.PARAMETER ExperimentsOutDir
    Folder where experiment scripts wrote output. Files named archmcp_exp_* in it are removed.
    Nothing else in that folder is touched.

.PARAMETER PluginsDir
    SketchUp Plugins folder. UNVERIFIED default:
    %APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins

.PARAMETER RepoDir
    Repository checkout. Defaults to the checkout that contains this script.

.PARAMETER Force
    Continue while SketchUp or LayOut is running. Prints a loud warning.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\windows\reset-dev.ps1 -KeepConfig
#>
[CmdletBinding()]
param(
    [switch]$KeepConfig,
    [switch]$KeepVenv,
    [string]$ExperimentsOutDir,
    [string]$PluginsDir,
    [string]$RepoDir,
    [switch]$Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'ArchMcp.Common.psm1') -Force

$paths = Get-ArchMcpPaths -RepoDir $RepoDir -PluginsDir $PluginsDir
Write-Host 'reset-dev: removing Architectural MCP install artefacts'
Write-PathHeader -Paths $paths

Confirm-SketchUpClosed -Force:$Force

# Validate every path before deleting anything.
Confirm-SafePath -Path $paths.RepoDir -Label 'RepoDir' | Out-Null
Confirm-SafePath -Path $paths.PluginsDir -Label 'PluginsDir' | Out-Null
Confirm-SafePath -Path $paths.RuntimeDir -Label 'runtime dir' | Out-Null
Confirm-SafePath -Path $paths.ConfigDir -Label 'config dir' | Out-Null
if ($ExperimentsOutDir) {
    Confirm-SafePath -Path $ExperimentsOutDir -Label 'ExperimentsOutDir' | Out-Null
}

Write-Host ''
Write-Host '--- SketchUp extension files ---'
Remove-ArchMcpExtension -Paths $paths

Write-Host ''
Write-Host '--- Runtime and config ---'
if ($paths.DirsOverridden) {
    # ARCHMCP_CONFIG_DIR may point at a folder the user owns: remove only the known files.
    Remove-ArchMcpPath -Path $paths.RuntimeFile -Label 'bridge.json'
    if ($KeepConfig) {
        Write-Touch -Action KEEP -Path $paths.ConfigFile
    }
    else {
        Remove-ArchMcpPath -Path $paths.ConfigFile -Label 'config.json'
    }
}
else {
    Remove-ArchMcpPath -Path $paths.RuntimeDir -Label 'runtime dir'
    if ($KeepConfig) {
        Write-Touch -Action KEEP -Path $paths.ConfigDir
    }
    else {
        Remove-ArchMcpPath -Path $paths.ConfigDir -Label 'config dir'
    }
}

Write-Host ''
Write-Host '--- Client registrations (Claude Code, Codex) ---'
Remove-ClientRegistration -RepoDir $paths.RepoDir

Write-Host ''
Write-Host '--- Repository artefacts ---'
if ($KeepVenv) {
    Write-Touch -Action KEEP -Path $paths.VenvDir
}
else {
    Remove-ArchMcpPath -Path $paths.VenvDir -Label '.venv'
}
if (Test-Path -LiteralPath $paths.BuildDir) {
    $rbzFiles = @(Get-ChildItem -LiteralPath $paths.BuildDir -Filter 'architectural_mcp-*.rbz' -File)
    if ($rbzFiles.Count -eq 0) {
        Write-Touch -Action SKIP -Path ('{0}\architectural_mcp-*.rbz (none)' -f $paths.BuildDir)
    }
    foreach ($file in $rbzFiles) {
        Remove-ArchMcpPath -Path $file.FullName -Label 'rbz'
    }
}
else {
    Write-Touch -Action SKIP -Path ('{0} (absent)' -f $paths.BuildDir)
}

if ($ExperimentsOutDir) {
    Write-Host ''
    Write-Host '--- Experiment outputs ---'
    $expDir = [System.IO.Path]::GetFullPath($ExperimentsOutDir)
    if (Test-Path -LiteralPath $expDir) {
        $expFiles = @(Get-ChildItem -LiteralPath $expDir -Filter 'archmcp_exp_*' -File)
        if ($expFiles.Count -eq 0) {
            Write-Touch -Action SKIP -Path ('{0}\archmcp_exp_* (none)' -f $expDir)
        }
        foreach ($file in $expFiles) {
            Remove-ArchMcpPath -Path $file.FullName -Label 'experiment output'
        }
    }
    else {
        Write-Touch -Action SKIP -Path ('{0} (absent)' -f $expDir)
    }
}

Write-Host ''
Write-Host '--- Summary ---'
$log = @(Get-TouchLog)
$removed = @($log | Where-Object { $_.StartsWith('[REMOVE') }).Count
$kept = @($log | Where-Object { $_.StartsWith('[KEEP') }).Count
Write-Host ('Removed {0} item(s); kept {1}; {2} operation line(s) printed.' -f $removed, $kept, $log.Count)
if ($KeepConfig) {
    Write-Host ('Your config was kept: {0}' -f $paths.ConfigFile)
}
Write-Host 'Reset complete. Next: git pull or checkout the version under test, then run install-dev.ps1.'
