# ~/.zsh/prompt.zsh
# Fast native prompt inspired by Spaceship's look and information.
# No zpty async worker, no per-precmd worker restart, minimal git calls.

# Disable Python venv default prompt prefix; we render venv in the prompt.
export VIRTUAL_ENV_DISABLE_PROMPT=1
setopt prompt_subst

# ------------------------------------------------------------------------------
# Config (override in zshrc before or after sourcing)
# ------------------------------------------------------------------------------
: "${VM_PROMPT_ADD_NEWLINE:=true}"
: "${VM_PROMPT_FIRST_PREFIX_SHOW:=false}"
: "${VM_PROMPT_PREFIXES_SHOW:=true}"
: "${VM_PROMPT_SUFFIXES_SHOW:=true}"

: "${VM_PROMPT_USER_SHOW:=true}" # false|always|true|needed (Spaceship-compatible)
: "${VM_PROMPT_USER_PREFIX:=with }"
: "${VM_PROMPT_USER_SUFFIX:= }"
: "${VM_PROMPT_USER_COLOR:=yellow}"
: "${VM_PROMPT_USER_COLOR_ROOT:=red}"

: "${VM_PROMPT_HOST_SHOW:=true}" # false|always|true (show on SSH)
: "${VM_PROMPT_HOST_SHOW_FULL:=false}"
: "${VM_PROMPT_HOST_PREFIX:=at }"
: "${VM_PROMPT_HOST_SUFFIX:= }"
: "${VM_PROMPT_HOST_COLOR:=blue}"
: "${VM_PROMPT_HOST_COLOR_SSH:=green}"

: "${VM_PROMPT_DIR_SHOW:=true}"
: "${VM_PROMPT_DIR_TRUNC:=3}"
: "${VM_PROMPT_DIR_TRUNC_REPO:=true}"
: "${VM_PROMPT_DIR_PREFIX:=in }"
: "${VM_PROMPT_DIR_SUFFIX:= }"
: "${VM_PROMPT_DIR_COLOR:=cyan}"
: "${VM_PROMPT_DIR_LOCK_SYMBOL:= }"
: "${VM_PROMPT_DIR_LOCK_COLOR:=red}"

: "${VM_PROMPT_GIT_SHOW:=true}"
: "${VM_PROMPT_GIT_PREFIX:=on }"
: "${VM_PROMPT_GIT_SUFFIX:= }"
: "${VM_PROMPT_GIT_SYMBOL:= }"
: "${VM_PROMPT_GIT_BRANCH_COLOR:=magenta}"
: "${VM_PROMPT_GIT_STATUS_SHOW:=true}"
: "${VM_PROMPT_GIT_STATUS_PREFIX:=[}"
: "${VM_PROMPT_GIT_STATUS_SUFFIX:=]}"
: "${VM_PROMPT_GIT_STATUS_COLOR:=red}"
: "${VM_PROMPT_GIT_STATUS_UNTRACKED:=?}"
: "${VM_PROMPT_GIT_STATUS_ADDED:=+}"
: "${VM_PROMPT_GIT_STATUS_MODIFIED:=!}"
: "${VM_PROMPT_GIT_STATUS_RENAMED:=»}"
: "${VM_PROMPT_GIT_STATUS_DELETED:=✘}"
: "${VM_PROMPT_GIT_STATUS_STASHED:=\$}"
: "${VM_PROMPT_GIT_STATUS_UNMERGED:=\=}"
: "${VM_PROMPT_GIT_STATUS_AHEAD:=⇡}"
: "${VM_PROMPT_GIT_STATUS_BEHIND:=⇣}"
: "${VM_PROMPT_GIT_STATUS_DIVERGED:=⇕}"
: "${VM_PROMPT_GIT_UNTRACKED_FILES:=${VM_PROMPT_GIT_UNTRACKED:-normal}}" # normal|no|all; "no" is faster on ZFS

: "${VM_PROMPT_VENV_SHOW:=true}"
: "${VM_PROMPT_VENV_PREFIX:=via }"
: "${VM_PROMPT_VENV_SUFFIX:= }"
: "${VM_PROMPT_VENV_SYMBOL:=🐍 }"
: "${VM_PROMPT_VENV_COLOR:=blue}"

