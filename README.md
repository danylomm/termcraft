# Termcraft

Automated setup for a modern, powerful terminal environment with zsh, oh-my-zsh, powerlevel10k, and essential CLI tools. Works on Linux and macOS.

## Features

### Core Shell Setup
- **Zsh** - Modern shell with powerful features
- **Oh-My-Zsh** - Framework for managing zsh configuration
- **Powerlevel10k** - Beautiful and fast zsh theme

### Zsh Plugins
- **zsh-autosuggestions** - Fish-like autosuggestions
- **fast-syntax-highlighting** - Real-time syntax highlighting
- **zsh-completions** - Additional completion definitions
- **fzf-tab** - Replace zsh's default completion with fzf
- **git** - Git aliases and functions
- **sudo** - Easily prefix commands with sudo (press ESC twice)
- **extract** - Universal archive extractor
- **copypath** / **copyfile** - Copy file paths and contents
- **colored-man-pages** - Colorized man pages
- **z** - Jump to frequently used directories (only loaded as a fallback when zoxide isn't installed)

### fzf Keybindings
- `Ctrl-R` - Fuzzy search command history
- `Ctrl-T` - Fuzzy pick a file
- `Alt-C` - Fuzzy cd into a directory

### Python Tools
- **uv** - Extremely fast Python package manager (installs Python CLI tools)
- **nvitop** - Interactive NVIDIA GPU monitor (installed via uv)

### Modern CLI Tools
- **btop** - System monitor (better htop)
- **ripgrep (rg)** - Fast file search
- **eza** - Better ls with git status (replaces `ls`, see aliases below)
- **fd** - Better find, respects .gitignore
- **bat** - Better cat with syntax highlighting
- **zoxide** - Smart cd that learns your habits (`z foo` to jump, `zi` to pick with fzf)
- **dust** - Visual disk usage
- **delta** - Beautiful git diffs (configured as git's pager by the install script)
- **sd** - Simpler sed replacement
- **xh** - Better curl for APIs
- **tldr** - Quick command cheat sheets
- **procs** - Better ps
- **yazi** - Terminal file manager
- **glow** - Markdown renderer
- **lazygit** - Terminal UI for git
- **macmon** - Apple Silicon CPU/GPU/power monitor, no sudo needed (Apple Silicon Macs only)

### Custom Aliases & Functions
- `view` - Quick image viewer using feh
- `als` - Interactive alias browser with fzf
- `termcraft update` / `termcraft reload` - Pull the latest termcraft and reload the shell, or just reload (see [Updating](#updating))
- `tips` / `tip` - Cheat sheet for every termcraft tool, plus a random tip in each new terminal (see [Learning the Tools](#learning-the-tools))
- `ls` / `ll` / `la` / `lt` - eza listing, long + git status, long incl. hidden, 2-level tree (when eza is installed)
- `fd` / `bat` - Aliases for `fdfind` / `batcat` (Debian/Ubuntu binary names)
- `find` - Runs `fd` (when fd is installed); use `command find` or `\find` for the original

### Shell Behavior
- **Locale fallback** - Uses `C.UTF-8` when the configured locale (default `en_US.UTF-8`) isn't generated, e.g. on fresh Ubuntu/DGX installs
- **Fast prompt** - Powerlevel10k instant prompt, git untracked-file check disabled for large repos
- **No auto-correction** - zsh's "did you mean" prompts are off

## Recommended Terminal

This setup works with any modern terminal emulator. That said, I personally recommend [Ghostty](https://ghostty.org/) - a fast, feature-rich, and cross-platform terminal that I used while creating this config. It handles true colors, ligatures, and GPU acceleration beautifully out of the box.

## Quick Start

```bash
git clone git@github.com:danylomm/termcraft.git
cd termcraft
./install.sh
```

After installation:
1. Restart your terminal (or run `exec zsh`)
2. If first time using Powerlevel10k, run `p10k configure` to customize your prompt
3. Enjoy your new terminal!

### Updating

```bash
termcraft update
```

This pulls the latest termcraft from git, lists the new commits and reloads your shell, so the changes apply right away. More details:
- It only fast-forwards. If the machine has local commits that aren't on the remote, it stops and changes nothing, so you can merge or rebase yourself.
- If `install.sh` or the plugin list changed, it tells you to run `./install.sh` to install the new tools. It doesn't run the installer for you, because the installer asks for sudo.
- It won't reload a shell that has background jobs running, since reloading would orphan them.

`termcraft reload` reloads the shell without pulling, for example after you edit `~/.zshrc.local`.

Each shell keeps the config it started with. So `termcraft update` reloads only the shell you ran it in. When the termcraft `.zshrc`, `.p10k.zsh` or `~/.zshrc.local` changes after a shell started, that shell prints `termcraft config changed since this shell started · run: termcraft reload` once, before its next prompt.

On a machine whose termcraft predates this command, update once by hand: run `git pull` in the termcraft folder, then `exec zsh`.

## What the Install Script Does

1. **Checks prerequisites** - Ensures git and curl are installed
2. **Installs zsh** - If not already present
3. **Sets zsh as default shell** - Changes your default shell
4. **Installs oh-my-zsh** - Framework for zsh configuration
5. **Installs powerlevel10k** - Beautiful theme
6. **Installs external plugins** - All custom zsh plugins
7. **Installs fzf** - Fuzzy finder for command line
8. **Installs uv** - Fast Python package manager
9. **Installs modern CLI tools** - All the productivity tools
10. **Installs Python CLI tools** - nvitop and other tools via uv
11. **Configures delta** - Sets delta as git's pager (skipped if you already have a pager configured)
12. **Symlinks dotfiles** - Links .zshrc and .p10k.zsh to your home directory
13. **Verifies terminal colors** - Ensures 256 color support

## Installation Details

### Idempotent
The script can be run multiple times safely. It checks for existing installations and skips them.

### Backup
If you have existing `.zshrc` or `.p10k.zsh` files, they will be backed up with a `.backup` extension.

### Package Managers
The script automatically detects and uses your system's package manager:
- apt-get (Debian/Ubuntu)
- dnf (Fedora)
- yum (RHEL/CentOS)
- pacman (Arch)
- brew (macOS)

## File Structure

```
termcraft/
├── README.md              # This file
├── install.sh             # Main installation script
├── dotfiles/
│   ├── .zshrc            # Zsh configuration
│   └── .p10k.zsh         # Powerlevel10k theme config
└── scripts/
    ├── plugin-urls.sh    # Plugin repository URLs
    └── tips.txt          # Cheat sheet behind the `tips` and `tip` commands
```

## Learning the Tools

termcraft installs a lot of tools. Two commands help you learn them by using them.

### `tips`: searchable cheat sheet

```bash
tips              # browse every tip
tips disk         # start with a search
tips find folder
```

Type what you want to do, not the tool's name: "replace" finds `sd`, "disk" finds `dust`, "kill" finds the fzf process picker. Press **Enter** and the command lands on your prompt, ready to edit. Words in CAPS (`NAME`, `FILE`, `URL`, ...) are placeholders to replace before you run it. For keyboard shortcuts (like `Alt-C` or the lazygit keys), Enter prints the keys to press instead.

### Random tip in each new terminal

Every new terminal starts with one random tip above the prompt:

```
tip zoxide jump to a folder you've visited before: z NAME · more: tips
```

Run `tip` to see another one at any time. The startup tip only appears in a real terminal. Commands like `zsh -i -c ...`, which editors use to read your environment, stay silent.

**Turning it off:**

- **On every machine that uses your termcraft repo:** set the value in the settings line at the top of `dotfiles/.zshrc`:
  ```bash
  : ${TERMCRAFT_STARTUP_TIP:=false}
  ```
- **On one machine only:** add this line to `~/.zshenv` (create the file if it doesn't exist):
  ```bash
  export TERMCRAFT_STARTUP_TIP=false
  ```

`~/.zshrc.local` doesn't work for this setting. It loads at the end of `.zshrc`, after the tip has already printed. The tip has to print before Powerlevel10k's instant prompt, because that's the only place where startup output doesn't trigger p10k's "console output during zsh initialization" warning.

### Adding your own tips

Add a line to `scripts/tips.txt`:

```
tool      | what you want to do (under 45 characters)  | command
```

Only the first two ` | ` separate the columns, so the command itself can contain pipes. Start the command with `key:` if it's a keystroke rather than something to run. Changes show up right away: there's nothing to reload.

## Customization

### Adding More Plugins

1. Edit `scripts/plugin-urls.sh` and append your plugin to both arrays, at the same position:
   ```bash
   PLUGIN_NAMES=( ... "plugin-name" )
   PLUGIN_URLS=( ... "https://github.com/user/plugin-repo" )
   ```

2. Edit `dotfiles/.zshrc` and add the plugin name to the `plugins` array

3. Run `./install.sh` again to install the new plugin

### Modifying .zshrc

Edit `dotfiles/.zshrc` to add your own:
- Aliases
- Functions
- Environment variables
- Path modifications

After making changes, either:
- Run `./install.sh` again (will symlink the updated file)
- Or reload your shell: `termcraft reload`

### Customizing Powerlevel10k

Run the configuration wizard anytime:
```bash
p10k configure
```

This will update your `~/.p10k.zsh` file. To save these changes to the repo:
```bash
cp ~/.p10k.zsh /path/to/termcraft/dotfiles/.p10k.zsh
```

## Machine-Specific Configurations

This repository contains **only portable configurations**. For machine-specific settings (GPU configs, laptop-specific tweaks, etc.), add them to:
- `~/.zshrc.local` - Sourced automatically if it exists
- `~/.zshenv` - For termcraft settings that are needed before the prompt starts, like `TERMCRAFT_STARTUP_TIP` (see [Learning the Tools](#learning-the-tools))
- Or append to your local `~/.zshrc` after symlinking

Example `~/.zshrc.local`:
```bash
# Add this line to the end of dotfiles/.zshrc first:
# [[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

# Machine-specific GPU settings
export __NV_PRIME_RENDER_OFFLOAD=0
alias chrome="__GLX_VENDOR_LIBRARY_NAME=mesa /opt/google/chrome/chrome"

# Machine-specific secrets
export MY_SECRET_KEY="..."
```

## Troubleshooting

### Zsh not set as default
Run manually:
```bash
chsh -s $(which zsh)
```
Then restart your terminal.

### Colors not working
Add to your terminal emulator settings or `~/.zshrc.local`:
```bash
export TERM=xterm-256color
```

### Plugins not loading
Ensure the plugin is:
1. Installed in `~/.oh-my-zsh/custom/plugins/`
2. Listed in the `plugins=()` array in `.zshrc`
3. Reload with `source ~/.zshrc`

### fdfind vs fd
On Debian/Ubuntu systems, `fd` is installed as `fdfind` to avoid conflicts. The .zshrc automatically creates an alias for this.

## Tested Platforms

This repository has been tested and verified on:
- Ubuntu 24.04 LTS (ARM64)
- Fedora 43 (x86_64)
- macOS 15 Sequoia (ARM64/Apple Silicon)

It should work on other Linux distributions and macOS versions, but these are the platforms where it's been thoroughly tested.

## Requirements

- Git
- Curl
- Internet connection
- Unix-like OS (Linux, macOS, WSL)

## License

Free to use and modify for your own setup.

## Contributing

This is a personal dotfiles repository, but feel free to fork and adapt for your needs!
