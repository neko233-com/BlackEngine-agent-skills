#requires -Version 7.5
<#
.SYNOPSIS
BlackEngine-agent-skills thin pwsh entry. Core logic lives in Wang (src/main.wang).

.DESCRIPTION
Commands (see src/main.wang):
  list | catalog | validate | import <project> | update <project> | check <project> | verify <project> | ensure | version | help

Import options:
  --agents universal,opencode|all   target agent host directories (default: module defaults)
  --packs core,godot-prompter        packs to import (default: core)
  --skills a,b                       only selected skills (within selected/default packs)
  --dirs .custom/skills,...          extra project-relative skill directories
  --dry-run                          print planned actions, write nothing
  --force                            overwrite local modifications in target skill dirs

Update options:
  --check                            report available updates / local modifications only
  --dry-run | --force | --skills a,b | --agents ... | --dirs ...
  --offline / --no-pull              skip git fetch+ff-only before importing

Wrapper-level:
  ensure                             fetch + ff-only update of this module checkout (clean main only)
  --offline / --no-pull              skip automatic ensure before update/check
  --wang <path>                      explicit Wang compiler (default: WANG_EXE, ../wang/target/release, PATH)
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)][string]$Command = 'help',
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Rest = @()
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$moduleRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$script = Join-Path $moduleRoot 'src/main.wang'

function Write-JsonLine($Value) {
    Write-Output ($Value | ConvertTo-Json -Compress -Depth 8)
}
function Fail-Json([string]$Action, [string]$Message, [int]$Code = 1) {
    Write-JsonLine ([ordered]@{ schema = 'blackengine.agent-skills/1'; ok = $false; action = $Action; error = $Message })
    exit $Code
}

# --- locate Wang compiler -----------------------------------------------------
function Find-Wang([string]$Explicit) {
    $names = if ($IsWindows) { @('wang.exe') } else { @('wang') }
    $candidates = @()
    if ($Explicit) { $candidates += $Explicit }
    if ($env:WANG_EXE) { $candidates += $env:WANG_EXE }
    if ($env:WANG) { $candidates += $env:WANG }
    $bases = @(
        (Join-Path $moduleRoot '../wang/target/release'),
        (Join-Path $moduleRoot '../../wang/target/release'),
        (Join-Path $moduleRoot '../BlackEngine/../wang/target/release')
    )
    foreach ($b in $bases) {
        foreach ($n in $names) { $candidates += (Join-Path $b $n) }
    }
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c -PathType Leaf)) { return (Get-Item -LiteralPath $c).FullName }
    }
    foreach ($n in $names) {
        $cmd = Get-Command $n -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { return $cmd.Source }
    }
    return $null
}

# --- extract wrapper flags ----------------------------------------------------
$wantOffline = $false
$wantNoPull = $false
$explicitWang = ''
$pass = [Collections.Generic.List[string]]::new()
$i = 0
while ($i -lt $Rest.Count) {
    $t = $Rest[$i]
    if ($t -eq '--offline') { $wantOffline = $true; $pass.Add($t) }
    elseif ($t -eq '--no-pull') { $wantNoPull = $true; $pass.Add($t) }
    elseif ($t -eq '--wang' -and $i + 1 -lt $Rest.Count) { $i++; $explicitWang = $Rest[$i] }
    elseif ($t.StartsWith('--wang=')) { $explicitWang = $t.Substring(7) }
    else { $pass.Add($t) }
    $i++
}

