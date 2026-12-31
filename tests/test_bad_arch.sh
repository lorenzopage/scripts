# shellcheck shell=bash
make_fake_gh "$FIXTURES/gh"
mkdir -p /tmp/stub
printf '#!/bin/sh\necho armv7l\n' >/tmp/stub/uname
chmod +x /tmp/stub/uname

# shellcheck disable=SC2016
if out="$(PATH="/tmp/stub:$PATH" run_fn 'make_tmp; fetch_gh "$GH_TMP"' 2>&1)"; then
  fail "armv7l was accepted"
fi

assert_contains "$out" "unsupported architecture: armv7l"
case "$out" in *Downloading*) fail "tried to download on an unsupported arch" ;; esac
assert_no_gh_tmp
