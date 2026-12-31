# shellcheck shell=bash
mkdir -p "$CHECKOUT/tools/box"
: >"$CHECKOUT/tools/box/pyproject.toml"
printf '#!/usr/bin/env bash\nprintf "%%s" "$*" >/tmp/bootstrap-args\n' >"$CHECKOUT/tools/box/bootstrap.sh"
chmod +x "$CHECKOUT/tools/box/bootstrap.sh"

run_script --repo-dir /x

assert_eq "$(cat /tmp/bootstrap-args)" "--repo-dir /x" "args passed through"
assert_no_command gh
assert_no_path "$HOME/.config/gh"
assert_no_gh_tmp
