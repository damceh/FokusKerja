#!/usr/bin/env bash
# Prints the CHANGELOG.md section for one version (without its heading), for GitHub release notes.
# Usage: scripts/release-notes.sh 0.2.0
set -euo pipefail

VERSION="${1:?usage: release-notes.sh <version>}"
CHANGELOG="${CHANGELOG:-CHANGELOG.md}"

NOTES="$(awk -v heading="## [${VERSION}]" '
    index($0, heading) == 1 { capture = 1; next }
    capture && /^## \[/ { exit }
    capture && /^\[[^]]+\]: https?:/ { next }   # link reference definitions at the end of the file
    capture { print }
' "$CHANGELOG")"

# Trim leading and trailing blank lines.
NOTES="$(printf '%s\n' "$NOTES" | sed -e '/./,$!d' | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')"

if [ -z "$NOTES" ]; then
    echo "error: no entry for version ${VERSION} in ${CHANGELOG}" >&2
    exit 1
fi
printf '%s\n' "$NOTES"
