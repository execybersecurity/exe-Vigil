# Publishing exe Vigil to GitHub — step by step

This walks you from the folder on disk to a public (or private) GitHub repository with
automatically-built native installers attached to each release.

> **Before you start — your AGPL-3.0 obligations.** exe Vigil is a fork of ARTEX under the
> GNU AGPL v3.0. You may rebrand it and even charge for it, but you must: keep the `LICENSE`
> and the upstream copyright notices, keep the project under AGPL-3.0, and — because it is
> network-server software — make the complete corresponding source available to anyone who
> uses your instance over a network. Publishing this repository satisfies the source-offer.
> Do **not** make it closed-source or strip attribution. See [`NOTICE`](../NOTICE).

## 0. One-time prep

1. **Fill in the placeholders.** Replace `your-org`/`<your-org>` with your real GitHub
   org/user in: `README.md`, `NOTICE`, and `packaging/windows/exe-vigil.iss` (the `AppURL`).
2. **Confirm nothing secret is committed.** `.env`, `/dist/`, `web/node_modules/` and
   `server/webui/dist/` are already in `.gitignore`. Never commit your real `.env`, LLM API
   keys, or signing certificates.
3. **Install the GitHub CLI** (optional but easier): https://cli.github.com — then `gh auth login`.

## 1. Create the repository

**With the CLI (from inside the project folder):**

```bash
cd exe-vigil                      # the project folder
git init
git add .
git commit -m "exe Vigil: initial AGPL-3.0 fork of ARTEX with native installers"
git branch -M main
gh repo create your-org/exe-vigil --private --source=. --remote=origin --push
```

(Use `--public` instead of `--private` if you want it public. The AGPL still requires you to
offer source to anyone who uses a network instance even if the repo is private — a public repo
is the simplest way to comply.)

**Without the CLI:** create an empty repo at https://github.com/new (no README/license — you
already have them), then:

```bash
cd exe-vigil
git init
git add .
git commit -m "exe Vigil: initial AGPL-3.0 fork of ARTEX with native installers"
git branch -M main
git remote add origin https://github.com/your-org/exe-vigil.git
git push -u origin main
```

## 2. (Recommended) Keep a link to upstream

Record where you forked from, so the history is honest and you can pull fixes later:

```bash
git remote add upstream https://github.com/BaaRai/ARTEX.git
git fetch upstream            # later: merge upstream changes and re-apply your branding
```

## 3. Turn on Actions and (optionally) add signing secrets

1. On GitHub: **Settings → Actions → General** → allow Actions to run, and under **Workflow
   permissions** choose **Read and write** (so releases can receive assets).
2. For signed installers (optional), add under **Settings → Secrets and variables → Actions**:
   - `MACOS_INSTALLER_SIGN_ID`, `MACOS_APP_SIGN_ID` — your Apple Developer ID identities.
   - (Windows signing is done with your own `signtool` step/cert — see
     [PACKAGING.md](PACKAGING.md).)

## 4. Cut a release — installers build automatically

Tag a version and publish a release; the `release-installers` workflow builds the Windows
`.exe`, macOS `.pkg`/`.dmg` and Linux `.tar.gz` and attaches them.

```bash
git tag v1.0.0
git push origin v1.0.0
gh release create v1.0.0 --title "exe Vigil v1.0.0" --notes "First exe Cybersecurity Solutions release."
```

(No CLI? **Releases → Draft a new release → choose tag `v1.0.0` → Publish**.)

Publishing the release triggers the workflow. Watch it under the **Actions** tab. When it
finishes (macOS/Windows runners take a few minutes), refresh the release page — the installers
and `SHA256SUMS-installers.txt` will be attached.

> You can also build installers without a release: **Actions → release-installers → Run
> workflow**, and enter an existing tag.

## 5. Verify

- **Actions** tab: the `release-installers` run is green.
- **Releases** page: `exe-Vigil-Setup-1.0.0.exe`, the two `.pkg` (+ `.dmg`) and the Linux
  tarballs are listed, plus the checksums file.
- Download the Windows `.exe` on a Windows 11 machine with Docker Desktop and confirm it
  installs and the pre-flight runs.

## 6. Keep it compliant as you iterate

- Every time you ship binaries, make sure this repo contains the **matching source**.
- Add your changes to `CHANGELOG.md` (the release body is pulled from it where present).
- Leave `LICENSE` and `NOTICE` intact.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Workflow didn't run after release | Actions disabled, or you created a *draft* (it must be **published**). |
| "Resource not accessible by integration" when attaching assets | Set **Workflow permissions** to **Read and write** (step 3). |
| macOS installer won't open on a client machine | It's unsigned — notarize it, or the client right-clicks → **Open** once. |
| Windows SmartScreen warning | Sign the `.exe` with an Authenticode cert; reputation builds over time. |
| Push rejected (file too large) | You committed something under `/dist/` — it should be gitignored; remove it from history. |
