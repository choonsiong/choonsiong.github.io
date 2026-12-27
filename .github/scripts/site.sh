#!/usr/bin/env bash
# Copies the files the site serves into one directory, which the Pages
# workflow (.github/workflows/pages.yml) publishes. Only what FILES lists
# is published: the repository's other files (CLAUDE.md, README.md,
# .github/, anything git-ignored) never reach app.choonsiong.com. A new
# file or folder the page needs must be added to FILES, or it will be
# missing from the live site.
#
#   .github/scripts/site.sh <output directory>
#
# The output directory must not exist yet. Run it locally to preview
# exactly what will be published:
#   .github/scripts/site.sh /tmp/site && python3 -m http.server --bind 127.0.0.1 -d /tmp/site
set -euo pipefail

FILES=(index.html style.css main.js vendor menustats)

out=${1:?usage: site.sh <output directory>}
if [ -e "$out" ]; then
  echo "site.sh: $out already exists" >&2
  exit 1
fi

cd "$(dirname "$0")/../.."
mkdir -p "$out"
cp -R "${FILES[@]}" "$out"/
echo "site.sh: $(find "$out" -type f | wc -l | tr -d ' ') files in $out"
