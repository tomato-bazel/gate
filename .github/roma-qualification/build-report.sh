#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 4 ]]; then
  printf 'Usage: %s bazel|roma REGISTRY_DIRECTORY REGISTRY_SHA REPORT_TIMESTAMP\n' "$0" >&2
  exit 2
fi

engine=$1
registry=$(cd "$2" && pwd -P)
registry_sha=$3
timestamp=$4
[[ "$registry_sha" =~ ^[0-9a-f]{40}$ ]]
[[ "$(git -C "$registry" rev-parse HEAD)" == "$registry_sha" ]]
[[ "$timestamp" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]]
origin="https://github.com/tomato-bazel/bazel-registry@$registry_sha"
projection=("$registry" "$PWD/gates/testdata/registry.ttl" --vendor "$PWD/vendor/bcr" --allow-unresolved)
case "$engine" in
  bazel)
    scratch=${BAZEL_OUTPUT_ROOT:-}
    if [[ -z "$scratch" ]]; then
      scratch=$(mktemp -d "${RUNNER_TEMP:?}/gate-report.XXXXXX")
    fi
    bazel=(bazel --nosystem_rc --nohome_rc "--output_user_root=$scratch")
    local_flags=(--remote_cache= --remote_executor= --jobs=4)
    "${bazel[@]}" run "${local_flags[@]}" //crates/gate-snapshot:snapshot -- \
      --registry "$registry" --out "$PWD/vendor/bcr" --check
    "${bazel[@]}" run "${local_flags[@]}" //crates/gate-rdf:project -- "${projection[@]}"
    "${bazel[@]}" build "${local_flags[@]}" \
      "--//gates:generated_at=$timestamp" "--//gates:generated_from=$origin" \
      //gates:roma_qualification_report
    ;;
  roma)
    : "${ROMA:?}" "${ROMA_MODULE_SOURCES:?}" "${JAVA_HOME:?}"
    roma=("$ROMA")
    flags=(--fetched "$ROMA_MODULE_SOURCES"
      --define java_language_version=17 --define java_runtime_version=remotejdk_17
      --define tool_java_language_version=17 --define tool_java_runtime_version=remotejdk_17)
    "${roma[@]}" run "${flags[@]}" //crates/gate-snapshot:snapshot -- \
      --registry "$registry" --out "$PWD/vendor/bcr" --check
    "${roma[@]}" run "${flags[@]}" //crates/gate-rdf:project -- "${projection[@]}"
    "${roma[@]}" build "${flags[@]}" --jobs 4 \
      --define "//gates:generated_at=$timestamp" --define "//gates:generated_from=$origin" \
      //gates:roma_qualification_report
    ;;
  *)
    printf 'Unknown build engine %s\n' "$engine" >&2
    exit 2
    ;;
esac
