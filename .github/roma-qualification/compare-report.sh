#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 4 ]]; then
  printf 'Usage: %s BAZEL_BIN ROMA_BIN BAZEL_PROJECTED_RDF ROMA_PROJECTED_RDF\n' "$0" >&2
  exit 2
fi

cmp -- "$3" "$4"
printf 'projected registry RDF: OK\n'

manifest="$(dirname "$0")/report-products.txt"
while IFS= read -r product; do
  cmp -- "$1/$product" "$2/$product"
  printf '%s: OK\n' "$product"
done < "$manifest"
