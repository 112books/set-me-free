#!/bin/bash
# Creates (first time) or updates the public Homebrew tap 112books/homebrew-tap, pinned to
# the latest upstream release. Refuses to publish a cask whose zip does not survive
# `unzip` (Homebrew's extractor), because AppleDouble (._*) entries inside the bundle
# break the ad hoc code signature.
set -euo pipefail
cd "$(dirname "$0")/.."
SRC=dist/homebrew-tap
REPO=${TAP_REPO:-112books/homebrew-tap}
UPSTREAM=${UPSTREAM_REPO:-112books/set-me-free}

gh auth status >/dev/null 2>&1 || { echo "Cal estar autenticat: gh auth login" >&2; exit 1; }

# 1. Latest upstream release.
TAG=$(gh api "repos/$UPSTREAM/releases/latest" --jq .tag_name)
VERSION=${TAG#v}
URL="https://github.com/$UPSTREAM/releases/download/$TAG/SetMeFree-$VERSION.zip"
echo "Release $TAG -> $URL"

# 2. Download it once: Homebrew checks the sha256, and Homebrew extracts with unzip.
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
curl -fsSL -o "$TMP/app.zip" "$URL"
SHA=$(shasum -a 256 "$TMP/app.zip" | cut -d' ' -f1)
unzip -qq "$TMP/app.zip" -d "$TMP/x"
if find "$TMP/x" -name '._*' | grep -q . || ! codesign --verify --strict --deep "$TMP/x/SetMeFree.app" 2>/dev/null; then
  cat >&2 <<EOF
ERROR: $URL no serveix per a Homebrew: l'unzip deixa fitxers ._* dins del bundle i la
       signatura ad hoc ja no val. Torna a compilar i publicar amb ./scripts/release.sh
       (que ja ho comprova) abans de publicar el tap.
EOF
  exit 1
fi

# 3. Pin the cask to that release.
CASK="$SRC/Casks/set-me-free.rb"
sed -i '' "s/^  version \".*\"$/  version \"$VERSION\"/" "$CASK"
sed -i '' "s/^  sha256 \".*\"$/  sha256 \"$SHA\"/" "$CASK"
ruby -c "$CASK" >/dev/null
echo "Cask: version $VERSION / sha256 $SHA"

# 4. Create the tap repository if it does not exist yet.
if ! gh repo view "$REPO" >/dev/null 2>&1; then
  echo "Creant $REPO..."
  gh repo create "$REPO" --public --description "Homebrew tap for Set Me Free (macOS menu bar RAM monitor)"
fi

# 5. Push the staged files.
WORK=$(mktemp -d)
trap 'rm -rf "$TMP" "$WORK"' EXIT
if git clone --quiet "https://github.com/$REPO.git" "$WORK/tap" 2>/dev/null; then
  :
else
  mkdir -p "$WORK/tap"
  git -C "$WORK/tap" init --quiet --initial-branch=main
  git -C "$WORK/tap" remote add origin "https://github.com/$REPO.git"
fi
rsync -a --exclude .git "$SRC"/ "$WORK/tap"/
cd "$WORK/tap"
git add -A
if git diff --cached --quiet; then
  echo "Res a canviar: $REPO ja està al dia"
  exit 0
fi
git commit --quiet -m "set-me-free $VERSION"
git push --quiet origin HEAD:main
echo "Fet: https://github.com/$REPO"
echo "Prova-ho: brew tap 112books/tap && brew install --cask set-me-free"
