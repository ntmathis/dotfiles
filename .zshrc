# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
#
# Only with a real tty. The instant prompt restores p10k's saved option state and
# starts gitstatus, both of which need zle and a controlling terminal; under a
# no-tty shell such as `zsh -i -c` they print "can't change option: monitor" and
# "gitstatus failed to initialize". Real terminals are unaffected.
if [[ -t 0 && -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

export ZSH="$HOME/.oh-my-zsh"
export ZSH_CUSTOM="$ZSH/custom"

plugins=(
  zsh-autosuggestions
  zsh-syntax-highlighting
)

# Everything from here to the end of the file except PATH setup is interactive-
# only: oh-my-zsh, p10k, fzf, keybindings, aliases and helpers. Agent shells run
# `zsh -c` non-interactively and should stay fast and silent, so they skip it.
# Keep PATH changes (below) outside the guard: non-interactive shells need them.
if [[ -o interactive ]]; then

# gitstatus starts a daemon and hooks zle, so it cannot initialize without a
# controlling tty: under a no-tty shell such as `zsh -i -c` it prints "gitstatus
# failed to initialize", and p10k's `setopt monitor` fails for the same reason.
# Disable gitstatus only for those shells; real terminals keep the prompt's git
# info. This has to be set before the p10k theme is sourced, because p10k reads
# the flag into _POWERLEVEL9K_DISABLE_GITSTATUS as it loads.
[[ -t 0 ]] || POWERLEVEL9K_DISABLE_GITSTATUS=true

source $ZSH/oh-my-zsh.sh

fi

# path
# PATH setup: Homebrew, ~/.local/bin, nvm, bun.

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

if [[ -o interactive ]]; then

# bun
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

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
alias img-ansi='chafa -f symbols --scale 1.0'
alias {img-ansi,chafa-ansi,chafa-ios,img-ios}='chafa -f symbols --scale 1.0'

alias lg='lazygit'
alias list_ports='lsof -nP +c 15 | grep LISTEN'

# fzf setup: only with a real tty. Without one (e.g. `zsh -i -c`) fzf's zsh
# integration tries to restore zle options and prints "can't change option" noise.
[[ -t 0 ]] && source <(fzf --zsh)

# keys & history
# Up/Down search history for lines starting with the text left of the cursor.
# Bind both normal (^[[A) and application (^[OA) arrow sequences.
bindkey '^[[A' history-beginning-search-backward; bindkey '^[OA' history-beginning-search-backward
bindkey '^[[B' history-beginning-search-forward;  bindkey '^[OB' history-beginning-search-forward

# Force steady block cursor (overrides oh-my-zsh and Ghostty shell integration).
# Keep zle-line-init a plain widget, not add-zle-hook-widget: Ghostty wraps a
# plain widget and runs it last (block wins), but appends itself after
# add-zle-hook-widget hooks (its bar cursor wins).
_fix_cursor() { echo -ne '\e[2 q'; }
precmd_functions+=(_fix_cursor)
zle-line-init() { _fix_cursor; }
zle -N zle-line-init

# git
# Add a git checkout fallback between main and master: when the requested
# default branch does not exist locally, try the other common name.
git() {
  if [[ $1 == "checkout" && $# -eq 2 && ( $2 == "main" || $2 == "master" ) ]]; then
    # Attempt checkout of the requested branch, hiding errors for now
    if command git checkout "$2" 2>/dev/null; then
      return 0
    else
      # Checkout failed - see if the branch actually exists
      if command git rev-parse --verify --quiet "$2" >/dev/null 2>&1; then
        # Branch exists, so failure was due to something else (e.g., local changes)
        # Re-run checkout without suppressing output to show the real error
        command git checkout "$2"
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
        command git checkout "$other"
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

# Powerlevel10k.
source $ZSH_CUSTOM/themes/powerlevel10k/powerlevel10k.zsh-theme
# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet
RPROMPT=''

fi  # [[ -o interactive ]]

# Machine-local overrides and secrets (never exported).
# Sourced for every shell: .zshrc.local sets secrets that agent shells need too.
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
