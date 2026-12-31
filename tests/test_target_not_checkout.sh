# shellcheck shell=bash
# flags: -t
make_fake_gh "$FIXTURES/gh"
make_fake_repo "$FIXTURES"
mkdir -p "$CHECKOUT"
echo mine >"$CHECKOUT/unrelated.txt"

if out="$(run_script 2>&1)"; then
  fail "cloned over an unrelated directory: $out"
fi

assert_contains "$out" "not a dotfiles checkout"
assert_eq "$(cat "$CHECKOUT/unrelated.txt")" "mine" "unrelated file untouched"
case "$out" in *Downloading*) fail "downloaded gh before checking the target" ;; esac
assert_no_gh_tmp
