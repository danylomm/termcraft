# termcraft settings. To change one on a single machine only, export it from ~/.zshenv instead
# (zsh reads ~/.zshenv before this file; ~/.zshrc.local loads too late for settings used at startup).
: ${TERMCRAFT_STARTUP_TIP:=true}   # random tip in each new terminal; false to turn off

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

# Cheat sheet for the termcraft tools (scripts/tips.txt):
#   tips   browse all tips; `tips disk` starts with a search. Enter puts the command on your prompt
#          so you can replace the CAPS placeholders and run it.
#   tip    print one random tip. Also runs in each new terminal unless TERMCRAFT_STARTUP_TIP=false.
# This sits above the p10k instant prompt block on purpose: that's the only place p10k lets startup
# code print without its "console output during zsh initialization" warning.
TERMCRAFT_DIR="${${(%):-%x}:A:h:h}"   # the termcraft repo, found through the ~/.zshrc symlink
TERMCRAFT_TIPS="$TERMCRAFT_DIR/scripts/tips.txt"

# Parse tips.txt ("tool | description | command") into "command<TAB>tool<TAB>description" rows
_termcraft_tips_rows() {
  awk '
    /^[[:space:]]*(#|$)/ { next }
    match($0, / +\| +/) {
      tool = substr($0, 1, RSTART - 1); rest = substr($0, RSTART + RLENGTH)
      if (!match(rest, / +\| +/)) next
      desc = substr(rest, 1, RSTART - 1); cmd = substr(rest, RSTART + RLENGTH)
      printf "%s\t%s\t%s\n", cmd, tool, desc
    }' "$TERMCRAFT_TIPS"
}

tips() {
  [[ -r $TERMCRAFT_TIPS ]] || { echo "tips: can't read $TERMCRAFT_TIPS" >&2; return 1; }
  local sel cmd
  # Rows become "command<TAB>aligned display"; fzf shows the display and we take the command back
  sel=$(_termcraft_tips_rows | awk -F'\t' '{ printf "%s\t%-10s %-44s  %s\n", $1, $2, $3, $1 }' |
    fzf --delimiter='\t' --with-nth=2 --query="$*" --height=60% --reverse \
        --header='Enter: put the command on your prompt (replace CAPS placeholders) · Esc: close' \
        --preview='printf "%s\n" {1}' --preview-window='down,1,wrap') || return 0
  cmd=${sel%%$'\t'*}
  if [[ $cmd == key:* ]]; then
    print -r -- "${cmd#key: }"   # a keystroke, nothing to insert
  else
    print -rz -- "$cmd"
  fi
}

tip() {
  [[ -r $TERMCRAFT_TIPS ]] || return 1
  local -a rows=(${(f)"$(_termcraft_tips_rows)"})
  (( $#rows )) || return 1
  local -a f=("${(@ps:\t:)rows[RANDOM % $#rows + 1]}")   # command, tool, description
  # Raw escape codes, not print -P: with prompt_subst on, backticks in a tip would be executed
  print -r -- $'\e[2m'tip$'\e[0m' $'\e[36m'"$f[2]"$'\e[0m' "$f[3]:" \
    $'\e[1m'"${f[1]#key: }"$'\e[0m' $'\e[2m'"· more: tips"$'\e[0m'
}

# Startup tip: only in a real terminal, never for `zsh -i -c ...` (editors run that to read your env)
if [[ $TERMCRAFT_STARTUP_TIP != (false|0|no|off) && -t 1 && -z $ZSH_EXECUTION_STRING ]]; then
  tip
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
# The same goes for mouse tracking (stray "35;80;12M" text when the mouse
# moves), focus reporting (stray ^[[I / ^[[O), color scheme reports (2031) and
# the alternate screen, which would leave the prompt without scrollback.
# Bracketed paste (2004) is left alone because zsh manages it itself.
#
# Kitty modes are a stack, one per screen, and apps may push several entries, so
# \e[<99u empties it on the current screen and again on the main screen. \e7
# (save cursor) goes before \e[?1049l because 1049l also restores the cursor:
# on the main screen that puts it back where it was.
_TERM_MODES_OFF=$'\e[<99u\e7\e[?1049l\e[<99u\e[>4m\e[?1000l\e[?1002l\e[?1003l\e[?1005l\e[?1006l\e[?1015l\e[?1004l\e[?2031l\e[0m'
alias fixkeys='printf "%s" "$_TERM_MODES_OFF" > "$TTY"'
# Turn all of these off before every prompt. The trailing SGR reset covers
# terminals that misread \e[>4m as "underline on".
_reset_extended_keys() { [[ -w "$TTY" ]] && printf '%s' "$_TERM_MODES_OFF" > "$TTY" }
precmd_functions+=(_reset_extended_keys)
# If a mouse report still reaches the line editor (a mode turned on while the
# prompt is up), swallow the whole report and turn tracking off.
_swallow_mouse_report() {
  local c n=0
  while (( n++ < 32 )) && read -k 1 -t 0.05 c && [[ $c != [Mm] ]]; do :; done
  _reset_extended_keys
}
zle -N _swallow_mouse_report
bindkey '^[[<' _swallow_mouse_report
_swallow_focus_event() { _reset_extended_keys }
zle -N _swallow_focus_event
bindkey '^[[I' _swallow_focus_event
bindkey '^[[O' _swallow_focus_event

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
# `tips` and `tip` (the termcraft cheat sheet) are defined near the top of this file

# termcraft update: pull the latest termcraft and reload the shell. termcraft reload: just reload.
termcraft() {
  case $1 in
    update)
      local old new
      old=$(git -C "$TERMCRAFT_DIR" rev-parse HEAD) || return 1
      if ! git -C "$TERMCRAFT_DIR" pull --ff-only --quiet; then
        echo "termcraft: git pull failed in ${(D)TERMCRAFT_DIR}, nothing was changed or reloaded" >&2
        return 1
      fi
      new=$(git -C "$TERMCRAFT_DIR" rev-parse HEAD)
      if [[ $old == $new ]]; then
        echo "termcraft is already up to date"
        return 0
      fi
      echo "termcraft updated:"
      git -C "$TERMCRAFT_DIR" log --oneline --no-decorate "$old..$new" | sed 's/^/  /'
      # New tools or plugins only arrive through install.sh; it asks for sudo, so suggest rather than run it
      if ! git -C "$TERMCRAFT_DIR" diff --quiet "$old" "$new" -- install.sh scripts/plugin-urls.sh; then
        echo "install.sh or the plugin list changed: run ${(D)TERMCRAFT_DIR}/install.sh to install anything new"
      fi
      termcraft reload
      ;;
    reload)
      # exec replaces this shell, which would orphan background jobs
      zmodload zsh/parameter 2>/dev/null
      if (( ${#jobstates} )); then
        echo "termcraft: this shell has background jobs (see: jobs). Finish them, then run: termcraft reload" >&2
        return 1
      fi
      [[ -o login ]] && exec zsh -l
      exec zsh
      ;;
    *)
      echo "usage: termcraft update   pull the latest termcraft and reload the shell"
      echo "       termcraft reload   reload the shell, e.g. after editing ~/.zshrc.local"
      [[ -z $1 || $1 == help ]]
      ;;
  esac
}

# Stale config notice: a shell keeps the config it started with, so a git pull, merge or edit
# doesn't reach shells that are already open. When a config file changes after this shell
# started, say so once before the next prompt.
if zmodload -F zsh/stat b:zstat 2>/dev/null; then
  _termcraft_config_files=("$TERMCRAFT_DIR/dotfiles/.zshrc" "$TERMCRAFT_DIR/dotfiles/.p10k.zsh" ~/.zshrc.local)
  _termcraft_config_stamp() {   # sets REPLY to the files' modification times
    local f; local -a m s
    for f in $_termcraft_config_files; do
      m=(); zstat -A m +mtime -- "$f" 2>/dev/null; s+=("${m[1]:--}")
    done
    REPLY=${(j: :)s}
  }
  _termcraft_config_stamp
  _termcraft_config_loaded=$REPLY _termcraft_config_noticed=$REPLY
  _termcraft_check_config() {
    local REPLY; _termcraft_config_stamp
    [[ $REPLY == $_termcraft_config_loaded || $REPLY == $_termcraft_config_noticed ]] && return
    _termcraft_config_noticed=$REPLY
    printf '\e[2mtermcraft\e[0m config changed since this shell started \e[2m·\e[0m run: \e[1mtermcraft reload\e[0m\n'
  }
  precmd_functions+=(_termcraft_check_config)
fi

# Modern CLI tool aliases (Ubuntu uses different binary names)
command -v fdfind >/dev/null 2>&1 && alias fd='fdfind'
command -v batcat >/dev/null 2>&1 && alias bat='batcat'

# fd as find (interactive shells only; scripts keep real find). Use `command find` or `\find` for GNU/BSD find
command -v fd >/dev/null 2>&1 && alias find='fd'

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
