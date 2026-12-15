param([int]$Preset = 0, [switch]$Preview, [switch]$ChangeKey)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Feed.ps1')
$endpoint = 'https://apis.roblox.com/cloud/v2/universes/10775297291/data-stores/NOVA_StreamCodes_v1/entries/stream'
$setup = 'https://create.roblox.com/dashboard/credentials?prefill=1&scope=universe-datastores.objects%3A10775297291%2CNOVA_StreamCodes_v1%3Aread'
$directory = Join-Path $env:LOCALAPPDATA 'NOVA-OBS'
$keyFile = Join-Path $directory 'stream-read.dpapi'
$lock = [Threading.Mutex]::new($false,'Local\NOVA_Stream_Codes_OBS_10775297291')
try { $acquired = $lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $acquired = $true }
if (!$acquired) { Write-Host 'The NOVA overlay is already running.'; exit 1 }
try {
    Write-NovaCard $null
    Write-Host 'NOVA   /   Stream codes for OBS' -ForegroundColor Cyan
    Write-Host 'Leave this window open during your stream. Press Ctrl+C to stop.'
    if (!$Preview -and !$ChangeKey -and (Test-Path -LiteralPath $keyFile)) {
        $secret = Get-Content -LiteralPath $keyFile -Raw | ConvertTo-SecureString
    } elseif (!$Preview) {
        Write-Host 'First setup: create a key with Read access only for NOVA_StreamCodes_v1.'
        Write-Host 'Do not show the Roblox credentials page on stream.'
        $choice = Read-Host 'Enter opens Roblox setup / K for an existing key / P to preview in OBS'
        if ($choice -eq 'P') { $Preview = $true }
        elseif ($choice -ne 'K') { Start-Process -FilePath $setup }
        if (!$Preview) {
            $secret = Read-Host 'Paste the read-only key (hidden)' -AsSecureString
            if (!$secret.Length) { throw 'A key is required for live mode.' }
            $remember = (Read-Host 'Remember it encrypted for this Windows account? [y/N]') -eq 'y'
        }
    }
    if ($Preview) {
        Write-Host 'PREVIEW - simulated numbers for OBS placement. Restart this helper for live mode.' -ForegroundColor Yellow
        $start = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    } else {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $headers = @{'x-api-key' = [Net.NetworkCredential]::new('', $secret).Password}
    }
    $lastStatus = ''
    $delay = 3
    while ($true) {
        $now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
        if ($Preview) {
            $age = ($now - $start) % 582000
            $card = @{preview=$true; stamp=$now; ends=$now + 582000 - $age; reward='crate_stream'
                      code='NOVA7XK'; amount=5; left=17-[int][math]::Floor($age/35000); limit=25}
            $delay = 1
        } else {
            try {
                $response = Invoke-WebRequest -Uri $endpoint -Headers $headers -UseBasicParsing -TimeoutSec 7 -MaximumRedirection 0
                $ledger = ($response.Content | ConvertFrom-Json).value
                $now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
                $card = Get-NovaCard $ledger $now $Preset
                if ($remember) {
                    [void][IO.Directory]::CreateDirectory($directory)
                    [IO.File]::WriteAllText($keyFile, ($secret | ConvertFrom-SecureString))
                    $remember = $false
                }
                $delay = 3
            } catch {
                $statusCode = [int]$_.Exception.Response.StatusCode
                if ($statusCode -eq 401 -or $statusCode -eq 403) {
                    Write-NovaCard $null
                    Write-Host 'Access denied. Check the read permission, experience, store, IP and expiration. Use Change Key to replace a saved key.' -ForegroundColor Yellow
                    exit 1
                }
                if ($statusCode -eq 404) {
                    $message = 'Waiting for the first published code. Studio sessions are separate.'
                    Write-NovaCard $null
                    $delay = 5
                } else {
                    $message = "No update (HTTP $statusCode). Retrying. Stale cards hide after 12 seconds."
                    $delay = [math]::Min(30, $delay*2)
                }
                if ($lastStatus -ne $message) { Write-Host $message; $lastStatus = $message }
                Start-Sleep -Seconds $delay
                continue
            }
        }
        Write-NovaCard $card
        $message = if ($card) { "$($card.code)  /  $($card.left) of $($card.limit) left" } else { 'Connected. No active giveaway. Overlay hidden.' }
        if ($lastStatus -ne $message) { Write-Host $message; $lastStatus = $message }
        Start-Sleep -Seconds $delay
    }
} finally {
    try { Write-NovaCard $null } finally {
        $lock.ReleaseMutex()
        $lock.Dispose()
    }
}
