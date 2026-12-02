$ErrorActionPreference = 'Stop'

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$serverDirectory = Join-Path $projectRoot 'server'
$modelDirectory = Join-Path $projectRoot 'ai trained model'
$stateDirectory = Join-Path $env:LOCALAPPDATA 'MaharDairyOffline'
New-Item -ItemType Directory -Path $stateDirectory -Force | Out-Null

function Get-ListenerProcessId([int]$Port) {
    $connection = Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($connection) {
        return [int]$connection.OwningProcess
    }
    return $null
}

function Wait-ForPort([int]$Port, [int]$TimeoutSeconds) {
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        $processId = Get-ListenerProcessId $Port
        if ($processId) {
            return $processId
        }
        Start-Sleep -Milliseconds 500
    }
    return $null
}

function Test-LocalHealth([string]$Url) {
    try {
        $response = Invoke-RestMethod -Uri $Url -TimeoutSec 2
        return $response
    } catch {
        return $null
    }
}

function Start-ConsoleProcess([string]$Title, [string]$Directory, [string]$Command) {
    $safeDirectory = $Directory.Replace("'", "''")
    $safeTitle = $Title.Replace("'", "''")
    $script = "`$Host.UI.RawUI.WindowTitle = '$safeTitle'; Set-Location -LiteralPath '$safeDirectory'; $Command"
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))
    Start-Process -FilePath 'powershell.exe' `
        -ArgumentList @('-NoExit', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encoded) `
        -WindowStyle Normal | Out-Null
}

function Save-ManagedProcess([string]$Name, [int]$ProcessId, [int]$Port) {
    $process = Get-Process -Id $ProcessId -ErrorAction Stop
    $identity = '{0}|{1}|{2}' -f $ProcessId, $process.StartTime.ToUniversalTime().Ticks, $Port
    Set-Content -LiteralPath (Join-Path $stateDirectory "$Name.pid") -Value $identity
}

try {
    foreach ($tool in @('node', 'npm', 'python', 'flutter')) {
        if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
            throw "Required command '$tool' was not found on PATH."
        }
    }
    foreach ($requiredPath in @(
        (Join-Path $serverDirectory 'node_modules'),
        (Join-Path $projectRoot '.dart_tool\package_config.json'),
        (Join-Path $modelDirectory 'predict_price.py'),
        (Join-Path $modelDirectory 'price_model.pkl'),
        (Join-Path $modelDirectory 'health_model.pkl'),
        (Join-Path $modelDirectory 'label_encoders.pkl')
    )) {
        if (-not (Test-Path -LiteralPath $requiredPath)) {
            throw "Offline dependency or model file is missing: $requiredPath"
        }
    }
    python -c "import joblib, pandas, sklearn" 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "AI Python packages are missing. Install them once with: python -m pip install -r `"ai trained model\requirements.txt`""
    }

    $postgresService = Get-Service -Name 'postgresql*' -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $postgresService) {
        throw 'No PostgreSQL Windows service was found. Install PostgreSQL 15+ and configure its local service.'
    }
    if ($postgresService.Status -ne 'Running') {
        try {
            Start-Service -Name $postgresService.Name
            Set-Content -LiteralPath (Join-Path $stateDirectory 'postgres-service.txt') -Value $postgresService.Name
        } catch {
            throw "Could not start $($postgresService.Name). Run this launcher as Administrator, then retry. $($_.Exception.Message)"
        }
    }
    if (-not (Wait-ForPort 5432 30)) {
        throw 'PostgreSQL did not open port 5432. Check the PostgreSQL service logs and PGPORT in server/.env.'
    }

    $aiHealth = Test-LocalHealth 'http://127.0.0.1:8765/health'
    if (-not $aiHealth) {
        if (Get-ListenerProcessId 8765) {
            throw 'Port 8765 is already occupied by an unresponsive service.'
        }
        Start-ConsoleProcess 'Mahar Dairy AI Service' $modelDirectory `
            "python predict_price.py --serve --host 127.0.0.1 --port 8765"
        $aiProcessId = Wait-ForPort 8765 60
        if (-not $aiProcessId -or -not (Test-LocalHealth 'http://127.0.0.1:8765/health')) {
            throw 'The AI service did not become ready. Review the AI terminal for model or dependency errors.'
        }
        Save-ManagedProcess 'ai' $aiProcessId 8765
    } else {
        Write-Host 'Using the existing local AI service.'
    }

    $apiHealth = Test-LocalHealth 'http://127.0.0.1:5000/api/health/ready'
    if (-not $apiHealth) {
        if (Get-ListenerProcessId 5000) {
            throw 'Port 5000 is already occupied by an unready service.'
        }
        Push-Location $serverDirectory
        try {
            npm run offline:setup
            if ($LASTEXITCODE -ne 0) {
                throw 'Database creation/migrations failed. Check the local PostgreSQL role and PG credentials.'
            }
        } finally {
            Pop-Location
        }
        Start-ConsoleProcess 'Mahar Dairy Backend' $serverDirectory `
            "node src/dev.js"
        $backendProcessId = $null
        $deadline = (Get-Date).AddSeconds(60)
        while ((Get-Date) -lt $deadline) {
            $apiHealth = Test-LocalHealth 'http://127.0.0.1:5000/api/health/ready'
            if ($apiHealth -and $apiHealth.status -eq 'ready') {
                $backendProcessId = Get-ListenerProcessId 5000
                break
            }
            Start-Sleep -Milliseconds 500
        }
        if (-not $backendProcessId) {
            throw 'The backend/database did not become ready. Check the backend terminal and local PostgreSQL credentials in server/.env.'
        }
        Save-ManagedProcess 'backend' $backendProcessId 5000
    } else {
        Write-Host 'Using the existing local backend.'
    }

    if (Get-ListenerProcessId 8080) {
        throw 'Port 8080 is already in use. Stop that service before starting Flutter Web.'
    }
    Start-ConsoleProcess 'Mahar Dairy Flutter Web' $projectRoot `
        "flutter run -d chrome --web-port=8080 --web-launch-url=http://localhost:8080 --dart-define=API_BASE_URL=http://localhost:5000"
    $webProcessId = Wait-ForPort 8080 120
    if (-not $webProcessId) {
        throw 'Flutter Web did not start on port 8080. Review the Flutter terminal for build or Chrome errors.'
    }
    Save-ManagedProcess 'web' $webProcessId 8080

    Write-Host ''
    Write-Host 'Mahar Dairy Farm is ready at http://localhost:8080'
    Write-Host 'Backend: http://localhost:5000 | AI: http://127.0.0.1:8765 | PostgreSQL: localhost:5432'
    Write-Host 'Service terminals remain open for logs. Run stop_mahar_dairy_offline.bat to stop managed services.'
} catch {
    Write-Host "OFFLINE STARTUP ERROR: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
