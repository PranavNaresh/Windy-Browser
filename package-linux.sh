#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
src="$PWD/browser"
bundle="$src/release/Windy-linux-x64"
out="$PWD/dist"
version="$(node -p "require('./browser/package.json').version")"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$(uname -m)" == x86_64 && -x "$bundle/Windy" && -f "$bundle/chrome-sandbox" ]]
mkdir -p "$out"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
root="$tmp/deb"
install -d "$root"/{DEBIAN,opt/windy-browser,usr/bin,usr/share/applications,usr/share/icons/hicolor/256x256/apps,usr/share/doc/windy-browser}
cp -a "$bundle/." "$root/opt/windy-browser/"
chmod -R a+rX,go-w "$root/opt/windy-browser"
chmod 0755 "$root/opt/windy-browser/Windy"
chmod 4755 "$root/opt/windy-browser/chrome-sandbox"
install -m 0644 "$src/assets/windy.png" "$root/usr/share/icons/hicolor/256x256/apps/windy-browser.png"
install -m 0644 LICENSE "$root/usr/share/doc/windy-browser/copyright"
cat > "$root/usr/bin/windy-browser" <<'EOF'
#!/bin/sh
exec /opt/windy-browser/Windy "$@"
EOF
chmod 0755 "$root/usr/bin/windy-browser"
cat > "$root/usr/share/applications/windy-browser.desktop" <<'EOF'
[Desktop Entry]
Name=Windy Browser
Comment=Browse the web with Windy
Exec=windy-browser %U
Icon=windy-browser
Terminal=false
Type=Application
Categories=Network;WebBrowser;
MimeType=text/html;x-scheme-handler/http;x-scheme-handler/https;
StartupWMClass=Windy
EOF
cat > "$root/DEBIAN/control" <<EOF
Package: windy-browser
Version: $version
Architecture: amd64
Maintainer: Windy Project
Section: web
Priority: optional
Depends: libgtk-3-0t64 | libgtk-3-0, libasound2t64 | libasound2, libatk-bridge2.0-0t64 | libatk-bridge2.0-0, libatk1.0-0t64 | libatk1.0-0, libnss3, libnspr4, libgbm1, libdrm2, libx11-6, libxcb1, libxcomposite1, libxdamage1, libxext6, libxfixes3, libxrandr2, libxkbcommon0, libxshmfence1, libdbus-1-3, libglib2.0-0t64 | libglib2.0-0, libcups2t64 | libcups2, libpango-1.0-0, libcairo2, libexpat1, libatspi2.0-0t64 | libatspi2.0-0, libatomic1, xdg-utils, ca-certificates
Description: Windy desktop browser developer preview
 Electron-based web browser with local profiles and privacy controls.
EOF
dpkg-deb --root-owner-group -Zxz --build "$root" "$out/Windy-Browser-v${version}-amd64.deb"
dpkg-deb -c "$out/Windy-Browser-v${version}-amd64.deb" > "$tmp/list"
grep -E '^-rwsr-xr-x root/root .* ./opt/windy-browser/chrome-sandbox$' "$tmp/list"
# Portable bundle uses Chromium's user-namespace sandbox. No privileged executable in an archive.
portable="$tmp/Windy-Browser"
mkdir "$portable"
cp -a "$bundle/." "$portable/"
chmod -R a+rX,go-w "$portable"
chmod 0755 "$portable/Windy" "$portable/chrome-sandbox"
cat > "$portable/README-LINUX.txt" <<'EOF'
Run ./Windy as your normal Linux desktop user. A host that permits Chromium's
unprivileged user-namespace sandbox is required. If startup reports a sandbox
error, use the installed Debian package instead. Do not disable the sandbox,
change host security policy, or run the browser as root. Install runtime
libraries using your distribution's package manager.
EOF
tar --owner=0 --group=0 -czf "$out/Windy-Browser-v${version}-linux-x64.tar.gz" -C "$tmp" Windy-Browser
# Optional AppImage: supply a separately verified official appimagetool binary.
# AppImage cannot carry a working privileged SUID sandbox on its read-only mount.
if [[ -n "${APPIMAGETOOL:-}" ]]; then
  [[ -x "$APPIMAGETOOL" ]]
  appdir="$tmp/Windy.AppDir"
  cp -a "$portable" "$appdir"
  cp "$root/usr/share/applications/windy-browser.desktop" "$appdir/windy-browser.desktop"
  cp "$src/assets/windy.png" "$appdir/windy-browser.png"
  ln -s windy-browser.png "$appdir/.DirIcon"
  cat > "$appdir/AppRun" <<'EOF'
#!/bin/sh
here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
exec "$here/Windy" "$@"
EOF
  chmod 0755 "$appdir/AppRun"
  ARCH=x86_64 "$APPIMAGETOOL" "$appdir" "$out/Windy-Browser-v${version}-x86_64.AppImage"
fi
(cd "$out"; sha256sum Windy-Browser-* > SHA256SUMS.txt; sha256sum -c SHA256SUMS.txt)
