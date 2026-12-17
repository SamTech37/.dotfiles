#!/bin/bash

set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ "$EUID" -eq 0 ]; then
    echo "ERROR: do not run as root. Run as your normal user; the script will sudo when needed."
    exit 1
fi

# ======= Configuration =======
APT_PACKAGES=(
    stow
    autojump
    ffmpeg
    git
    git-extras
    curl
    tmux
    flatpak
    tree
    vlc
    gcc
    build-essential
    wl-clipboard
    htop
    btop    
    net-tools
    traceroute
    mtr-tiny
    iw
    ethtool
    iputils-arping
    tcpdump
    iperf3
    nmap
    bind9-dnsutils
    whois
    netcat-openbsd
    socat
    python-is-python3
    pip
    subversion
    jq
    qbittorrent
)

STOW_DIRS=(
    bash
    starship
    tmux
    vlc
    claude
)

DEBUG_STOW="" # Set to "--simulate" to simulate stow actions instead of executing them

SAY_YES="-s -- -y"

# ======= Main Script =======


# Get your favorite tools via Distro's package manager
echo "Installing packages..."
sudo apt update
sudo apt install -y "${APT_PACKAGES[@]}"





# some runtime
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh $SAY_YES # rust and cargo
source $HOME/.cargo/env


#node, conda, jvm and such, to be added



# independent installers

cargo install tlrc --locked # tlrc, rust client for tldr.pages 

curl -sS https://starship.rs/install.sh | sh $SAY_YES # starship prompt

    
LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | \grep -Po '"tag_name": *"v\K[^"]*')
    curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_linux_x86_64.tar.gz"
    expected=$(curl -sL "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/checksums.txt" \
        | grep "linux_x86_64.tar.gz" | awk '{print $1}')
    echo "$expected  lazygit.tar.gz" | sha256sum -c
    tar xf lazygit.tar.gz lazygit
    sudo install lazygit -D -t /usr/local/bin/ # lazygit
    lazygit --version & rm lazygit lazygit.tar.gz



# Keep shell startup files managed by dotfiles modules only.
curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell

curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh # uv, installs to ~/.local/bin
export PATH="$HOME/.local/bin:$PATH"

# yt-dlp via uv, not apt: PPA lags behind YouTube changes. Update with `uv tool upgrade yt-dlp`.
uv tool install --python 3.12 --force "yt-dlp[default]"


# Backup existing dotfiles if they exist
echo "Backing up existing dotfiles..."
backup_dir="$HOME/backup-dotfiles-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$backup_dir"

# Find all files in stow packages and backup conflicting ones
for package in "${STOW_DIRS[@]}"; do
    if [ -d "$package" ]; then
        find "$package" -type f | while read -r file; do
            # Remove package name prefix to get target path
            target_file="$HOME/${file#*/}"
            # Resolve the real path to guard against stow-folded directory symlinks:
            # if ~/.config/bash/ is a symlink back into the dotfiles repo, the files
            # under it are not real targets — they ARE the source files.
            real_path=$(realpath "$target_file" 2>/dev/null)
            if [ -f "$target_file" ] && [ ! -L "$target_file" ] && [[ "$real_path" != "$SCRIPT_DIR"* ]]; then
                mkdir -p "$backup_dir/$(dirname "${file#*/}")"
                cp "$target_file" "$backup_dir/${file#*/}"
                rm "$target_file"
            fi
        done
    fi
done

# Check if .stowrc exists
if [ ! -f .stowrc ]; then
    echo "ERROR: .stowrc not found"
    exit 1
fi

# Clean existing managed symlinks and stow-folded directory symlinks so reruns
# are idempotent even after a previous stow from the wrong directory.
echo "Cleaning previous stow links..."
for package in "${STOW_DIRS[@]}"; do
    if [ -d "$package" ]; then
        # Remove per-file symlinks
        find "$package" -type f | while read -r file; do
            target_file="$HOME/${file#*/}"
            if [ -L "$target_file" ]; then
                rm "$target_file"
            fi
        done
        # Remove stow-folded directory symlinks pointing back into the repo
        find "$package" -type d -mindepth 1 | while read -r dir; do
            target_dir="$HOME/${dir#*/}"
            if [ -L "$target_dir" ]; then
                real_dir=$(realpath "$target_dir" 2>/dev/null)
                if [[ "$real_dir" == "$SCRIPT_DIR"* ]]; then
                    rm "$target_dir"
                fi
            fi
        done
    fi
done

# Stow packages
echo "Stowing dotfiles..."
for package in "${STOW_DIRS[@]}"; do
    if [ -d "$package" ]; then
        echo "Stowing package: $package"

        # Pre-create all needed directories so stow uses per-file symlinks
        # (prevents "folding" where stow symlinks the whole directory instead)
        find "$package" -type d -mindepth 1 | while read -r dir; do
            target_dir="$HOME/${dir#*/}"
            if [ ! -d "$target_dir" ]; then
                mkdir -p "$target_dir"
            fi
        done

        # --no-folding: always create per-file symlinks, never directory symlinks
        stow $DEBUG_STOW --no-folding --target "$HOME" --verbose --restow "$package" \
            2>&1 | grep -v "BUG in find_stowed_path" || true
    else
        echo "Warning: Package directory '$package' does not exist, skipping."
    fi
done


echo "Setup complete!"
