#!/usr/bin/env bash
# build-pkg.sh — build the exe Vigil macOS installer (.pkg) and a .dmg.
#
# Runs on macOS (locally or on a macos-latest CI runner). Needs the Xcode
# command-line tools (pkgbuild, productbuild, iconutil, hdiutil).
#
# Inputs (environment):
#   VIGIL_VERSION   version string, e.g. 1.0.0           (default: 0.0.0-dev)
#   VIGIL_ARCH      amd64 | arm64                          (default: host arch)
#   STAGE_DIR       dir holding the built payload          (default: dist/macos-$ARCH)
#                   must contain: artex, skills/, wordlists/, config.example.json
#   OUT_DIR         where installers are written           (default: dist/installers)
#   SIGN_ID         Developer ID Installer identity        (optional; unsigned if empty)
#   APP_CERT_ID     Developer ID Application identity       (optional; for the binary)
#
# exe Vigil is an AGPL-3.0 fork of ARTEX.
set -euo pipefail
cd "$(cd "$(dirname "$0")/../.." && pwd)"   # repo root

VIGIL_VERSION="${VIGIL_VERSION:-0.0.0-dev}"
VIGIL_ARCH="${VIGIL_ARCH:-$(uname -m)}"
case "$VIGIL_ARCH" in x86_64|amd64) VIGIL_ARCH=amd64 ;; arm64|aarch64) VIGIL_ARCH=arm64 ;; esac
STAGE_DIR="${STAGE_DIR:-dist/macos-$VIGIL_ARCH}"
OUT_DIR="${OUT_DIR:-dist/installers}"
SIGN_ID="${SIGN_ID:-}"
APP_CERT_ID="${APP_CERT_ID:-}"

PKG_ID="com.execybersecurity.vigil"
APP_NAME="exe Vigil"
PANEL_APP="/Applications/$APP_NAME"

