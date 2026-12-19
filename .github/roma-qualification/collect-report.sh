#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 ]]; then
  printf 'Usage: %s OUTPUT_DIRECTORY EVIDENCE_DIRECTORY\n' "$0" >&2
  exit 2
fi

manifest="$(dirname "$0")/report-products.txt"
output=$1
evidence=$2
mkdir -p "$evidence/gates" "$evidence/pages"
cp gates/testdata/registry.ttl "$evidence/registry.ttl"
while IFS= read -r product; do
  cp "$output/$product" "$evidence/$product"
done < "$manifest"
cp "$evidence/gates/report.binpb" "$evidence/pages/conformance.binpb"
cp "$evidence/gates/conformance-descriptor.binpb" "$evidence/pages/conformance-descriptor.binpb"
