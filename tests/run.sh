#!/usr/bin/env bash
# Targeted regression checks for shell helpers. Runs without touching the host.
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmp_root=$(mktemp -d)
trap 'rm -rf -- "$tmp_root"' EXIT

# Isolate tests from the caller's home, git config, and hook environment.
export HOME="$tmp_root/home"
export XDG_CONFIG_HOME="$tmp_root/xdg"
export GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_GLOBAL=/dev/null
mkdir -p "$HOME" "$XDG_CONFIG_HOME"
unset BASH_ENV CDPATH GLOBIGNORE GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE \
  GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_COMMON_DIR \
  GIT_CONFIG GIT_CONFIG_PARAMETERS GIT_CONFIG_COUNT
IFS=$' \t\n'

pass() { printf 'ok - %s\n' "$1"; }
fail() {
  printf 'not ok - %s\n' "$1" >&2
  exit 1
}
assert_eq() {
  local expected="$1" actual="$2" msg="$3"
  if [[ "$actual" != "$expected" ]]; then
    fail "$msg (expected '$expected', got '$actual')"
  fi
  pass "$msg"
}
command -v git >/dev/null 2>&1 || fail "git is required"
command -v jq >/dev/null 2>&1 || fail "jq is required"

# setup-ai-network parsing ------------------------------------------------------
# shellcheck source=/dev/null
source "$repo_root/setup-ai-network"

network_ipv4_valid 192.168.1.10 || fail "valid IPv4 rejected"
! network_ipv4_valid 256.1.1.1 || fail "invalid IPv4 accepted"
! network_ipv4_valid example.com || fail "hostname accepted as IPv4"
pass "network_ipv4_valid validates addresses"

assert_eq "loopback" "$(network_ipv4_scope 127.0.0.1)" "loopback scope"
assert_eq "wildcard" "$(network_ipv4_scope 0.0.0.0)" "wildcard scope"
assert_eq "private" "$(network_ipv4_scope 172.16.5.4)" "private scope"
assert_eq "cgnat" "$(network_ipv4_scope 100.64.0.1)" "cgnat scope"
assert_eq "link-local" "$(network_ipv4_scope 169.254.1.2)" "link-local scope"
assert_eq "public" "$(network_ipv4_scope 8.8.8.8)" "public scope"

network_ipv4_is_rfc1918 10.0.0.1 || fail "RFC1918 rejected"
! network_ipv4_is_rfc1918 100.64.0.1 || fail "CGNAT treated as RFC1918"
pass "rfc1918 classification"
network_ipv4_is_private 100.64.0.1 || fail "CGNAT rejected as private"
! network_ipv4_is_private 8.8.8.8 || fail "public address treated as private"
pass "private classification includes CGNAT"

assert_eq "8443" "$(network_url_port 'http://host:8443/path' 80)" "explicit URL port"
assert_eq "80" "$(network_url_port 'http://host/path' 80)" "default URL port"
assert_eq "443" "$(network_url_port 'https://[::1]:443/' 80)" "IPv6 URL port"
assert_eq "8080" "$(network_url_port 'http://host:99999/' 8080)" "invalid URL port falls back"

printf '{"port": 1234}\n' >"$tmp_root/port.json"
assert_eq "1234" "$(network_json_port "$tmp_root/port.json" '.port' 8080)" "JSON port"
printf '{"port": 70000}\n' >"$tmp_root/port.json"
assert_eq "8080" "$(network_json_port "$tmp_root/port.json" '.port' 8080)" "JSON port clamped"
printf '{"port": "80"}\n' >"$tmp_root/port.json"
assert_eq "8080" "$(network_json_port "$tmp_root/port.json" '.port' 8080)" "JSON non-number falls back"

# setup-helper backup and clone behaviour --------------------------------------
# shellcheck disable=SC2016
HOME="$tmp_root/home" "$BASH" -c '
  set -euo pipefail
  source "$1/setup-helper"
  mkdir -p "$HOME/target_directory"
  printf "keep\n" >"$HOME/target_directory/file"
  create_symlink "$1/zsh/zshrc" "$HOME/target_directory" >/dev/null
  [[ -L "$HOME/target_directory" ]] || exit 1
  backup=$(compgen -G "$HOME/target_directory.backup.*" | head -n1)
  [[ -f "$backup/file" ]] || exit 1
  printf "src\n" >"$HOME/source_file"
  printf "old\n" >"$HOME/target_file"
  copy_config "$HOME/source_file" "$HOME/target_file" >/dev/null
  [[ "$(cat "$HOME/target_file")" == "src" ]] || exit 1
  backup=$(compgen -G "$HOME/target_file.backup.*" | head -n1)
  [[ "$(cat "$backup")" == "old" ]] || exit 1
' _ "$repo_root" || fail "create_symlink/copy_config preserve real destinations"
pass "create_symlink/copy_config back up existing paths"

mkdir -p "$tmp_root/origin"
git -C "$tmp_root/origin" init -q
git -C "$tmp_root/origin" config core.hooksPath /dev/null
git -C "$tmp_root/origin" config user.email test@example.com
git -C "$tmp_root/origin" config user.name test
printf 'v1\n' >"$tmp_root/origin/file"
git -C "$tmp_root/origin" add file
git -C "$tmp_root/origin" commit -q -m v1
git -C "$tmp_root/origin" tag v1
printf 'v2\n' >"$tmp_root/origin/file"
git -C "$tmp_root/origin" commit -q -am v2
git -C "$tmp_root/origin" tag v2
# shellcheck disable=SC2016
HOME="$tmp_root/home" "$BASH" -c '
  set -euo pipefail
  source "$1/setup-helper"
  clone_repo "file://$2" "$HOME/clone" v1
  [[ "$(git -C "$HOME/clone" describe --tags)" == "v1" ]] || exit 1
