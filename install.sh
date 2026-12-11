#!/usr/bin/env bash

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load plugin URLs
source "$SCRIPT_DIR/scripts/plugin-urls.sh"

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    local missing=()

    if ! command_exists git; then
        missing+=("git")
    fi

    if ! command_exists curl; then
        missing+=("curl")
    fi

    if [ ${#missing[@]} -gt 0 ]; then
        log_error "Missing required tools: ${missing[*]}"
        log_info "Please install them using your package manager"
        exit 1
    fi

    log_success "All prerequisites met"
}

# Install zsh
install_zsh() {
    if command_exists zsh; then
        log_success "Zsh already installed"
        return 0
    fi

    log_info "Installing zsh..."

    if command_exists apt-get; then
        sudo apt-get update && sudo apt-get install -y zsh
    elif command_exists dnf; then
        sudo dnf install -y zsh
    elif command_exists yum; then
        sudo yum install -y zsh
    elif command_exists pacman; then
        sudo pacman -S --noconfirm zsh
    elif command_exists brew; then
        brew install zsh
    else
        log_error "Unknown package manager. Please install zsh manually"
        exit 1
    fi

    log_success "Zsh installed"
}

# Set zsh as default shell
set_zsh_default() {
    if [ "$SHELL" = "$(which zsh)" ]; then
        log_success "Zsh is already the default shell"
        return 0
    fi

    log_info "Setting zsh as default shell..."

    local zsh_path
    zsh_path=$(which zsh)

    # Add zsh to /etc/shells if not present
    if ! grep -q "$zsh_path" /etc/shells; then
        echo "$zsh_path" | sudo tee -a /etc/shells >/dev/null
    fi

    # Change default shell
    chsh -s "$zsh_path"

    log_success "Zsh set as default shell (restart your terminal to take effect)"
}

# Install oh-my-zsh
install_oh_my_zsh() {
    if [ -d "$HOME/.oh-my-zsh" ]; then
        log_success "Oh-my-zsh already installed"
        return 0
    fi

    log_info "Installing oh-my-zsh..."

    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

    log_success "Oh-my-zsh installed"
}

# Install powerlevel10k
install_powerlevel10k() {
    local p10k_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"

    if [ -d "$p10k_dir" ]; then
        log_success "Powerlevel10k already installed"
        return 0
    fi

    log_info "Installing powerlevel10k theme..."

    git clone --depth=1 "$P10K_REPO" "$p10k_dir"

    log_success "Powerlevel10k installed"
}

# Install zsh plugins
install_plugins() {
    log_info "Installing zsh plugins..."

    local zsh_custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

    local i
    for i in "${!PLUGIN_NAMES[@]}"; do
        local plugin="${PLUGIN_NAMES[$i]}"
        local plugin_dir="$zsh_custom/plugins/$plugin"

        if [ -d "$plugin_dir" ]; then
            log_success "Plugin '$plugin' already installed"
        else
            log_info "Installing plugin: $plugin"
            git clone --depth=1 "${PLUGIN_URLS[$i]}" "$plugin_dir"
            log_success "Plugin '$plugin' installed"
        fi
    done
}

# Install fzf
install_fzf() {
    if [ -d "$HOME/.fzf" ]; then
        log_success "fzf already installed"
        return 0
    fi

    log_info "Installing fzf..."

    git clone --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
    "$HOME/.fzf/install" --all --no-bash --no-fish

    log_success "fzf installed"
}

# Install uv (Python package manager)
install_uv() {
    if command_exists uv; then
        log_success "uv already installed"
        return 0
    fi

    log_info "Installing uv..."

    curl -LsSf https://astral.sh/uv/install.sh | sh

    # Source the env to make uv available in this session
    if [ -f "$HOME/.local/bin/env" ]; then
        source "$HOME/.local/bin/env"
    elif [ -f "$HOME/.cargo/env" ]; then
        source "$HOME/.cargo/env"
    fi

    if command_exists uv; then
        log_success "uv installed"
    else
        log_warning "uv installed but not in PATH yet (restart shell or source ~/.local/bin/env)"
    fi
}

# Install Python CLI tools via uv
install_uv_tools() {
    if ! command_exists uv; then
        log_warning "uv not installed, skipping uv tools"
        return 1
    fi

    log_info "Installing Python CLI tools via uv..."

    # List of Python CLI tools to install
    # Format: "package_name:binary_name:description"
    local uv_tools=(
        "nvitop:nvitop:interactive NVIDIA GPU monitor"
    )

    for tool_desc in "${uv_tools[@]}"; do
        local pkg="${tool_desc%%:*}"
        local rest="${tool_desc#*:}"
        local binary="${rest%%:*}"
        local desc="${rest#*:}"

        if uv tool list 2>/dev/null | grep -q "^$pkg "; then
            log_success "$desc ($binary) already installed"
        else
            log_info "Installing $pkg ($desc)..."
            if uv tool install "$pkg"; then
                log_success "$desc ($binary) installed"
            else
                log_warning "Failed to install $pkg"
            fi
        fi
    done

    log_success "Python CLI tools installation complete"
}

# Detect system architecture (returns both variants for pattern matching)
get_arch() {
    local arch
    arch=$(uname -m)
    case "$arch" in
        x86_64) echo "x86_64" ;;
        aarch64|arm64) echo "aarch64" ;;
        *) echo "$arch" ;;
    esac
}

