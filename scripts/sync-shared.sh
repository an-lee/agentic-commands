#!/usr/bin/env bash
# Sync shared/*.md into each skill's references/ for self-contained installs.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHARED="${ROOT}/shared"

IMPROVER_SKILLS=(perf-improver test-improver efficiency-improver)
ALL_SKILLS=(perf-improver test-improver efficiency-improver code-simplifier)

if [[ ! -d "${SHARED}" ]]; then
  echo "error: missing ${SHARED}" >&2
  exit 1
fi

sync_if_changed() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "${dest}")"
  if [[ -f "${dest}" ]] && cmp -s "${src}" "${dest}"; then
    return 0
  fi
  cp "${src}" "${dest}"
  echo "synced $(basename "${src}") -> ${dest#"${ROOT}/"}"
}

for skill in "${ALL_SKILLS[@]}"; do
  sync_if_changed "${SHARED}/github-runtime.md" "${ROOT}/skills/${skill}/references/github-runtime.md"
done

for skill in "${IMPROVER_SKILLS[@]}"; do
  sync_if_changed "${SHARED}/improver-playbook.md" "${ROOT}/skills/${skill}/references/improver-playbook.md"
done

echo "done."
