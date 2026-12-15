$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Feed.ps1')
$now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$end = [long]($now / 1000) + 600
$sample = @"
{"value":{"presets":[
{"id":2,"reward":"shards","amount":500,"run":{"code":"BCDEFGAB","limit":100,"count":8,"paused":false,"ends":$end}},
{"id":1,"reward":"crate_stream","amount":5,"run":{"code":"ABCDEFG","limit":25,"count":8,"paused":false,"ends":$end,"claimed":{"123456789":true}}}
],"pending":{"123456789":{"number":14}}}}
"@
$ledger = ($sample | ConvertFrom-Json).value
$newest = Get-NovaCard $ledger $now
if ($newest.code -ne 'BCDEFGAB' -or $newest.left -ne 92) { throw 'Failed to choose latest run' }
$card = Get-NovaCard $ledger $now 1
if ($card.amount -ne 5 -or $card.left -ne 17 -or $card.reward -ne 'crate_stream') { throw 'Failed to read chosen preset' }
$ledger.presets[0].run.paused = $true
if ((Get-NovaCard $ledger $now).code -ne $card.code) { throw 'Failed to skip paused run' }
$ledger.presets[1].run.count = 25
if ($null -ne (Get-NovaCard $ledger $now)) { throw 'Failed to hide sold out run' }
$ledger.presets[1].run.count = 8
if ($null -ne (Get-NovaCard $ledger ($end * 1000L))) { throw 'Failed to hide expired run' }
$ledger.presets[1].run = $null
if ($null -ne (Get-NovaCard $ledger $now)) { throw 'Failed to hide terminated run' }
$target = Join-Path $PSScriptRoot '../../build/obs-test'
[void][IO.Directory]::CreateDirectory($target)
Write-NovaCard $null $target
Write-NovaCard $card $target
$written = Get-Content (Join-Path $target 'state.js') -Raw
if ($written -match '123456789|claimed|pending' -or $written -notmatch '"left":17') { throw 'Unexpected display fields' }
Write-Host 'Passed overlay selection, reward, redemptions, privacy, pause, expiration, termination and sellout checks.'
