# Only display fields leave this helper. Never copy a ledger, user ID or key to OBS.
function Get-NovaCard {
    param($Ledger, [long]$Now, [int]$Preset = 0)
    $alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'
    $best = -1L
    $card = $null
    foreach ($entry in $Ledger.presets) {
        $run = $entry.run
        if (!$run -or ($Preset -and $entry.id -ne $Preset)) { continue }
        if ($run.paused -ne $false -or $run.ends -le [math]::Floor($Now / 1000)) { continue }
        if ($run.code -cnotmatch '^[A-HJ-NP-Z2-9]{7,17}$') { continue }
        if ($entry.reward -cnotin 'shards','crate_stream') { continue }
        if ($entry.amount -lt 1 -or $entry.amount -gt 10000 -or $run.limit -lt 1 -or $run.limit -gt 500 -or
            $null -eq $run.count -or $run.count -lt 0 -or $run.count -ge $run.limit) { continue }
        # PromoLedger.generate appends the run serial, least significant digit first.
        $serial = 0L
        for ($i = $run.code.Length-1; $i -ge 6; $i--) {
            $serial = 32L * $serial + $alphabet.IndexOf($run.code[$i])
        }
        if ($serial -le $best) { continue }
        $best = $serial
        $card = [ordered]@{
            stamp = $Now
            ends = [long]$run.ends * 1000L
            code = [string]$run.code
            reward = [string]$entry.reward
            amount = [int]$entry.amount
            left = [int]$run.limit - [int]$run.count
            limit = [int]$run.limit
        }
    }
    return $card
}

function Write-NovaCard {
    param($Card, [string]$Directory = $PSScriptRoot)
    $value = if ($null -eq $Card) { 'null' } else { ConvertTo-Json -InputObject $Card -Compress }
    $file = Join-Path $Directory 'state.js'
    $temp = Join-Path $Directory "state.$PID.tmp"
    [IO.File]::WriteAllText($temp, "receive($value);", [Text.Encoding]::ASCII)
    if ([IO.File]::Exists($file)) {
        $previous = Join-Path $Directory 'state.old.tmp'
        [IO.File]::Replace($temp, $file, $previous)
        [IO.File]::Delete($previous)
    } else {
        [IO.File]::Move($temp, $file)
    }
}
