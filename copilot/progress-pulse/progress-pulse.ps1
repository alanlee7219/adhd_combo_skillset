# Windows PowerShell 5.1. Only trusted local repositories. No network or policy changes.
param([string]$Event, [string]$Key, [ValidateRange(1,3600)][int]$IntervalSeconds=300,
    [string]$Turn,
    [ValidatePattern('^w[0-9]{2}$')][string]$Order,
    [ValidateRange(1,999999)][int]$Rev,
    [ValidateSet('Start','Beat','Progress','Error','Confirm','Alternative','Restart','Revise','Done','Hold','Check')][string]$Action,
    [ValidateRange(1,30)][int]$ExpectedMinutes=10,
    [ValidateSet('timeout','network','test','tool','auth')][string]$Kind,
    [ValidateRange(1,999999)][int]$Signature,
    [ValidateRange(0,2147483647)][int]$ProcessId=0,[switch]$OwnerExited)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$reply = '{}'
$root = [IO.Directory]::GetParent($PSScriptRoot).FullName
$base = [IO.Path]::Combine($root,'progress-pulse')
$utf = [Text.UTF8Encoding]::new($false,$true)
$windowsHost = [Environment]::OSVersion.Platform -eq [PlatformID]::Win32NT

function Check-Local([string]$Path) {
    if (([IO.File]::Exists($Path) -or [IO.Directory]::Exists($Path)) -and
        ([IO.File]::GetAttributes($Path) -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'Linked progress paths are unsupported'
    }
}
function Add-Record([string]$File,[string]$Message) {
    Check-Local $File
    [IO.File]::AppendAllText($File,([datetimeoffset]::Now.ToString('o')+' '+$Message+[Environment]::NewLine),$utf)
}
function Open-Lock([string]$File,[int]$Attempts=1) {
    Check-Local $File
    for ($i=0; $i -lt $Attempts; $i++) {
        try { return [IO.File]::Open($File,'OpenOrCreate','ReadWrite','None') }
        catch [IO.IOException] {
            if ($i+1 -lt $Attempts) { Start-Sleep -Milliseconds 40 }
        }
    }
}
function Get-Gate {
    $handle = Open-Lock $gateFile 75
    if (!$handle) { throw 'Session gate busy' }
    return $handle
}
function Get-Run {
    Check-Local $active
    if ([IO.File]::Exists($active)) {
        return [datetimeoffset]::ParseExact([IO.File]::ReadAllText($active),'o',[cultureinfo]::InvariantCulture)
    }
}
function Start-Worker {
    $probe = Open-Lock $lockFile
    if (!$probe) { return }
    $probe.Dispose()
    # Start-Process joins argument arrays. Pass one quoted command line.
    # The script computes its own root. No repo argument or untrusted session text.
    $argLine = '-NoLogo -NoProfile -NonInteractive -File "' + $PSCommandPath + '" -Event watch -Key ' + $Key + ' -IntervalSeconds ' + $IntervalSeconds
    if ($windowsHost) {
        $exe = [IO.Path]::Combine([Environment]::SystemDirectory,'WindowsPowerShell\v1.0\powershell.exe')
        $child = Start-Process -FilePath $exe -ArgumentList $argLine -WindowStyle Hidden -PassThru
        try {
            if ($child.WaitForExit(180) -and $child.ExitCode -ne 0) { throw 'Worker failed to start' }
        } finally { $child.Dispose() }
    } else {
        # PowerShell Core test host, log only. No Unix hook is configured.
        $sink = [IO.Path]::Combine([IO.Path]::GetTempPath(),('child-'+[guid]::NewGuid().ToString('N')))
        Start-Process -FilePath ([IO.Path]::Combine($PSHOME,'pwsh')) -ArgumentList $argLine -RedirectStandardInput /dev/null -RedirectStandardOutput ($sink+'.out') -RedirectStandardError ($sink+'.err')
    }
}
function Watch-Run {
    $owner = $null
    $run = $null
    $next = $null
    $lastWrite = -1
    try {
        while ($true) {
            $gate = Get-Gate
            $finish = $false
            $message = $null
            try {
                if (!$owner) {
                    $owner = Open-Lock $lockFile
                    if (!$owner) { return }
                }
                $stamp = Get-Run
                $now = [datetimeoffset]::UtcNow
                if (!$stamp) {
                    $finish = $true
                    if ($run) {
                        $message = Read-Summary $status $run $now
                        if (!$message.Terminal) {
                            $message.Text = 'Turn ended. Completion unconfirmed. ETA unknown. ' + ($message.Text -replace '^.*?Done:', 'Last reported done:')
                        }
                    }
                } else {
                    if ($stamp -ne $run) {
                        $run = $stamp
                        $lastWrite = -1
                        $next = $run.AddSeconds($IntervalSeconds)
                        $scan = $run.AddSeconds(600)
                        Add-Record $log "START interval=${IntervalSeconds}s pid=$PID"
                    }
                    if ($now -ge $run.AddHours(12) -or $now -lt $run.AddMinutes(-1)) {
                        $finish = $true
                        Add-Record $log 'STOP time limit or clock change'
                    } else {
                        $mtime = [IO.File]::GetLastWriteTimeUtc($status).Ticks
                        if ($mtime -ne $lastWrite -or $now -ge $next) {
                            $lastWrite = $mtime
                            $summary = Read-Summary $status $run $now
                            $finish = $summary.Terminal
                            if ($finish -or $now -ge $next) {
                                $message = $summary
                                $steps = 1 + [math]::Floor(($now-$run).TotalSeconds/$IntervalSeconds)
                                $next = $run.AddSeconds($steps*$IntervalSeconds)
                            }
                        }
                    }
                }
                if (!$finish -and $now -ge $scan) {
                    $scan = $run.AddSeconds(600*(1+[math]::Floor(($now-$run).TotalSeconds/600)))
                    try { $notice = Invoke-Scan $ledger $run $now }
                    catch { $notice = 'Commander ledger unavailable. Check order checkpoints.' }
                    if ($notice) {
                        if (!$message) { $message = Read-Summary $status $run $now }
                        $message.Text = "$notice | " + $message.Text
                    }
                }
                if ($message) {
                    $kind = if ($finish) { 'FINAL' } else { 'PULSE' }
                    Add-Record $log "$kind $($message.Text)"
                }
                if ($finish) {
                    [IO.File]::Delete($active)
                    $owner.Dispose()
                    $owner = $null
                }
            } finally { $gate.Dispose() }
            if ($message -and $windowsHost -and (!$finish -or $message.Terminal -or $now -ge $run.AddSeconds($IntervalSeconds)) -and ![IO.File]::Exists([IO.Path]::Combine($base,'log-only.flag'))) {
                try { Send-Notice ($Key.Substring(0,6)) $message.Text }
                catch { Add-Record $log 'TOAST unavailable. Check Windows notification settings and app identity.' }
            }
            if ($finish) { return }
            $delay = [math]::Max(50,[math]::Min(2000,($next-[datetimeoffset]::UtcNow).TotalMilliseconds))
            Start-Sleep -Milliseconds ([int]$delay)
        }
    } finally { if ($owner) { $owner.Dispose() } }
}
try {
    . ([IO.Path]::Combine($PSScriptRoot,'progress-format.ps1'))
    . ([IO.Path]::Combine($PSScriptRoot,'commander-watch.ps1'))
    Check-Local $base
    $null = [IO.Directory]::CreateDirectory($base)
    if ($Event -in @('manual','manualStop')) {
        $Key='manual'
    } elseif ($Event -eq 'checkpoint') {
        if ($Key -cnotmatch '\A[a-f0-9]{24}\z' -or !$Action -or !$Rev -or $Order -cnotmatch '\Aw[0-9]{2}\z') { throw 'Bad checkpoint' }
    } elseif ($Event -eq 'watch') {
        if ($Key -cnotmatch '\A(manual|[a-f0-9]{24})\z') { throw 'Bad key' }
    } else {
        if ($Event -notin @('sessionStart','userPromptSubmitted','agentStop','sessionEnd','postToolUse')) { throw 'Bad event' }
        $raw = [Console]::In.ReadToEnd()
        if ($raw.TrimStart() -notmatch '^\{') { throw 'Missing object' }
        $payload = ConvertFrom-Json -InputObject $raw
        $id = $payload.sessionId
        if (!$id) { $id = $payload.session_id }
        if ($id -isnot [string] -or [string]::IsNullOrWhiteSpace($id)) { throw 'Missing session ID' }
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $Key=([BitConverter]::ToString($sha.ComputeHash($utf.GetBytes($id)))).Replace('-','').Substring(0,24).ToLowerInvariant() }
        finally { $sha.Dispose() }
    }
    $dir = [IO.Path]::Combine($base,$Key)
    Check-Local $dir
    $ledger = [IO.Path]::Combine($dir,'commander.json')
    if ($Event -eq 'postToolUse' -and ($payload.agentId -or $payload.agent_id -or ![IO.File]::Exists($ledger))) {
        [Console]::Out.WriteLine('{}')
        return
    }
    $null = [IO.Directory]::CreateDirectory($dir)
    $gateFile = [IO.Path]::Combine($dir,'control.lock')
    $lockFile = [IO.Path]::Combine($dir,'watcher.lock')
    $active = [IO.Path]::Combine($dir,'active.txt')
    $status = [IO.Path]::Combine($dir,'status.json')
    $log = [IO.Path]::Combine($dir,'updates.log')
    if ($Event -eq 'watch') {
        Watch-Run
    } elseif ($Event -in 'checkpoint','postToolUse') {
        $gate = Get-Gate
        try {
            $run = Get-Run
            if ($Event -eq 'checkpoint') {
                if (!$run -or ($Action -ne 'Start' -and $Turn -cne ('r'+$run.UtcDateTime.Ticks))) { throw 'Inactive or stale turn' }
                $orders = @(Read-Orders $ledger $run)
                Update-Order $orders ([datetimeoffset]::UtcNow.ToUnixTimeSeconds())
                return
            }
            if ($run) {
                $advice = Get-PendingAdvice $ledger $run
                if ($advice) { $reply = ConvertTo-Json -Compress -InputObject @{additionalContext=$advice} }
            }
        } finally { $gate.Dispose() }
    } else {
        if ($Event -eq 'sessionStart') {
            $reply = ConvertTo-Json -Compress -InputObject @{additionalContext="Progress Pulse session file: ~/.copilot/progress-pulse/$Key/status.json. If edits here are allowed, use this file for short non-sensitive progress checkpoints during multi-step work. Follow progress-pulse.instructions.md. For commander-loop only, use commander-watch.md and the installed Pulse checkpoint helper with key $Key. If unavailable, say so. Never use another session's file."}
        }
        $gate = Get-Gate
        try {
            Add-Record $log "EVENT $Event"
            Check-Local $active
            if ($Event -in @('sessionEnd','agentStop','manualStop')) {
                [IO.File]::Delete($active)
            } elseif ($Event -ne 'sessionStart' -or $payload.initialPrompt) {
                try { $run = Get-Run } catch [FormatException] { $run = $null }
                $now = [datetimeoffset]::UtcNow
                $probe = Open-Lock $lockFile
                if ($probe) { $probe.Dispose() }
                if (!$run -or $probe -or $now -ge $run.AddHours(12)) {
                    [IO.File]::WriteAllText($active,$now.ToString('o'),$utf)
                }
                if ([IO.File]::Exists([IO.Path]::Combine($base,'test-10s.flag'))) { $IntervalSeconds=10 }
                Start-Worker
            }
        } finally { $gate.Dispose() }
    }
} catch {
    $reply='{}'
    try {
        $err = [IO.Path]::Combine($base,'hook-errors.log')
        Check-Local $base
        Add-Record $err "$Event failed at line $($_.InvocationInfo.ScriptLineNumber) $($_.Exception.GetType().Name)"
    } catch {}
    if ($Event -eq 'checkpoint') { [Console]::Error.WriteLine('Pulse checkpoint rejected. Check active turn, order revision, permissions and hook-errors.log.'); exit 1 }
    if ($Event -in @('manual','manualStop','watch')) { exit 1 }
}
if ($Event -ne 'watch') { [Console]::Out.WriteLine($reply) }
