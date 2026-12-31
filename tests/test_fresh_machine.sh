# shellcheck shell=bash
# flags: -t
make_fake_gh "$FIXTURES/gh"
make_fake_repo "$FIXTURES"

run_script --repo-dir /x

assert_file "$CHECKOUT/tools/box/pyproject.toml"
assert_eq "$(cat /tmp/bootstrap-args)" "--repo-dir /x" "args passed through"
assert_file "$HOME/.config/gh/hosts.yml"
assert_no_path "$HOME/.gitconfig"
assert_eq "$(git -C "$CHECKOUT" remote get-url origin)" "$FIXTURES/dotfiles.git" "remote url"
assert_no_gh_tmp
assert_no_command gh

rm /tmp/bootstrap-args
out="$(run_script --repo-dir /y 2>&1)"
assert_eq "$(cat /tmp/bootstrap-args)" "--repo-dir /y" "second run hands off"
case "$out" in *Downloading*) fail "second run downloaded gh again" ;; esac
assert_no_gh_tmp
