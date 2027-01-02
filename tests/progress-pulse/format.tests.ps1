# Run from the extracted pack, without Pester. Only touches a temporary file.
$ErrorActionPreference='Stop'
. ([IO.Path]::Combine($PSScriptRoot,'..','..','copilot','progress-pulse','progress-format.ps1'))
function Check-Local($Path) {} # Only a temporary fixture. Integration tests use the real check.
$utf=[Text.UTF8Encoding]::new($false,$true)
$file=[IO.Path]::GetTempFileName()
$now=[datetimeoffset]::UtcNow
$start=$now.AddHours(-1)
$n=0
function Assert-Case($Condition,$Label) {
    if (!$Condition) { throw "FAIL $Label" }
    $script:n++
    Write-Output "PASS $Label"
}
function Summary($Data) {
    if ($Data -isnot [string]) { $Data=ConvertTo-Json -InputObject $Data -Depth 5 -Compress }
    [IO.File]::WriteAllText($file,$Data,$utf)
    return Read-Summary $file $start $now
}
try {
    [IO.File]::Delete($file)
    Assert-Case ((Read-Summary $file $start $now).Text -match '10\+ min') 'missing and overdue'
    foreach ($bad in @('', 'null','[]','{','{"state":"done"', '{}','{"state":"test"}')) {
        $r=Summary $bad
        Assert-Case (!$r.Terminal -and $r.Text -match 'invalid') "bad input [$bad]"
    }
    $s=@{state='working';startedAt=$start.ToString('o');updatedAt=$now.ToOffset([timespan]::FromHours(8)).ToString('o');current='checking';done=$null;pending=$null;etaMinutes=@{min=2;max=20};etaBasis='suite time'}
    $r=Summary $s
    Assert-Case ($r.Text -match 'Done: unknown.*Pending: unknown' -and !$r.Terminal) 'null lists'
    Assert-Case ($r.Text.Contains($now.AddMinutes(20).ToLocalTime().ToString('MM-dd HH:mm'))) 'offset to local ETA'
    $s.done=@('A','B');$s.pending=@('C');$s.current='x'*500
    $s.updatedAt=$now.AddSeconds(-599).ToString('o')
    $r=Summary $s
    Assert-Case ($r.Text -match 'Done: 2 \(A, B\).*Pending: 1 \(C\)' -and $r.Text -notmatch 'STALE') '599 seconds and meaningful items'
    $s.updatedAt=$now.AddMinutes(-10).ToString('o')
    $r=Summary $s
    Assert-Case ($r.Text.StartsWith('STALE 10 min') -and $r.Text -match 'ETA unknown' -and $r.Text -notmatch 'suite time') '600 seconds suppresses ETA before long text'
    $s.updatedAt=$now.AddMinutes(-3).ToString('o')
    $s.etaMinutes.max=3
    Assert-Case ((Summary $s).Text -match 'ETA expired') 'elapsed ETA'
    foreach ($v in @(@{min=-1;max=10},@{min=11;max=10},@{min='2';max=10},$null)) {
        $s.etaMinutes=$v
        Assert-Case ((Summary $s).Text -match 'ETA unknown') "invalid estimate $n"
    }
    $s.etaMinutes=@{min=2;max=6};$s.etaBasis=''
    Assert-Case ((Summary $s).Text -match 'ETA unknown') 'missing basis'
    $s.state='done'
    Assert-Case (!(Summary $s).Terminal) 'pending contradicts done'
    $s.pending=@()
    Assert-Case ((Summary $s).Terminal) 'done stops'
    foreach ($t in @('error',$null,'2022-10-01T00:00:00',$now.AddHours(1).ToString('o'),$start.AddHours(-2).ToString('o'))) {
        $s.updatedAt=$t
        Assert-Case (!(Summary $s).Terminal) "invalid terminal time $n"
    }
    $s.state='blocked';$s.updatedAt=$now.ToString('o')
    Assert-Case (!(Summary $s).Terminal) 'blocked without reason'
    $s.blocker="needs access`nnext"
    $r=Summary $s
    Assert-Case ($r.Terminal -and $r.Text.Contains('needs access next') -and !$r.Text.Contains("`n")) 'blocked and log sanitation'
    [IO.File]::SetLastWriteTimeUtc($file,$start.AddMinutes(-1).UtcDateTime)
    Assert-Case (!(Read-Summary $file $start $now).Terminal) 'pre-existing terminal record'
    Assert-Case (!(Summary ('x'*65537)).Terminal) 'oversize'
    $sample = '<node> & "quote" ''single'' ' + [char]0x6e2c
    [xml]$xml = New-ToastXml $sample ($sample+[char]1+'end')
    Assert-Case ($xml.toast.visual.binding.text[0] -ceq $sample -and $xml.toast.visual.binding.text[1] -ceq ($sample+' end')) 'toast XML round trip'
    [xml]$xml = New-ToastXml 't' (('a'*319)+[char]::ConvertFromUtf32(0x1f600))
    Assert-Case ($xml.toast.visual.binding.text[1].EndsWith('...')) 'no split surrogate pair'
    Write-Output "Passed $n format checks"
} finally { [IO.File]::Delete($file) }
