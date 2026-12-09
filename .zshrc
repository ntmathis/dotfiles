export ZSH="$HOME/.oh-my-zsh"
export ZSH_CUSTOM="$ZSH/custom"

plugins=(
  zsh-autosuggestions
  zsh-syntax-highlighting
)

# No update check at startup (it costs ~40ms per shell); run `omz update` instead.
zstyle ':omz:update' mode disabled

# Skip oh-my-zsh's `ls` color probe (~75ms): ls is aliased to lsd below.
DISABLE_LS_COLORS=true

# Everything from here to the end of the file except PATH setup is interactive-
# only: oh-my-zsh, the prompt, fzf, keybindings, aliases and helpers. Agent shells run
# `zsh -c` non-interactively and should stay fast and silent, so they skip it.
# Keep PATH changes (below) outside the guard: non-interactive shells need them.
if [[ -o interactive ]]; then

source $ZSH/oh-my-zsh.sh

fi

# PATH setup: Homebrew, ~/.local/bin, nvm, bun.

# Keep PATH entries unique: .zshenv, .zprofile and `reload` all add some of the
# same dirs. On a repeat, zsh keeps the first occurrence.
typeset -U path

# Homebrew (Apple Silicon first, then Intel).
export PATH="/opt/homebrew/bin:$PATH"
export PATH="/usr/local/sbin:$PATH"
export PATH="/opt/homebrew/sbin:$PATH"
export PATH="$PATH:$HOME/.local/bin"

# NVM loads slowly (it is the single biggest cost in interactive startup), so we
# never source it eagerly. Instead:
#   1. put the default node's bin dir on PATH directly, so `node`, `npm`, `npx`,
#      `pi` and `paseo` work in every shell without nvm being loaded, and
#   2. define a `nvm` stub that sources nvm.sh on first call, then re-invokes
#      itself so the real `nvm` takes over for the rest of the session.
export NVM_DIR="$HOME/.nvm"

