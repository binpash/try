#!/bin/sh

# Checks that the bash completions offer exactly the options and
# subcommands that `try`'s usage message lists.

TRY_TOP="${TRY_TOP:-$(git rev-parse --show-toplevel 2>/dev/null || echo "${0%/*}/..")}"

usage="$(mktemp)"
completions="$(mktemp)"
trap 'rm -f "$usage" "$completions"' EXIT

# in usage(), option lines look like `  -n   ...` and subcommand lines like
# `  $TRY_COMMAND summary DIR   ...`
# shellcheck disable=SC2016 # the $ is literal
sed -n '/^usage() {/,/^}/p' "$TRY_TOP/try" |
    sed -n -e 's/^  \(-[a-zA-Z]\) .*/\1/p' \
           -e 's/^  \$TRY_COMMAND \([a-z][a-z]*\) .*/\1/p' |
    sort -u >"$usage"

sed -n 's/^ *opts="\(.*\)"$/\1/p' "$TRY_TOP/completions/try.bash" |
    tr ' ' '\n' | sed '/^$/d' | sort -u >"$completions"

if ! [ -s "$usage" ] || ! [ -s "$completions" ]
then
    echo "couldn't find the options in try's usage() or completions/try.bash" >&2
    exit 2
fi

missing="$(comm -23 "$usage" "$completions" | tr '\n' ' ')"
extra="$(comm -13 "$usage" "$completions" | tr '\n' ' ')"

if [ -z "$missing" ] && [ -z "$extra" ]
then
    printf "\033[32;1m✓ COMPLETIONS MATCH USAGE (%s)\033[0m\n" "$(tr '\n' ' ' <"$usage" | sed 's/ $//')"
else
    [ -n "$missing" ] && echo "in try's usage but not completions/try.bash: $missing"
    [ -n "$extra" ] && echo "in completions/try.bash but not try's usage: $extra"
    printf "\n❌ \033[31;1mCOMPLETIONS DO NOT MATCH USAGE\033[0m\n"
    exit 1
fi
