# Branding: exe Vigil

This fork presents the upstream **ARTEX** engine under the product name **exe Vigil**, a
product of **exe Cybersecurity Solutions**. The rebrand is deliberately **presentation-only**:
it changes what the operator sees, not the engine's internal identity. This keeps the fork
small, reviewable and non-breaking, and keeps it trivially re-syncable with upstream.

## What was changed (operator-facing)

| Location | Change |
| --- | --- |
| `web/src/config/app-config.ts` | `name`, `copyright`, `meta.title`, `meta.description` → exe Vigil |
| `web/src/app/(auth)/login/page.tsx` | logo `alt` text |
| `web/src/app/(auth)/setup/page.tsx` | logo `alt` text |
| `web/src/app/(main)/_components/sidebar/app-sidebar.tsx` | logo `alt` text |
| `README.md` | branded README (original preserved as `README.upstream.md`) |
| `NOTICE` | AGPL attribution to upstream ARTEX / Autumn-27 |
| `packaging/`, `docs/`, installer workflow | new tooling added by this fork |

## What was intentionally NOT changed (and why)

Renaming these would break the build, the configuration contract, Docker wiring and
container names, for no operator-visible benefit:

- **Go module path** `github.com/Autumn-27/artex` — imported by ~1,800 files.
- **Environment variable prefix** `ARTEX_*` (e.g. `ARTEX_PG_DSN`, `ARTEX_RUNNER_TOKEN`).
- **Binary name** `artex` / `artex.exe` — referenced by `start.sh`, `start.bat`,
  the compose files and the Dockerfiles. The installers ship this binary and launch it
  through a branded **exe Vigil** launcher/shortcut.
- **Container / image names** `artex`, `artex-runner`, `artex-worker`, `artex-egress-proxy`.
- **Database name / role** `artex`.
- **Upstream copyright headers** in source files — removing them would violate the AGPL.

## Changing the name again

To re-brand to a different name, edit the five values in `web/src/config/app-config.ts`
and the three `alt=` strings above, then rebuild the frontend. The installer name is set by
`APP_NAME`/`APP_ID` at the top of `packaging/windows/exe-vigil.iss` and the `PRODUCT`
variables in `packaging/macos/build-pkg.sh`. Nothing else needs to move.

## Replace the logo

Drop your own `logo.svg` / `logo.png` / `logo.webp` into `web/public/` (keep the filenames),
and your installer icon as `packaging/windows/vigil.ico` and `packaging/macos/vigil.icns`.
