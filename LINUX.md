# Windy Browser Linux development preview
This branch imports the existing Windy 0.2.0 desktop source from the original project (including the security-patched lockfile and desktop URL handling). The source archive contains the original application, branding, tests and build scripts; extract it with `tar -xzf windy-browser-source.tar.gz`. No Windows or Android release is replaced.

## Build
On an amd64 Linux desktop with Node 24 and runtime dependencies:
```sh
tar -xzf windy-browser-source.tar.gz
cd browser
npm audit --package-lock-only --ignore-scripts --audit-level=low
npm ci
npm test
npm run build:linux
cd ..
bash package-linux.sh
```
Install dpkg-dev and the usual Linux build utilities. The CI output is an internal test artifact; no release is published by the workflow.

## Install for testing
After the workflow passes, download its Linux test artifact, extract and verify `sha256sum -c SHA256SUMS.txt`. Install with `sudo apt install ./Windy-Browser-v0.2.0-amd64.deb`. Open Windy Browser from the app menu. Do not run as root or disable the sandbox. The installed browser lives at /opt/windy-browser/Windy and has /usr/bin/windy-browser and a desktop entry. This is compatible with Windy OS's existing browser launcher contract; OS integration is intentionally not applied here.

The tar.gz is an alternative for hosts that support the Chromium user namespace sandbox. AppImage packaging is opt-in through APPIMAGETOOL pointing to an independently verified official appimagetool executable. Neither portable format carries a privileged sandbox executable. If a portable build fails to start because of host security policy, use the .deb instead. No sandbox bypass is supported. RPM is deferred to a separate Fedora test job. AppImage and portable runtime support need distribution-specific testing before release.

## Security
Strict dependency audit, tests, packaged file permissions, fresh ClamAV signatures, extracted package scan, checksums, and an unprivileged installed browser startup check are CI gates. These do not establish complete browser security; Electron/Chromium security maintenance and real desktop testing are still required. AI requires the user's own key, and the proxy controls are not a bundled VPN.
