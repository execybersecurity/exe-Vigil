<# preflight.ps1 — environment check for an exe Vigil / ARTEX Docker-Compose install on Windows.
   Run from the repo root in PowerShell before `docker compose up -d`. Read-only. #>
$ErrorActionPreference = 'Continue'
Set-Location (Split-Path -Parent $PSScriptRoot)
$fail = 0
function Ok($m){ Write-Host "[+] $m" -ForegroundColor Green }
function Warn($m){ Write-Host "[!] $m" -ForegroundColor Yellow }
function Bad($m){ Write-Host "[x] $m" -ForegroundColor Red; $script:fail = 1 }

Write-Host "`n  exe Vigil — pre-flight`n"

if (Get-Command docker -ErrorAction SilentlyContinue) {
    docker info *> $null
    if ($LASTEXITCODE -eq 0) { Ok "Docker daemon reachable." } else { Bad "Docker installed but not running — start Docker Desktop." }
} else { Bad "Docker not found — install Docker Desktop for Windows." }

docker compose version *> $null
if ($LASTEXITCODE -eq 0) { Ok "docker compose v2 available." } else { Bad "docker compose not available." }

if (Test-Path .env) {
    Ok ".env present."
    if ((Get-Content .env | Select-String '^POSTGRES_PASSWORD=..')) { Ok "POSTGRES_PASSWORD set." } else { Bad "POSTGRES_PASSWORD missing/empty in .env." }
    if ((Get-Content .env | Select-String '^ARTEX_RUNNER_TOKEN=..')) { Ok "ARTEX_RUNNER_TOKEN set." } else { Bad "ARTEX_RUNNER_TOKEN missing/empty in .env." }
} else { Bad ".env missing — run: Copy-Item .env.example .env  and fill it in." }

$busy = $false
try { $t = New-Object System.Net.Sockets.TcpClient; $t.Connect('127.0.0.1',8787); $t.Close(); $busy = $true } catch {}
if ($busy) { Warn "Port 8787 already in use (another panel?)." } else { Ok "Panel port 8787 is free." }

foreach ($img in @('artex-worker:local','artex-egress-proxy:local')) {
    docker image inspect $img *> $null
    if ($LASTEXITCODE -eq 0) { Ok "Image present: $img" }
    else { Warn "Image missing: $img — build: docker compose --profile build-only build artex-worker artex-egress-proxy" }
}

Write-Host ''
if ($fail -eq 0) { Ok "Pre-flight passed." } else { Bad "Pre-flight found blocking issues above." }
exit $fail
