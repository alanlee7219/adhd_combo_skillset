# This file is dot-sourced. It has no actions at import time.
function Short-Text($Value,[int]$Limit=80) {
    if ($Value -isnot [string]) { return '' }
    $clean = ($Value -replace '[\p{Cc}\p{Cf}\p{Zl}\p{Zp}]',' ').Trim()
    if ($clean.Length -le $Limit) { return $clean }
    if ([char]::IsHighSurrogate($clean[$Limit-1])) { $Limit-- }
    return ($clean.Substring(0,$Limit)+'...')
}
function List-Text($Values) {
    if ($null -eq $Values) { return 'unknown' }
    if ($Values -isnot [array]) { throw 'Bad list' }
    $items = @($Values | ForEach-Object { Short-Text $_ 54 } | Where-Object { $_ })
    if (!$items.Count) { return 'none' }
    return "$($items.Count) ($($items -join ', '))"
}
function Read-Time($Value) {
    if ($Value -is [datetime] -and $Value.Kind -ne 'Unspecified') { return [datetimeoffset]$Value }
    if ($Value -isnot [string] -or $Value -notmatch '^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d{1,7})?(Z|[+-]\d\d:\d\d)$') { throw 'Bad time' }
    return [datetimeoffset]::Parse($Value,[cultureinfo]::InvariantCulture)
}
function Read-Summary([string]$File,[datetimeoffset]$Start,[datetimeoffset]$Now) {
    $warn = if (($Now-$Start).TotalMinutes -ge 10) { 'WARNING 10+ min without usable status. ' } else { '' }
    $unknown = @{Terminal=$false;Text="${warn}No current status. Done/pending and ETA unknown."}
    try {
        Check-Local $File
        $item = [IO.FileInfo]::new($File)
        if (!$item.Exists -or $item.LastWriteTimeUtc -lt $Start.UtcDateTime) { return $unknown }
        if ($item.Length -gt 65536) { throw 'Too large' }
        $raw = [IO.File]::ReadAllText($File,$utf)
        if (!$raw.TrimStart().StartsWith('{') -or !$raw.TrimEnd().EndsWith('}')) { throw 'Incomplete' }
        $s = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
        if ($s.state -isnot [string] -or $s.state -cnotin @('working','done','blocked')) { throw 'State' }
        $updated = Read-Time $s.updatedAt
        $began = Read-Time $s.startedAt
        if ($updated -lt $began -or $updated -gt $Now.AddSeconds(5)) { throw 'Invalid clock' }
        if ($updated -lt $Start.AddSeconds(-1)) { return $unknown }
        $age = [math]::Max(0.0,($Now-$updated).TotalMinutes)
        $done = List-Text $s.done
        $pending = List-Text $s.pending
        $current = Short-Text $s.current
        if (!$current) { $current='unknown' }
        $block = Short-Text $s.blocker
        if ($s.state -eq 'done' -and $pending -ne 'none') { throw 'Inconsistent completion' }
        if ($s.state -eq 'blocked' -and !$block) { throw 'No blocker' }
        $terminal = $s.state -ne 'working'
        $eta = 'ETA unknown'
        $prefix = ''
        $basis = Short-Text $s.etaBasis
        if ($terminal) {
            $eta = if ($block -and $s.state -eq 'blocked') { "Blocker: $block" } else { 'Complete' }
        } elseif ($age -ge 10) {
            $prefix = "STALE $([math]::Floor($age)) min. "
        } elseif ($basis) {
            $lo = $s.etaMinutes.min
            $hi = $s.etaMinutes.max
            if (($lo -is [int] -or $lo -is [long]) -and ($hi -is [int] -or $hi -is [long]) -and
                $lo -ge 0 -and $hi -ge $lo -and $hi -le 525600) {
                $window = $updated.AddMinutes($lo).ToLocalTime().ToString('MM-dd HH:mm')+' to '+$updated.AddMinutes($hi).ToLocalTime().ToString('MM-dd HH:mm')
                if ($age -lt $hi) { $eta = "ETA $window ($basis)" }
                else { $eta='ETA expired' }
            } elseif ($null -eq $s.etaMinutes) { $eta = "ETA unknown ($basis)" }
        }
        $text = "$prefix$($s.state) | $eta | Done: $done | Pending: $pending | Now: $current | As of $($updated.ToLocalTime().ToString('HH:mm:ss'))"
        return @{Terminal=$terminal;Text=$text}
    } catch {
        $unknown.Text = "${warn}Unreadable, partial or invalid status. Done/pending and ETA unknown."
        return $unknown
    }
}
function New-ToastXml([string]$Title,[string]$Message) {
    $t = [Security.SecurityElement]::Escape((Short-Text $Title 60))
    $b = [Security.SecurityElement]::Escape((Short-Text $Message 320))
    return "<toast><visual><binding template=`"ToastGeneric`"><text>$t</text><text>$b</text></binding></visual></toast>"
}
function Send-Notice([string]$Label,[string]$Message) {
    $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType=WindowsRuntime]
    $null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType=WindowsRuntime]
    $doc = New-Object Windows.Data.Xml.Dom.XmlDocument
    $doc.LoadXml((New-ToastXml "Copilot [$Label]" $Message))
    $toast = New-Object Windows.UI.Notifications.ToastNotification -ArgumentList $doc
    $appId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
    $notifier = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId)
    if ($notifier.Setting.ToString() -ne 'Enabled') { throw 'Notifications unavailable' }
    $notifier.Show($toast)
}