: "${VM_PROMPT_PYTHON_SHOW:=false}"
: "${VM_PROMPT_PYTHON_PREFIX:=via }"
: "${VM_PROMPT_PYTHON_SUFFIX:= }"
: "${VM_PROMPT_PYTHON_SYMBOL:=🐍 }"
: "${VM_PROMPT_PYTHON_COLOR:=yellow}"

: "${VM_PROMPT_NODE_SHOW:=true}"
: "${VM_PROMPT_NODE_PREFIX:=via }"
: "${VM_PROMPT_NODE_SUFFIX:= }"
: "${VM_PROMPT_NODE_SYMBOL:=⬢ }"
: "${VM_PROMPT_NODE_COLOR:=green}"

: "${VM_PROMPT_GOLANG_SHOW:=true}"
: "${VM_PROMPT_GOLANG_PREFIX:=via }"
: "${VM_PROMPT_GOLANG_SUFFIX:= }"
: "${VM_PROMPT_GOLANG_SYMBOL:=🐹 }"
: "${VM_PROMPT_GOLANG_COLOR:=cyan}"

: "${VM_PROMPT_RUST_SHOW:=true}"
: "${VM_PROMPT_RUST_PREFIX:=via }"
: "${VM_PROMPT_RUST_SUFFIX:= }"
: "${VM_PROMPT_RUST_SYMBOL:=🦀 }"
: "${VM_PROMPT_RUST_COLOR:=red}"

: "${VM_PROMPT_EXEC_TIME_SHOW:=true}"
: "${VM_PROMPT_EXEC_TIME_PREFIX:=took }"
: "${VM_PROMPT_EXEC_TIME_SUFFIX:= }"
: "${VM_PROMPT_EXEC_TIME_COLOR:=yellow}"
: "${VM_PROMPT_EXEC_TIME_ELAPSED:=2}"

: "${VM_PROMPT_JOBS_SHOW:=true}"
: "${VM_PROMPT_JOBS_PREFIX:=}"
: "${VM_PROMPT_JOBS_SUFFIX:= }"
: "${VM_PROMPT_JOBS_SYMBOL:=✦}"
: "${VM_PROMPT_JOBS_COLOR:=blue}"

: "${VM_PROMPT_EXIT_CODE_SHOW:=false}"
: "${VM_PROMPT_EXIT_CODE_PREFIX:=}"
: "${VM_PROMPT_EXIT_CODE_SUFFIX:= }"
: "${VM_PROMPT_EXIT_CODE_SYMBOL:=✘}"
: "${VM_PROMPT_EXIT_CODE_COLOR:=red}"

: "${VM_PROMPT_CHAR_PREFIX:=}"
: "${VM_PROMPT_CHAR_SUFFIX:=}"
: "${VM_PROMPT_CHAR_SYMBOL:=➜ }"
: "${VM_PROMPT_CHAR_SYMBOL_ROOT:=$VM_PROMPT_CHAR_SYMBOL}"
: "${VM_PROMPT_CHAR_COLOR_SUCCESS:=green}"
: "${VM_PROMPT_CHAR_COLOR_FAILURE:=red}"

# ------------------------------------------------------------------------------
# State
# ------------------------------------------------------------------------------
typeset -g _vm_prompt_exit=0
typeset -g _vm_prompt_exec_start=0
typeset -g _vm_prompt_exec_elapsed=0
typeset -g _vm_prompt_opened=false
typeset -g _vm_prompt_git_root=""
typeset -g _vm_prompt_git_root_cache_dir=""
typeset -g _vm_prompt_output=""
typeset -g _vm_prompt_cached_version=""
typeset -gA _vm_prompt_version_cache

# ------------------------------------------------------------------------------
# Rendering (Spaceship-like: bold prefix/suffix, bold colored content)
# ------------------------------------------------------------------------------
_vm_prompt_section() {
  local color="$1" prefix="$2" suffix="$3" symbol="$4" content="$5"
  [[ -z "$content" && -z "$symbol" ]] && return

  local result=""
  if [[ "$_vm_prompt_opened" == true && "$VM_PROMPT_PREFIXES_SHOW" == true && -n "$prefix" ]]; then
    result+="%{%B%}${prefix}%{%b%}"
  fi
  _vm_prompt_opened=true

  if [[ -n "$color" ]]; then
    result+="%{%B%F{$color}%}${symbol}${content}%{%b%f%}"
  else
    result+="${symbol}${content}"
  fi

  if [[ "$VM_PROMPT_SUFFIXES_SHOW" == true && -n "$suffix" ]]; then
    result+="%{%B%}${suffix}%{%b%}"
  fi

  _vm_prompt_output+="$result"
}

