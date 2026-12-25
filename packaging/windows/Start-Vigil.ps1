<#
  Start-Vigil.ps1 — exe Vigil launcher and first-run pre-flight for Windows 11.

  Installed next to artex.exe. Double-clicking the Start-Menu / Desktop shortcut
  runs this. It:
    1. Runs a pre-flight (Docker, worker/egress images, PostgreSQL).
    2. Offers to start a PostgreSQL container if none is reachable.
    3. Launches artex.exe under a crash-restart supervisor.
    4. Opens the panel in the browser and prints the setup token hint.

  exe Vigil is an AGPL-3.0 fork of ARTEX. The worker sandbox requires Docker
  Desktop; this launcher does not replace it.

  Pass-through: any arguments are forwarded to artex.exe, e.g.
    .\Start-Vigil.ps1 -addr 127.0.0.1:9000
#>

[CmdletBinding()]
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]] $ArtexArgs = @()
)

$ErrorActionPreference = 'Stop'
$InstallDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $InstallDir

$DataDir  = Join-Path $env:LOCALAPPDATA 'exe Vigil'
$LogDir   = Join-Path $DataDir 'logs'
$Config   = Join-Path $DataDir 'config.json'
New-Item -ItemType Directory -Force -Path $DataDir, $LogDir | Out-Null

$Panel        = 'http://127.0.0.1:8787'
$PgPort       = 5433
$PgUser       = 'artex'
$PgDb         = 'artex'
$PgContainer  = 'exe-vigil-postgres'
$PgVolume     = 'exe-vigil-pgdata'
$WorkerImage  = if ($env:ARTEX_WORKER_IMAGE)       { $env:ARTEX_WORKER_IMAGE }       else { 'artex-worker:local' }
$ProxyImage   = if ($env:ARTEX_EGRESS_PROXY_IMAGE) { $env:ARTEX_EGRESS_PROXY_IMAGE } else { 'artex-egress-proxy:local' }

function Info($m)  { Write-Host "[*] $m" -ForegroundColor Cyan }
function Ok($m)    { Write-Host "[+] $m" -ForegroundColor Green }
function Warn($m)  { Write-Host "[!] $m" -ForegroundColor Yellow }
function Fail($m)  { Write-Host "[x] $m" -ForegroundColor Red }

function Have($exe) { return [bool](Get-Command $exe -ErrorAction SilentlyContinue) }

Write-Host ''
Write-Host '  exe Vigil — Elite Autonomous Offensive Security Platform' -ForegroundColor Magenta
Write-Host '  It hunts. It proves. It waits for your word.' -ForegroundColor DarkGray
Write-Host "  AGPL-3.0 fork of ARTEX  ·  install dir: $InstallDir"
Write-Host ''

# --- First-run config ------------------------------------------------------
if (-not (Test-Path $Config)) {
    Info 'First run: creating a local configuration.'
    $example = Join-Path $InstallDir 'config.example.json'
    $pgPass  = -join ((48..57) + (65..90) + (97..122) | Get-Random -Count 24 | ForEach-Object { [char]$_ })
    $cfg = Get-Content $example -Raw | ConvertFrom-Json
    $cfg.database.host     = '127.0.0.1'
    $cfg.database.port     = $PgPort
    $cfg.database.user     = $PgUser
    $cfg.database.password = $pgPass
    $cfg.database.dbname   = $PgDb
    $cfg.database.sslmode  = 'disable'
    $cfg.skill_dir         = (Join-Path $InstallDir 'skills')
    ($cfg | ConvertTo-Json -Depth 20) | Set-Content -Encoding UTF8 $Config
    Ok  "Wrote $Config (generated a random PostgreSQL password)."
}
$cfg    = Get-Content $Config -Raw | ConvertFrom-Json
$pgPass = $cfg.database.password

$env:ARTEX_CONFIG            = $Config
$env:ARTEX_SKILL_DIR         = (Join-Path $InstallDir 'skills')
$env:ARTEX_WORKER_IMAGE      = $WorkerImage
$env:ARTEX_EGRESS_PROXY_IMAGE= $ProxyImage

