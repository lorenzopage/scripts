# flags: -t
# shellcheck shell=bash
make_fake_gh "$FIXTURES/gh"
make_fake_repo "$FIXTURES"
real_git="$(command -v git)"
mkdir -p /tmp/shim
printf '#!/bin/sh\nprintf "%%s|" "$@" >>/tmp/git-args\nprintf "\\n" >>/tmp/git-args\nexec %s "$@"\n' "$real_git" >/tmp/shim/git
chmod +x /tmp/shim/git

PATH="/tmp/shim:$PATH" run_script >/dev/null 2>&1

clone_line="$(grep '|clone|' /tmp/git-args)"
assert_contains "$clone_line" "-c|credential.helper=|-c|credential.helper=!gh auth git-credential|clone|"
