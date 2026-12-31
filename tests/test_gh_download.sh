# shellcheck shell=bash
make_fake_gh "$FIXTURES/gh"

# shellcheck disable=SC2016
out="$(run_fn 'make_tmp; fetch_gh "$GH_TMP"; gh --version' 2>&1)"

assert_contains "$out" "gh version 9.9.9"
assert_no_gh_tmp
assert_no_command gh
