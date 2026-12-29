#!/bin/zsh
# Builds a universal app signed with Developer ID, notarizes it and writes SimplaMD.zip.
#
# Notarization uses the Apple account from Xcode → Settings → Accounts, or, if NOTARY_PROFILE is set,
# credentials saved with `xcrun notarytool store-credentials <profile>`.
set -euo pipefail
cd "${0:A:h}/.."
team="${DEVELOPMENT_TEAM:?set DEVELOPMENT_TEAM to your Apple team ID}"
out="$HOME/Library/Caches/simpla-md-release"
archive="$out/SimplaMD.xcarchive"
app="$out/export/Simpla MD.app"
zip="$out/SimplaMD.zip"
rm -rf "$out"
mkdir -p "$out"

options() { # $1: export | upload
  plutil -create xml1 "$out/$1.plist"
  plutil -insert method -string developer-id "$out/$1.plist"
  plutil -insert destination -string "$1" "$out/$1.plist"
  plutil -insert teamID -string "$team" "$out/$1.plist"
  plutil -insert signingStyle -string manual "$out/$1.plist"
  plutil -insert signingCertificate -string "Developer ID Application" "$out/$1.plist"
}

xcodegen generate --quiet
xcodebuild -project SimplaMD.xcodeproj -scheme SimplaMD -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath "$out/build" -archivePath "$archive" -quiet \
  DEVELOPMENT_TEAM="$team" CODE_SIGN_IDENTITY="Developer ID Application" OTHER_CODE_SIGN_FLAGS=--timestamp \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO archive

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  options export
  xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$out/export.plist" -exportPath "$out/export"
  ditto -c -k --keepParent "$app" "$zip"
  xcrun notarytool submit "$zip" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$app"
else
  options upload
  xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$out/upload.plist" -exportPath "$out/upload"
  for attempt in {1..60}; do
    xcodebuild -exportNotarizedApp -archivePath "$archive" -exportPath "$out/export" >"$out/notary.log" 2>&1 && break
    sleep 20
  done
fi

codesign --verify --deep --strict "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose "$app"
rm -f "$zip"
ditto -c -k --norsrc --noextattr --keepParent "$app" "$zip" # no ._ files: they break the signature
# Keep build copies out of Launch Services, so Quick Look uses the installed app.
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
for copy in "$app" "$archive/Products/Applications/Simpla MD.app"; do "$lsregister" -u "$copy" 2>/dev/null || true; done
echo "Ready: $zip"
