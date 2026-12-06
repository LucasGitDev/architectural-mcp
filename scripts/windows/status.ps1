<#
.SYNOPSIS
    Prints what is installed for Architectural MCP on this Windows machine, and the versions.

.DESCRIPTION
    Read-only. Shows the extension files in the Plugins folder and build_info.json, the runtime
    bridge.json (port, and whether its pid is alive), config.json and its eval_ruby flag, the
    repository commit and dirty flag, the uv version, the Claude Code and Codex registrations,
    and whether SketchUp or LayOut is running.

    UNVERIFIED: the default Plugins folder, the process names and the registration queries
    (`claude mcp get architectural-mcp`, `codex mcp list`) were not checked on Windows.

.PARAMETER RepoDir
    Repository checkout. Defaults to the checkout that contains this script.

.PARAMETER PluginsDir
    SketchUp Plugins folder. UNVERIFIED default:
    %APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\windows\status.ps1
#>
[CmdletBinding()]
param(
    [string]$RepoDir,
    [string]$PluginsDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot 'ArchMcp.Common.psm1') -Force

function Read-JsonFile {
    param([string]$Path)
    try {
        return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    }
    catch {
        Write-Warning ('Cannot parse {0}: {1}' -f $Path, $_.Exception.Message)
        return $null
    }
}

function Get-JsonProperty {
    param($Object, [string]$Name, $Default = $null)
    if ($null -ne $Object -and $Object.PSObject.Properties[$Name]) {
        return $Object.PSObject.Properties[$Name].Value
    }
    return $Default
}

$paths = Get-ArchMcpPaths -RepoDir $RepoDir -PluginsDir $PluginsDir
Write-Host 'status: Architectural MCP'
Write-PathHeader -Paths $paths

Write-Host ''
Write-Host '--- SketchUp and LayOut ---'
$running = @(Get-Process -Name 'SketchUp', 'LayOut' -ErrorAction SilentlyContinue)
if ($running.Count -eq 0) {
    Write-Host 'Not running.'
}
else {
    foreach ($process in $running) {
        Write-Host ('Running: {0} (pid {1})' -f $process.ProcessName, $process.Id)
    }
}

Write-Host ''
Write-Host '--- Installed extension (Plugins) ---'
Write-Host ('Loader  {0}: {1}' -f $paths.ExtensionLoader, $(if (Test-Path -LiteralPath $paths.ExtensionLoader) { 'present' } else { 'absent' }))
Write-Host ('Folder  {0}: {1}' -f $paths.ExtensionFolder, $(if (Test-Path -LiteralPath $paths.ExtensionFolder) { 'present' } else { 'absent' }))
$installedCommit = $null
if (Test-Path -LiteralPath $paths.BuildInfoFile) {
    $installed = Read-JsonFile -Path $paths.BuildInfoFile
    if ($installed) {
        $installedCommit = Get-JsonProperty $installed 'commit'
        Write-Host ('build_info.json: version {0}, commit {1}, dirty {2}, built_at {3}' -f
            (Get-JsonProperty $installed 'version' '?'), $installedCommit,
            (Get-JsonProperty $installed 'dirty' '?'), (Get-JsonProperty $installed 'built_at' '?'))
    }
}
else {
    Write-Host 'build_info.json: absent (the extension reports commit "unknown")'
}
Write-Host 'Note: an extension installed from an .rbz lives in the same Plugins folder (UNVERIFIED).'

Write-Host ''
Write-Host '--- Runtime (bridge.json) ---'
if (Test-Path -LiteralPath $paths.RuntimeFile) {
    $runtime = Read-JsonFile -Path $paths.RuntimeFile
    if ($runtime) {
        $bridgePid = Get-JsonProperty $runtime 'pid'
        $alive = $false
        if ($null -ne $bridgePid) {
            $alive = [bool](Get-Process -Id ([int]$bridgePid) -ErrorAction SilentlyContinue)
        }
        Write-Host ('bridge.json: port {0}, pid {1} ({2}), started_at {3}' -f
            (Get-JsonProperty $runtime 'port' '?'), $bridgePid, $(if ($alive) { 'alive' } else { 'NOT running: stale file' }),
            (Get-JsonProperty $runtime 'started_at' '?'))
        Write-Host '(the token in bridge.json is not printed)'
    }
}
else {
    Write-Host ('bridge.json: absent ({0}); the bridge is not running' -f $paths.RuntimeFile)
}

Write-Host ''
Write-Host '--- Config ---'
if (Test-Path -LiteralPath $paths.ConfigFile) {
    $config = Read-JsonFile -Path $paths.ConfigFile
    $evalSection = Get-JsonProperty $config 'eval_ruby'
    $evalEnabled = Get-JsonProperty $evalSection 'enabled' $false
    Write-Host ('config.json present: {0}' -f $paths.ConfigFile)
    Write-Host ('eval_ruby.enabled: {0}' -f $evalEnabled)
}
else {
    Write-Host ('config.json absent ({0}); defaults apply, eval_ruby is disabled' -f $paths.ConfigFile)
}

Write-Host ''
Write-Host '--- Repository ---'
$git = Get-RepoGitInfo -RepoDir $paths.RepoDir
$sourceVersion = Get-ExtensionVersion -RepoDir $paths.RepoDir
Write-Host ('Checkout commit {0}{1}, extension source version {2}' -f $git.Commit, $(if ($git.Dirty) { ' (dirty)' } else { '' }), $sourceVersion)
if ($installedCommit -and $git.Commit -ne 'unknown' -and $installedCommit -ne $git.Commit) {
    Write-Warning ('Installed extension commit {0} differs from the checkout commit {1}. Run install-dev.ps1.' -f $installedCommit, $git.Commit)
}
Write-Host ('.venv: {0}' -f $(if (Test-Path -LiteralPath $paths.VenvDir) { 'present' } else { 'absent' }))

Write-Host ''
Write-Host '--- Tools ---'
if (Test-CommandAvailable -Name 'uv') {
    $uv = Invoke-Native -FilePath 'uv' -Arguments @('--version')
    Write-Host ('uv: {0}' -f $uv.Output)
}
else {
    Write-Host 'uv: not on PATH'
}

Write-Host ''
Write-Host '--- Client registrations (UNVERIFIED queries) ---'
if (Test-CommandAvailable -Name 'claude') {
    $claude = Invoke-Native -FilePath 'claude' -Arguments @('mcp', 'get', 'architectural-mcp') -WorkingDirectory $paths.RepoDir
    if ($claude.ExitCode -eq 0) {
        Write-Host 'Claude Code: registered (for the repository folder)'
        Write-Host $claude.Output
    }
    else {
        Write-Host ('Claude Code: not registered (exit {0})' -f $claude.ExitCode)
    }
}
else {
    Write-Host 'Claude Code: claude CLI not on PATH'
}
if (Test-CommandAvailable -Name 'codex') {
    $codex = Invoke-Native -FilePath 'codex' -Arguments @('mcp', 'list') -WorkingDirectory $paths.RepoDir
    if ($codex.ExitCode -eq 0 -and $codex.Output -match 'architectural-mcp') {
        Write-Host 'Codex: registered'
    }
    else {
        Write-Host ('Codex: not registered or list failed (exit {0})' -f $codex.ExitCode)
    }
}
else {
    Write-Host 'Codex: codex CLI not on PATH'
}

Write-Host ''
Write-Host 'To compare versions: start SketchUp, then call server_info (Python commit) and use Extensions > Architectural MCP > Bridge status (extension commit).'
