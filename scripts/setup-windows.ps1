# Windows PowerShell 5.1+ / PowerShell 7. Run: .\scripts\setup-windows.ps1
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this script in Windows PowerShell. For WSL use setup-wsl.sh.' }
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$repoDir = Split-Path -Parent $PSScriptRoot

function Refresh-SetupPath {
    $rawParts = @(
        (Join-Path $env:USERPROFILE '.zeude\bin'),
        (Join-Path $env:USERPROFILE '.local\bin'),
        [Environment]::GetEnvironmentVariable('Path', 'User'),
        [Environment]::GetEnvironmentVariable('Path', 'Machine'),
        $env:Path
    )
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $deduped = New-Object 'System.Collections.Generic.List[string]'
    foreach ($chunk in $rawParts) {
        if ([string]::IsNullOrWhiteSpace($chunk)) { continue }
        foreach ($entry in ($chunk -split ';')) {
            $trimmed = $entry.Trim()
            if (-not [string]::IsNullOrWhiteSpace($trimmed) -and $seen.Add($trimmed)) {
                $deduped.Add($trimmed)
            }
        }
    }
    $env:Path = $deduped -join ';'
}
function Test-SetupTool([string]$Name, [string[]]$VersionArgs = @('--version')) {
    $windowsApps = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\'
    $candidates = @(Get-Command $Name -All -CommandType Application -ErrorAction SilentlyContinue)
    foreach ($tool in $candidates) {
        if ($Name -eq 'python' -and $tool.Source.StartsWith($windowsApps, [StringComparison]::OrdinalIgnoreCase)) { continue }
        try {
            $version = & $tool.Source @VersionArgs 2>&1
            if ($LASTEXITCODE -ne 0) { continue }
            Write-Host "[OK] $Name $version"
            return $true
        } catch {
            continue
        }
    }
    return $false
}
function Install-SetupPackage([string]$Id) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw 'Install or update App Installer in Microsoft Store, then rerun this script.'
    }
    & winget install --id $Id --exact --source winget --accept-package-agreements --accept-source-agreements
    # 0 = installed, -1978335189 (0x8A15002B) = no applicable update / already installed,
    # -1978335212 (0x8A150014) = package already installed.
    if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189 -and $LASTEXITCODE -ne -1978335212) {
        throw "winget failed for $Id (exit $LASTEXITCODE). Reopen PowerShell and retry; ask #ai-native if it persists."
    }
    Refresh-SetupPath
}
function Find-GitBash {
    $candidates = New-Object 'System.Collections.Generic.List[string]'
    $gitCmd = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($gitCmd) {
        $gitRoot = Split-Path -Parent (Split-Path -Parent $gitCmd.Source)
        $candidates.Add((Join-Path $gitRoot 'bin\bash.exe'))
        $candidates.Add((Join-Path $gitRoot 'usr\bin\bash.exe'))
        $gitGrandParent = Split-Path -Parent $gitRoot
        if ($gitGrandParent) {
            $candidates.Add((Join-Path $gitGrandParent 'bin\bash.exe'))
            $candidates.Add((Join-Path $gitGrandParent 'usr\bin\bash.exe'))
        }
    }
    if ($env:ProgramFiles) { $candidates.Add((Join-Path $env:ProgramFiles 'Git\bin\bash.exe')) }
    if ($env:LOCALAPPDATA) { $candidates.Add((Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe')) }
    foreach ($path in $candidates) {
        if ($path -and (Test-Path $path)) { return $path }
    }
    return $null
}

Write-Host 'Driving Teacher - Windows setup (WSL optional)'
Refresh-SetupPath
foreach ($package in @(
    @{ Name = 'git'; Id = 'Git.Git' },
    @{ Name = 'node'; Id = 'OpenJS.NodeJS.LTS' },
    @{ Name = 'python'; Id = 'Python.Python.3.12' },
    @{ Name = 'gh'; Id = 'GitHub.cli' }
)) {
    if (-not (Test-SetupTool $package.Name)) { Install-SetupPackage $package.Id }
    if (-not (Test-SetupTool $package.Name)) { throw "$($package.Name) is unavailable. Close and reopen PowerShell, then rerun this script." }
}
# Claude Code on Windows uses Git Bash even when launched from PowerShell.
if (-not (Find-GitBash)) {
    throw 'Git Bash was not found. Install Git for Windows with Bash, reopen PowerShell and retry.'
}
if (-not (Test-SetupTool 'claude')) {
    $installer = Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName() + '.ps1')
    try {
        Invoke-WebRequest -Uri 'https://claude.ai/install.ps1' -OutFile $installer -UseBasicParsing
        & $installer
        if (-not $?) { throw 'Claude Code installer failed.' }
    } finally {
        Remove-Item $installer -ErrorAction SilentlyContinue
    }
    Refresh-SetupPath
}
if (-not (Test-SetupTool 'claude')) { throw 'Claude Code is unavailable. Reopen PowerShell and rerun this script.' }
Write-Host ''
Write-Host 'Setup complete. Configure the company CLIProxy in SETUP.md Step 4 before starting Claude.'
Write-Host 'Close and reopen PowerShell after configuring it, then run:'
Write-Host ('cd "' + $repoDir.Replace('`', '``').Replace('$', '`$').Replace('"', '`"') + '"')
Write-Host 'claude'
Write-Host 'Verify a Claude reply and run /mcp to connect Notion (company account), then /exit.'
Write-Host 'Next: install Paseo desktop (https://paseo.sh/download), open once and close it.'
Write-Host 'Then run the Windows Zeude install.ps1 from SETUP.md Step 7, reopen Paseo, and run /ai-onboarding.'