_vm_prompt_tool_version() {
  local key="$1"
  shift
  local cache_key="$key:$PWD:$PATH"
  if [[ -z "${_vm_prompt_version_cache[$cache_key]+x}" ]]; then
    _vm_prompt_version_cache[$cache_key]="$("$@" 2>/dev/null)"
  fi
  _vm_prompt_cached_version="${_vm_prompt_version_cache[$cache_key]}"
  [[ -n "$_vm_prompt_cached_version" ]]
}

# ------------------------------------------------------------------------------
# Sections
# ------------------------------------------------------------------------------
_vm_prompt_user() {
  [[ "$VM_PROMPT_USER_SHOW" == false ]] && return

  if [[ "$VM_PROMPT_USER_SHOW" == 'always' ]] \
    || [[ "$LOGNAME" != "$USER" ]] \
    || [[ "$UID" == 0 ]] \
    || [[ "$VM_PROMPT_USER_SHOW" == true && -n "$SSH_CONNECTION" ]]; then
    local user_color="$VM_PROMPT_USER_COLOR"
    [[ "$USER" == 'root' ]] && user_color="$VM_PROMPT_USER_COLOR_ROOT"
    _vm_prompt_section "$user_color" "$VM_PROMPT_USER_PREFIX" "$VM_PROMPT_USER_SUFFIX" "" '%n'
  fi
}

_vm_prompt_host() {
  [[ "$VM_PROMPT_HOST_SHOW" == false ]] && return

  if [[ "$VM_PROMPT_HOST_SHOW" == 'always' ]] || [[ -n "$SSH_CONNECTION" ]]; then
    local host_color="$VM_PROMPT_HOST_COLOR" host='%m'
    [[ -n "$SSH_CONNECTION" ]] && host_color="$VM_PROMPT_HOST_COLOR_SSH"
    [[ "$VM_PROMPT_HOST_SHOW_FULL" == true ]] && host='%M'
    _vm_prompt_section "$host_color" "$VM_PROMPT_HOST_PREFIX" "$VM_PROMPT_HOST_SUFFIX" "" "$host"
  fi
}

_vm_prompt_dir() {
  [[ "$VM_PROMPT_DIR_SHOW" == true ]] || return

  local dir="" trunc_prefix=""
  if [[ "$VM_PROMPT_DIR_TRUNC_REPO" == true && -n "$_vm_prompt_git_root" ]]; then
    local git_root="$_vm_prompt_git_root"
    [[ "${git_root:h}" == / ]] && trunc_prefix=/
    dir="${trunc_prefix}${git_root:t}${${PWD:A}#$~~git_root}"
  fi

  if [[ -z "$dir" ]]; then
    if (( VM_PROMPT_DIR_TRUNC > 0 )); then
      trunc_prefix="%($((VM_PROMPT_DIR_TRUNC + 1))~||)"
    fi
    dir="${trunc_prefix}%${VM_PROMPT_DIR_TRUNC}~"
  fi

  local suffix="$VM_PROMPT_DIR_SUFFIX"
  if [[ ! -w . ]]; then
    suffix="%{%B%F{$VM_PROMPT_DIR_LOCK_COLOR}%}${VM_PROMPT_DIR_LOCK_SYMBOL}%{%b%f%}${VM_PROMPT_DIR_SUFFIX}"
  fi

  _vm_prompt_section "$VM_PROMPT_DIR_COLOR" "$VM_PROMPT_DIR_PREFIX" "$suffix" "" "$dir"
}

