# Fix for Ghostty and other terminals - ensure 256 color support
export TERM=xterm-256color

# PATH configuration
# Homebrew (macOS) - puts newer bash and other tools first
[[ -d "/opt/homebrew/bin" ]] && export PATH="/opt/homebrew/bin:$PATH"
# UV tools and other user binaries
[[ -d "$HOME/.local/bin" ]] && export PATH="$HOME/.local/bin:$PATH"
# fzf from git install (takes precedence over system fzf)
[[ -d "$HOME/.fzf/bin" ]] && export PATH="$HOME/.fzf/bin:$PATH"

# Locale - fall back to C.UTF-8 when the configured locale isn't generated (e.g. fresh Ubuntu/DGX)
if [[ "$OSTYPE" == linux* ]]; then
  _want_locale="${(L)${LANG:-en_US.UTF-8}//-/}"
  locale -a 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr -d '-' | grep -qxF "$_want_locale" \
    || export LANG=C.UTF-8 LC_ALL=C.UTF-8
  unset _want_locale
fi

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="powerlevel10k/powerlevel10k"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
	git
	zsh-autosuggestions
	sudo
	fast-syntax-highlighting
	zsh-completions
	fzf-tab
	extract
	copypath
	copyfile
	colored-man-pages
)
# Fall back to oh-my-zsh's z plugin when zoxide isn't installed (zoxide is initialized below)
command -v zoxide >/dev/null 2>&1 || plugins=(z $plugins)

source $ZSH/oh-my-zsh.sh

# fzf keybindings/completion if present
[ -f "$HOME/.fzf.zsh" ] && source "$HOME/.fzf.zsh"

# Extended-key safety net: apps that enable the kitty keyboard protocol or
# modifyOtherKeys can leave them on after a crash or dropped SSH session.
bindkey '^[[117;5u'    backward-kill-line   # Ctrl+U
bindkey '^[[27;5;117~' backward-kill-line
bindkey '^[[119;5u'    backward-kill-word   # Ctrl+W
bindkey '^[[27;5;119~' backward-kill-word
bindkey '^[[127;5u'    backward-kill-word   # Ctrl+Backspace
bindkey '^[[127;3u'    backward-kill-word   # Alt+Backspace
bindkey '^[[27;3;127~' backward-kill-word
alias fixkeys="printf '\e[<u\e[>4m'"
# Turn both modes off before every prompt. The trailing SGR reset covers
# terminals that misread \e[>4m as "underline on".
_reset_extended_keys() { [[ -w "$TTY" ]] && printf '\e[<u\e[>4m\e[0m' > "$TTY" }
precmd_functions+=(_reset_extended_keys)

# fzf-tab is already loaded via plugins=() above — no need to source again

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Aliases
alias view='feh'

# Interactive alias browser with fzf
fzf-alias() {
  local sel
  sel=$(alias | fzf --height 40% --reverse --preview 'echo {}' | cut -d= -f1)
  [[ -n "$sel" ]] && print -z "$sel"
}
alias als='fzf-alias'

# Modern CLI tool aliases (Ubuntu uses different binary names)
command -v fdfind >/dev/null 2>&1 && alias fd='fdfind'
command -v batcat >/dev/null 2>&1 && alias bat='batcat'

# eza as ls (overrides oh-my-zsh's ls/ll/la)
if command -v eza >/dev/null 2>&1; then
  alias ls='eza --group-directories-first'
  alias ll='eza -l --git --group-directories-first'
  alias la='eza -la --git --group-directories-first'
  alias lt='eza --tree --level=2 --group-directories-first'
fi

# zoxide smart cd: `z foo` jumps, `zi` picks interactively with fzf
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

# Source machine-specific configurations (if exists)
# Use this file for GPU configs, secrets, and other machine-specific settings
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
export PATH="$HOME/bin:$PATH"

[[ -d "$HOME/.pixi/bin" ]] && export PATH="$HOME/.pixi/bin:$PATH"
