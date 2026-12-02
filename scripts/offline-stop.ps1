$ErrorActionPreference = 'Continue'
$stateDirectory = Join-Path $env:LOCALAPPDATA 'MaharDairyOffline'

foreach ($name in @('web', 'backend', 'ai')) {
    $pidFile = Join-Path $stateDirectory "$name.pid"
    if (-not (Test-Path -LiteralPath $pidFile)) {
        continue
    }
    $identity = (Get-Content -LiteralPath $pidFile -Raw).Trim() -split '\|'
    $processId = 0
    $startTicks = [long]0
    $port = 0
    $validIdentity = $identity.Count -eq 3 -and
        [int]::TryParse($identity[0], [ref]$processId) -and
        [long]::TryParse($identity[1], [ref]$startTicks) -and
        [int]::TryParse($identity[2], [ref]$port)
    $process = if ($validIdentity) { Get-Process -Id $processId -ErrorAction SilentlyContinue }
    $listener = if ($validIdentity) {
        Get-NetTCPConnection -State Listen -LocalPort $port -OwningProcess $processId -ErrorAction SilentlyContinue |
            Select-Object -First 1
    }
    $isManagedProcess = $validIdentity -and $process -and $listener -and
        $process.StartTime.ToUniversalTime().Ticks -eq $startTicks
    if ($isManagedProcess) {
        try {
            Stop-Process -Id $processId -ErrorAction Stop
            Write-Host "Stopped $name service (PID $processId)."
        } catch {
            Write-Host "Could not stop $name service (PID $processId): $($_.Exception.Message)" -ForegroundColor Yellow
        }
    } elseif ($validIdentity) {
        Write-Host "Skipped $name PID $processId because it no longer matches the recorded listener."
    }
    Remove-Item -LiteralPath $pidFile -ErrorAction SilentlyContinue
}

$postgresFile = Join-Path $stateDirectory 'postgres-service.txt'
if (Test-Path -LiteralPath $postgresFile) {
    $serviceName = (Get-Content -LiteralPath $postgresFile -Raw).Trim()
    $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
    if ($service -and $service.Status -eq 'Running') {
        try {
            Stop-Service -Name $serviceName -ErrorAction Stop
            Write-Host "Stopped PostgreSQL service $serviceName. Database files were not deleted."
        } catch {
            Write-Host "Could not stop PostgreSQL service ${serviceName}: $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }
    Remove-Item -LiteralPath $postgresFile -ErrorAction SilentlyContinue
}

Write-Host 'Local service shutdown complete. PostgreSQL data was preserved.'
