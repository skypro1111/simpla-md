#!/bin/zsh
# Builds Simpla MD and installs it to /Applications.
set -euo pipefail
cd "${0:A:h}/.."
build="$HOME/Library/Caches/simpla-md-build"
app="/Applications/Simpla MD.app"
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

# CODE_SIGN_IDENTITY, else the first signing certificate in the keychain, else ad-hoc.
identity="${CODE_SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/[0-9]+\)/{print $2; exit}')}"

xcodegen generate --quiet
xcodebuild -project SimplaMD.xcodeproj -scheme SimplaMD -configuration Release \
  -derivedDataPath "$build" -quiet CODE_SIGN_IDENTITY="${identity:--}" build

built="$build/Build/Products/Release/Simpla MD.app"
osascript -e 'tell application id "app.simpla.md" to quit' 2>/dev/null || true
# Update in place: deleting the old bundle makes macOS drop the extension's registration
# a few seconds later, after the new one has been added.
mkdir -p "$app"
rsync -a --delete "$built/" "$app/"
# Only the installed copy may stay registered, otherwise Quick Look can pick a stale one.
for config in Debug Release; do
  products="$build/Build/Products/$config"
  "$lsregister" -u "$products/Simpla MD.app" 2>/dev/null || true
  rm -rf "$products/Simpla MD.app" "$products/SimplaMDQuickLook.appex"
done
"$lsregister" -f "$app"
appex="$app/Contents/PlugIns/SimplaMDQuickLook.appex"
registered() { pluginkit -m -v -i app.simpla.md.quicklook | grep -qF "$appex"; }
pluginkit -a "$appex"
sleep 4
registered || { pluginkit -a "$appex"; sleep 4; }
registered || { echo "error: the Quick Look extension is not registered" >&2; exit 1; }
qlmanage -r >/dev/null 2>&1
echo "Installed: $app"
