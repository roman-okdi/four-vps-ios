#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <baseline-ref> [target-ref] [module-name]" >&2
  exit 2
fi

BASELINE_REF="$1"
TARGET_REF="${2:-HEAD}"
MODULE_NAME="${3:-FourVPS}"

SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "${WORK_DIR}"' EXIT

SWIFT_BUILD_FLAGS=()
DIGESTER_EXTRA_FLAGS=()
if [ -n "${CLANG_MODULE_CACHE_PATH:-}" ]; then
  SWIFT_BUILD_FLAGS+=(--disable-sandbox)
  DIGESTER_EXTRA_FLAGS+=(-module-cache-path "${CLANG_MODULE_CACHE_PATH}")
fi

dump_api() {
  local ref="$1"
  local dir="$2"
  local out="$3"

  mkdir -p "${dir}"
  git archive "${ref}" | tar -x -C "${dir}"

  (
    cd "${dir}"
    swift build ${SWIFT_BUILD_FLAGS[@]+"${SWIFT_BUILD_FLAGS[@]}"} --target "${MODULE_NAME}" >/dev/null
  )

  local bin_path
  bin_path="$(cd "${dir}" && swift build ${SWIFT_BUILD_FLAGS[@]+"${SWIFT_BUILD_FLAGS[@]}"} --show-bin-path)"

  xcrun swift-api-digester \
    -dump-sdk \
    -module "${MODULE_NAME}" \
    -I "${bin_path}" \
    -I "${bin_path}/Modules" \
    -sdk "${SDK_PATH}" \
    ${DIGESTER_EXTRA_FLAGS[@]+"${DIGESTER_EXTRA_FLAGS[@]}"} \
    -avoid-location \
    -avoid-tool-args \
    -o "${out}"
}

dump_api "${BASELINE_REF}" "${WORK_DIR}/baseline" "${WORK_DIR}/baseline.json"
dump_api "${TARGET_REF}" "${WORK_DIR}/target" "${WORK_DIR}/target.json"

DIAG_OUTPUT="$(
  xcrun swift-api-digester \
    -diagnose-sdk \
    -input-paths "${WORK_DIR}/baseline.json" \
    -input-paths "${WORK_DIR}/target.json" \
    -compiler-style-diags 2>&1 || true
)"

BREAKAGES="$(
  printf '%s\n' "${DIAG_OUTPUT}" \
    | grep -Ev '^[[:space:]]*$|^[[:space:]]*/\*.*\*/[[:space:]]*$' \
    || true
)"

if [ -n "${REPORT_FILE:-}" ]; then
  printf '%s\n' "${BREAKAGES}" > "${REPORT_FILE}"
fi

if [ -n "${BREAKAGES}" ]; then
  echo "Detected API breaking changes:" >&2
  printf '%s\n' "${BREAKAGES}" >&2
  echo "major"
elif ! cmp -s "${WORK_DIR}/baseline.json" "${WORK_DIR}/target.json"; then
  echo "Detected backwards-compatible public API additions/changes." >&2
  echo "minor"
else
  echo "No public API changes detected." >&2
  echo "patch"
fi
