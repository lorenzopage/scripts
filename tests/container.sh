#!/usr/bin/env bash
set -eu -o pipefail
distro="$1"
testfile="$2"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
case "$distro" in
debian)
  raw=debian:bookworm-slim
  install='apt-get update -qq && apt-get install -y -qq curl git tar ca-certificates' ;;
rhel)
  raw=fedora:42
  install='dnf install -y -q git tar ca-certificates' ;;
*) echo "unknown distro $distro" >&2; exit 2 ;;
esac
flags="$(sed -n 's/^# flags: //p' "$testfile" | head -1)"
if grep -q '^# raw-image' "$testfile"; then
  image="$raw"
else
  image="scripts-test-$distro"
  printf 'FROM %s\nRUN %s\n' "$raw" "$install" | docker build -q -t "$image" - >/dev/null
fi
# shellcheck disable=SC2086
docker run --rm $flags -v "$root:/scripts:ro" "$image" \
  bash -eu -c 'source /scripts/tests/lib.sh; source "$0"' "/scripts/tests/$(basename "$testfile")"
