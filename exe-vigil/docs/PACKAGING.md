# Packaging & installers

exe Vigil ships native installers for Windows 11 and macOS and a tarball for Linux, all
built automatically by [`.github/workflows/release-installers.yml`](../.github/workflows/release-installers.yml).
This document explains what each installer contains, the hard Docker requirement, and how to
build them yourself.

## The Docker requirement (read this first)

exe Vigil runs each worker and the egress proxy inside **Docker containers** — that is the
isolation boundary that keeps autonomous tool execution away from your host. A native
installer **cannot remove this**. On Windows 11 and macOS you need **Docker Desktop**; on
Linux you need **Docker Engine**.

What the native installers give you:

- the backend panel installed and launchable like any native app;
- a first-run **pre-flight** that checks Docker, the worker/egress images and PostgreSQL;
- an offer to auto-provision a **PostgreSQL** container if none is reachable;
- a crash-restart **supervisor** around the backend.

What they do **not** do: bundle Docker, bundle PostgreSQL, or build the worker/egress images.
Those images are either built from the repo (`docker compose --profile build-only build
artex-worker artex-egress-proxy`) or pulled from your registry and pointed at with
`ARTEX_WORKER_IMAGE` / `ARTEX_EGRESS_PROXY_IMAGE`.

## What gets built

| Platform | Artifact | Tool | Runner |
| --- | --- | --- | --- |
| Windows 11 x64 | `exe-Vigil-Setup-<version>.exe` | Inno Setup 6 | `windows-latest` |
| macOS Intel | `exe-Vigil-<version>-amd64.pkg` (+ `.dmg`) | `pkgbuild`/`productbuild` | `macos-latest` |
| macOS Apple Silicon | `exe-Vigil-<version>-arm64.pkg` (+ `.dmg`) | `pkgbuild`/`productbuild` | `macos-latest` |
| Linux x64/arm64 | `exe-Vigil-<version>-linux-<arch>.tar.gz` | `tar` | `ubuntu-latest` |

Each bundle contains the `artex` backend binary, the branded launcher, `skills/`,
`wordlists/` (minus the heavy caches), `config.example.json`, `LICENSE` and `NOTICE`.

### Installed layout

- **Windows:** program files under `C:\Program Files\exe Vigil`; runtime config and logs under
  `%LOCALAPPDATA%\exe Vigil`. Start-Menu/Desktop shortcut runs `Start-Vigil.ps1`.
- **macOS:** payload under `/Applications/exe Vigil`; `exe-vigil` symlinked into
  `/usr/local/bin`; config and logs under `~/Library/Application Support/exe Vigil`.
- **Linux:** extract the tarball anywhere and run `./exe-vigil`; config and logs under
  `${XDG_DATA_HOME:-~/.local/share}/exe-vigil`.

## Building the installers in CI

1. Push a tag and create a GitHub Release (see [GITHUB-UPLOAD-GUIDE.md](GITHUB-UPLOAD-GUIDE.md)),
   **or** run the workflow manually: *Actions → release-installers → Run workflow* and enter the tag.
2. The workflow builds the frontend once, cross-compiles the backend for all targets, then
   builds each installer on its native runner and uploads everything (plus a checksums file)
   to the release.

### Code signing (optional but recommended)

- **macOS:** add repository secrets `MACOS_INSTALLER_SIGN_ID` (Developer ID Installer) and
  `MACOS_APP_SIGN_ID` (Developer ID Application). `build-pkg.sh` uses them to sign; for a
  smooth first-open you should also **notarize** the `.pkg` (`xcrun notarytool submit`). Without
  signing, users must right-click → Open the first time.
- **Windows:** sign `exe-Vigil-Setup-<version>.exe` with your Authenticode certificate
  (`signtool sign /fd sha256 /tr <timestamp> ...`) after the build step, or SmartScreen will
  warn until your certificate builds reputation.

## Building locally

**Windows** (needs [Inno Setup 6](https://jrsoftware.org/isinfo.php)):

```powershell
# After building the backend to dist\windows\ (artex.exe + skills\ + wordlists\ + config.example.json):
& "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" /DVigilVersion=1.0.0 packaging\windows\exe-vigil.iss
# -> dist\installers\exe-Vigil-Setup-1.0.0.exe
```

**macOS** (needs Xcode command-line tools):

```bash
# After building the backend to dist/macos-arm64/artex (+ skills, wordlists, config.example.json):
VIGIL_VERSION=1.0.0 VIGIL_ARCH=arm64 STAGE_DIR=dist/macos-arm64 bash packaging/macos/build-pkg.sh
# -> dist/installers/exe-Vigil-1.0.0-arm64.pkg (+ .dmg)
```

The backend itself is cross-compiled by the repo's own `./build.sh` (see its `--help`).