_vm_prompt_git() {
  [[ "$VM_PROMPT_GIT_SHOW" == true ]] || return
  [[ -n "$_vm_prompt_git_root" ]] || return

  local git_out line branch="" gst=""
  local -a lines
  git_out=$(command git status --porcelain -b --ignore-submodules=dirty --untracked-files="$VM_PROMPT_GIT_UNTRACKED_FILES" 2>/dev/null) || return
  lines=("${(@f)git_out}")
  line="${lines[1]}"

  if [[ "$line" == '## HEAD (no branch)' ]]; then
    branch=$(command git rev-parse --short HEAD 2>/dev/null)
  elif [[ "$line" == '## No commits yet on '* ]]; then
    branch="${line#\#\# No commits yet on }"
  elif [[ "$line" == '## Initial commit on '* ]]; then
    branch="${line#\#\# Initial commit on }"
  elif [[ "$line" == '## '* ]]; then
    branch="${line#\#\# }"
    branch="${branch%%...*}"
    branch="${branch%% \[*}"
  fi
  [[ -z "$branch" ]] && return

  if [[ "$VM_PROMPT_GIT_STATUS_SHOW" == true ]]; then
    local i xy x y ahead_n=0 behind_n=0
    local has_untracked=false has_added=false has_modified=false has_renamed=false
    local has_deleted=false has_unmerged=false

    # Status checks follow Spaceship's prepend order.
    for (( i=2; i <= ${#lines[@]}; i++ )); do
      xy="${lines[i][1,2]}"
      [[ -z "$xy" ]] && continue
      x="${xy[1]}" y="${xy[2]}"

      [[ "$xy" == '??' ]] && has_untracked=true

      if [[ "$x" == 'A' && "$y" == [[:space:]MDAU] ]] \
        || [[ "$x" == 'M' && "$y" == [[:space:]MD] ]] \
        || [[ "$xy" == 'UA' ]]; then
        has_added=true
      fi

      [[ "$x" == [[:space:]MARC] && "$y" == 'M' ]] && has_modified=true
      [[ "$x" == 'R' && "$y" == [[:space:]MD] ]] && has_renamed=true

      if [[ "$x" == [MARCDU[:space:]] && "$y" == 'D' ]] \
        || [[ "$x" == 'D' && "$y" == [[:space:]UM] ]]; then
        has_deleted=true
      fi

      if [[ "$x" == 'U' && "$y" == [UDA] ]] \
        || [[ "$xy" == 'AA' || "$xy" == 'DD' ]] \
        || [[ "$x" == [DA] && "$y" == 'U' ]]; then
        has_unmerged=true
      fi
    done

    [[ "$has_untracked" == true ]] && gst="$VM_PROMPT_GIT_STATUS_UNTRACKED$gst"
    [[ "$has_added" == true ]] && gst="$VM_PROMPT_GIT_STATUS_ADDED$gst"
    [[ "$has_modified" == true ]] && gst="$VM_PROMPT_GIT_STATUS_MODIFIED$gst"
    [[ "$has_renamed" == true ]] && gst="$VM_PROMPT_GIT_STATUS_RENAMED$gst"
    [[ "$has_deleted" == true ]] && gst="$VM_PROMPT_GIT_STATUS_DELETED$gst"
    command git rev-parse --verify refs/stash >/dev/null 2>&1 && gst="$VM_PROMPT_GIT_STATUS_STASHED$gst"
    [[ "$has_unmerged" == true ]] && gst="$VM_PROMPT_GIT_STATUS_UNMERGED$gst"

    if [[ "$line" == *'ahead '* ]]; then
      ahead_n="${line##*ahead }"; ahead_n="${ahead_n%%[^0-9]*}"
    fi
    if [[ "$line" == *'behind '* ]]; then
      behind_n="${line##*behind }"; behind_n="${behind_n%%[^0-9]*}"
    fi
    ahead_n=${ahead_n:-0}
    behind_n=${behind_n:-0}

    if (( ahead_n > 0 && behind_n > 0 )); then
      gst="$VM_PROMPT_GIT_STATUS_DIVERGED$gst"
    elif (( ahead_n > 0 )); then
      gst="$VM_PROMPT_GIT_STATUS_AHEAD$gst"
    elif (( behind_n > 0 )); then
      gst="$VM_PROMPT_GIT_STATUS_BEHIND$gst"
    fi
  fi

  local git_content=""
  git_content+="%{%B%F{$VM_PROMPT_GIT_BRANCH_COLOR}%}${VM_PROMPT_GIT_SYMBOL}${branch}%{%b%f%}"
  if [[ -n "$gst" ]]; then
    git_content+="%{%B%F{$VM_PROMPT_GIT_STATUS_COLOR}%} ${VM_PROMPT_GIT_STATUS_PREFIX}${gst}${VM_PROMPT_GIT_STATUS_SUFFIX}%{%b%f%}"
  fi

  _vm_prompt_section "" "$VM_PROMPT_GIT_PREFIX" "$VM_PROMPT_GIT_SUFFIX" "" "$git_content"
}

_vm_prompt_venv() {
  [[ "$VM_PROMPT_VENV_SHOW" == true ]] || return
  [[ -n "$VIRTUAL_ENV" ]] || return
  _vm_prompt_section "$VM_PROMPT_VENV_COLOR" "$VM_PROMPT_VENV_PREFIX" "$VM_PROMPT_VENV_SUFFIX" "$VM_PROMPT_VENV_SYMBOL" "${VIRTUAL_ENV:t}"
}

_vm_prompt_has_marker() {
  local marker
  for marker in "$@"; do
    [[ -e "$PWD/$marker" ]] && return 0
  done
  if [[ -n "$_vm_prompt_git_root" && "$_vm_prompt_git_root" != "$PWD" ]]; then
    for marker in "$@"; do
      [[ -e "$_vm_prompt_git_root/$marker" ]] && return 0
    done
  fi
  return 1
}

_vm_prompt_python() {
  [[ "$VM_PROMPT_PYTHON_SHOW" == true ]] || return
  _vm_prompt_has_marker .python-version requirements.txt pyproject.toml Pipfile setup.py tox.ini || [[ -n "$VIRTUAL_ENV" ]] || return
  local ver
  if ! _vm_prompt_tool_version python3 python3 --version; then
    _vm_prompt_tool_version python python --version || return
  fi
  ver="$_vm_prompt_cached_version"
  ver="${ver#Python }"
  _vm_prompt_section "$VM_PROMPT_PYTHON_COLOR" "$VM_PROMPT_PYTHON_PREFIX" "$VM_PROMPT_PYTHON_SUFFIX" "$VM_PROMPT_PYTHON_SYMBOL" "$ver"
}

_vm_prompt_node() {
  [[ "$VM_PROMPT_NODE_SHOW" == true ]] || return
  _vm_prompt_has_marker package.json .node-version .nvmrc || return
  _vm_prompt_tool_version node node --version || return
  local ver="$_vm_prompt_cached_version"
  ver="${ver#v}"
  _vm_prompt_section "$VM_PROMPT_NODE_COLOR" "$VM_PROMPT_NODE_PREFIX" "$VM_PROMPT_NODE_SUFFIX" "$VM_PROMPT_NODE_SYMBOL" "$ver"
}

_vm_prompt_golang() {
  [[ "$VM_PROMPT_GOLANG_SHOW" == true ]] || return
  _vm_prompt_has_marker go.mod Gopkg.toml Gopkg.lock glide.yaml || return
  _vm_prompt_tool_version go go version || return
  local ver="$_vm_prompt_cached_version"
  ver="${ver#go version go}"
  ver="${ver%% *}"
  _vm_prompt_section "$VM_PROMPT_GOLANG_COLOR" "$VM_PROMPT_GOLANG_PREFIX" "$VM_PROMPT_GOLANG_SUFFIX" "$VM_PROMPT_GOLANG_SYMBOL" "$ver"
}

_vm_prompt_rust() {
  [[ "$VM_PROMPT_RUST_SHOW" == true ]] || return
  _vm_prompt_has_marker Cargo.toml || return
  _vm_prompt_tool_version rustc rustc --version || return
  local ver="$_vm_prompt_cached_version"
  ver="${ver#rustc }"
  ver="${ver%% *}"
  _vm_prompt_section "$VM_PROMPT_RUST_COLOR" "$VM_PROMPT_RUST_PREFIX" "$VM_PROMPT_RUST_SUFFIX" "$VM_PROMPT_RUST_SYMBOL" "$ver"
}

_vm_prompt_exec_time() {
  [[ "$VM_PROMPT_EXEC_TIME_SHOW" == true ]] || return
  (( _vm_prompt_exec_elapsed >= VM_PROMPT_EXEC_TIME_ELAPSED )) || return
  local t=$_vm_prompt_exec_elapsed s
  if (( t < 60 )); then
    s=$(printf '%.0fs' "$t")
  elif (( t < 3600 )); then
    s=$(printf '%dm%ds' $((t/60)) $((t%60)))
  else
    s=$(printf '%dh%dm%ds' $((t/3600)) $(((t%3600)/60)) $((t%60)))
  fi
  _vm_prompt_section "$VM_PROMPT_EXEC_TIME_COLOR" "$VM_PROMPT_EXEC_TIME_PREFIX" "$VM_PROMPT_EXEC_TIME_SUFFIX" "" "$s"
}

_vm_prompt_jobs() {
  [[ "$VM_PROMPT_JOBS_SHOW" == true ]] || return
  local n=${#jobstates}
  (( n > 0 )) || return
  local sym="$VM_PROMPT_JOBS_SYMBOL"
  (( n > 1 )) && sym+="$n"
  _vm_prompt_section "$VM_PROMPT_JOBS_COLOR" "$VM_PROMPT_JOBS_PREFIX" "$VM_PROMPT_JOBS_SUFFIX" "$sym" ""
}

_vm_prompt_exit_code() {
  [[ "$VM_PROMPT_EXIT_CODE_SHOW" == true ]] || return
  (( _vm_prompt_exit == 0 )) && return
  _vm_prompt_section "$VM_PROMPT_EXIT_CODE_COLOR" "$VM_PROMPT_EXIT_CODE_PREFIX" "$VM_PROMPT_EXIT_CODE_SUFFIX" "$VM_PROMPT_EXIT_CODE_SYMBOL" "$_vm_prompt_exit"
}

_vm_prompt_char() {
  local color="$VM_PROMPT_CHAR_COLOR_SUCCESS" symbol="$VM_PROMPT_CHAR_SYMBOL"
  (( _vm_prompt_exit == 0 )) || color="$VM_PROMPT_CHAR_COLOR_FAILURE"
  [[ "$UID" == 0 ]] && symbol="$VM_PROMPT_CHAR_SYMBOL_ROOT"
  _vm_prompt_section "$color" "$VM_PROMPT_CHAR_PREFIX" "$VM_PROMPT_CHAR_SUFFIX" "$symbol" ""
}

# ------------------------------------------------------------------------------
# Hooks
# ------------------------------------------------------------------------------
_vm_prompt_preexec() {
  _vm_prompt_exec_start=$EPOCHREALTIME
}

_vm_prompt_precmd() {
  _vm_prompt_exit=$?
  if (( _vm_prompt_exec_start > 0 )); then
    _vm_prompt_exec_elapsed=$(( EPOCHREALTIME - _vm_prompt_exec_start ))
    _vm_prompt_exec_start=0
  else
    _vm_prompt_exec_elapsed=0
  fi
  _vm_prompt_render
  PROMPT="$_vm_prompt_output"
  PS2="%{%B%F{yellow}%}%_ %{%b%f%}${VM_PROMPT_CHAR_SYMBOL}"
}

_vm_prompt_render() {
  _vm_prompt_output=""
  _vm_prompt_opened="$VM_PROMPT_FIRST_PREFIX_SHOW"
  if [[ "$PWD" != "$_vm_prompt_git_root_cache_dir" ]]; then
    _vm_prompt_git_root_cache_dir="$PWD"
    _vm_prompt_git_root=$(command git rev-parse --show-toplevel 2>/dev/null) || _vm_prompt_git_root=""
  fi

  [[ "$VM_PROMPT_ADD_NEWLINE" == true ]] && _vm_prompt_output+=$'\n'

  _vm_prompt_user
  _vm_prompt_dir
  _vm_prompt_host
  _vm_prompt_git
  _vm_prompt_python
  _vm_prompt_node
  _vm_prompt_golang
  _vm_prompt_rust
  _vm_prompt_venv
  _vm_prompt_exec_time
  _vm_prompt_jobs
  _vm_prompt_exit_code
  _vm_prompt_output+=$'\n'
  _vm_prompt_char
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _vm_prompt_preexec
add-zsh-hook precmd _vm_prompt_precmd

PROMPT=''
RPROMPT=''
PS2="%{%B%F{yellow}%}%_ %{%b%f%}${VM_PROMPT_CHAR_SYMBOL}"
