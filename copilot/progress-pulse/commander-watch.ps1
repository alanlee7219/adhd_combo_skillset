# Dot-sourced under Pulse's existing session gate. No child process or timer.
# Only emit fixed text, bounded numbers and allowlisted labels from the ledger.
function Read-Orders($File,$Run) {
    Check-Local $File
    $item = [IO.FileInfo]::new($File)
    if (!$item.Exists) { return }
    if ($item.Length -gt 65536) { throw 'Invalid ledger size' }
    $book = ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($File,$utf)) -ErrorAction Stop
    if ($book.run -cne ('r'+$Run.UtcDateTime.Ticks)) { return }
    if ($book.orders -isnot [array] -or $book.orders.Count -gt 32) { throw 'Invalid ledger' }
    foreach ($w in $book.orders) {
        if ($w.id -isnot [string] -or $w.id -cnotmatch '\Aw[0-9]{2}\z' -or
            $w.stage -isnot [string] -or $w.stage -cnotin @('OK','WARN','ALTERNATIVE','RESTART','STOP','DONE') -or
            $w.reason -isnot [string] -or $w.reason -cnotin @('quiet','alive-quiet','no-progress','timeout','auth','network','test','tool','budget','hold')) { throw 'Invalid order' }
        foreach ($field in 'rev','start','beat','proof','due','attempt','errors','signature','process','birth') {
            if (($w.$field -isnot [int] -and $w.$field -isnot [long]) -or $w.$field -lt 0) { throw 'Invalid counter' }
        }
        $w
    }
}
function Save-Orders($File,$Run,$Orders) {
    $tmp = $File+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try {
        $json = ConvertTo-Json -Compress -Depth 4 -InputObject @{run=('r'+$Run.UtcDateTime.Ticks); orders=@($Orders)}
        [IO.File]::WriteAllText($tmp,$json,$utf)
        Check-Local $File
        if ([IO.File]::Exists($File)) { [IO.File]::Replace($tmp,$File,[NullString]::Value) }
        else { [IO.File]::Move($tmp,$File) }
    } finally { [IO.File]::Delete($tmp) }
}
function Set-Stage($W,$Stage,$Reason) {
    if ($W.stage -ne $Stage -or $W.reason -ne $Reason) {
        $W.stage=$Stage
        $W.reason=$Reason
        $W.sent=$false
    }
}
function Test-OwnerAlive($W) {
    if (!$W.process) { return $false }
    try { $proc=[Diagnostics.Process]::GetProcessById($W.process) }
    catch [ArgumentException] { return $false }
    try { return $proc.StartTime.ToUniversalTime().Ticks -eq $W.birth }
    finally { $proc.Dispose() }
}
function Test-Order($W,[long]$Now,[switch]$Tick) {
    if ($W.stage -in 'DONE','STOP') { return }
    if ($Now -ge $W.start+1800) { Set-Stage $W STOP budget; return }
    if (!$Tick -or $W.stage -in 'ALTERNATIVE','RESTART') { return }
    if ($W.errors -ge 2) { Set-Stage $W ALTERNATIVE $W.reason; return }
    if ($Now -lt $W.due -or $Now-$W.proof -lt 600) { return }
    $why='quiet'
    if ($Now-$W.beat -lt 600) {
        if ($Now-$W.proof -lt 1200) { return }
        $why='no-progress'
    }
    try { if (Test-OwnerAlive $W) { $why='alive-quiet' } }
    catch {} # Unknown identity is not proof of failure.
    if ($W.stage -eq 'OK') { Set-Stage $W WARN $why }
    elseif ($W.attempt -eq 0) { Set-Stage $W ALTERNATIVE $why }
    elseif ($W.attempt -eq 1) { Set-Stage $W RESTART $why }
    else { Set-Stage $W STOP $why }
}
function Get-Advice($W) {
    $step = switch ($W.stage) {
        WARN { 'Inspect output and owner. Preserve live work. Checkpoint real progress or report the blocker.' }
        ALTERNATIVE { 'If confirmed stuck and quiescent, commander issue one same-scope alternative by packet delta.' }
        RESTART { 'Only after failed alternative and confirmed old owner/process exit, commander may reassign once with a new revision.' }
        STOP { 'Hold this order. Report checkpoint and blocker to commander. No retry.' }
        default { return }
    }
    "Pulse $($W.id) r$($W.rev) $($W.stage) $($W.reason). $step Verify current packet and evidence. Follow commander-watch.md. Never kill, change scope or bypass approval."
}
function Update-Order($Orders,[long]$Now) {
    # Parameters below are validated by the checkpoint entry point.
    $w = $Orders | Where-Object { $_.id -ceq $Order }
    if ($Action -eq 'Start') {
        if ($w -or $Orders.Count -ge 32) { throw 'Order unavailable' }
        $w=[pscustomobject]@{id=$Order; rev=$Rev; start=$Now; beat=$Now; proof=$Now; due=$Now
            attempt=0; stage='OK'; reason='quiet'; errors=0; signature=0; process=0; birth=0; sent=$false}
        $Orders += $w
    }
    if (!$w -or $w.rev -ne $Rev) { throw 'Stale or missing revision' }
    Test-Order $w $Now
    if ($Action -ne 'Check') {
        if ($w.stage -in 'STOP','DONE') { throw 'Order closed' }
        switch ($Action) {
            Progress {
                $w.proof=$Now
                $w.errors=0
                Set-Stage $w OK quiet
            }
            Error {
                if (!$Kind -or !$Signature) { throw 'Missing error class or numeric signature' }
                if ($Kind -eq $w.reason -and $Signature -eq $w.signature) { $w.errors++ }
                else { $w.errors=1 }
                $w.signature=$Signature
                if ($Kind -eq 'auth' -or $w.attempt -eq 2) { Set-Stage $w STOP $Kind }
                elseif ($w.attempt -eq 1) { Set-Stage $w RESTART $Kind }
                elseif ($w.errors -ge 2) { Set-Stage $w WARN $Kind }
                else { $w.reason=$Kind }
            }
            Confirm {
                if ($w.stage -ne 'WARN') { throw 'No warning' }
                $next=@('ALTERNATIVE','RESTART','STOP')[$w.attempt]
                Set-Stage $w $next $w.reason
            }
            { $_ -in 'Alternative','Restart','Revise' } {
                if ($Action -ne 'Revise') {
                    if ($w.stage -ne $Action -or !$OwnerExited -or (Test-OwnerAlive $w)) { throw 'Require matching stage and confirmed exit' }
                    $w.attempt++
                    $w.errors=0
                    $w.proof=$Now
                    Set-Stage $w OK quiet
                }
                $w.rev++
                $w.sent=$false
            }
            Done { Set-Stage $w DONE quiet }
            Hold { Set-Stage $w STOP hold }
        }
        if ($Action -in 'Start','Progress','Alternative','Restart') {
            $w.due=$Now+60*$ExpectedMinutes
            $w.process=$ProcessId
            $w.birth=0
            if ($ProcessId) {
                $proc=[Diagnostics.Process]::GetProcessById($ProcessId)
                try { $w.birth=$proc.StartTime.ToUniversalTime().Ticks } finally { $proc.Dispose() }
            }
        }
        if ($Action -ne 'Revise') { $w.beat=$Now }
    }
    Save-Orders $ledger $run $Orders
    [Console]::Out.WriteLine("Pulse $Order r$($w.rev) $($w.stage) attempt=$($w.attempt) turn=r$($run.UtcDateTime.Ticks). $(Get-Advice $w)")
}
function Invoke-Scan($File,$Run,$Now) {
    $orders=@(Read-Orders $File $Run)
    if (!$orders.Count) { return }
    $alerts=foreach ($w in $orders) {
        Test-Order $w $Now.ToUnixTimeSeconds() -Tick
        if ($w.stage -notin 'OK','DONE') { "$($w.id) r$($w.rev) $($w.stage) $($w.reason)" }
    }
    Save-Orders $File $Run $orders
    if ($alerts) { return 'Commander check | '+($alerts -join ' | ') }
}
function Get-PendingAdvice($File,$Run) {
    $orders=@(Read-Orders $File $Run)
    $lines=foreach ($w in $orders) {
        if (!$w.sent -and $w.stage -notin 'OK','DONE') {
            Get-Advice $w
            $w.sent=$true
        }
    }
    if ($lines) {
        Save-Orders $File $Run $orders
        return ($lines -join "`n")
    }
}
