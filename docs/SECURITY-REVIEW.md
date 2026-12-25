# Security review notes — exe Vigil packaging layer

This is a focused review of the **changes this fork adds** (branding, installers, launchers,
release automation) plus the **operational security points** an operator of exe Vigil should
know. It is **not** a full audit of the upstream ARTEX engine — that is a large, actively
hardened codebase and should be reviewed on its own terms. Items are grouped by where the
risk lives.

## Upstream engine posture (observed, not audited)

The upstream engine shows a deliberate, defense-in-depth security design. Worth knowing:

- **Panel/runner privilege split.** Only the `artex-runner` service mounts
  `/var/run/docker.sock`; the panel that holds DB credentials and LLM keys does not. Mounting
  the Docker socket is **root-equivalent on the host**, so keep the runner on a host you
  trust and never expose its port publicly.
- **Loopback by default.** The backend binds `127.0.0.1:8787`. Keep it that way; put it behind
  an authenticating reverse proxy or a VPN if you need remote access, rather than binding
  `0.0.0.0`.
- **Egress/scope gating.** The engine enforces target scope, deny rules, approval gates and
  egress proxying with extensive hardening (see `CHANGELOG.md`). Do not run with
  `ARTEX_ALLOW_UNISOLATED=1` / `--dev-no-isolation` outside development — it lets agent
  processes read the server's keys and credentials.
- **Optional knowledge enrichment** can send queries to a third-party endpoint
  (`api.keenable.ai`) with an identifying header. Review and disable it in *System → Settings*
  if your engagement rules forbid outbound telemetry.

## Packaging-layer review (this fork's additions)

| Area | Status | Note |
| --- | --- | --- |
| Installer integrity | ⚠ action needed | Installers are **unsigned** by default. Enable macOS signing+notarization and Windows Authenticode (see [PACKAGING.md](PACKAGING.md)) before distributing to clients. |
| Checksums | ✓ | The workflow publishes `SHA256SUMS-installers.txt`. Tell users to verify. |
| Windows launcher | ✓ with note | Shortcuts run PowerShell with `-ExecutionPolicy Bypass` scoped to the single launcher file only — it does not change the machine policy. |
| Firewall rule | ✓ | The optional rule is **loopback-only** (`remoteip=127.0.0.1`) and is removed on uninstall. |
| Generated DB password | ✓ with note | The launcher generates a random PostgreSQL password into the per-user config (readable only by that user). It is not transmitted anywhere. |
| PostgreSQL container | ✓ | Published on `127.0.0.1:5433` only, with a persistent named volume. |
| Supervisor logs | ⚠ be aware | Backend stdout/stderr (which may include the one-time setup token and finding data) is written under the per-user data dir. Treat that directory as sensitive. |
| Quarantine handling (macOS) | ✓ with note | `postinstall` clears the quarantine flag on the installed payload so the launcher opens. This is standard for a signed/notarized package; if you ship **unsigned**, prefer notarization over relying on this. |
| Secrets in CI | ✓ | Signing identities are read from repository secrets, never committed. Restrict who can trigger `workflow_dispatch`. |

## Recommendations before shipping to clients

1. **Sign and notarize** both installers. Unsigned binaries undermine the trust story of a
   security product.
2. **Pin GitHub Actions** to commit SHAs (the repo's existing `ci.yml`/`release.yml` already
   do; `release-installers.yml` uses version tags for readability — pin before production).
3. Ship a short **rules-of-engagement / authorized-use** reminder with each client build
   (see `SECURITY.md`), since exe Vigil performs real offensive actions.
4. Keep the **AGPL source offer** current: the `NOTICE` and README point at your public repo;
   make sure that repo actually contains the source that corresponds to the binaries you ship.

## Out of scope here

A line-by-line audit of the Go engine, the MITM/traffic subsystem, the LLM prompt-injection
framing, and the sandbox escape surface. These deserve a dedicated engagement; this document
only covers the distribution/packaging changes introduced by the fork.
