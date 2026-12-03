# Wire this repo into Cursor (~/.agents/skills) and Claude Code (~/.claude/skills/<name>).
$ErrorActionPreference = "Stop"

$RepoRoot = $PSScriptRoot
$SkillsRoot = Join-Path $RepoRoot "skills"
if (-not (Test-Path (Join-Path $SkillsRoot "grill-me\SKILL.md"))) {
    throw "Expected skills/ under $RepoRoot"
}

function Set-Junction([string]$Link, [string]$Target) {
    if (Test-Path $Link) {
        $item = Get-Item $Link -Force
        $isReparse = [bool]($item.Attributes -band [IO.FileAttributes]::ReparsePoint)
        if ($isReparse) {
            cmd /c rmdir "$Link" | Out-Null
        } else {
            throw "$Link already exists and is not a junction. Move it aside, then re-run."
        }
    }
    $parent = Split-Path $Link -Parent
    if (-not (Test-Path $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }
    New-Item -ItemType Junction -Path $Link -Target $Target | Out-Null
    Write-Host "linked $Link -> $Target"
}

$agentsSkills = Join-Path $env:USERPROFILE ".agents\skills"
Set-Junction $agentsSkills $SkillsRoot

$claudeSkills = Join-Path $env:USERPROFILE ".claude\skills"
if (-not (Test-Path $claudeSkills)) {
    New-Item -ItemType Directory -Force -Path $claudeSkills | Out-Null
}

Get-ChildItem $SkillsRoot -Directory | Where-Object {
    Test-Path (Join-Path $_.FullName "SKILL.md")
} | ForEach-Object {
    Set-Junction (Join-Path $claudeSkills $_.Name) $_.FullName
}

Write-Host "Done. Cursor reads ~/.agents/skills; Claude Code reads per-skill junctions in ~/.claude/skills."
