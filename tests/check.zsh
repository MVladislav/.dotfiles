#!/usr/bin/env -S zsh -f
# Syntax and prompt smoke check for the managed zsh config.
set -euo pipefail

script_dir="${0:A:h}"
repo_root="${script_dir:h}"

zsh -fn "$repo_root/zsh/zshrc"
zsh -fn "$repo_root/zsh/prompt.zsh"

tmp_dir=$(mktemp -d)
trap 'rm -rf -- "$tmp_dir"' EXIT
mkdir -p "$tmp_dir/home" "$tmp_dir/xdg"
(
  cd "$tmp_dir"
  env -i \
    PATH="$PATH" \
    HOME="$tmp_dir/home" \
    XDG_CONFIG_HOME="$tmp_dir/xdg" \
    GIT_CONFIG_NOSYSTEM=1 \
    GIT_CONFIG_GLOBAL=/dev/null \
    zsh -fc '
      source "$1"
      _vm_prompt_precmd
      [[ -n "$PROMPT" ]] || exit 1
      print -P -- "$PROMPT" >/dev/null
      [[ -n "$PS2" ]] || exit 1
      _vm_prompt_tool_version zsh zsh --version >/dev/null
    ' _ "$repo_root/zsh/prompt.zsh"
)

print "zsh check ok"
