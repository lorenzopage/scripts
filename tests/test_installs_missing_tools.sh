# shellcheck shell=bash
# raw-image
mkdir -p "$CHECKOUT/tools/box"
: >"$CHECKOUT/tools/box/pyproject.toml"
printf '#!/usr/bin/env bash\nexit 0\n' >"$CHECKOUT/tools/box/bootstrap.sh"
chmod +x "$CHECKOUT/tools/box/bootstrap.sh"

command -v git >/dev/null && fail "image should start without git"
bash /scripts/bootstrap.sh

for tool in curl git tar; do
  command -v "$tool" >/dev/null || fail "$tool not installed"
done
