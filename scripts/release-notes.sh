#!/usr/bin/env bash
# Prints the release notes of a version from CHANGELOG.md: the section that starts at
# "## [<version>]" and ends before the next "## [" line, without trailing blank lines.
#   scripts/release-notes.sh v0.1.0
set -euo pipefail
cd "$(dirname "$0")/.."

version="${1:-}"
version="${version#v}"
if [ $# -eq 0 ]; then
  echo "usage: $0 <tag>, for example v0.1.0" >&2
  exit 2
fi
if ! printf '%s\n' "$version" | grep -Eq '^[0-9]+(\.[0-9]+){2}([-.][0-9A-Za-z.]+)?$'; then
  echo "usage: $0 <tag>, for example v0.1.0" >&2
  exit 2
fi

notes="$(awk -v heading="## [$version]" '
  function flush() { if (shown) for (; pending > 0; pending--) print ""; pending = 0 }
  /^## \[/ {
    if (found) exit
    found = index($0, heading) == 1
  }
  found {
    if ($0 ~ /^[[:space:]]*$/) { pending++; next }
    flush()
    print
    shown = 1
  }
' CHANGELOG.md)"

if [ -z "$notes" ]; then
  echo "CHANGELOG.md has no section for $version" >&2
  exit 1
fi
printf '%s\n' "$notes"