# Get arm64 variant name (some projects use arm64, others use aarch64)
get_arch_alt() {
    local arch
    arch=$(uname -m)
    case "$arch" in
        x86_64) echo "x86_64" ;;
        aarch64|arm64) echo "arm64" ;;
        *) echo "$arch" ;;
    esac
}

# Install a tool from GitHub releases
install_from_github() {
    local repo="$1"
    local binary_name="$2"
    local asset_pattern="$3"
    local extract_path="$4"  # Path inside archive to the binary (optional)

    if command_exists "$binary_name"; then
        log_success "$binary_name already installed"
        return 0
    fi

    log_info "Installing $binary_name from GitHub..."

    local tmp_dir
    tmp_dir=$(mktemp -d)
    local arch
    arch=$(get_arch)

    # Get latest release asset URL
    local release_url="https://api.github.com/repos/$repo/releases/latest"
    local asset_url
    asset_url=$(curl -fsSL "$release_url" | grep -oP "\"browser_download_url\": \"\K[^\"]*${asset_pattern}[^\"]*" | head -1)

    if [ -z "$asset_url" ]; then
        log_warning "Could not find release for $binary_name (pattern: $asset_pattern)"
        rm -rf "$tmp_dir"
        return 1
    fi

    local filename
    filename=$(basename "$asset_url")

    # Download
    if ! curl -fsSL -o "$tmp_dir/$filename" "$asset_url"; then
        log_warning "Failed to download $binary_name"
        rm -rf "$tmp_dir"
        return 1
    fi

    # Extract and install (no cd: keep the caller's working directory intact,
    # otherwise an early return leaves the shell inside a deleted tmp dir)
    case "$filename" in
        *.tar.gz|*.tgz)
            tar -xzf "$tmp_dir/$filename" -C "$tmp_dir"
            ;;
        *.tar.xz)
            tar -xJf "$tmp_dir/$filename" -C "$tmp_dir"
            ;;
        *.zip)
            if command_exists unzip; then
                unzip -q "$tmp_dir/$filename" -d "$tmp_dir"
            elif command_exists python3; then
                python3 -m zipfile -e "$tmp_dir/$filename" "$tmp_dir"
            else
                log_warning "Need unzip or python3 to extract $filename"
                rm -rf "$tmp_dir"
                return 1
            fi
            ;;
        *)
            # Assume it's a raw binary
            chmod +x "$tmp_dir/$filename"
            sudo mv "$tmp_dir/$filename" "/usr/local/bin/$binary_name"
            rm -rf "$tmp_dir"
            log_success "$binary_name installed"
            return 0
            ;;
    esac

    # Find and install the binary
    local binary_path
    if [ -n "$extract_path" ]; then
        binary_path="$tmp_dir/${extract_path#./}"
    else
        binary_path=$(find "$tmp_dir" -name "$binary_name" -type f -executable 2>/dev/null | head -1)
        if [ -z "$binary_path" ]; then
            binary_path=$(find "$tmp_dir" -name "$binary_name" -type f 2>/dev/null | head -1)
        fi
    fi

    if [ -n "$binary_path" ] && [ -f "$binary_path" ]; then
        chmod +x "$binary_path"
        sudo mv "$binary_path" "/usr/local/bin/$binary_name"
        log_success "$binary_name installed"
    else
        log_warning "Could not find $binary_name binary in archive"
        rm -rf "$tmp_dir"
        return 1
    fi

    rm -rf "$tmp_dir"
    return 0
}

