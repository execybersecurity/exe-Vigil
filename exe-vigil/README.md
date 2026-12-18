<div align="center">

<img src="web/public/logo.svg" width="84" alt="exe Vigil logo" />

# exe Vigil

**Elite Autonomous Offensive Security Platform**

*It hunts. It proves. It waits for your word.*

Self-hosted, multi-agent autonomous penetration testing. A planner explores, workers run
real tools, and every finding stays bound to the assets and HTTP traffic that prove it —
with scope rules, approval gates and budgets keeping the autonomy on a leash.

A product of **exe Cybersecurity Solutions** · Johannesburg, South Africa

[![License: AGPL v3](https://img.shields.io/badge/License-AGPL%20v3-6b34db.svg)](LICENSE)
[![Based on ARTEX](https://img.shields.io/badge/based%20on-ARTEX-6b34db.svg)](https://github.com/BaaRai/ARTEX)
[![Windows · macOS · Linux](https://img.shields.io/badge/installers-Windows%20%C2%B7%20macOS%20%C2%B7%20Linux-6b34db.svg)](docs/PACKAGING.md)

</div>

---

> ### Attribution
> **exe Vigil is an AGPL-3.0 fork of [ARTEX](https://github.com/BaaRai/ARTEX) by Autumn-27.**
> The autonomous-testing engine is ARTEX; exe Cybersecurity Solutions adds the exe Vigil
> branding, native Windows/macOS installers, release automation and the packaging docs in
> this fork. The upstream engine's copyright belongs to its authors, the licence stays
> AGPL-3.0, and full corresponding source is published here. See [`NOTICE`](NOTICE).

---

## What exe Vigil is

exe Vigil is a self-hosted, LLM-driven penetration-testing platform — not a chat wrapper
around a scanner. A planner splits a goal into intents, workers execute them with real
tools, and the results are written back into **two linked graphs**: one for what you know
about the target, one for how the test is progressing. Every finding can carry the captured
request and response that justify it, and every autonomous action passes through scope rules,
approval gates and budgets.

- **It explores, it doesn't chat.** Goal decomposition → intent dispatch → worker execution → write-back, looping until the goal is proven.
- **Two graphs, one audit trail.** The asset graph says *what exists*; the exploration graph says *what was tried and why*. Anchors link the two.
- **Findings with evidence.** A recording MITM proxy and a browser extension capture real traffic; findings and retests tie to the exact request/response.
- **Autonomy with brakes.** Human-in-the-loop approvals, argv-prefix rules, scope/deny gates, token and turn budgets, a noise governor, and prompt-injection framing on tool output.
- **Self-hosted and model-agnostic.** One Go binary with the Next.js UI embedded, PostgreSQL, and your own Anthropic/OpenAI-compatible endpoint or a local Ollama.

The full engine reference — architecture, configuration and every subsystem — is preserved
verbatim in **[`README.upstream.md`](README.upstream.md)**.

---

## Install

exe Vigil ships three ways. **All of them require Docker** (Docker Desktop on Windows/macOS,
Docker Engine on Linux), because workers and the egress proxy run as isolated containers — the
native installers set up and launch the app, they do not replace Docker. See
**[`docs/PACKAGING.md`](docs/PACKAGING.md)** for the details and the Docker pre-flight.

### 1. Native installers (recommended for Windows 11 and macOS)

Download the matching installer from the [Releases](../../releases) page:

| Platform | File | Installs |
| --- | --- | --- |
| Windows 11 (x64) | `exe-Vigil-Setup-<version>.exe` | App + Start-Menu/Desktop shortcuts + uninstaller |
| macOS (Intel) | `exe-Vigil-<version>-amd64.pkg` | `/Applications/exe Vigil` + launcher |
| macOS (Apple Silicon) | `exe-Vigil-<version>-arm64.pkg` | `/Applications/exe Vigil` + launcher |
| Linux (x64/arm64) | `exe-Vigil-<version>-linux-<arch>.tar.gz` | Binary + `exe-vigil` launcher |

After installing, launch **exe Vigil** from the Start Menu / Applications. The launcher runs a
pre-flight check (Docker, ports) and then starts the panel on **http://localhost:8787**.

### 2. Docker Compose (any OS)

```bash
git clone https://github.com/<your-org>/exe-vigil.git
cd exe-vigil
cp .env.example .env            # set POSTGRES_PASSWORD, ARTEX_RUNNER_TOKEN (and optionally an LLM key)
docker compose build artex artex-runner
docker compose --profile build-only build artex-worker artex-egress-proxy
docker compose up -d
```

> On Docker Desktop (Windows/macOS) add the overlay so agent isolation holds:
> `docker compose -f docker-compose.yml -f docker-compose.desktop.yml up -d`.

Open **http://localhost:8787**, then enter the one-time setup token:

```bash
docker compose logs artex | grep "Setup token"
```

### 3. Build from source

See [`INSTALL.md`](INSTALL.md) and [`docs/PACKAGING.md`](docs/PACKAGING.md).

---

## Platform support at a glance

| | Windows 11 | macOS 12+ | Linux |
| --- | :---: | :---: | :---: |
| Native installer | `.exe` (Inno Setup) | `.pkg` / `.dmg` | `.tar.gz` |
| Runs the panel natively | ✅ | ✅ | ✅ |
| Needs Docker Desktop / Engine | ✅ (required) | ✅ (required) | ✅ (required) |
| Built automatically in CI | ✅ | ✅ | ✅ |

---

## Documentation

- [`docs/PACKAGING.md`](docs/PACKAGING.md) — how the installers are built, the Docker requirement, signing notes
- [`docs/GITHUB-UPLOAD-GUIDE.md`](docs/GITHUB-UPLOAD-GUIDE.md) — publishing this fork to GitHub and cutting a release
- [`docs/SECURITY-REVIEW.md`](docs/SECURITY-REVIEW.md) — security posture notes for the packaging layer
- [`BRANDING.md`](BRANDING.md) — what was rebranded and how to change the name
- [`README.upstream.md`](README.upstream.md) — the complete original ARTEX engine documentation
- [`SECURITY.md`](SECURITY.md) — responsible-use and vulnerability-reporting policy

---

## Responsible use

exe Vigil performs real offensive actions against whatever you point it at. Use it **only**
against systems you own or are explicitly authorised in writing to test. You are responsible
for staying within scope and within the law. See [`SECURITY.md`](SECURITY.md).

## License

[GNU Affero General Public License v3.0](LICENSE). exe Vigil keeps the upstream ARTEX licence.
If you run a modified version as a network service, the AGPL requires you to offer your users
the complete corresponding source. See [`NOTICE`](NOTICE) for attribution and your obligations.
