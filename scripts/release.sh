#!/bin/bash
# Builds the app and creates build/SetMeFree-<version>.zip for a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/bundle.sh
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
ZIP="build/SetMeFree-$VERSION.zip"
rm -f "$ZIP"

# --norsrc/--noextattr keep AppleDouble (._*) entries out of the archive: Homebrew
# extracts casks with /usr/bin/unzip, which materialises those files inside the app
# bundle and breaks the code signature seal ("a sealed resource is missing or invalid").
ditto -c -k --keepParent --norsrc --noextattr --noacl --noqtn build/SetMeFree.app "$ZIP"

# Check the archive the way Homebrew will see it, before it gets published.
CHECK=$(mktemp -d)
trap 'rm -rf "$CHECK"' EXIT
unzip -qq "$ZIP" -d "$CHECK"
if find "$CHECK" -name '._*' | grep -q .; then
  echo "ERROR: the archive contains AppleDouble (._*) files; unzip would break the signature" >&2
  exit 1
fi
codesign --verify --strict --deep "$CHECK/SetMeFree.app"

SHA=$(shasum -a 256 "$ZIP" | cut -d' ' -f1)
echo "OK: $ZIP ($(du -h "$ZIP" | cut -f1))"
echo "sha256: $SHA"
echo "Publish: gh release create v$VERSION \"$ZIP\" --title \"Set Me Free $VERSION\" --notes-file docs/RELEASE_NOTES.md"
echo "Cask dist/homebrew-tap: version \"$VERSION\" / sha256 \"$SHA\""
