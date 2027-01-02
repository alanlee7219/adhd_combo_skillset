<#
.SYNOPSIS
  Comprehensive check that the skills from this repo are correctly installed
  for GitHub Copilot / VS Code. Windows version of verify-install.sh.

.DESCRIPTION
  Checks: target exists and its scope (personal = all workspaces); every repo
  skill present with SKILL.md directly inside; VS Code spec (frontmatter name
  matches folder, lowercase letters/numbers/hyphens, <= 64 chars; description
  present and <= 1024 chars); installed files identical to this repo
  (SHA-256); no duplicates in other scanned locations; VS Code >= 1.109
  (Agent Skills GA, on by default); chat.useAgentSkills not disabled in the
  VS Code user settings (%APPDATA%\Code\User\settings.json).

  Exit code 0 = PASS, 1 = FAIL (warnings alone do not fail).

.EXAMPLE
  powershell -NoProfile -File scripts\verify-install.ps1
  powershell -NoProfile -File scripts\verify-install.ps1 -Workspace C:\path\to\repo
.EXAMPLE
  # Personal scope, including optional Windows Progress Pulse files
  powershell -NoProfile -File scripts\verify-install.ps1 -WithProgressPulse
#>
param(
  [string]$Target = "",
  [string]$Project = "",
  [string]$Source = "",
  [string]$Workspace = "",
  [switch]$WithProgressPulse
)

$ErrorActionPreference = "Stop"
if ($WithProgressPulse -and ($Project -or $Target)) {
  throw '-WithProgressPulse is opt-in and personal only. Omit -Project and -Target.'
}
if (-not $Source) { $Source = Split-Path -Parent $PSScriptRoot }
$Source = (Resolve-Path -LiteralPath $Source -ErrorAction Stop).ProviderPath
if ($WithProgressPulse) {
  . (Join-Path $PSScriptRoot 'progress-pulse-files.ps1')
  $pulsePlan = @(Get-PulsePlan $Source)
}
$SrcSkills = Join-Path $Source "skills"
if (-not (Test-Path -LiteralPath $SrcSkills -PathType Container)) { Write-Host "FAIL: no skills\ under source $Source"; exit 1 }

if ($Project) { $Target = Join-Path $Project ".github\skills"; $Scope = "PROJECT (one workspace only)" }
elseif (-not $Target) { $Target = Join-Path $HOME ".copilot\skills"; $Scope = "PERSONAL (all VS Code workspaces)" }
else { $Scope = "CUSTOM" }

$script:pass = 0; $script:fail = 0; $script:warn = 0
function Ok($m)   { $script:pass++; Write-Host "PASS  $m" }
function Bad($m)  { $script:fail++; Write-Host "FAIL  $m" }
function Warn($m) { $script:warn++; Write-Host "WARN  $m" }

function Get-SkillHash($Dir) {
  $lines = Get-ChildItem -LiteralPath $Dir -Recurse -File -Force | Sort-Object FullName | ForEach-Object {
    $rel = $_.FullName.Substring($Dir.Length)
    "$rel=$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)"
  }
  $bytes = [System.Text.Encoding]::UTF8.GetBytes([string]::Join("`n", $lines))
  return [BitConverter]::ToString(([System.Security.Cryptography.SHA256]::Create()).ComputeHash($bytes)) -replace "-", ""
}

function Get-Description($SkillMd) {
  $lines = Get-Content -LiteralPath $SkillMd -Encoding UTF8
  $inFm = $false; $desc = $null; $folded = $false
  foreach ($line in $lines) {
    if ($line -match "^---\s*$") { if ($inFm) { break } else { $inFm = $true; continue } }
    if (-not $inFm) { continue }
    if ($line -match "^description:\s*(.*)$") {
      $v = $Matches[1].Trim()
      if ($v -in @(">", "|", ">-", "|-")) { $folded = $true; $desc = "" } else { $desc = $v }
      continue
    }
    if ($folded -and $line -match "^\s+\S") { $desc = ($desc + " " + $line.Trim()).Trim(); continue }
    if ($folded) { $folded = $false }
  }
  return $desc
}

Write-Host "Target : $Target"
Write-Host "Scope  : $Scope"
Write-Host ""

if (-not (Test-Path -LiteralPath $Target -PathType Container)) { Bad "target directory missing: $Target"; Write-Host ""; Write-Host "RESULT: FAIL (target missing)"; exit 1 }
Ok "target directory exists"