# Install modern CLI tools
install_modern_tools() {
    log_info "Installing modern CLI tools..."

    local arch
    arch=$(get_arch)
    local arch_alt
    arch_alt=$(get_arch_alt)

    # Tools list format: "apt_pkg:brew_pkg:apt_check:brew_check:description"
    # apt_check = binary name on apt, brew_check = binary name on brew
    local tools=(
        "btop:btop:btop:btop:system monitor"
        "ripgrep:ripgrep:rg:rg:fast search"
        "eza:eza:eza:eza:better ls"
        "fd-find:fd:fdfind:fd:better find"
        "bat:bat:batcat:bat:better cat"
        "zoxide:zoxide:zoxide:zoxide:smart cd"
        "git-delta:git-delta:delta:delta:beautiful git diffs"
        "tldr:tlrc:tldr:tldr:quick cheat sheets"
    )

    # Tools only available via brew on macOS (GitHub release on Linux)
    local brew_only_tools=(
        "dust:dust:visual disk usage"
        "sd:sd:simpler sed"
        "xh:xh:better curl"
        "procs:procs:better ps"
        "yazi:yazi:terminal file manager"
        "glow:glow:markdown renderer"
        "lazygit:lazygit:git terminal UI"
    )

    # Apple Silicon Mac only
    if [ "$(uname -s)" = "Darwin" ] && [ "$(uname -m)" = "arm64" ]; then
        brew_only_tools+=("macmon:macmon:Apple Silicon performance monitor")
    fi

    # Tools that need GitHub binary installation on Linux
    # Format: "repo:binary_name:asset_pattern:description"
    local github_tools=()
    if command_exists apt-get; then
        github_tools=(
            "bootandy/dust:dust:dust-.*${arch}.*linux.*gnu.*tar.gz:visual disk usage"
            "chmln/sd:sd:sd-.*${arch}.*linux.*musl:simpler sed"
            "ducaale/xh:xh:xh-.*${arch}.*linux.*musl.*tar.gz:better curl"
            "dalance/procs:procs:procs-.*-${arch}-linux\\.zip:better ps"
            "sxyazi/yazi:yazi:yazi-${arch}.*linux.*musl.*zip:terminal file manager"
            "charmbracelet/glow:glow:glow_.*_Linux_${arch_alt}\\.tar\\.gz:markdown renderer"
            "jesseduffield/lazygit:lazygit:lazygit_.*_linux_${arch_alt}\\.tar\\.gz:git terminal UI"
        )
    fi

    local pkgs_to_install=()

    # Determine which package manager we're using
    local pkg_manager=""
    if command_exists brew; then
        pkg_manager="brew"
    elif command_exists apt-get; then
        pkg_manager="apt"
    elif command_exists dnf; then
        pkg_manager="dnf"
    elif command_exists pacman; then
        pkg_manager="pacman"
    fi

    # Check and collect packages to install
    for tool_desc in "${tools[@]}"; do
        local apt_pkg="${tool_desc%%:*}"
        local rest="${tool_desc#*:}"
        local brew_pkg="${rest%%:*}"
        rest="${rest#*:}"
        local apt_check="${rest%%:*}"
        rest="${rest#*:}"
        local brew_check="${rest%%:*}"
        local desc="${rest#*:}"

        # Check if already installed (check both possible binary names)
        if command_exists "$brew_check" || command_exists "$apt_check"; then
            local installed_cmd="$brew_check"
            command_exists "$apt_check" && installed_cmd="$apt_check"
            log_success "$desc ($installed_cmd) already installed"
        else
            # Select package name based on package manager
            if [ "$pkg_manager" = "brew" ]; then
                pkgs_to_install+=("$brew_pkg")
            else
                pkgs_to_install+=("$apt_pkg")
            fi
        fi
    done

    # On macOS, also check brew-only tools
    if [ "$pkg_manager" = "brew" ]; then
        for tool_desc in "${brew_only_tools[@]}"; do
            local pkg="${tool_desc%%:*}"
            local rest="${tool_desc#*:}"
            local check_cmd="${rest%%:*}"
            local desc="${rest#*:}"

            if command_exists "$check_cmd"; then
                log_success "$desc ($check_cmd) already installed"
            else
                pkgs_to_install+=("$pkg")
            fi
        done
    fi

    # Install packages
    if [ ${#pkgs_to_install[@]} -gt 0 ]; then
        log_info "Installing: ${pkgs_to_install[*]}"

        if [ "$pkg_manager" = "brew" ]; then
            brew install "${pkgs_to_install[@]}" || log_warning "Some packages failed to install"
        elif [ "$pkg_manager" = "apt" ]; then
            local apt_update_output
            if ! apt_update_output=$(sudo apt-get update 2>&1); then
                log_warning "apt-get update encountered errors (continuing anyway):"
                echo "$apt_update_output" | grep -E "^(E:|W:)" | head -5
            elif echo "$apt_update_output" | grep -qE "^E:"; then
                log_warning "apt-get update reported errors (some repositories may be unavailable):"
                echo "$apt_update_output" | grep -E "^E:" | head -3
                log_info "Continuing with package installation..."
            fi
            sudo apt-get install -y "${pkgs_to_install[@]}" || log_warning "Some apt packages failed to install"
        elif [ "$pkg_manager" = "dnf" ]; then
            sudo dnf install -y "${pkgs_to_install[@]}" || log_warning "Some packages failed to install"
        elif [ "$pkg_manager" = "pacman" ]; then
            sudo pacman -S --noconfirm "${pkgs_to_install[@]}" || log_warning "Some packages failed to install"
        fi
    fi

    # Install GitHub-release tools (for Linux systems without brew)
    if [ "$pkg_manager" != "brew" ] && [ ${#github_tools[@]} -gt 0 ]; then
        log_info "Installing tools from GitHub releases..."
        for tool_desc in "${github_tools[@]}"; do
            local repo="${tool_desc%%:*}"
            local rest="${tool_desc#*:}"
            local binary="${rest%%:*}"
            rest="${rest#*:}"
            local pattern="${rest%%:*}"
            local desc="${rest#*:}"

            if command_exists "$binary"; then
                log_success "$desc ($binary) already installed"
            else
                install_from_github "$repo" "$binary" "$pattern" || log_warning "Failed to install $binary"
            fi
        done
    fi

    log_success "Modern CLI tools installation complete"
}

# Symlink dotfiles
symlink_dotfiles() {
    log_info "Symlinking dotfiles..."

    local dotfiles_dir="$SCRIPT_DIR/dotfiles"

    for dotfile in "$dotfiles_dir"/.??*; do
        local filename=$(basename "$dotfile")
        local target="$HOME/$filename"

        if [ -L "$target" ]; then
            log_success "$filename already symlinked"
        elif [ -f "$target" ]; then
            log_warning "$filename exists, backing up to ${filename}.backup"
            mv "$target" "${target}.backup"
            ln -s "$dotfile" "$target"
            log_success "$filename symlinked (backup created)"
        else
            ln -s "$dotfile" "$target"
            log_success "$filename symlinked"
        fi
    done
}

# Configure delta as git's pager (skipped if a pager is already set)
configure_delta() {
    if ! command_exists delta; then
        log_warning "delta not installed, skipping git pager setup"
        return 0
    fi

    if [ -n "$(git config --global --get core.pager)" ]; then
        log_success "git pager already configured ($(git config --global --get core.pager))"
        return 0
    fi

    log_info "Configuring delta as git pager..."

    git config --global core.pager delta
    git config --global interactive.diffFilter "delta --color-only"
    git config --global delta.navigate true
    git config --global merge.conflictstyle diff3

    log_success "delta configured as git pager"
}

# Setup terminal colors (256 color support)
setup_terminal_colors() {
    log_info "Verifying terminal color support..."

    if [ -z "$TERM" ]; then
        export TERM=xterm-256color
        log_info "Set TERM to xterm-256color"
    fi

    # Test color support
    if command_exists tput && [ "$(tput colors)" -ge 256 ]; then
        log_success "Terminal supports 256 colors"
    else
        log_warning "Terminal may not support 256 colors. Consider setting TERM=xterm-256color"
    fi
}

# Main installation
main() {
    echo ""
    log_info "Starting terminal setup..."
    echo ""

    check_prerequisites
    install_zsh
    set_zsh_default
    install_oh_my_zsh
    install_powerlevel10k
    install_plugins
    install_fzf
    install_uv
    install_modern_tools
    install_uv_tools
    configure_delta
    symlink_dotfiles
    setup_terminal_colors

    echo ""
    log_success "Installation complete!"
    echo ""
    log_info "Next steps:"
    echo "  1. Restart your terminal (or run: exec zsh)"
    echo "  2. If this is your first time, run 'p10k configure' to customize your prompt"
    echo "  3. Run 'tips' to browse examples for every installed tool"
    echo ""
}

main "$@"
