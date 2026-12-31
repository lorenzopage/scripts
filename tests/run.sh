#!/usr/bin/env bash
set -u -o pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
distros=("$@")
[ "${#distros[@]}" -gt 0 ] || distros=(debian rhel)
failed=0
for distro in "${distros[@]}"; do
  for t in "$here"/test_*.sh; do
    name="$distro $(basename "$t" .sh)"
    if out="$("$here/container.sh" "$distro" "$t" 2>&1)"; then
      echo "PASS $name"
    else
      echo "FAIL $name"
      # shellcheck disable=SC2001
      echo "$out" | sed 's/^/    /'
      failed=1
    fi
  done
done
exit "$failed"