$count = 0
foreach ($srcDir in Get-ChildItem -LiteralPath $SrcSkills -Directory) {
  $name = $srcDir.Name
  if (-not (Test-Path -LiteralPath (Join-Path $srcDir.FullName "SKILL.md"))) { continue }
  $count++
  $dest = Join-Path $Target $name
  $destMd = Join-Path $dest "SKILL.md"
  if (-not (Test-Path -LiteralPath $destMd)) { Bad "$name`: missing (no $destMd)"; continue }
  $fnameLine = Select-String -LiteralPath $destMd -Pattern "^name:\s*(.+?)\s*$" | Select-Object -First 1
  $fname = if ($fnameLine) { $fnameLine.Matches[0].Groups[1].Value.Trim('"', "'") } else { "" }
  if ($fname -ne $name) { Bad "$name`: frontmatter name is '$fname'"; continue }
  if ($name -notmatch "^[a-z0-9-]{1,64}$") { Bad "$name`: name invalid for VS Code"; continue }
  $desc = Get-Description $destMd
  if (-not $desc) { Bad "$name`: no description in frontmatter"; continue }
  if ($desc.Length -gt 1024) { Bad "$name`: description $($desc.Length) chars > 1024 (VS Code limit)"; continue }
  if ((Get-SkillHash $srcDir.FullName) -eq (Get-SkillHash $dest)) { Ok $name }
  else { Bad "$name`: installed files differ from repo (stale or partial - re-run installer)" }
}
Write-Host "Checked $count repo skills."
Write-Host ""

if ($WithProgressPulse) {
  foreach ($item in $pulsePlan) {
    if ($item.Change) { Bad "Pulse missing or different: $($item.Relative)" }
    else { Ok "Pulse $($item.Relative)" }
  }
  $guide = 'commander-loop/commander-watch.md'
  if (!(Test-Path -LiteralPath (Join-Path $Target $guide) -PathType Leaf)) { Bad "Missing $guide" }
  Write-Host 'File checks only. Confirm hook events, status access and notifications in VS Code.'
}
$dups = @()
$otherLocations = @(
  @((Join-Path $HOME ".copilot\skills"), "~/.copilot/skills"),
  @((Join-Path $HOME ".claude\skills"), "~/.claude/skills"),
  @((Join-Path $HOME ".agents\skills"), "~/.agents/skills")
)
if ($Workspace) {
  $otherLocations += ,@((Join-Path $Workspace ".github\skills"), "workspace/.github/skills")
  $otherLocations += ,@((Join-Path $Workspace ".claude\skills"), "workspace/.claude/skills")
  $otherLocations += ,@((Join-Path $Workspace ".agents\skills"), "workspace/.agents/skills")
}
foreach ($loc in $otherLocations) {
  if ($loc[0] -eq $Target) { continue }
  if (-not (Test-Path -LiteralPath $loc[0] -PathType Container)) { continue }
  foreach ($srcDir in Get-ChildItem -LiteralPath $SrcSkills -Directory) {
    if (Test-Path -LiteralPath (Join-Path $loc[0] $srcDir.Name)) { $dups += "$($srcDir.Name)@$($loc[1])" }
  }
}
if ($dups.Count) { Warn "same skill also present elsewhere (VS Code may list/load it twice): $($dups -join ' ')" }
else { Ok "no duplicates in other scanned locations" }
Write-Host ""

$codeCmd = Get-Command code -ErrorAction SilentlyContinue
if ($codeCmd) {
  $v = (& code --version | Select-Object -First 1)
  if ($v -match "^(\d+)\.(\d+)") {
    if ([int]$Matches[1] -gt 1 -or ([int]$Matches[1] -eq 1 -and [int]$Matches[2] -ge 109)) { Ok "VS Code $v (>= 1.109, Agent Skills GA)" }
    else { Bad "VS Code $v < 1.109 - update VS Code, Agent Skills may not load" }
  } else { Warn "VS Code version unparsable: $v (need >= 1.109)" }
} else { Warn "'code' not on PATH here - verify on the target machine: VS Code >= 1.109 (latest recommended)" }

$settings = if ($env:APPDATA) { Join-Path $env:APPDATA "Code\User\settings.json" } else { Join-Path $HOME ".config/Code/User/settings.json" }
if (Test-Path -LiteralPath $settings) {
  if ((Get-Content -LiteralPath $settings -Raw) -match '"chat\.useAgentSkills"\s*:\s*false') { Bad "chat.useAgentSkills is false in $settings - Agent Skills are disabled" }
  else { Ok "chat.useAgentSkills not disabled in user settings" }
} else { Warn "no VS Code user settings.json found here (fine if VS Code is on another machine)" }

Write-Host ""
$result = if ($script:fail -eq 0) { "PASS" } else { "FAIL" }
Write-Host "RESULT: $result - $($script:pass) passed, $($script:fail) failed, $($script:warn) warnings"
if ($script:fail -gt 0) { exit 1 } else { exit 0 }
