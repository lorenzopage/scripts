# shellcheck shell=bash
make_fake_gh "$FIXTURES/gh"
printf 'x' >>"$FIXTURES/gh/download/v9.9.9/gh_9.9.9_linux_$(gh_arch).tar.gz"

# shellcheck disable=SC2016
if out="$(run_fn 'make_tmp; fetch_gh "$GH_TMP"; ls "$GH_TMP"' 2>&1)"; then
  fail "tampered tarball was accepted: $out"
fi

assert_contains "$out" "checksum mismatch"
case "$out" in *"gh_9.9.9_linux_$(gh_arch)"$'\n'*) fail "extracted despite bad checksum" ;; esac
assert_no_gh_tmp
