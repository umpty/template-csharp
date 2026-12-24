#!/usr/bin/env bash
set -euo pipefail

fail() {
  echo "$1" >&2
  exit 1
}

version=$(jq -r .sdk.version global.json)
case "$(uname -s)" in
  Darwin) system=osx ;;
  Linux) if [ -f /etc/alpine-release ]; then system=linux-musl; else system=linux; fi ;;
  *) fail "Install the .NET SDK $version from https://dotnet.microsoft.com/download first" ;;
esac
case "$(uname -m)" in
  arm64 | aarch64) system=$system-arm64 ;;
  *) system=$system-x64 ;;
esac

archive=.dotnet/sdk.tar.gz
mkdir -p .dotnet
trap 'rm -f "$archive"' EXIT
releases=$(curl -fsSL "https://builds.dotnet.microsoft.com/dotnet/release-metadata/${version%.*}/releases.json")
file=$(jq -r --arg version "$version" --arg system "$system" '
  first(.releases[] | .sdks[]? | select(.version == $version) | .files[] | select(.rid == $system and (.name | endswith(".tar.gz"))))
  | "\(.hash) \(.url)"
' <<< "$releases")
[ -n "$file" ] || fail "Microsoft lists no .NET SDK $version for $system"
curl -fsSL -o "$archive" "${file#* }"
echo "${file%% *}  $archive" | if command -v shasum > /dev/null; then shasum -a 512 -c; else sha512sum -c; fi
tar -xzf "$archive" -C .dotnet
