#requires -Version 7.5
# End-to-end tests for the Wang skills CLI wrapper (import / update / verify / catalog / validate)
# and the art/audio spec checkers. No network is used.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Split-Path $PSScriptRoot -Parent
$cli = Join-Path $PSScriptRoot 'skills.ps1'
$work = Join-Path $root ('build/skills-tests/' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$passed = 0

function Invoke-Cli {
    param([string[]]$CliArgs, [int]$ExpectedExit = 0)
    $lines = @(& pwsh -NoProfile -NonInteractive -File $cli @CliArgs 2>&1 | ForEach-Object { [string]$_ })
    $code = $LASTEXITCODE
    if ($code -ne $ExpectedExit) {
        throw "skills.ps1 $($CliArgs -join ' ') exited $code (expected $ExpectedExit): $($lines -join ' | ')"
    }
    $jsonLine = @($lines | Where-Object { $_.Trim().StartsWith('{') }) | Select-Object -Last 1
    if (!$jsonLine) { return $null }
    return $jsonLine | ConvertFrom-Json -AsHashtable -DateKind String
}
function Invoke-Script {
    param([string]$Script, [string[]]$ScriptArgs, [int]$ExpectedExit = 0)
    $lines = @(& pwsh -NoProfile -NonInteractive -File $Script @ScriptArgs 2>&1 | ForEach-Object { [string]$_ })
    $code = $LASTEXITCODE
    if ($code -ne $ExpectedExit) {
        throw "$([IO.Path]::GetFileName($Script)) $($ScriptArgs -join ' ') exited $code (expected $ExpectedExit): $($lines -join ' | ')"
    }
    $jsonLine = @($lines | Where-Object { $_.Trim().StartsWith('{') }) | Select-Object -Last 1
    if (!$jsonLine) { return $null }
    return $jsonLine | ConvertFrom-Json -AsHashtable -DateKind String
}
function Assert-True($Condition, [string]$Message) {
    if (!$Condition) { throw "Assertion failed: $Message" }
}

try {
    # 1. Catalog / list / validate / version / ensure.
    $cat = Invoke-Cli @('catalog')
    Assert-True $cat.ok 'catalog ok'
    $val = Invoke-Cli @('validate')
    Assert-True $val.ok "validate ok: $($val.errors -join '; ')"
    Assert-True ($val.skillCount -ge 53) "validate skillCount: $($val.skillCount)"
    $list = Invoke-Cli @('list')
    Assert-True ($list.ok -and $list.skillCount -ge 53) 'list skillCount'
    $core = Invoke-Cli @('list', '--packs', 'core')
    Assert-True ($core.ok -and $core.skillCount -ge 53) 'core list skillCount'
    $godot = Invoke-Cli @('list', '--packs', 'godot-prompter')
    Assert-True ($godot.skillCount -eq 59) "godot pack count: $($godot.skillCount)"
    $ver = Invoke-Cli @('version')
    Assert-True ($ver.version -eq '0.1.0') 'version'
    $ens = Invoke-Cli @('ensure', '--offline')
    Assert-True ($ens.ok -and $ens.schema -eq 'blackengine.agent-skills-ensure/1') 'ensure offline'
    $passed += 4

    # 2. Import into a project (default agents: universal + opencode).
    $p1 = Join-Path $work 'proj1'
    [void][IO.Directory]::CreateDirectory($p1)
    $import = Invoke-Cli @('import', $p1)
    $skillCount = $core.skillCount
    Assert-True ($import.ok -and $import.counts.install -eq ($skillCount * 2)) "import install count: $($import.counts | ConvertTo-Json -Compress)"
    Assert-True (Test-Path -LiteralPath (Join-Path $p1 '.agents/skills/using-blackengine-skills/SKILL.md') -PathType Leaf) 'universal skill file'
    Assert-True (Test-Path -LiteralPath (Join-Path $p1 '.opencode/skills/using-blackengine-skills/SKILL.md') -PathType Leaf) 'opencode skill file'
    Assert-True (Test-Path -LiteralPath (Join-Path $p1 'skills-lock.json') -PathType Leaf) 'lock file'
    $lock = Get-Content -LiteralPath (Join-Path $p1 'skills-lock.json') -Raw | ConvertFrom-Json -AsHashtable -DateKind String
    Assert-True ($lock.version -eq 2 -and $lock.skills.Count -eq $skillCount) 'lock version + skills'
    $entry = $lock.skills['using-blackengine-skills']
    Assert-True ($entry.source -ceq 'neko233-com/BlackEngine-agent-skills') 'lock source'
    Assert-True ($entry.skillPath -ceq 'skills/using-blackengine-skills/SKILL.md') 'lock skillPath'
    Assert-True ($entry.computedHash -match '^[a-f0-9]{64}$') 'lock computedHash'
    Assert-True ($entry.dirs -contains '.agents/skills' -and $entry.dirs -contains '.opencode/skills') 'lock dirs'
    $verify = Invoke-Cli @('verify', $p1)
    Assert-True ($verify.ok -and $verify.checked -eq ($skillCount * 2)) 'verify ok'
    $passed += 5

    # 3. Idempotent re-import.
    $again = Invoke-Cli @('import', $p1)
    Assert-True ($again.ok -and $again.files -eq 0 -and $again.counts.unchanged -eq ($skillCount * 2)) 'idempotent import'
    $passed += 1

    # 4. Local modification detection + update protection + force.
    Add-Content -LiteralPath (Join-Path $p1 '.agents/skills/blackengine-audio/SKILL.md') -Value 'local edit'
    $verifyBad = Invoke-Cli @('verify', $p1) 1
    Assert-True (!$verifyBad.ok -and $verifyBad.problems.Count -eq 1 -and $verifyBad.problems[0].status -eq 'modified') 'verify detects modified'
    $check = Invoke-Cli @('check', '--offline', $p1)
    Assert-True ($check.ok -and ($check.updates -contains 'blackengine-audio')) 'check reports local-modified'
    $conflict = Invoke-Cli @('update', '--offline', $p1) 1
    Assert-True (!$conflict.ok -and $conflict.conflicts.Count -eq 1) 'update refuses local modification'
    $forced = Invoke-Cli @('update', '--offline', $p1, '--force')
    Assert-True ($forced.ok -and $forced.counts.overwrite -eq 1 -and $forced.files -gt 0) 'update --force restores'
    $verifyOk = Invoke-Cli @('verify', $p1)
    Assert-True $verifyOk.ok 'verify after force'
    $passed += 4

    # 5. Multi-agent import + custom dir + godot pack.
    $p2 = Join-Path $work 'proj2'
    [void][IO.Directory]::CreateDirectory($p2)
    $multi = Invoke-Cli @('import', $p2, '--agents', 'all', '--skills', 'using-blackengine-skills', '--dirs', '.custom/skills')
    Assert-True ($multi.ok -and $multi.dirs.Count -eq 7 -and $multi.files -eq 28) "multi-agent import: $($multi.dirs -join ',') files=$($multi.files)"
    foreach ($d in '.agents/skills', '.opencode/skills', '.claude/skills', '.cursor/skills', '.github/skills', '.codex/skills', '.custom/skills') {
        Assert-True (Test-Path -LiteralPath (Join-Path $p2 "$d/using-blackengine-skills/SKILL.md") -PathType Leaf) "multi-agent file: $d"
    }
    $g = Invoke-Cli @('import', $p2, '--packs', 'godot-prompter', '--skills', 'shader-basics')
    Assert-True ($g.ok -and $g.skills -contains 'shader-basics' -and $g.counts.install -eq 2) 'godot pack import'
    $v2 = Invoke-Cli @('verify', $p2)
    Assert-True ($v2.ok -and $v2.skills -eq 2 -and $v2.checked -eq 9) "verify multi: $($v2.checked)"
    $passed += 3

    # 6. Dry run writes nothing; pre-existing modified target needs --force.
    $p3 = Join-Path $work 'proj3'
    [void][IO.Directory]::CreateDirectory($p3)
    $dry = Invoke-Cli @('import', $p3, '--skills', 'using-blackengine-skills', '--dry-run')
    Assert-True ($dry.ok -and $dry.dryRun -and $dry.files -eq 0) 'dry run counters'
    Assert-True (!(Test-Path -LiteralPath (Join-Path $p3 '.agents')) -and !(Test-Path -LiteralPath (Join-Path $p3 'skills-lock.json'))) 'dry run writes nothing'
    $p4 = Join-Path $work 'proj4'
    $pre = Join-Path $p4 '.agents/skills/using-blackengine-skills'
    [void][IO.Directory]::CreateDirectory($pre)
    Set-Content -LiteralPath (Join-Path $pre 'SKILL.md') -Value 'custom local skill' -Encoding utf8NoBOM
    $blocked = Invoke-Cli @('import', $p4, '--agents', 'universal', '--skills', 'using-blackengine-skills') 1
    Assert-True (!$blocked.ok -and $blocked.conflicts.Count -eq 1) 'pre-existing target blocked'
    $over = Invoke-Cli @('import', $p4, '--agents', 'universal', '--skills', 'using-blackengine-skills', '--force')
    Assert-True ($over.ok -and $over.counts.overwrite -eq 1) 'pre-existing target --force overwrite'
    $passed += 3

    # 7. Error paths.
    Assert-True (!(Invoke-Cli @('import', $p1, '--agents', 'nope') 1).ok) 'unknown agent rejected'
    Assert-True (!(Invoke-Cli @('import', $p1, '--skills', 'nope-skill') 1).ok) 'unknown skill rejected'
    Assert-True (!(Invoke-Cli @('import', $p1, '--packs', 'nope-pack') 1).ok) 'unknown pack rejected'
    Assert-True (!(Invoke-Cli @('verify', (Join-Path $work 'missing')) 1).ok) 'missing project rejected'
    Assert-True (!(Invoke-Cli @('update', '--offline', $p3) 1).ok) 'update without lock rejected'
    $passed += 5

    # 7b. Project opt-out via blackengine.project.json agentSkills=false.
    $p5 = Join-Path $work 'proj5'
    [void][IO.Directory]::CreateDirectory($p5)
    [IO.File]::WriteAllText((Join-Path $p5 'blackengine.project.json'), '{"format":"blackengine.project/1","agentSkills":false}')
    $optOut = Invoke-Cli @('import', $p5, '--skills', 'using-blackengine-skills') 1
    Assert-True (!$optOut.ok -and ([string]$optOut.error) -match 'disabled') 'agentSkills=false opt-out rejected import'
    $passed += 1

    # 8. Module content update: check -> update -> verify; then restore.
    $target = Join-Path $root 'skills/chinese-game-copy/SKILL.md'
    $backup = [IO.File]::ReadAllText($target)
    try {
        [IO.File]::AppendAllText($target, "`nTemporary update marker for CLI test.`n")
        $c1 = Invoke-Cli @('check', '--offline', $p1)
        Assert-True ($c1.ok -and ($c1.updates -contains 'chinese-game-copy') -and $c1.counts['update-available'] -eq 2) 'check update-available'
        $u1 = Invoke-Cli @('update', '--offline', $p1)
        Assert-True ($u1.ok -and $u1.updated -eq 1 -and $u1.counts.update -eq 2) 'update applies module change'
        Assert-True ((Get-Content -LiteralPath (Join-Path $p1 '.agents/skills/chinese-game-copy/SKILL.md') -Raw) -match 'Temporary update marker') 'updated content copied'
        $v1 = Invoke-Cli @('verify', $p1)
        Assert-True $v1.ok 'verify after update'
    } finally {
        [IO.File]::WriteAllText($target, $backup)
        $null = Invoke-Cli @('update', '--offline', $p1, '--force')
    }
    $passed += 4

    # 9. Art spec checker + audio spec checker with templates.
    $art = Invoke-Cli @('catalog')
    $artSpec = Join-Path $root 'skills/blackengine-art-spec'
    $audioSpec = Join-Path $root 'skills/blackengine-audio-spec'
    $proj = Join-Path $work 'specs'
    [void][IO.Directory]::CreateDirectory((Join-Path $proj 'data/audio'))
    [IO.File]::Copy((Join-Path $artSpec 'assets/art.spec.template.json'), (Join-Path $proj 'art.spec.json'))
    $artOk = Invoke-Script (Join-Path $artSpec 'scripts/check-art-spec.ps1') @('-Project', $proj)
    Assert-True ($artOk.ok -and $artOk.assetCount -eq 3 -and $artOk.errors.Count -eq 0) 'art spec template valid'
    # Add matching PNG fixtures (signature + IHDR only) -> no warnings left.
    function Write-PngHeader([string]$Path, [int]$Width, [int]$Height) {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
        $sig = [byte[]](0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)
        $len = [byte[]](0, 0, 0, 13)
        $ihdr = [Text.Encoding]::ASCII.GetBytes('IHDR')
        $w = [byte[]]@((($Width -shr 24) -band 0xFF), (($Width -shr 16) -band 0xFF), (($Width -shr 8) -band 0xFF), ($Width -band 0xFF))
        $h = [byte[]]@((($Height -shr 24) -band 0xFF), (($Height -shr 16) -band 0xFF), (($Height -shr 8) -band 0xFF), ($Height -band 0xFF))
        $rest = [byte[]](8, 6, 0, 0, 0, 0, 0, 0, 0)
        [IO.File]::WriteAllBytes($Path, [byte[]]($sig + $len + $ihdr + $w + $h + $rest))
    }
    Write-PngHeader (Join-Path $proj 'assets/art/bg/bg_main_001.png') 1920 1080
    Write-PngHeader (Join-Path $proj 'assets/art/img/lobby/img_lobby_001.png') 512 512
    Write-PngHeader (Join-Path $proj 'assets/art/icon/shop/icon_shop_001.png') 256 256
    $artOk2 = Invoke-Script (Join-Path $artSpec 'scripts/check-art-spec.ps1') @('-Project', $proj)
    Assert-True ($artOk2.ok -and $artOk2.warnings.Count -eq 0) "art spec fixtures: $($artOk2.warnings -join '; ')"
    # Wrong size detected.
    Write-PngHeader (Join-Path $proj 'assets/art/icon/shop/icon_shop_001.png') 300 300
    $artBad = Invoke-Script (Join-Path $artSpec 'scripts/check-art-spec.ps1') @('-Project', $proj) 1
    Assert-True (!$artBad.ok -and ($artBad.errors -join '; ') -match 'registered') 'art spec size mismatch rejected'
    Write-PngHeader (Join-Path $proj 'assets/art/icon/shop/icon_shop_001.png') 256 256
    $specDoc = Get-Content -LiteralPath (Join-Path $proj 'art.spec.json') -Raw | ConvertFrom-Json -AsHashtable
    $specDoc.assets[0].id = 'wall_main_001'
    $specDoc.assets[0].category = 'wall'
    $specDoc.categories['wall'] = @{ dir = 'assets/art/wall'; format = 'png'; sizes = @('*') }
    [IO.File]::WriteAllText((Join-Path $proj 'art.spec.json'), ($specDoc | ConvertTo-Json -Depth 8 -Compress))
    $artBad2 = Invoke-Script (Join-Path $artSpec 'scripts/check-art-spec.ps1') @('-Project', $proj) 1
    Assert-True (!$artBad2.ok) 'unknown category prefix rejected'

    # Audio templates + checker.
    [IO.File]::Copy((Join-Path $audioSpec 'assets/audio.bgm.template.json'), (Join-Path $proj 'data/audio/bgm.json'))
    [IO.File]::Copy((Join-Path $audioSpec 'assets/audio.voice.template.json'), (Join-Path $proj 'data/audio/voice.json'))
    [IO.File]::Copy((Join-Path $audioSpec 'assets/audio.sfx.template.json'), (Join-Path $proj 'data/audio/sfx.json'))
    $au = Invoke-Script (Join-Path $audioSpec 'scripts/check-audio-spec.ps1') @('-Project', $proj)
    Assert-True ($au.ok -and $au.itemCount -eq 3 -and $au.errors.Count -eq 0) "audio templates valid: $($au.errors -join '; ')"
    # placeholder:false requires an mp3 file.
    $bgmDoc = Get-Content -LiteralPath (Join-Path $proj 'data/audio/bgm.json') -Raw | ConvertFrom-Json -AsHashtable
    $bgmDoc.items[0].placeholder = $false
    [IO.File]::WriteAllText((Join-Path $proj 'data/audio/bgm.json'), ($bgmDoc | ConvertTo-Json -Depth 8 -Compress))
    $auBad = Invoke-Script (Join-Path $audioSpec 'scripts/check-audio-spec.ps1') @('-Project', $proj) 1
    Assert-True (!$auBad.ok -and ($auBad.errors -join '; ') -match 'missing') 'audio missing mp3 rejected'
    [void][IO.Directory]::CreateDirectory((Join-Path $proj 'assets/audio/bgm'))
    [IO.File]::WriteAllBytes((Join-Path $proj 'assets/audio/bgm/bgm_main_001.mp3'), [byte[]](0x49, 0x44, 0x33, 4, 0, 0, 0, 0, 0, 0))
    $bgmDoc.items[0].status = 'done'
    [IO.File]::WriteAllText((Join-Path $proj 'data/audio/bgm.json'), ($bgmDoc | ConvertTo-Json -Depth 8 -Compress))
    $auOk = Invoke-Script (Join-Path $audioSpec 'scripts/check-audio-spec.ps1') @('-Project', $proj)
    Assert-True ($auOk.ok) 'audio mp3 header accepted'
    # Missing usage is rejected.
    $sfxDoc = Get-Content -LiteralPath (Join-Path $proj 'data/audio/sfx.json') -Raw | ConvertFrom-Json -AsHashtable
    $sfxDoc.items[0].usage = ''
    [IO.File]::WriteAllText((Join-Path $proj 'data/audio/sfx.json'), ($sfxDoc | ConvertTo-Json -Depth 8 -Compress))
    $auBad2 = Invoke-Script (Join-Path $audioSpec 'scripts/check-audio-spec.ps1') @('-Project', $proj) 1
    Assert-True (!$auBad2.ok -and ($auBad2.errors -join '; ') -match 'usage') 'audio missing usage rejected'
    $passed += 6

    [ordered]@{ ok = $true; passed = $passed; suite = 'agent-skills' } | ConvertTo-Json -Compress
} finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
    $parent = Split-Path $work -Parent
    if ((Test-Path -LiteralPath $parent) -and @(Get-ChildItem -LiteralPath $parent -Force).Count -eq 0) {
        Remove-Item -LiteralPath $parent -Force -ErrorAction SilentlyContinue
        $build = Split-Path $parent -Parent
        if ((Test-Path -LiteralPath $build) -and @(Get-ChildItem -LiteralPath $build -Force).Count -eq 0) {
            Remove-Item -LiteralPath $build -Force -ErrorAction SilentlyContinue
        }
    }
}