# --- git helpers --------------------------------------------------------------
function Get-GitPath {
    $cmd = Get-Command git -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    return $null
}
function Invoke-Git([string]$Git, [string[]]$GitArgs) {
    $psi = [Diagnostics.ProcessStartInfo]::new($Git)
    foreach ($a in $GitArgs) { $psi.ArgumentList.Add($a) }
    $psi.WorkingDirectory = $moduleRoot
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $p = [Diagnostics.Process]::Start($psi)
    $stdout = $p.StandardOutput.ReadToEnd()
    $stderr = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    return [pscustomobject]@{ Code = $p.ExitCode; Stdout = $stdout.Trim(); Stderr = $stderr.Trim() }
}
function Get-ModuleState {
    $git = Get-GitPath
    $state = [ordered]@{
        action = 'no-git'; note = ''; repoDir = $moduleRoot; branch = ''; commit = 'local'; dirty = $false; pulled = $false
    }
    $dotGit = Join-Path $moduleRoot '.git'
    if (!$git -or !(Test-Path -LiteralPath $dotGit)) {
        if ($git) {
            $top = Invoke-Git $git @('rev-parse', '--show-toplevel')
            if ($top.Code -eq 0 -and [IO.Path]::GetFullPath($top.Stdout) -eq $moduleRoot) {
                $state.action = 'no-git-dir'
                $state.note = '.git is not a directory (linked worktree/submodule); git sync skipped'
            }
        }
        return [pscustomobject]$state
    }
    $state.action = 'current'
    $commit = Invoke-Git $git @('rev-parse', 'HEAD')
    if ($commit.Code -eq 0) { $state.commit = $commit.Stdout }
    $branch = Invoke-Git $git @('rev-parse', '--abbrev-ref', 'HEAD')
    if ($branch.Code -eq 0) { $state.branch = $branch.Stdout }
    $status = Invoke-Git $git @('status', '--porcelain', '--untracked-files=no')
    if ($status.Code -eq 0 -and $status.Stdout.Length -gt 0) { $state.dirty = $true }
    if ($wantOffline) { $state.action = 'offline'; $state.note = 'offline'; return [pscustomobject]$state }
    if ($wantNoPull) { $state.action = 'no-pull'; $state.note = 'no-pull'; return [pscustomobject]$state }
    if ($state.dirty) { $state.action = 'dirty-worktree-pull-skipped'; $state.note = 'dirty-worktree-pull-skipped'; return [pscustomobject]$state }
    if ($state.branch -cne 'main') { $state.action = "branch-$($state.branch)-pull-skipped"; $state.note = 'non-main-branch'; return [pscustomobject]$state }
    $origin = Invoke-Git $git @('remote', 'get-url', 'origin')
    if ($origin.Code -ne 0 -or $origin.Stdout -notmatch 'neko233-com/BlackEngine-agent-skills(\.git)?$') {
        $state.action = 'foreign-origin-pull-skipped'
        $state.note = 'origin is not neko233-com/BlackEngine-agent-skills; git sync skipped'
        return [pscustomobject]$state
    }
    $fetch = Invoke-Git $git @('fetch', '--no-tags', 'origin', 'main')
    if ($fetch.Code -ne 0) {
        $state.action = 'fetch-failed'
        $state.note = $fetch.Stderr
        return [pscustomobject]$state
    }
    $before = $state.commit
    $merge = Invoke-Git $git @('merge', '--ff-only', 'FETCH_HEAD')
    if ($merge.Code -ne 0) {
        $state.action = 'merge-skipped'
        $state.note = $merge.Stderr
        return [pscustomobject]$state
    }
    $after = Invoke-Git $git @('rev-parse', 'HEAD')
    if ($after.Code -eq 0) {
        $state.commit = $after.Stdout
        if ($state.commit -cne $before) { $state.action = 'pulled'; $state.pulled = $true }
    }
    return [pscustomobject]$state
}

if ($Command -ceq 'ensure') {
    $state = Get-ModuleState
    $ok = $state.action -notin @('fetch-failed')
    $out = [ordered]@{
        schema = 'blackengine.agent-skills-ensure/1'; ok = $ok; action = $state.action; note = $state.note
        repoDir = $state.repoDir; branch = $state.branch; commit = $state.commit; dirty = $state.dirty; pulled = $state.pulled
    }
    Write-JsonLine $out
    if (!$ok) { exit 1 }
    exit 0
}

# --- automatic ensure before update/check -------------------------------------
$state = [pscustomobject]@{ action = 'skipped'; note = ''; commit = 'local' }
if ($Command -cin @('update', 'check') -and !$wantOffline -and !$wantNoPull) {
    $state = Get-ModuleState
    if ($state.action -in @('fetch-failed')) {
        Fail-Json $Command ("git sync failed: " + $state.note)
    }
}

# --- run Wang CLI -------------------------------------------------------------
$wang = Find-Wang $explicitWang
if (!$wang) {
    Fail-Json $Command 'Wang compiler not found. Set WANG_EXE (or pass --wang <path>) to the current Wang Release compiler.' 2
}

$argv = [Collections.Generic.List[string]]::new()
$argv.Add($Command)
foreach ($a in $pass) { $argv.Add($a) }
if ($Command -cin @('import', 'update', 'check') -and !($pass -contains '--commit')) {
    $argv.Add('--commit'); $argv.Add([string]$state.commit)
}
$argv.Add('--module'); $argv.Add($moduleRoot)

# Wang fs sandbox: allow absolute module/project paths by rooting at the filesystem root.
$sandbox = [IO.Path]::GetPathRoot($moduleRoot)
if (!$sandbox) { $sandbox = [IO.Path]::DirectorySeparatorChar.ToString() }
$oldSandbox = $env:WANG_SANDBOX
try {
    $env:WANG_SANDBOX = $sandbox
    & $wang run $script -- @argv
    $code = $LASTEXITCODE
} finally {
    if ($null -eq $oldSandbox) { Remove-Item Env:WANG_SANDBOX -ErrorAction SilentlyContinue }
    else { $env:WANG_SANDBOX = $oldSandbox }
}
exit $code
