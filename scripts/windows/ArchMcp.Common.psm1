<#
.SYNOPSIS
    Shared helpers for the Architectural MCP Windows dev scripts (install-dev, reset-dev, status).

.DESCRIPTION
    Path resolution, the SketchUp/LayOut running check, safe removal and the Write-Touch helper
    that prints every path a script creates, writes or removes.

    UNVERIFIED (docs/windows-testing.md, V-015 to V-020): the Plugins folder location, the
    SketchUp and LayOut process names, and the client registration commands were written from
    documentation and memory, not checked on a Windows machine. The syntax of these scripts was
    not machine-checked in the devcontainer, because pwsh is not installed there.

    Nothing in this module downloads or installs software.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Touches = New-Object System.Collections.Generic.List[string]

# UNVERIFIED: exact process names. SketchUp 2025 is expected to run as SketchUp.exe and LayOut
# as LayOut.exe.
$script:ProcessNames = @('SketchUp', 'LayOut')
$script:ServerName = 'architectural-mcp'

function Write-Touch {
    <#
    .SYNOPSIS
        Prints one line for every path or command a script touches, and remembers it.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('CREATE', 'WRITE', 'COPY', 'REMOVE', 'SKIP', 'KEEP', 'READ', 'RUN')]
        [string]$Action,

        [Parameter(Mandatory = $true)]
        [string]$Path
    )
    $line = '[{0,-6}] {1}' -f $Action, $Path
    $script:Touches.Add($line)
    Write-Host $line
}

function Get-TouchLog {
    <#
    .SYNOPSIS
        Returns every line printed by Write-Touch in this session.
    #>
    [CmdletBinding()]
    param()
    return , @($script:Touches)
}

function Get-ArchMcpPaths {
    <#
    .SYNOPSIS
        Resolves every path the dev scripts use.
    .PARAMETER RepoDir
        Repository checkout. Defaults to the checkout that contains this script.
    .PARAMETER PluginsDir
        SketchUp Plugins folder. UNVERIFIED default:
        %APPDATA%\SketchUp\SketchUp 2025\SketchUp\Plugins
    .NOTES
        ARCHMCP_CONFIG_DIR, when set, replaces both the config and the runtime directory, as it
        does for the extension and the Python server (bridge-protocol.md section 11).
    #>
    [CmdletBinding()]
    param(
        [string]$RepoDir,
        [string]$PluginsDir
    )
    if (-not $RepoDir) {
        $RepoDir = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    }
    $RepoDir = [System.IO.Path]::GetFullPath($RepoDir)

    if (-not $PluginsDir) {
        if (-not $env:APPDATA) {
            throw 'APPDATA is not set; pass -PluginsDir explicitly.'
        }
        $PluginsDir = Join-Path $env:APPDATA 'SketchUp\SketchUp 2025\SketchUp\Plugins'
    }
    $PluginsDir = [System.IO.Path]::GetFullPath($PluginsDir)

    $override = $env:ARCHMCP_CONFIG_DIR
    if ($override) {
        $configDir = [System.IO.Path]::GetFullPath($override)
        $runtimeDir = $configDir
    }
    else {
        if (-not $env:APPDATA -or -not $env:LOCALAPPDATA) {
            throw 'APPDATA or LOCALAPPDATA is not set; set ARCHMCP_CONFIG_DIR or run on Windows.'
        }
        $configDir = Join-Path $env:APPDATA 'ArchitecturalMCP'
        $runtimeDir = Join-Path $env:LOCALAPPDATA 'ArchitecturalMCP'
    }

    return [pscustomobject]@{
        RepoDir          = $RepoDir
        PluginsDir       = $PluginsDir
        ExtensionLoader  = Join-Path $PluginsDir 'architectural_mcp.rb'
        ExtensionFolder  = Join-Path $PluginsDir 'architectural_mcp'
        BuildInfoFile    = Join-Path (Join-Path $PluginsDir 'architectural_mcp') 'build_info.json'
        SourceLoader     = Join-Path (Join-Path $RepoDir 'extension') 'architectural_mcp.rb'
        SourceFolder     = Join-Path (Join-Path $RepoDir 'extension') 'architectural_mcp'
        ConfigDir        = $configDir
        ConfigFile       = Join-Path $configDir 'config.json'
        RuntimeDir       = $runtimeDir
        RuntimeFile      = Join-Path $runtimeDir 'bridge.json'
        DirsOverridden   = [bool]$override
        BuildDir         = Join-Path $RepoDir 'build'
        VenvDir          = Join-Path $RepoDir '.venv'
    }
}

