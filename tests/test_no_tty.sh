# shellcheck shell=bash
make_fake_gh "$FIXTURES/gh"
make_fake_repo "$FIXTURES"

if out="$(run_script 2>&1)"; then
  fail "ran without a terminal: $out"
fi

assert_contains "$out" "needs a terminal"
assert_no_path "$CHECKOUT"
assert_no_gh_tmp
