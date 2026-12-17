# Idempotent installer for the always-on "Caveman ultra" VS Code Copilot instructions file.
# Windows PowerShell 5.1 and PowerShell 7+. Same behaviour as bootstrap.sh.
# Writes exactly one file. Never touches anything else.
#
# Run:  powershell -NoProfile -ExecutionPolicy Bypass -File .\bootstrap.ps1 [options]
# (-ExecutionPolicy Bypass applies to that one process only. No system setting is changed.)
[CmdletBinding()]
param(
    [switch]$VsCode,     # target the VS Code user prompts folder instead of ~\.copilot\instructions
    [switch]$Insiders,   # with -VsCode: use "Code - Insiders" instead of "Code"
    [string]$Dir,        # target this folder instead
    [switch]$DryRun,     # show what would happen, change nothing
    [switch]$Force,      # replace an existing file this script did not create (backed up first)
    [switch]$Uninstall,  # remove the file, only if this script created it
    [switch]$Status,     # show state and exit
    [switch]$Print       # print the file contents and exit
)

$ErrorActionPreference = 'Stop'

$Marker = 'ultracave-managed'
$Name = 'caveman.instructions.md'
$Src = Join-Path $PSScriptRoot $Name

if (-not (Test-Path -LiteralPath $Src -PathType Leaf)) {
    [Console]::Error.WriteLine("error: $Src not found. Run from a full clone of the repo.")
    exit 1
}
if ($Print) { [Console]::Out.Write([IO.File]::ReadAllText($Src)); exit 0 }
if (-not (Select-String -LiteralPath $Src -Pattern $Marker -Quiet)) {
    [Console]::Error.WriteLine("error: source file has no $Marker marker; refusing.")
    exit 1
}

if (-not $Dir) {
    if (-not $VsCode) {
        $home_ = if ($env:USERPROFILE) { $env:USERPROFILE } else { $HOME }
        $Dir = Join-Path $home_ '.copilot\instructions'
    } else {
        $app = if ($Insiders) { 'Code - Insiders' } else { 'Code' }
        if ($IsMacOS) {
            $Dir = Join-Path $HOME "Library/Application Support/$app/User/prompts"
        } elseif ($IsLinux) {
            $cfg = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
            $Dir = Join-Path $cfg "$app/User/prompts"
        } else {
            $Dir = Join-Path $env:APPDATA "$app\User\prompts"
        }
    }
}
$Dest = Join-Path $Dir $Name

function Get-State {
    $item = Get-Item -LiteralPath $Dest -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return 'symlink' }
    if (-not $item) { return 'absent' }
    if ((Get-FileHash -LiteralPath $Src).Hash -eq (Get-FileHash -LiteralPath $Dest).Hash) { return 'identical' }
    if (Select-String -LiteralPath $Dest -Pattern $Marker -Quiet) { return 'ours-outdated' }
    return 'foreign'
}

function Say($msg) { Write-Host $msg }
function Fail($msg) { [Console]::Error.WriteLine($msg); exit 1 }

$s = Get-State

if ($Status) {
    Say "target: $Dest"
    Say "state:  $s"
    switch ($s) {
        'absent'        { Say 'next:   run .\bootstrap.ps1' }
        'identical'     { Say 'next:   nothing, up to date' }
        'ours-outdated' { Say 'next:   run .\bootstrap.ps1 to update (old copy is backed up)' }
        'foreign'       { Say 'next:   file exists but was not created by this script; inspect it, then -Force' }
        'symlink'       { Say 'next:   target is a symlink; refusing to touch it' }
    }
    exit 0
}

if ($Uninstall) {
    switch ($s) {
        'absent'  { Say "nothing to remove: $Dest"; exit 0 }
        'symlink' { Fail "refusing: $Dest is a symlink" }
        'foreign' { Fail "refusing: $Dest was not created by this script (no $Marker marker)" }
        default {
            if ($DryRun) { Say "[dry-run] would remove $Dest" }
            else { Remove-Item -LiteralPath $Dest; Say "removed: $Dest. Restart VS Code." }
            exit 0
        }
    }
}

switch ($s) {
    'identical' { Say "already installed and up to date: $Dest"; exit 0 }
    'symlink'   { Fail "refusing: $Dest is a symlink. Remove it yourself, then rerun." }
    'foreign'   {
        if (-not $Force) {
            [Console]::Error.WriteLine("refusing: $Dest exists and was not created by this script.")
            [Console]::Error.WriteLine('existing file (first 20 lines):')
            Get-Content -LiteralPath $Dest -TotalCount 20 | ForEach-Object { [Console]::Error.WriteLine("  $_") }
            [Console]::Error.WriteLine('If it is from an earlier caveman install and you want to replace it, rerun with -Force (a backup is kept).')
            exit 1
        }
    }
}

if ($DryRun) { Say "[dry-run] mkdir $Dir (if missing)" }
else { New-Item -ItemType Directory -Force -Path $Dir | Out-Null }

if (Test-Path -LiteralPath $Dest) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $bak = "$Dest.bak.$stamp"; $n = 1
    while (Test-Path -LiteralPath $bak) { $bak = "$Dest.bak.$stamp.$n"; $n++ }
    if ($DryRun) { Say "[dry-run] backup to $bak" }
    else { Copy-Item -LiteralPath $Dest -Destination $bak; Say "backup: $bak" }
}

if ($DryRun) {
    Say "[dry-run] would write $Dest from $Src"
} else {
    $tmp = Join-Path $Dir ".$Name.$([IO.Path]::GetRandomFileName())"
    try {
        Copy-Item -LiteralPath $Src -Destination $tmp
        Move-Item -LiteralPath $tmp -Destination $Dest -Force
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force }
    }
    if ((Get-FileHash -LiteralPath $Src).Hash -ne (Get-FileHash -LiteralPath $Dest).Hash) {
        Fail 'error: written file does not match source'
    }
    Say "installed: $Dest"
}
Say 'next: restart VS Code, open a new chat, ask something simple. Reply should be fragments.'
