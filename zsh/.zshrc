# load my aliases and common stuff
if [ -f ~/.profile ]; then
  source ~/.profile
fi

# ==============================================================================
# Private Configurations (Keep out of version control / Git)
# ==============================================================================

# my private stuff (not sync into git)
if [ -f ~/.localrc ]; then
  source ~/.localrc
fi

# ==============================================================================
# History Configurations
# ==============================================================================
HISTFILE=$HOME/.zsh_history
HISTSIZE=50000
SAVEHIST=50000

# Share history across tabs and clean up duplicates
setopt append_history
setopt share_history
setopt hist_ignore_all_dups
setopt hist_ignore_space

# fuzzy finder init
# NOTE: fzf keybindings (Ctrl+R, Ctrl+T, Alt+C) are (re)loaded via the
# zvm_after_init hook at the bottom of this file, because zsh-vi-mode resets
# keybindings on init and would otherwise clobber them.
source <(fzf --zsh)


# https://github.com/starship/starship/issues/3418#issuecomment-1711630970
if [[ "${widgets[zle-keymap-select]#user:}" == "starship_zle-keymap-select" || \
      "${widgets[zle-keymap-select]#user:}" == "starship_zle-keymap-select-wrapped" ]]; then
    zle -N zle-keymap-select "";
fi

eval "$(starship init zsh)"


### Added by Zinit's installer
if [[ ! -f $HOME/.local/share/zinit/zinit.git/zinit.zsh ]]; then
    print -P "%F{33} %F{220}Installing %F{33}ZDHARMA-CONTINUUM%F{220} Initiative Plugin Manager (%F{33}zdharma-continuum/zinit%F{220})…%f"
    command mkdir -p "$HOME/.local/share/zinit" && command chmod g-rwX "$HOME/.local/share/zinit"
    command git clone https://github.com/zdharma-continuum/zinit "$HOME/.local/share/zinit/zinit.git" && \
        print -P "%F{33} %F{34}Installation successful.%f%b" || \
        print -P "%F{160} The clone has failed.%f%b"
fi

source "$HOME/.local/share/zinit/zinit.git/zinit.zsh"
autoload -Uz _zinit
(( ${+_comps} )) && _comps[zinit]=_zinit
### End of Zinit's installer chunk
#

# ==============================================================================
# Completion System Initialization (Required for Tab & fzf-tab to work!)
# ==============================================================================
# Rebuild ~/.zcompdump at most once a day; otherwise trust it (-C) — saves ~300ms per shell
autoload -Uz compinit
_stale_dump=(~/.zcompdump(N.mh+24))
if (( ${#_stale_dump} )) || [[ ! -f ~/.zcompdump ]]; then compinit; else compinit -C; fi
unset _stale_dump
zstyle ':completion:*' menu select # Fallback visual menu if fzf-tab isn't loaded


# Two regular plugins loaded without investigating.
zinit light zsh-users/zsh-autosuggestions
zinit light zdharma-continuum/fast-syntax-highlighting
zinit light Aloxaf/fzf-tab

zinit ice depth=1
zinit light jeffreytse/zsh-vi-mode

# zsh-vi-mode resets keybindings during init, clobbering fzf's Ctrl+R.
# Re-source fzf's keybindings after vi-mode finishes initializing.
function zvm_after_init() {
  source <(fzf --zsh)

  # Keep arrow-key history local while Ctrl+R searches shared history.
  autoload -Uz add-zle-hook-widget
  _local_history() {
    zle set-local-history -n 1
  }
  add-zle-hook-widget line-init _local_history
}

eval "$(zoxide init zsh --cmd cd)"

# add very good fzf search when hitting tab after cd  
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls -1 --color=always $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls -1 --color=always $realpath'

z() {
  if (( $# == 0 )); then
    __zoxide_zi
  else
    __zoxide_z "$@"
  fi
}

# Gemini CLI via local HTTP proxy
gemini() {
  env HTTP_PROXY=http://localhost:3456 \
      HTTPS_PROXY=http://localhost:3456 \
      NO_PROXY=localhost,127.0.0.1,::1 \
      NODE_USE_ENV_PROXY=1 \
      GEMINI_MODEL=gemini-3.8-flash \
      /opt/homebrew/bin/gemini "$@"
}
export OLLAMA_HOST=http://127.0.0.1:2222

# opencode
export PATH=$HOME/.opencode/bin:$PATH

# kilo
export PATH=$HOME/.kilo/bin:$PATH

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

