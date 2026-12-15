#!/bin/sh

# Sets the version of try everywhere it is declared and turns the
# `Unreleased` section of CHANGELOG.md into a dated section for it.
#
# usage: scripts/bump_version.sh VERSION [DATE]
#
# DATE defaults to today (UTC), as YYYY-MM-DD. Review and commit the result,
# then follow RELEASING.md.

set -e

VERSION="$1"
DATE="${2:-$(date -u +%Y-%m-%d)}"

if ! printf '%s' "$VERSION" | grep -q -E '^[0-9]+\.[0-9]+\.[0-9]+$'
then
    echo "usage: $0 VERSION [DATE]   (VERSION like 1.2.3)" >&2
    exit 2
fi

cd "${0%/*}/.."

OLD="$(grep 'TRY_VERSION=' try | cut -d'"' -f 2)"

if grep -q -F "## [$VERSION]" CHANGELOG.md
then
    echo "$0: CHANGELOG.md already has a section for $VERSION" >&2
    exit 1
fi

if ! grep -q '^## \[Unreleased\]$' CHANGELOG.md
then
    echo "$0: CHANGELOG.md has no '## [Unreleased]' section" >&2
    exit 1
fi

sed -i "s/^TRY_VERSION=\"[^\"]*\"/TRY_VERSION=\"$VERSION\"/" try
sed -i "s/^% TRY(1) try [^ ]* /% TRY(1) try $VERSION /" docs/try.1.md
sed -i "s/^#define TRY_VERSION \"[^\"]*\"/#define TRY_VERSION \"$VERSION\"/" utils/version.h
sed -i "s/^AC_INIT(\[try\], \[[^]]*\]/AC_INIT([try], [$VERSION]/" configure.ac
sed -i "s/^\( *export version=\).*\$/\1$VERSION/" package.nix

# Unreleased -> VERSION, with a fresh empty Unreleased section above it
sed -i \
    -e "s/^## \[Unreleased\]\$/## [Unreleased]\n\n## [$VERSION] - $DATE/" \
    -e "s|^\[Unreleased\]: \(.*\)/compare/v[^.]*\.[^.]*\.[^.]*\.\.\.HEAD\$|[Unreleased]: \1/compare/v$VERSION...HEAD\n[$VERSION]: \1/compare/v$OLD...v$VERSION|" \
    CHANGELOG.md

scripts/check_version.sh "$VERSION"
scripts/changelog_section.sh "$VERSION" >/dev/null

echo "Bumped $OLD -> $VERSION. Review with 'git diff', then see RELEASING.md."