_nvm_default_node_bin() {
  local alias_file="$NVM_DIR/alias/default" version
  [[ -r $alias_file ]] || return 1
  version="$(<"$alias_file")"
  version="${version//[[:space:]]/}"
  [[ -n $version ]] || return 1

  # The alias may be a full version with or without a leading `v` (e.g.
  # `v22.23.1` or `22.23.1`), a bare major/ major.minor (`22`, `22.14`), or a
  # name like `lts/*` or `node`. Resolve each case against the installed dirs.
  local -a installed
  installed=( "$NVM_DIR"/versions/node/v*(N/on) )
  (( $#installed )) || return 1

  local match
  case "$version" in
    v*)
      # Numeric after the `v`: exact, then dotted-prefix (`v22` / `v22.14`).
      if [[ ${version#v} == [0-9]* ]]; then
        for match in "${installed[@]}"; do
          [[ ${match:t} == "$version" ]] && { print -r -- "$match/bin"; return 0 }
        done
        for match in ${(Oa)installed}; do
          [[ ${match:t} == "$version".* ]] && { print -r -- "$match/bin"; return 0 }
        done
      fi
      ;;
    [0-9]*)
      # Numeric alias: exact, then dotted-prefix (`22` -> v22.*), newest wins.
      for match in "${installed[@]}"; do
        [[ ${match:t} == "v$version" ]] && { print -r -- "$match/bin"; return 0 }
      done
      for match in ${(Oa)installed}; do
        [[ ${match:t} == "v$version".* ]] && { print -r -- "$match/bin"; return 0 }
      done
      ;;
  esac

  # Unresolvable alias (an LTS codename, or a version that is not installed):
  # fall back to the newest installed node so something is still on PATH.
  match=${(Oa)installed[1]}
  [[ -n $match ]] && { print -r -- "$match/bin"; return 0 }
  return 1
}

if _nvm_default_node_bin_dir=$(_nvm_default_node_bin); then
  case ":$PATH:" in
    *":$_nvm_default_node_bin_dir:"*) ;;
    *) export PATH="$_nvm_default_node_bin_dir:$PATH" ;;
  esac
fi
unset _nvm_default_node_bin_dir
unfunction _nvm_default_node_bin

# First call to `nvm` sources the real nvm, then re-runs the original command.
nvm() {
  unfunction nvm
  if [ -s "$NVM_DIR/nvm.sh" ]; then
    \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
    nvm "$@"
  else
    print -u2 "nvm: $NVM_DIR/nvm.sh not found"
    return 1
  fi
}

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

if [[ -o interactive ]]; then

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# aliases
# Modern CLI aliases and interactive shell tweaks.

alias reload='source ~/.zshrc'
alias '/clear'='clear'
alias cat='bat --paging never -p'
alias neofetch='fastfetch -c neofetch.jsonc'
alias helix='hx'

alias ls='lsd --group-dirs first'
alias l='lsd -l --group-dirs first'
alias la='lsd -a --group-dirs first'
alias lla='lsd -la --group-dirs first'
alias lt='lsd --tree --group-dirs first'

alias img='chafa --scale 1.0'
alias {img-ansi,chafa-ansi,chafa-ios,img-ios}='chafa -f symbols --scale 1.0'

alias lg='lazygit'
alias list_ports='lsof -nP +c 15 | grep LISTEN'

# fzf setup: only with a real tty. Without one (e.g. `zsh -i -c`) fzf's zsh
# integration tries to restore zle options and prints "can't change option" noise.
[[ -t 0 ]] && source <(fzf --zsh)

# keys & history
# Up/Down search history for lines starting with the text left of the cursor.
# The *-line-or-beginning-search widgets put the cursor at the end of the
# recalled line (history-beginning-search-* left it mid-line, so Left/Right
# edited from an odd spot) and keep the first press's prefix while you cycle.
# In a multi-line buffer they move between lines first.
# Bind both normal (^[[A) and application (^[OA) arrow sequences.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search;   bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search; bindkey '^[OB' down-line-or-beginning-search

# Force steady block cursor (overrides oh-my-zsh and Ghostty shell integration).
# Keep zle-line-init a plain widget, not add-zle-hook-widget: Ghostty wraps a
# plain widget and runs it last (block wins), but appends itself after
# add-zle-hook-widget hooks (its bar cursor wins).
_fix_cursor() { echo -ne '\e[2 q'; }
precmd_functions+=(_fix_cursor)
zle-line-init() { _fix_cursor; }
zle -N zle-line-init

# git
# Add a git checkout/switch fallback between main and master: when the requested
# default branch does not exist locally, try the other common name.
git() {
  if [[ ( $1 == "checkout" || $1 == "switch" ) && $# -eq 2 && ( $2 == "main" || $2 == "master" ) ]]; then
    # Attempt checkout of the requested branch, hiding errors for now
    if command git "$1" "$2" 2>/dev/null; then
      return 0
    else
      # Checkout failed - see if the branch actually exists
      if command git rev-parse --verify --quiet "$2" >/dev/null 2>&1; then
        # Branch exists, so failure was due to something else (e.g., local changes)
        # Re-run checkout without suppressing output to show the real error
        command git "$1" "$2"
        return $?
      else
        # Branch doesn't exist - try the other common default branch
        local other
        if [[ $2 == "main" ]]; then
          other="master"
        else
          other="main"
        fi
        echo "Branch '$2' not found, trying '$other'..."
        command git "$1" "$other"
        return $?
      fi
    fi
  else
    # For any other git command, just pass through
    command git "$@"
  fi
}

# tmux
# tmux helpers.
# https://tmux.info/docs/advanced

# tmuxa/tmux~a - attach to last used session (no arg), or a named session (with arg).
tmuxa() {
  if [ -n "$1" ]; then
    tmux attach-session -t "$1"
  else
    local last_session
    last_session=$(tmux list-sessions -F "#{session_created} #{session_name}" 2>/dev/null | sort -rn | head -1 | cut -d" " -f2)
    if [ -n "$last_session" ]; then
      tmux attach-session -t "$last_session"
    else
      tmux new-session -s src
    fi
  fi
}
alias tmux~a=tmuxa

# tmuxn/tmuxs - create a new tmux session with a given name and attach.
tmuxn() {
  if [ -n "$1" ]; then
    tmux new-session -s "$1"
  else
    tmux new-session
  fi
}
alias tmuxs=tmuxn

# plans (Rust CLI: ~/.cargo/bin/plans)
alias plansl='plans --list'
alias plansa='plans --status all'

# Prompt. Two lines, styled like the Powerlevel10k "lean" setup it replaces,
# without p10k's gitstatus daemon (whose startup raced with new Ghostty windows
# and sometimes left a plain prompt) or its instant prompt (which sometimes drew
# the prompt twice).
#   line 1: directory, git branch and state, background jobs, and the last
#           command's time when it took 3s or more
#   line 2: ❯, green after success and red after failure
# Git state is one `git status` per prompt; outside a repo it returns at once.
# Branch ⇣behind ⇡ahead ~conflicts +staged !unstaged ?untracked.
zmodload zsh/datetime
autoload -Uz add-zsh-hook
setopt prompt_subst

_prompt_git() {
  local out line branch oid
  local -i ahead=0 behind=0 staged=0 unstaged=0 untracked=0 conflicts=0
  out=$(command git status --porcelain=v2 --branch 2>/dev/null) || return
  for line in "${(@f)out}"; do
    case $line in
      ('# branch.head '*) branch=${line#\# branch.head } ;;
      ('# branch.oid '*)  oid=${line#\# branch.oid } ;;
      ('# branch.ab '*)   local -a ab=(${=${line#\# branch.ab }})
                          ahead=${ab[1]#+}; behind=${ab[2]#-} ;;
      ([12]' '*)          [[ ${line[3]} != . ]] && (( ++staged ))
                          [[ ${line[4]} != . ]] && (( ++unstaged )) ;;
      ('u '*)             (( ++conflicts )) ;;
      ('? '*)             (( ++untracked )) ;;
    esac
  done
  [[ $branch == '(detached)' ]] && branch="@${oid[1,8]}"
  local s=" %F{76}${branch//\%/%%}"
  (( behind ))    && s+=" ⇣$behind"
  (( ahead ))     && s+=" ⇡$ahead"
  (( conflicts )) && s+=" %F{196}~$conflicts"
  (( staged ))    && s+=" %F{178}+$staged"
  (( unstaged ))  && s+=" %F{178}!$unstaged"
  (( untracked )) && s+=" %F{76}?$untracked"
  print -rn -- "$s%f"
}

_prompt_preexec() { _prompt_start=$EPOCHREALTIME }

_prompt_precmd() {
  local took=''
  if [[ -n $_prompt_start ]]; then
    local -i t=$(( EPOCHREALTIME - _prompt_start ))
    unset _prompt_start
    if   (( t >= 3600 )); then took="$((t/3600))h $((t%3600/60))m $((t%60))s"
    elif (( t >= 60 ));   then took="$((t/60))m $((t%60))s"
    elif (( t >= 3 ));    then took="${t}s"
    fi
    [[ -n $took ]] && took=" %F{101}$took%f"
  fi
  _prompt_info="$(_prompt_git)%(1j. %F{70}✦%f.)$took"
}

add-zsh-hook preexec _prompt_preexec
add-zsh-hook precmd _prompt_precmd
PROMPT='%B%F{39}%~%f%b${_prompt_info}'$'\n''%(?.%F{76}.%F{196})❯%f '
RPROMPT=''

fi  # [[ -o interactive ]]

# Machine-local overrides and secrets (never exported).
# Sourced for every shell: .zshrc.local sets secrets that agent shells need too.
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