function Write-PathHeader {
    <#
    .SYNOPSIS
        Prints the resolved paths so the operator sees what a script is about to touch.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Paths
    )
    Write-Host 'Resolved paths:'
    Write-Host ('  Repository   : {0}' -f $Paths.RepoDir)
    Write-Host ('  Plugins      : {0}' -f $Paths.PluginsDir)
    Write-Host ('  Config dir   : {0}' -f $Paths.ConfigDir)
    Write-Host ('  Runtime dir  : {0}' -f $Paths.RuntimeDir)
    if ($Paths.DirsOverridden) {
        Write-Host '  (ARCHMCP_CONFIG_DIR is set and replaces the config and runtime directories)'
    }
}

function Confirm-SketchUpClosed {
    <#
    .SYNOPSIS
        Stops the script when SketchUp or LayOut is running, unless -Force is given.
    .PARAMETER Force
        Continue anyway. Prints a loud warning. Files locked by SketchUp may fail to delete and a
        running extension keeps its old code until SketchUp restarts.
    #>
    [CmdletBinding()]
    param(
        [switch]$Force
    )
    $running = @(Get-Process -Name $script:ProcessNames -ErrorAction SilentlyContinue)
    if ($running.Count -eq 0) {
        return
    }
    $names = ($running | ForEach-Object { '{0} (pid {1})' -f $_.ProcessName, $_.Id }) -join ', '
    if (-not $Force) {
        throw ('SketchUp or LayOut is running: {0}. Close it and run the script again.' -f $names)
    }
    Write-Warning '*****************************************************************'
    Write-Warning ('-Force: continuing while {0} is running.' -f $names)
    Write-Warning 'Locked files may fail to delete, and the running SketchUp keeps the old'
    Write-Warning 'extension code until it is restarted. Results of any test are NOT valid.'
    Write-Warning '*****************************************************************'
}

function Confirm-SafePath {
    <#
    .SYNOPSIS
        Throws when a path is empty or is a drive root. Returns the full path otherwise.
    #>
    [CmdletBinding()]
    param(
        [string]$Path,
        [string]$Label = 'path'
    )
    if ([string]::IsNullOrWhiteSpace($Path)) {
        throw ('Refusing to continue: {0} resolved to an empty value.' -f $Label)
    }
    $full = [System.IO.Path]::GetFullPath($Path)
    $root = [System.IO.Path]::GetPathRoot($full)
    if ($full.TrimEnd('\', '/') -eq $root.TrimEnd('\', '/')) {
        throw ('Refusing to continue: {0} resolved to a drive root ({1}).' -f $Label, $full)
    }
    return $full
}

function Remove-ArchMcpPath {
    <#
    .SYNOPSIS
        Removes one explicit file or folder after the safety checks. Absent paths are skipped.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [string]$Label = 'path'
    )
    $full = Confirm-SafePath -Path $Path -Label $Label
    if (Test-Path -LiteralPath $full) {
        Remove-Item -LiteralPath $full -Recurse -Force
        Write-Touch -Action REMOVE -Path $full
    }
    else {
        Write-Touch -Action SKIP -Path ('{0} (absent)' -f $full)
    }
}

function Remove-ArchMcpExtension {
    <#
    .SYNOPSIS
        Removes only this project's extension files from the Plugins folder.
    .DESCRIPTION
        Removes architectural_mcp.rb and the architectural_mcp folder. Never touches any other
        file in the Plugins folder.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Paths
    )
    Confirm-SafePath -Path $Paths.PluginsDir -Label 'PluginsDir' | Out-Null
    Remove-ArchMcpPath -Path $Paths.ExtensionLoader -Label 'extension loader'
    Remove-ArchMcpPath -Path $Paths.ExtensionFolder -Label 'extension folder'
}

function Test-CommandAvailable {
    <#
    .SYNOPSIS
        True when a command is found on PATH.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name
    )
    return [bool](Get-Command -Name $Name -ErrorAction SilentlyContinue)
}

