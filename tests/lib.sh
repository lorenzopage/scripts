# shellcheck shell=bash
# shellcheck disable=SC2034
FIXTURES=/srv/fixtures
CHECKOUT="$HOME/my/scm/github.com/lorenzopage/dotfiles"

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_eq() { [ "$1" = "$2" ] || fail "$3: got '$1', want '$2'"; }
assert_file() { [ -e "$1" ] || fail "missing $1"; }
assert_no_path() { [ ! -e "$1" ] || fail "unexpected $1"; }
assert_contains() { case "$1" in *"$2"*) ;; *) fail "output lacks '$2': $1" ;; esac; }
assert_no_command() { if command -v "$1" >/dev/null 2>&1; then fail "$1 should not be on PATH"; fi; }
assert_no_gh_tmp() {
  # shellcheck disable=SC2144
  ls -d /tmp/scripts-gh.* >/dev/null 2>&1 && fail "temp gh directory left behind"
  return 0
}

gh_arch() {
  case "$(uname -m)" in
  x86_64) echo amd64 ;;
  aarch64) echo arm64 ;;
  *) fail "test container arch unsupported" ;;
  esac
}

make_fake_gh() {
  local dir="$1" arch name rel work
  arch="$(gh_arch)"
  name="gh_9.9.9_linux_${arch}"
  rel="$dir/download/v9.9.9"
  work="$(mktemp -d)"
  mkdir -p "$rel" "$work/$name/bin"
  cat >"$work/$name/bin/gh" <<'GH'
#!/bin/sh
case "$1 $2" in
"auth status") [ -e "$HOME/.config/gh/hosts.yml" ] ;;
"auth login")
  [ "$*" = "auth login --hostname github.com --git-protocol https --web" ] || { echo "unexpected gh args: $*" >&2; exit 1; }
  [ -t 0 ] || { echo "login stdin is not a terminal" >&2; exit 1; }
  git config --global credential.helper "!$0 auth git-credential"
  mkdir -p "$HOME/.config/gh" && echo token >"$HOME/.config/gh/hosts.yml" ;;
"auth git-credential") exit 0 ;;
*) echo "gh version 9.9.9" ;;
esac
GH
  chmod +x "$work/$name/bin/gh"
  tar -C "$work" -czf "$rel/$name.tar.gz" "$name"
  (cd "$rel" && sha256sum "$name.tar.gz" >gh_9.9.9_checksums.txt)
  rm -rf "$work"
}

make_fake_repo() {
  local dir="$1" work
  work="$(mktemp -d)"
  mkdir -p "$work/tools/box" "$dir"
  : >"$work/tools/box/pyproject.toml"
  printf '#!/usr/bin/env bash\nprintf "%%s" "$*" >/tmp/bootstrap-args\n' >"$work/tools/box/bootstrap.sh"
  chmod +x "$work/tools/box/bootstrap.sh"
  git -C "$work" init -q -b main
  git -C "$work" add -A
  git -C "$work" -c user.name=t -c user.email=t@t commit -q -m init
  git clone -q --bare "$work" "$dir/dotfiles.git"
  rm -rf "$work"
}

run_script() {
  SCRIPTS_GH_BASE_URL="file://$FIXTURES/gh" \
    SCRIPTS_GH_VERSION=9.9.9 \
    SCRIPTS_DOTFILES_URL="$FIXTURES/dotfiles.git" \
    bash /scripts/bootstrap.sh "$@"
}

run_fn() {
  SCRIPTS_GH_BASE_URL="file://$FIXTURES/gh" SCRIPTS_GH_VERSION=9.9.9 SCRIPTS_SOURCE_ONLY=1 \
    bash -c 'source /scripts/bootstrap.sh; '"$1"
}
