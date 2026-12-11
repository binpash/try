#!/bin/sh

# Installs a pinned pandoc release from GitHub, so every CI job builds the
# manpage with the same pandoc. Verifies the download's checksum and the
# installed version.
#
# usage: scripts/install_pandoc.sh VERSION SHA256
#
# VERSION and SHA256 (of pandoc-VERSION-1-amd64.deb) are set once, in the
# env of .github/workflows/test.yaml.

set -e

VERSION="$1"
SHA256="$2"

if [ -z "$VERSION" ] || [ -z "$SHA256" ]
then
    echo "usage: $0 VERSION SHA256" >&2
    exit 2
fi

arch="$(dpkg --print-architecture)"
if [ "$arch" != amd64 ]
then
    echo "$0: only the amd64 checksum is pinned (this is $arch)" >&2
    exit 1
fi

if [ "$(id -u)" -eq 0 ]
then
    sudo=""
else
    sudo="sudo"
fi

if ! command -v curl >/dev/null 2>&1
then
    $sudo apt-get update
    $sudo apt-get install -y --no-install-recommends curl ca-certificates
fi

deb="$(mktemp -d)/pandoc-${VERSION}-1-${arch}.deb"
curl --fail --silent --show-error --location --output "$deb" \
    "https://github.com/jgm/pandoc/releases/download/${VERSION}/pandoc-${VERSION}-1-${arch}.deb"
echo "$SHA256  $deb" | sha256sum --check --strict

$sudo apt-get install -y --allow-downgrades "$deb"
rm -f "$deb"

installed="$(pandoc --version | head -n 1)"
if [ "$installed" != "pandoc $VERSION" ]
then
    echo "$0: expected 'pandoc $VERSION', but 'pandoc' is '$installed' ($(command -v pandoc))" >&2
    exit 1
fi
echo "installed $installed"
