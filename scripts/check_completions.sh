#!/bin/sh

# Checks that try's usage message and bash completions agree with what try
# actually accepts: the options in its getopts string and the subcommands
# in its `case "$1" in` dispatch. Also checks that the completions handle
# the argument of every option that takes one.
#
# usage: scripts/check_completions.sh [TRY_SCRIPT [COMPLETIONS]]

# the patterns below match try's source text, so their $ are literal
# shellcheck disable=SC2016

TRY_TOP="${TRY_TOP:-$(git rev-parse --show-toplevel 2>/dev/null || echo "${0%/*}/..")}"
TRY_SCRIPT="${1:-$TRY_TOP/try}"
COMPLETIONS="${2:-$TRY_TOP/completions/try.bash}"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

fail() {
    echo "$*" >&2
    exit 2
}

# ground truth: options from getopts (letters, `:` marks one taking an argument)
[ "$(grep -c '^while getopts "' "$TRY_SCRIPT")" -eq 1 ] ||
    fail "expected exactly one 'while getopts \"...\"' line in $TRY_SCRIPT"
optstring="$(sed -n 's/^while getopts "\(.*\)" .*/\1/p' "$TRY_SCRIPT")"
optstring="${optstring#:}"
printf '%s\n' "$optstring" | grep -o '[a-zA-Z]' | sed 's/^/-/' >"$tmp/options"
printf '%s\n' "$optstring" | grep -o '[a-zA-Z]:' | sed 's/^/-/; s/:$//' | sort -u >"$tmp/arg_options"

# ground truth: subcommands are the word labels of the one `case "$1" in`
[ "$(grep -c '^case "\$1" in$' "$TRY_SCRIPT")" -eq 1 ] ||
    fail "expected exactly one 'case \"\$1\" in' line in $TRY_SCRIPT"
sed -n '/^case "\$1" in$/,/^esac$/p' "$TRY_SCRIPT" |
    sed -n 's/^ *(\([a-z][a-z-]*\)).*/\1/p' >"$tmp/subcommands"

[ -s "$tmp/options" ] || fail "no options found in try's getopts string"
[ -s "$tmp/subcommands" ] || fail "no subcommands found in try's case \"\$1\" in"
sort -u "$tmp/options" "$tmp/subcommands" >"$tmp/truth"

# usage(): option lines look like `  -n   ...`, subcommand lines like
# `  $TRY_COMMAND summary DIR   ...`
sed -n '/^usage() {/,/^}/p' "$TRY_SCRIPT" |
    sed -n -e 's/^  \(-[a-zA-Z]\) .*/\1/p' \
           -e 's/^  \$TRY_COMMAND \([a-z][a-z-]*\) .*/\1/p' |
    sort -u >"$tmp/usage"

# completions: the opts list, and the labels of `case "${prev}" in`
sed -n 's/^ *opts="\(.*\)"$/\1/p' "$COMPLETIONS" |
    tr ' ' '\n' | sed '/^$/d' | sort -u >"$tmp/completions"
sed -n '/case "\${prev}" in/,/esac/p' "$COMPLETIONS" |
    sed -n 's/^ *(\([^)*]*\))$/\1/p' | tr '|' '\n' | sort -u >"$tmp/prev"

errors=0
compare() {
    name="$1" file="$2"
    missing="$(comm -23 "$tmp/truth" "$file" | tr '\n' ' ')"
    extra="$(comm -13 "$tmp/truth" "$file" | tr '\n' ' ')"
    if [ -n "$missing" ]
    then
        echo "$name is missing: $missing"
        : $((errors += 1))
    fi
    if [ -n "$extra" ]
    then
        echo "$name has, but try doesn't accept: $extra"
        : $((errors += 1))
    fi
}
compare "try's usage message" "$tmp/usage"
compare "completions/try.bash" "$tmp/completions"

unhandled="$(comm -23 "$tmp/arg_options" "$tmp/prev" | tr '\n' ' ')"
if [ -n "$unhandled" ]
then
    echo "completions/try.bash doesn't complete the argument of: $unhandled"
    : $((errors += 1))
fi

if [ "$errors" -eq 0 ]
then
    printf "\033[32;1m✓ USAGE AND COMPLETIONS MATCH TRY (%s)\033[0m\n" "$(tr '\n' ' ' <"$tmp/truth" | sed 's/ $//')"
else
    printf "\n❌ \033[31;1mUSAGE OR COMPLETIONS DO NOT MATCH TRY\033[0m\n"
    exit 1
fi