# --- Pre-flight: Docker ----------------------------------------------------
$dockerUp = $false
if (Have 'docker') {
    try { docker info *> $null; if ($LASTEXITCODE -eq 0) { $dockerUp = $true } } catch {}
}
if ($dockerUp) {
    Ok 'Docker is running.'
} else {
    Warn 'Docker Desktop is not running.'
    Warn 'exe Vigil can start the panel, but no test can execute until Docker is up'
    Warn '(workers and the egress proxy run as containers). Start Docker Desktop, then relaunch.'
    Write-Host ''
}

# --- Pre-flight: worker / egress images ------------------------------------
if ($dockerUp) {
    foreach ($img in @($WorkerImage, $ProxyImage)) {
        $exists = (docker image inspect $img *> $null; $LASTEXITCODE -eq 0)
        if ($exists) { Ok "Image present: $img" }
        else {
            Warn "Image missing: $img"
            Warn 'Build it from the repo (docker compose --profile build-only build artex-worker artex-egress-proxy)'
            Warn 'or pull your published image and set ARTEX_WORKER_IMAGE / ARTEX_EGRESS_PROXY_IMAGE.'
        }
    }
}

# --- Pre-flight: PostgreSQL ------------------------------------------------
function Test-Pg {
    try {
        $c = New-Object System.Net.Sockets.TcpClient
        $c.Connect('127.0.0.1', $PgPort); $c.Close(); return $true
    } catch { return $false }
}
if (Test-Pg) {
    Ok "PostgreSQL reachable on 127.0.0.1:$PgPort."
} elseif ($dockerUp) {
    Warn "No PostgreSQL on 127.0.0.1:$PgPort."
    $ans = Read-Host "    Start a managed PostgreSQL container ($PgContainer)? [Y/n]"
    if ($ans -eq '' -or $ans -match '^[Yy]') {
        $running = (docker ps -a --filter "name=^/$PgContainer$" --format '{{.Names}}')
        if ($running -eq $PgContainer) {
            Info 'Starting existing PostgreSQL container.'
            docker start $PgContainer | Out-Null
        } else {
            Info 'Creating PostgreSQL container with a persistent volume.'
            docker run -d --name $PgContainer `
                -e POSTGRES_USER=$PgUser -e POSTGRES_PASSWORD=$pgPass -e POSTGRES_DB=$PgDb `
                -p "127.0.0.1:${PgPort}:5432" -v "${PgVolume}:/var/lib/postgresql/data" `
                --restart unless-stopped postgres:16 | Out-Null
        }
        Info 'Waiting for PostgreSQL to accept connections...'
        for ($i = 0; $i -lt 30; $i++) { if (Test-Pg) { break }; Start-Sleep 1 }
        if (Test-Pg) { Ok 'PostgreSQL is up.' } else { Fail 'PostgreSQL did not come up in time.' }
    }
} else {
    Warn "No PostgreSQL on 127.0.0.1:$PgPort and Docker is down — the panel will fail to start."
    Warn 'Provide a PostgreSQL 16+ instance, or start Docker and relaunch to auto-provision one.'
}

# --- Launch artex.exe under a crash-restart supervisor ---------------------
$bin = Join-Path $InstallDir 'artex.exe'
if (-not (Test-Path $bin)) { Fail "artex.exe not found in $InstallDir"; Read-Host 'Press Enter to exit'; exit 1 }

Write-Host ''
Info "Starting exe Vigil. Panel: $Panel"
Info "Setup token (first launch only) is printed below and logged to $LogDir."
Start-Job -ScriptBlock { param($u) Start-Sleep 4; Start-Process $u } -ArgumentList $Panel | Out-Null

$delay = 1
while ($true) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $log   = Join-Path $LogDir "vigil-$stamp.log"
    & $bin @ArtexArgs 2>&1 | Tee-Object -FilePath $log
    $code = $LASTEXITCODE
    if ($code -eq 0) { Ok 'exe Vigil exited normally.'; break }
    Fail "exe Vigil crashed (exit $code). Restarting in ${delay}s. Log: $log"
    Start-Sleep $delay
    $delay = [Math]::Min($delay * 2, 60)
}
Read-Host 'Press Enter to close'
