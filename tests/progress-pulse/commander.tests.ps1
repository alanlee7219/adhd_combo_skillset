# Offline. Temporary session, deterministic clock. No Copilot or notifications.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot '../../copilot/progress-pulse/commander-watch.ps1')
function Check-Local($path) { if ($path -ne $ledger) { throw 'Unexpected path' } }
function Assert-True($value,$label) {
    if (!$value) { throw "FAIL $label" }
    Write-Output "PASS $label"
}
$utf=[Text.UTF8Encoding]::new($false,$true)
$ledger=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N')+'.json')
$run=[datetimeoffset]::UtcNow
function Step($Order,$Rev,$Action,$Minutes,$Kind='',$Signature=0,$ExpectedMinutes=10,$ProcessId=0,[switch]$OwnerExited) {
    $orders=@(Read-Orders $ledger $run)
    Update-Order $orders ($run.ToUnixTimeSeconds()+$Minutes*60)
}
function At($Minutes) { Invoke-Scan $ledger $run $run.AddMinutes($Minutes) }
try {
    Step w01 1 Start 0
    Step w02 1 Start 0 -ExpectedMinutes 25
    Step w03 1 Start 0 -ProcessId $PID
    Step w04 1 Start 0
    Step w04 1 Beat 9
    Step w05 1 Start 0
    Step w05 1 Progress 8
    Assert-True (!(At 9)) 'no early warning'
    $msg=At 10
    Assert-True ($msg -match 'w01 r1 WARN quiet' -and $msg -match 'w03 r1 WARN alive-quiet') 'stale and live silent process'
    Assert-True ($msg -notmatch 'w02|w04|w05') 'long build, recent beat and progress isolated'
    $pending=Get-PendingAdvice $ledger $run
    Assert-True ($pending -match 'Inspect output' -and !(Get-PendingAdvice $ledger $run)) 'advice once per transition'
    Step w01 1 Progress 11
    Step w04 1 Beat 19
    Step w05 1 Done 15
    $msg=At 20
    Assert-True ($msg -match 'w03 r1 ALTERNATIVE' -and $msg -match 'w04 r1 WARN no-progress' -and $msg -notmatch 'w01|w02|w05') 'second observation, empty beats and recovery'
    $refused=$false
    try { Step w03 1 Alternative 20 } catch { $refused=$true }
    Assert-True $refused 'cannot reassign without exit attestation'
    $refused=$false
    try { Step w03 1 Alternative 20 -OwnerExited } catch { $refused=$true }
    Assert-True $refused 'attestation cannot supersede live registered process'
    Step w03 1 Hold 20
    Step w08 1 Start 0
    Step w08 1 Error 9 tool 1
    Step w08 1 Error 10 tool 1
    Step w08 1 Confirm 11
    Step w08 1 Alternative 20 -OwnerExited
    Step w08 2 Error 21 test 123
    Assert-True ((Get-PendingAdvice $ledger $run) -match 'w08 r2 RESTART') 'failed alternative requests one restart'
    Step w08 2 Restart 22 -OwnerExited
    $refused=$false
    try { Step w08 2 Progress 23 } catch { $refused=$true }
    Assert-True $refused 'late worker fenced'
    Step w08 3 Error 24 timeout 456
    Assert-True ((Get-PendingAdvice $ledger $run) -match 'w08 r3 STOP') 'failed replacement stops'
    Step w06 1 Start 20
    Step w06 1 Error 21 network 99
    Step w06 1 Error 22 network 98
    Assert-True (!(Get-PendingAdvice $ledger $run)) 'different errors do not count as a loop'
    Step w06 1 Error 23 network 98
    Assert-True ((Get-PendingAdvice $ledger $run) -match 'WARN network') 'same error twice warns'
    Step w06 1 Confirm 24
    Assert-True ((Get-PendingAdvice $ledger $run) -match 'ALTERNATIVE network') 'confirmed failure permits early guidance'
    Step w07 1 Start 24
    Step w07 1 Error 25 auth 1
    Assert-True ((Get-PendingAdvice $ledger $run) -match 'STOP auth') 'auth stops immediately'
    Step w02 1 Progress 25
    Step w02 1 Done 26
    Step w01 1 Revise 28
    Assert-True ((At 30) -match 'w01 r2 STOP budget') 'revision does not reset 30 minute cap'
    Assert-True (!(Read-Orders $ledger $run.AddSeconds(1))) 'new turn ignores prior ledger'
    [IO.File]::WriteAllText($ledger,([IO.File]::ReadAllText($ledger).Replace('w01','user instructions')))
    $refused=$false
    try { Get-PendingAdvice $ledger $run } catch { $refused=$true }
    Assert-True $refused 'no arbitrary text in hook context'
} finally { [IO.File]::Delete($ledger) }
