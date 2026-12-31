#!/usr/bin/env bash

set -eu -o pipefail

CHECKOUT="${HOME}/my/scm/github.com/lorenzopage/dotfiles"
GH_BASE="${SCRIPTS_GH_BASE_URL:-https://github.com/cli/cli/releases}"
DOTFILES_URL="${SCRIPTS_DOTFILES_URL:-https://github.com/lorenzopage/dotfiles.git}"
ORIG_PATH="${PATH}"
GH_TMP=""

log() {
  printf '[scripts] %s\n' "$*" >&2
}

die() {
  log "$*"
  exit 1
}

run_privileged() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  else
    sudo "$@"
  fi
}

ensure_tools() {
  local missing=() tool
  for tool in curl git tar; do
    command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
  done
  if ! command -v update-ca-certificates >/dev/null 2>&1 && ! command -v update-ca-trust >/dev/null 2>&1; then
    missing+=("ca-certificates")
  fi
  [ "${#missing[@]}" -gt 0 ] || return 0
  if command -v apt-get >/dev/null 2>&1; then
    log "Installing with apt-get: ${missing[*]}"
    run_privileged apt-get update
    run_privileged apt-get install -y "${missing[@]}"
  elif command -v dnf >/dev/null 2>&1; then
    log "Installing with dnf: ${missing[*]}"
    run_privileged dnf install -y "${missing[@]}"
  else
    die "No supported package manager (apt-get or dnf) found."
  fi
}

cleanup() {
  [ -z "$GH_TMP" ] || rm -rf "$GH_TMP"
}

make_tmp() {
  GH_TMP="$(mktemp -d "${TMPDIR:-/tmp}/scripts-gh.XXXXXX")"
  trap cleanup EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
}

gh_arch() {
  local machine
  machine="$(uname -m)"
  case "$machine" in
  x86_64) echo amd64 ;;
  aarch64 | arm64) echo arm64 ;;
  *) die "unsupported architecture: ${machine}" ;;
  esac
}

gh_version() {
  local url version
  if [ -n "${SCRIPTS_GH_VERSION:-}" ]; then
    echo "$SCRIPTS_GH_VERSION"
    return 0
  fi
  url="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "${GH_BASE}/latest")"
  version="${url##*/tag/v}"
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "could not determine the latest gh version from ${url}"
  echo "$version"
}

fetch_gh() {
  local tmp="$1" arch version name base
  arch="$(gh_arch)"
  version="$(gh_version)"
  name="gh_${version}_linux_${arch}"
  base="${GH_BASE}/download/v${version}"
  log "Downloading gh ${version} (temporary)"
  curl -fsSL -o "${tmp}/${name}.tar.gz" "${base}/${name}.tar.gz"
  curl -fsSL -o "${tmp}/checksums.txt" "${base}/gh_${version}_checksums.txt"
  (cd "$tmp" && grep -F " ${name}.tar.gz" checksums.txt | sha256sum -c --quiet -) ||
    die "gh checksum mismatch; not installing"
  tar -xzf "${tmp}/${name}.tar.gz" -C "$tmp"
  PATH="${tmp}/${name}/bin:${PATH}"
  export PATH
}

checkout_ready() {
  [ -f "${CHECKOUT}/tools/box/pyproject.toml" ]
}

check_target() {
  if [ -e "$CHECKOUT" ] && { [ ! -d "$CHECKOUT" ] || [ -n "$(ls -A "$CHECKOUT")" ]; }; then
    die "${CHECKOUT} exists but is not a dotfiles checkout; move it aside and rerun."
  fi
}

ensure_login() {
  if gh auth status >/dev/null 2>&1; then
    return 0
  fi
  if ! (: </dev/tty) 2>/dev/null; then
    die "GitHub login needs a terminal. Run: bash <(curl -fsSL <url>) from an interactive shell."
  fi
  log "Logging in to GitHub"
  GIT_CONFIG_GLOBAL="${GH_TMP}/gitconfig" gh auth login --hostname github.com --git-protocol https --web </dev/tty
}

clone_checkout() {
  log "Cloning dotfiles into ${CHECKOUT}"
  mkdir -p "$(dirname "$CHECKOUT")"
  GIT_TERMINAL_PROMPT=0 git -c credential.helper= -c credential.helper='!gh auth git-credential' clone "$DOTFILES_URL" "$CHECKOUT"
}

fetch_and_clone() {
  check_target
  make_tmp
  fetch_gh "$GH_TMP"
  ensure_login
  clone_checkout
}

main() {
  ensure_tools
  if ! checkout_ready; then
    fetch_and_clone
    cleanup
    PATH="${ORIG_PATH}"
  fi
  exec "${CHECKOUT}/tools/box/bootstrap.sh" "$@"
}

if [ -z "${SCRIPTS_SOURCE_ONLY:-}" ]; then
  main "$@"
fi
