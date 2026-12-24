#!/usr/bin/env bash
# WINDOWS_APP: packages `flutter build windows --release` into the installer
# build/windows/installer/Attendix-Setup.exe and the portable
# build/windows/installer/Attendix-Windows.zip (docs/windows.md).
# Runs on a GitHub Windows runner (Git Bash): CI checks it, the release
# (deploy-cloudflare.yml, job "Windows-App") publishes the result.
#
#   bash tool/release/package_windows.sh 0.209.0
set -euo pipefail

version="${1:?Version fehlt, z. B. 0.209.0}"
release_dir="build/windows/x64/runner/Release"
out_dir="build/windows/installer"

test -f "$release_dir/Attendix.exe" || {
  echo "::error::$release_dir/Attendix.exe fehlt (erst flutter build windows --release)"
  exit 1
}

# Visual C++ runtime next to Attendix.exe (app-local, allowed by
# Microsoft): Flutter apps need it, and not every PC has it installed.
vswhere="/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe"
vs=$("$vswhere" -latest -products '*' -property installationPath | tr -d '\r')
crt=$(find "$(cygpath -u "$vs")/VC/Redist/MSVC" -type d -path '*/x64/Microsoft.VC14*.CRT' | sort | tail -n 1)
test -n "$crt" || { echo "::error::Visual-C++-Laufzeit (Microsoft.VC14x.CRT) nicht gefunden"; exit 1; }
cp "$crt"/*.dll "$release_dir/"
for dll in msvcp140.dll vcruntime140.dll vcruntime140_1.dll; do
  test -f "$release_dir/$dll" || { echo "::error::$dll fehlt in $crt"; exit 1; }
done

# Inno Setup: on the runner image, else from Chocolatey.
iscc="/c/Program Files (x86)/Inno Setup 6/ISCC.exe"
if [ ! -f "$iscc" ]; then
  choco install innosetup -y --no-progress >/dev/null
fi
test -f "$iscc" || { echo "::error::Inno Setup (ISCC.exe) nicht gefunden"; exit 1; }

mkdir -p "$out_dir"
# No MSYS path conversion: ISCC takes "/Q", not a path.
MSYS_NO_PATHCONV=1 "$iscc" /Q "/DAppVersion=$version" 'windows\installer\attendix.iss'
test -f "$out_dir/Attendix-Setup.exe"

# Portable copy (no installation, e.g. without the right to install).
rm -f "$out_dir/Attendix-Windows.zip"
powershell -NoProfile -Command \
  "Compress-Archive -Path '$(cygpath -w "$release_dir")\\*' -DestinationPath '$(cygpath -w "$out_dir")\\Attendix-Windows.zip'"
test -f "$out_dir/Attendix-Windows.zip"

ls -l "$out_dir"