' _ "$repo_root" "$tmp_root/origin" || fail "clone_repo checks out pinned tag"
pass "clone_repo checks out pinned version"

# sessionizer path selection and clipboard fallback ----------------------------
mkdir -p "$tmp_root/projects/alpha" "$tmp_root/projects/beta" "$tmp_root/projects/.hidden"

# Define stubs as shell functions inside the tested shell. Temp-dir scripts
# fail on filesystems mounted without exec, which can fall through to host
# commands such as fzf.
# shellcheck disable=SC2016
PATH="/usr/bin:/bin" "$BASH" -c '
  set -euo pipefail
  fzf() {
    local line first=
    while IFS= read -r line; do
      [[ -n $first ]] || first=$line
    done
    printf "%s\n" "$first"
  }
  SESSION_WORKSPACES=("$3" "$2/missing")
  source "$1/bin/_sessionizer-common"
  sessionizer_target 2>"$2/err"
  [[ "$SESSIONIZER_TARGET" == "$3/alpha" ]] || exit 1
  grep -q "skipping missing path" "$2/err" || exit 1
' _ "$repo_root" "$tmp_root" "$tmp_root/projects" || fail "sessionizer picks a project and warns on missing paths"
pass "sessionizer path selection and missing-path warning"

# shellcheck disable=SC2016
PATH="/usr/bin:/bin" WAYLAND_DISPLAY=wayland-0 \
  CLIPBOARD_OUT="$tmp_root/clipboard" "$BASH" -c '
  set -euo pipefail
  wl-copy() { cat >"$CLIPBOARD_OUT"; }
  source "$1/bin/_sessionizer-common"
  sessionizer_copy "copied"
' _ "$repo_root" || fail "sessionizer copy uses wl-copy"
assert_eq "copied" "$(cat "$tmp_root/clipboard")" "sessionizer wl-copy backend"

# shellcheck disable=SC2016
PATH="" "$BASH" -c '
  set -euo pipefail
  unset WAYLAND_DISPLAY DISPLAY PREFIX
  unset -f wl-copy pbcopy xclip xsel termux-clipboard-set 2>/dev/null || true
  source "$1/bin/_sessionizer-common"
  if sessionizer_copy "unavailable" >/dev/null 2>&1; then exit 1; fi
' _ "$repo_root" || fail "sessionizer copy reports failure without a backend"
pass "sessionizer clipboard fallback failure"

# profile6-other: IONOS DynDNS flow with stubbed API ---------------------------
# shellcheck disable=SC2016
printf 'prefix\nsecret\nwww.example.com, example.org\n' |
  PATH="/usr/bin:/bin" \
    CURL_LOG="$tmp_root/curl.log" \
    IONOS_POST_BODY="$tmp_root/ionos-post.json" \
    "$BASH" -c '
      set -euo pipefail
      curl() {
        printf "%s\n" "$*" >>"$CURL_LOG"
        local method=GET url="" data=""
        while (($#)); do
          case "$1" in
          -X) method="$2"; shift 2 ;;
          -H) shift 2 ;;
          -d) data="$2"; shift 2 ;;
          -*) shift ;;
          *) url="$1"; shift ;;
          esac
        done
        case "$method $url" in
        "GET https://api.hosting.ionos.com/dns/v1/zones")
          printf "[{\"name\":\"example.com\",\"id\":\"zone123\"}]\n"
          ;;
        "GET https://api.hosting.ionos.com/dns/v1/zones/zone123")
          printf "{\"name\":\"example.com\",\"id\":\"zone123\"}\n"
          ;;
        "DELETE https://api.hosting.ionos.com/dns/v1/dyndns")
          printf "{\"deleted\":true}\n"
          ;;
        "POST https://api.hosting.ionos.com/dns/v1/dyndns")
          printf "%s" "$data" >"$IONOS_POST_BODY"
          printf "{\"created\":true}\n"
          ;;
        *)
          echo "unexpected curl call: $method $url" >&2
          exit 1
          ;;
        esac
      }
      fzf() {
        local line first=
        while IFS= read -r line; do
          [[ -n $first ]] || first=$line
        done
        [[ -n $first ]] || return 1
        printf "%s\n" "$first"
      }
      check_command() { command -v "$1" >/dev/null 2>&1; }
      source "$1/profiles/profile6-other"
      vm_ionos_api >"$2/ionos.out"
    ' _ "$repo_root" "$tmp_root" || fail "vm_ionos_api flow failed"
jq -e '.domains == ["www.example.com", "example.org"] and .description == "My DynamicDns"' \
  "$tmp_root/ionos-post.json" >/dev/null || fail "vm_ionos_api POST payload"
grep -q "You selected: name=example.com, id=zone123" "$tmp_root/ionos.out" ||
  fail "vm_ionos_api zone selection output"
pass "vm_ionos_api zone lookup and DynDNS update flow"

printf 'all tests passed\n'
