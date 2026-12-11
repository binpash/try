#!/bin/sh

# Prints the CHANGELOG.md section for a released version (without its
# heading), for use as release notes. Fails if the version has no dated
# section or the section is empty.
#
# usage: scripts/changelog_section.sh VERSION [CHANGELOG]

VERSION="$1"
CHANGELOG="${2:-${0%/*}/../CHANGELOG.md}"

if [ -z "$VERSION" ]
then
    echo "usage: $0 VERSION [CHANGELOG]" >&2
    exit 2
fi

if ! [ -f "$CHANGELOG" ]
then
    echo "$0: no changelog at '$CHANGELOG'" >&2
    exit 2
fi

# heading must look like `## [0.3.0] - 2026-12-11`
if ! grep -q -E "^## \[$(printf '%s' "$VERSION" | sed 's/\./\\./g')\] - [0-9]{4}-[0-9]{2}-[0-9]{2}\$" "$CHANGELOG"
then
    echo "$0: $CHANGELOG has no dated '## [$VERSION] - YYYY-MM-DD' section" >&2
    exit 1
fi

notes="$(awk -v version="$VERSION" '
    index($0, "## [" version "] - ") == 1 { found = 1; next }
    found && (/^## \[/ || /^\[[^]]*\]: /) { exit }
    found { print }
' "$CHANGELOG" | sed -e '/./,$!d')"

if [ -z "$notes" ]
then
    echo "$0: the '$VERSION' section of $CHANGELOG is empty" >&2
    exit 1
fi

printf '%s\n' "$notes"
