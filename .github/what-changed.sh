#!/bin/bash
# Says which tests a change needs: ./.github/what-changed.sh <commit to compare with>
# "code" is anything not known to be only text or website, so a new kind of file is always tested.
set -euo pipefail
if ! git cat-file -e "${1:-none}^{commit}" 2>/dev/null; then   # nothing to compare with: test everything
  echo "code=true"; echo "site=true"; exit
fi
FILES="$(git diff --name-only --no-renames "$1" HEAD)"
code=false; site=false
while IFS= read -r file; do
  case "$file" in
    "") ;;
    site/*|Tools/site/*|Tools/make-site.swift|make-site.sh|wrangler.jsonc) site=true ;;
    *.md|docs/*|LICENSE|.github/ISSUE_TEMPLATE/*) ;;
    *) code=true ;;
  esac
done <<< "$FILES"
echo "code=$code"; echo "site=$site"
