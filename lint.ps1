#requires -Version 5.1
<#
.SYNOPSIS
    Run Verilator --lint-only -Wall on Verilog files via WSL.

.DESCRIPTION
    The TA grades on Linux with Verilator. Icarus on Windows misses WIDTHEXPAND
    and other lint classes that cause submissions to fail. This script runs
    Verilator inside WSL/Ubuntu against the given .v files and treats any
    warning as a failure (exit 1) so it is easy to wire into a pre-submit check.

.PARAMETER Files
    One or more .v files (relative or absolute paths). Defaults to find_median.v
    in the current directory if it exists.

.PARAMETER Top
    Optional top module name passed to verilator --top-module.

.EXAMPLE
    .\lint.ps1 HW3\find_median.v

.EXAMPLE
    .\lint.ps1 HW3\find_median.v -Top find_median
#>
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Files,

    [string]$Top
)

$ErrorActionPreference = 'Stop'

if (-not $Files -or $Files.Count -eq 0) {
    if (Test-Path .\find_median.v) {
        $Files = @('find_median.v')
    } else {
        Write-Host "usage: .\lint.ps1 <file.v> [<file.v> ...] [-Top <module>]" -ForegroundColor Yellow
        exit 2
    }
}

# Make sure WSL + verilator are available.
$wsl = Get-Command wsl -ErrorAction SilentlyContinue
if (-not $wsl) {
    Write-Host "ERROR: wsl.exe not found. Install WSL and an Ubuntu distro first." -ForegroundColor Red
    exit 2
}

$probe = wsl -d Ubuntu -- bash -c "command -v verilator >/dev/null 2>&1 && verilator --version | head -1" 2>$null
if (-not $probe) {
    Write-Host "ERROR: verilator is not installed in WSL/Ubuntu." -ForegroundColor Red
    Write-Host "Install it once with:" -ForegroundColor Yellow
    Write-Host "    wsl -d Ubuntu -- sudo apt update" -ForegroundColor Yellow
    Write-Host "    wsl -d Ubuntu -- sudo apt install -y verilator" -ForegroundColor Yellow
    exit 2
}
Write-Host ("Using {0}" -f $probe) -ForegroundColor DarkGray

# Translate each Windows path to a WSL path. Done in PowerShell rather than
# via `wslpath` because passing unicode paths through wsl.exe argv mangles
# them on some PowerShell builds.
function Convert-ToWslPath($winPath) {
    $abs = (Resolve-Path $winPath).Path
    if ($abs -match '^([A-Za-z]):\\(.*)$') {
        $drive = $matches[1].ToLower()
        $rest  = $matches[2] -replace '\\', '/'
        return "/mnt/$drive/$rest"
    }
    throw "Cannot convert path: $winPath"
}

$wslFiles = @()
foreach ($f in $Files) {
    if (-not (Test-Path $f)) {
        Write-Host "ERROR: file not found: $f" -ForegroundColor Red
        exit 2
    }
    $wslFiles += (Convert-ToWslPath $f)
}

# Build the verilator argv.
$argv = @('--lint-only', '-Wall')
if ($Top) { $argv += @('--top-module', $Top) }
$argv += $wslFiles

$cmd = "verilator " + ($argv -join ' ')
Write-Host ("> {0}" -f $cmd) -ForegroundColor DarkGray

# Capture output, then decide pass/fail based on output content (verilator
# returns 0 even when it prints %Warning- lines without -Werror).
$output = wsl -d Ubuntu -- bash -c "$cmd" 2>&1
$verilatorExit = $LASTEXITCODE

if ($output) { $output | ForEach-Object { Write-Host $_ } }

$warned = ($output -match '%(Warning|Error)') -ne $null -and ($output -match '%(Warning|Error)').Count -gt 0
if ($verilatorExit -ne 0 -or $warned) {
    Write-Host ""
    Write-Host "FAIL: Verilator reported warnings or errors." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host ("OK: {0} clean under verilator --lint-only -Wall." -f ($Files -join ', ')) -ForegroundColor Green
exit 0
