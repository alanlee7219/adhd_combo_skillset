# Shared by installer and verifier. Generate the same complete personal hook
# configuration in memory for install, check, dry-run and verification.
function Get-PulsePlan([string]$SourceRoot) {
    if (!(Test-Path -LiteralPath (Join-Path $SourceRoot 'skills/progress/SKILL.md') -PathType Leaf)) {
        throw 'Incomplete checkout. Missing skills/progress/SKILL.md'
    }
    $homeDir = Join-Path $HOME '.copilot'
    if ($env:COPILOT_HOME -and [IO.Path]::GetFullPath($env:COPILOT_HOME).TrimEnd('\','/') -ne $homeDir) {
        throw 'Custom COPILOT_HOME detected. Confirm discovery paths with IT before installing Progress Pulse.'
    }
    $from = Join-Path $SourceRoot 'copilot/progress-pulse'
    $entry = Join-Path $homeDir 'hooks/progress-pulse.ps1'
    if ($entry -match '[\x00-\x1f"\u2018-\u201b]') { throw 'Unsupported hook path' }
    $utf8 = [Text.UTF8Encoding]::new($false,$true)
    # Write JSON last. Do not register commands until all scripts exist.
    foreach ($name in @('progress-format.ps1','commander-watch.ps1','progress-pulse.ps1','progress-pulse.instructions.md','progress-pulse.json')) {
        $sub = if ($name.EndsWith('.md')) { 'instructions' } else { 'hooks' }
        $folder = Join-Path $homeDir $sub
        $dest = Join-Path $folder $name
        foreach ($path in @($homeDir,$folder,$dest)) {
            if ((Test-Path -LiteralPath $path) -and ((Get-Item -Force -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw "Refusing linked destination $path"
            }
        }
        $src = Join-Path $from $name
        $bytes = [IO.File]::ReadAllBytes($src)
        if ($name.EndsWith('.json')) {
            $template = [IO.File]::ReadAllText($src,$utf8)
            # Single-quoted PowerShell literal inside a JSON string.
            $json = $template.Replace('__PULSE_SCRIPT__',$entry.Replace("'","''").Replace('\','\\'))
            $config = ConvertFrom-Json -InputObject $json -ErrorAction Stop
            foreach ($event in @('sessionStart','userPromptSubmitted','agentStop','sessionEnd','postToolUse')) {
                $cmd = $config.hooks.$event
                if ($cmd.Count -ne 1 -or $cmd[0].timeoutSec -ne 15 -or $cmd[0].type -ne 'command' -or
                    $cmd[0].powershell -cne ("& '" + $entry.Replace("'","''") + "' -Event " + $event)) {
                    throw "Invalid command template for $event"
                }
            }
            $bytes = $utf8.GetBytes($json)
        }
        $exists = [IO.File]::Exists($dest)
        $change = !$exists -or [Convert]::ToBase64String($bytes) -cne [Convert]::ToBase64String([IO.File]::ReadAllBytes($dest))
        [pscustomobject]@{Name=$name;Path=$dest;Relative="$sub/$name";Source=$src;Bytes=$bytes;Exists=$exists;Change=$change}
    }
}
function Install-PulseFile($Item,[string]$Backup) {
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Item.Path))
    if ($Backup -and $Item.Exists) {
        $saved = Join-Path $Backup $Item.Relative
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($saved))
        [IO.File]::Copy($Item.Path,$saved)
    }
    $tmp = $Item.Path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        if ($Item.Name.EndsWith('.json')) { [IO.File]::WriteAllBytes($tmp,$Item.Bytes) }
        else { [IO.File]::Copy($Item.Source,$tmp) }
        if ($Item.Exists) { [IO.File]::Replace($tmp,$Item.Path,[NullString]::Value) }
        else { [IO.File]::Move($tmp,$Item.Path) }
    } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
}