function Invoke-Native {
    <#
    .SYNOPSIS
        Runs a native command, captures stdout and stderr, and returns the exit code and output.
        Never throws on a non-zero exit code.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$FilePath,
        [string[]]$Arguments = @(),
        [string]$WorkingDirectory
    )
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $pushed = $false
    try {
        if ($WorkingDirectory) {
            Push-Location -LiteralPath $WorkingDirectory
            $pushed = $true
        }
        $output = & $FilePath @Arguments 2>&1 | Out-String
        $code = $LASTEXITCODE
    }
    finally {
        if ($pushed) {
            Pop-Location
        }
        $ErrorActionPreference = $previous
    }
    return [pscustomobject]@{ ExitCode = $code; Output = $output.Trim() }
}

function Get-RepoGitInfo {
    <#
    .SYNOPSIS
        Returns the short commit (7 characters) and the dirty flag of the checkout.
        'unknown' when git is missing or the folder is not a checkout.
    .PARAMETER PathSpec
        Optional git pathspec that limits the dirty check, for example 'extension'.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepoDir,
        [string]$PathSpec
    )
    $unknown = [pscustomobject]@{ Commit = 'unknown'; Dirty = $false }
    if (-not (Test-CommandAvailable -Name 'git')) {
        return $unknown
    }
    $head = Invoke-Native -FilePath 'git' -Arguments @('rev-parse', '--short=7', 'HEAD') -WorkingDirectory $RepoDir
    if ($head.ExitCode -ne 0 -or -not $head.Output) {
        return $unknown
    }
    $statusArgs = @('status', '--porcelain')
    if ($PathSpec) {
        $statusArgs += @('--', $PathSpec)
    }
    $status = Invoke-Native -FilePath 'git' -Arguments $statusArgs -WorkingDirectory $RepoDir
    return [pscustomobject]@{
        Commit = $head.Output
        Dirty  = [bool]($status.ExitCode -eq 0 -and $status.Output)
    }
}

function Get-ExtensionVersion {
    <#
    .SYNOPSIS
        Reads VERSION from extension\architectural_mcp\version.rb in the checkout.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepoDir
    )
    $file = Join-Path (Join-Path (Join-Path $RepoDir 'extension') 'architectural_mcp') 'version.rb'
    $text = Get-Content -LiteralPath $file -Raw
    $match = [regex]::Match($text, "VERSION\s*=\s*['""]([^'""]+)['""]")
    if (-not $match.Success) {
        throw ('No VERSION found in {0}' -f $file)
    }
    return $match.Groups[1].Value
}

function Write-Utf8NoBom {
    <#
    .SYNOPSIS
        Writes text as UTF-8 without a byte order mark (Ruby's JSON parser rejects a BOM).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [string]$Text
    )
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Text, $encoding)
}

function Remove-ClientRegistration {
    <#
    .SYNOPSIS
        Removes the architectural-mcp registration from Claude Code and Codex.
        A missing CLI or a 'not found' answer is not an error.
    .DESCRIPTION
        UNVERIFIED: `claude mcp remove` and `codex mcp remove` were not run on Windows. The
        Claude Code registration is scoped to the directory where `claude mcp add` ran
        (local scope), so the commands run from the repository folder.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepoDir
    )
    foreach ($client in @('claude', 'codex')) {
        if (-not (Test-CommandAvailable -Name $client)) {
            Write-Touch -Action SKIP -Path ('{0} mcp remove (the {0} CLI is not on PATH)' -f $client)
            continue
        }
        Write-Touch -Action RUN -Path ('{0} mcp remove {1} (in {2})' -f $client, $script:ServerName, $RepoDir)
        $result = Invoke-Native -FilePath $client -Arguments @('mcp', 'remove', $script:ServerName) -WorkingDirectory $RepoDir
        if ($result.ExitCode -eq 0) {
            Write-Host ('  removed from {0}' -f $client)
        }
        else {
            Write-Host ('  {0}: no registration removed (exit {1}): {2}' -f $client, $result.ExitCode, $result.Output)
            if ($client -eq 'codex') {
                Write-Host '  If a [mcp_servers.architectural-mcp] table remains in the Codex config.toml, delete it by hand.'
            }
        }
    }
}

Export-ModuleMember -Function Write-Touch, Get-TouchLog, Get-ArchMcpPaths, Write-PathHeader,
    Confirm-SketchUpClosed, Confirm-SafePath, Remove-ArchMcpPath, Remove-ArchMcpExtension,
    Test-CommandAvailable, Invoke-Native, Get-RepoGitInfo, Get-ExtensionVersion, Write-Utf8NoBom,
    Remove-ClientRegistration
