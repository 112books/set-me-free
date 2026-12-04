#!/bin/bash
# Builds the app and creates build/SetMeFree-<version>.zip for a GitHub release.
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/bundle.sh
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" Resources/Info.plist)
ZIP="build/SetMeFree-$VERSION.zip"
rm -f "$ZIP"
ditto -c -k --keepParent build/SetMeFree.app "$ZIP"
echo "OK: $ZIP"
echo "Publish: gh release create v$VERSION \"$ZIP\" --title \"Set Me Free $VERSION\" --notes-file docs/RELEASE_NOTES.md"