info(){ printf '\033[36m[*]\033[0m %s\n' "$*"; }
ok(){   printf '\033[32m[+]\033[0m %s\n' "$*"; }
die(){  printf '\033[31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ -x "$STAGE_DIR/artex" ] || die "missing $STAGE_DIR/artex (stage the macOS build first)"
mkdir -p "$OUT_DIR"

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
ROOT="$WORK/root"
PAYLOAD="$ROOT$PANEL_APP"
mkdir -p "$PAYLOAD"

info "Staging payload into $PANEL_APP"
cp "$STAGE_DIR/artex"               "$PAYLOAD/artex"
cp "$STAGE_DIR/config.example.json" "$PAYLOAD/config.example.json"
cp -R "$STAGE_DIR/skills"           "$PAYLOAD/skills"
cp -R "$STAGE_DIR/wordlists"        "$PAYLOAD/wordlists"
cp packaging/macos/launcher/exe-vigil "$PAYLOAD/exe-vigil"
cp LICENSE "$PAYLOAD/LICENSE.txt"
cp NOTICE  "$PAYLOAD/NOTICE.txt"
cp README.md "$PAYLOAD/README.md"
chmod +x "$PAYLOAD/artex" "$PAYLOAD/exe-vigil"

# Double-clickable launcher that opens Terminal.
cat > "$PAYLOAD/Start exe Vigil.command" <<EOF
#!/bin/bash
exec "\$(dirname "\$0")/exe-vigil"
EOF
chmod +x "$PAYLOAD/Start exe Vigil.command"

# App icon (.icns) from the iconset, if iconutil is available.
if command -v iconutil >/dev/null 2>&1 && [ -d packaging/macos/vigil.iconset ]; then
  iconutil -c icns packaging/macos/vigil.iconset -o "$PAYLOAD/vigil.icns" 2>/dev/null \
    && ok "App icon: vigil.icns" || info "iconutil failed; shipping without .icns"
fi

# Optionally codesign the backend binary (hardened runtime).
if [ -n "$APP_CERT_ID" ]; then
  info "Codesigning the backend binary"
  codesign --force --options runtime --timestamp --sign "$APP_CERT_ID" "$PAYLOAD/artex"
fi

# --- Build component package ----------------------------------------------
COMPONENT="$WORK/component.pkg"
info "pkgbuild (component)"
pkgbuild \
  --root "$ROOT" \
  --identifier "$PKG_ID" \
  --version "$VIGIL_VERSION" \
  --scripts packaging/macos/scripts \
  --install-location "/" \
  "$COMPONENT"

# --- Distribution wrapper (nice UI + license + readme) ---------------------
DIST="$WORK/distribution.xml"
cat > "$DIST" <<XML
<?xml version="1.0" encoding="utf-8"?>
<installer-gui-script minSpecVersion="2">
  <title>exe Vigil $VIGIL_VERSION</title>
  <organization>com.execybersecurity</organization>
  <options customize="never" require-scripts="false" hostArchitectures="$([ "$VIGIL_ARCH" = arm64 ] && echo arm64 || echo x86_64)"/>
  <welcome    file="welcome.html"  mime-type="text/html"/>
  <license    file="LICENSE.txt"/>
  <conclusion file="conclusion.html" mime-type="text/html"/>
  <pkg-ref id="$PKG_ID"/>
  <choices-outline><line choice="default"/></choices-outline>
  <choice id="default" title="exe Vigil"><pkg-ref id="$PKG_ID"/></choice>
  <pkg-ref id="$PKG_ID" version="$VIGIL_VERSION" onConclusion="none">component.pkg</pkg-ref>
</installer-gui-script>
XML

RES="$WORK/resources"; mkdir -p "$RES"
cp LICENSE "$RES/LICENSE.txt"
cat > "$RES/welcome.html" <<'HTML'
<html><body style="font-family:-apple-system;padding:16px">
<h2>exe Vigil</h2>
<p><b>Elite Autonomous Offensive Security Platform.</b> It hunts. It proves. It waits for your word.</p>
<p>exe Vigil is an AGPL-3.0 fork of ARTEX, packaged by exe Cybersecurity Solutions.</p>
<p><b>Docker Desktop is required</b> to run tests — the installer does not include it.</p>
</body></html>
HTML
cat > "$RES/conclusion.html" <<'HTML'
<html><body style="font-family:-apple-system;padding:16px">
<h2>Installed.</h2>
<p>Launch <b>exe Vigil</b> from <code>/Applications/exe Vigil/Start exe Vigil.command</code>,
or run <code>exe-vigil</code> in a terminal. The panel opens at
<a href="http://127.0.0.1:8787">http://127.0.0.1:8787</a>.</p>
<p>Make sure Docker Desktop is running first.</p>
</body></html>
HTML

OUT_PKG="$OUT_DIR/exe-Vigil-$VIGIL_VERSION-$VIGIL_ARCH.pkg"
info "productbuild (distribution)"
BUILD_ARGS=( --distribution "$DIST" --package-path "$WORK" --resources "$RES" )
if [ -n "$SIGN_ID" ]; then
  productbuild "${BUILD_ARGS[@]}" --sign "$SIGN_ID" --timestamp "$OUT_PKG"
  ok "Signed installer: $OUT_PKG"
else
  productbuild "${BUILD_ARGS[@]}" "$OUT_PKG"
  ok "Unsigned installer: $OUT_PKG (users will need to right-click > Open, or you can notarize it)"
fi

# --- Optional .dmg ---------------------------------------------------------
if command -v hdiutil >/dev/null 2>&1; then
  OUT_DMG="$OUT_DIR/exe-Vigil-$VIGIL_VERSION-$VIGIL_ARCH.dmg"
  DMG_SRC="$WORK/dmg"; mkdir -p "$DMG_SRC"
  cp "$OUT_PKG" "$DMG_SRC/"
  ln -s /Applications "$DMG_SRC/Applications" 2>/dev/null || true
  hdiutil create -volname "exe Vigil $VIGIL_VERSION" -srcfolder "$DMG_SRC" -ov -format UDZO "$OUT_DMG" >/dev/null
  ok "Disk image: $OUT_DMG"
fi

ok "Done."
