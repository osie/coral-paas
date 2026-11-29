#!/bin/sh
set -eu

# readme.sh <version> [readme]: pin every release the README's examples name to <version>; check-pins holds it to that.
usage="usage: readme.sh <version> [readme]"
version=${1:?$usage}
file=${2:-README.md}

case $version in
*[!0-9.A-Za-z-]* | "") echo "readme.sh: '$version' is not a version" >&2; exit 1 ;;
esac

out=$(mktemp)
trap 'rm -f "$out"' EXIT
sed -E "s/(^|[^0-9.])(v?)[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?/\1\2$version/g" "$file" >"$out"
cat "$out" >"$file"
echo "pinned $file to $version"
