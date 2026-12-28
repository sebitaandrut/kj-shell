#!/usr/bin/env bash
# Idempotent multi-distro installer for kj-shell (Arch Linux & Ubuntu/Debian: Umbriel + Quickshell + greetd)
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -z "${HOME:-}" || "$HOME" == "/" ]]; then
    echo "Error: unsafe or unset HOME directory." >&2
    exit 1
fi
XDG_CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
if [[ -z "$XDG_CFG" || "$XDG_CFG" == "/" ]]; then
    echo "Error: unsafe XDG_CONFIG_HOME directory." >&2
    exit 1
fi
STAMP="$(date +%Y%m%d-%H%M%S)"

TMP_FILES=()
cleanup_tmp_files() {
    if [[ "${#TMP_FILES[@]}" -gt 0 ]]; then
        rm -f -- "${TMP_FILES[@]}"
    fi
}
trap cleanup_tmp_files EXIT

DRY_RUN=0
DEV_MODE=0
WITH_KITTY=0
WITH_ARCHIVES=0
WITH_RECORDER=0
SKIP_GREETD=0
REPLACE_DM=0

usage() {
    cat << 'EOF'
Usage: ./install.sh [options]

Options:
  --dry-run        Simulate all actions without modifying the system.
  --dev            Symlink shell/ and scripts/ to the repository (development mode); config.toml is always copied.
  --with-kitty     Install and configure kitty (disabled by default).
  --with-archives  Install optional official archive extractors (7zip, unrar).
  --with-recorder  Install screen recorder (official wf-recorder; gpu-screen-recorder from AUR if yay/paru is present).
  --skip-greetd    Skip /etc/greetd configuration and systemctl enable greetd (keep existing Display Manager).
  --replace-dm     Disable any existing Display Manager (gdm/gdm3/sddm/lightdm) before enabling greetd.
  -h, --help       Show this help message.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)       DRY_RUN=1 ;;
        --dev)           DEV_MODE=1 ;;
        --with-kitty)    WITH_KITTY=1 ;;
        --with-archives) WITH_ARCHIVES=1 ;;
        --with-recorder) WITH_RECORDER=1 ;;
        --skip-greetd)   SKIP_GREETD=1 ;;
        --replace-dm)    REPLACE_DM=1 ;;
        -h|--help)       usage; exit 0 ;;
        *)               echo "Unknown option: $1" >&2; usage; exit 2 ;;
    esac
    shift
done

if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
    echo "Error: run ./install.sh as your regular user (do not use sudo)." >&2
    exit 1
fi

log()  { printf '[kj-shell] %s\n' "$*"; }
warn() { printf '[kj-shell][WARN] %s\n' "$*" >&2; }

run_cmd() {
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

backup_and_link() {
    local src="$1"
    local dst="$2"
    if [[ -L "$dst" ]] && [[ "$(readlink -f -- "$dst")" == "$(readlink -f -- "$src")" ]]; then
        log "Symlink already up to date: $dst -> $src"
        return 0
    fi
    run_cmd mkdir -p -- "$(dirname -- "$dst")"
    if [[ -e "$dst" || -L "$dst" ]]; then
        local bak="${dst}.bak.${STAMP}"
        log "Backing up existing path: $dst -> $bak"
        run_cmd mv -- "$dst" "$bak"
    fi
    log "Linking: $dst -> $src"
    run_cmd ln -s -- "$src" "$dst"
}

install_asset() {
    local src="$1"
    local dst="$2"
    if [[ "$DEV_MODE" -eq 1 ]]; then
        backup_and_link "$src" "$dst"
        return 0
    fi
    run_cmd mkdir -p -- "$(dirname -- "$dst")"
    if [[ -L "$dst" ]]; then
        log "Replacing symlink with standalone copy: $dst"
        run_cmd rm -f -- "$dst"
    elif [[ -e "$dst" ]]; then
        log "Updating copy: $dst"
        run_cmd rm -rf -- "$dst"
    else
        log "Copying: $src -> $dst"
    fi
    run_cmd cp -a -- "$src" "$dst"
}

install_user_config() {
    local src="$1"
    local dst="$2"
    run_cmd mkdir -p -- "$(dirname -- "$dst")"
    if [[ -L "$dst" ]]; then
        log "Converting symlink into standalone user config: $dst"
        local tmp_cfg="${dst}.copy.${STAMP}"
        run_cmd cp -L -- "$dst" "$tmp_cfg"
        run_cmd rm -f -- "$dst"
        run_cmd mv -- "$tmp_cfg" "$dst"
        run_cmd chmod 644 -- "$dst"
        return 0
    fi
    if [[ -f "$dst" ]]; then
        log "Preserving existing user config: $dst"
        return 0
    fi
    log "Copying initial user config: $src -> $dst"
    run_cmd cp -- "$src" "$dst"
    run_cmd chmod 644 -- "$dst"
}

# 1. Detect distribution family and install dependencies
DISTRO_ID=""
DISTRO_ID_LIKE=""
DISTRO_CODENAME=""
if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    source /etc/os-release
    DISTRO_ID="${ID:-}"
    DISTRO_ID_LIKE="${ID_LIKE:-}"
    DISTRO_CODENAME="${VERSION_CODENAME:-}"
fi

DISTRO_FAMILY=""
if [[ "$DISTRO_ID" == "arch" || "$DISTRO_ID_LIKE" == *"arch"* ]] && command -v pacman >/dev/null 2>&1; then
    DISTRO_FAMILY="arch"
elif [[ "$DISTRO_ID" == "ubuntu" || "$DISTRO_ID" == "debian" || "$DISTRO_ID_LIKE" == *"debian"* || "$DISTRO_ID_LIKE" == *"ubuntu"* ]] && command -v apt-get >/dev/null 2>&1; then
    DISTRO_FAMILY="debian"
else
    echo "Error: unsupported distribution (${DISTRO_ID:-unknown}). Supported: Arch Linux, Ubuntu, Debian." >&2
    exit 1
fi

install_deps_arch() {
    local OFFICIAL_PKGS=(
        umbriel quickshell python
        qt6-base qt6-declarative qt6-wayland qt6-svg qt6-imageformats
        qt6-multimedia qt6-multimedia-ffmpeg ffmpeg
        ttf-ibm-plex
        networkmanager bluez bluez-utils
        pipewire wireplumber pipewire-pulse pipewire-alsa
        xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-wlr
        xdg-user-dirs xdg-utils libnotify udisks2
        grim slurp wl-clipboard glib2 libarchive util-linux
        mate-polkit qt6ct
    )
    [[ "$SKIP_GREETD" -eq 0 ]]    && OFFICIAL_PKGS+=(greetd)
    [[ "$WITH_KITTY" -eq 1 ]]     && OFFICIAL_PKGS+=(kitty)
    [[ "$WITH_ARCHIVES" -eq 1 ]]  && OFFICIAL_PKGS+=(7zip unrar)
    [[ "$WITH_RECORDER" -eq 1 ]]  && OFFICIAL_PKGS+=(wf-recorder)

    log "Installing/verifying Arch official packages (${#OFFICIAL_PKGS[@]})..."
    run_cmd sudo pacman -S --needed --noconfirm "${OFFICIAL_PKGS[@]}"

    # Optional AUR package for GPU-accelerated screen recording (--with-recorder)
    if [[ "$WITH_RECORDER" -eq 1 ]]; then
        local AUR_HELPER=""
        if command -v paru >/dev/null 2>&1; then
            AUR_HELPER="paru"
        elif command -v yay >/dev/null 2>&1; then
            AUR_HELPER="yay"
        fi
        if [[ -n "$AUR_HELPER" ]]; then
            log "AUR helper detected ($AUR_HELPER): installing gpu-screen-recorder (optional, interactive review)..."
            run_cmd "$AUR_HELPER" -S --needed gpu-screen-recorder || warn "Could not install gpu-screen-recorder from AUR; falling back to wf-recorder."
        else
            warn "No AUR helper (yay/paru) found: using official wf-recorder. Install 'gpu-screen-recorder' from AUR later for GPU-accelerated recording."
        fi
    fi
}

install_deps_debian() {
    # Wait for PackageKit/unattended-upgrades instead of aborting on a busy dpkg lock
    local APT_OPTS=(-o DPkg::Lock::Timeout=180)
    local APT_PKGS=(
        ca-certificates curl python3
        qml6-module-qtquick qml6-module-qtquick-controls
        qml6-module-qtquick-layouts qml6-module-qtquick-shapes
        qml6-module-qtmultimedia qt6-svg-plugins qt6-image-formats-plugins qt6-wayland
        ffmpeg fonts-ibm-plex
        network-manager bluez
        pipewire wireplumber pipewire-pulse pipewire-alsa
        xdg-desktop-portal xdg-desktop-portal-gtk xdg-desktop-portal-wlr
        xdg-user-dirs xdg-utils libnotify-bin udisks2
        grim slurp wl-clipboard libglib2.0-bin libarchive-tools util-linux
        mate-polkit qt6ct
    )
    [[ "$SKIP_GREETD" -eq 0 ]]    && APT_PKGS+=(greetd)
    [[ "$WITH_KITTY" -eq 1 ]]     && APT_PKGS+=(kitty)
    [[ "$WITH_ARCHIVES" -eq 1 ]]  && APT_PKGS+=(7zip)
    [[ "$WITH_RECORDER" -eq 1 ]]  && APT_PKGS+=(wf-recorder)

    log "Updating APT package index and installing base packages (${#APT_PKGS[@]})..."
    run_cmd sudo apt-get "${APT_OPTS[@]}" update
    run_cmd sudo apt-get "${APT_OPTS[@]}" install -y "${APT_PKGS[@]}"

    if [[ "$WITH_ARCHIVES" -eq 1 ]]; then
        run_cmd sudo apt-get "${APT_OPTS[@]}" install -y unrar || warn "Could not install 'unrar' (enable Ubuntu multiverse repo if you need .rar extraction)."
    fi

    # 1a. Umbriel via official Noctalia signed flat APT repository (DEB822 .sources; extract keyring GPG only)
    if ! command -v umbriel >/dev/null 2>&1 && ! apt-cache show umbriel >/dev/null 2>&1; then
        local ARCH_DEB NOCTALIA_SUITES=""
        ARCH_DEB="$(dpkg --print-architecture 2>/dev/null || echo amd64)"
        if [[ "$ARCH_DEB" != "amd64" ]]; then
            echo "Error: Noctalia APT repository currently provides amd64 packages only (detected: $ARCH_DEB)." >&2
            echo "Install 'umbriel' manually for your architecture and re-run ./install.sh." >&2
            exit 1
        fi

        case "$DISTRO_CODENAME" in
            stonking)
                NOCTALIA_SUITES="stonking/"
                ;;
            resolute)
                NOCTALIA_SUITES="resolute/ resolute-backports/"
                ;;
            trixie)
                NOCTALIA_SUITES="trixie/ trixie-backports/"
                ;;
            sid|unstable)
                NOCTALIA_SUITES="unstable/"
                ;;
            *)
                warn "Noctalia APT repository officially publishes suites for: trixie, unstable, resolute (Ubuntu 26.04), and stonking (Ubuntu 26.10). Detected codename: '${DISTRO_CODENAME:-unknown}'."
                if [[ "$DRY_RUN" -eq 1 ]]; then
                    NOCTALIA_SUITES="resolute/ resolute-backports/"
                else
                    read -r -p "Fallback to Noctalia 'resolute/' suite anyway? [y/N]: " suite_ans
                    if [[ "${suite_ans,,}" == "y" || "${suite_ans,,}" == "s" ]]; then
                        NOCTALIA_SUITES="resolute/ resolute-backports/"
                    else
                        echo "Aborted. Install 'umbriel' manually for your release and re-run ./install.sh." >&2
                        exit 1
                    fi
                fi
                ;;
        esac

        log "Adding official Noctalia APT repository for Umbriel (Suites: $NOCTALIA_SUITES)..."
        if [[ "$DRY_RUN" -eq 1 ]]; then
            printf '[dry-run] fetch keyring GPG from https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb (dpkg-deb extract only)\n'
            printf '[dry-run] write /etc/apt/sources.list.d/noctalia.sources (Suites: %s)\n' "$NOCTALIA_SUITES"
            printf '[dry-run] sudo apt-get update && sudo apt-get install -y umbriel\n'
        else
            local KEYRING_DEB KEYRING_GPG KEYRING_SHA SOURCES_TMP
            KEYRING_DEB="$(mktemp --suffix=.deb)"
            KEYRING_GPG="$(mktemp --suffix=.gpg)"
            SOURCES_TMP="$(mktemp --suffix=.sources)"
            TMP_FILES+=("$KEYRING_DEB" "$KEYRING_GPG" "$SOURCES_TMP")
            curl -fsSL --proto '=https' --tlsv1.2 \
                "https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb" -o "$KEYRING_DEB"
            dpkg-deb --fsys-tarfile "$KEYRING_DEB" \
                | tar -xO ./usr/share/keyrings/nickh-archive-keyring.gpg > "$KEYRING_GPG"
            if [[ ! -s "$KEYRING_GPG" ]]; then
                echo "Error: extracted Noctalia GPG keyring is empty." >&2
                exit 1
            fi
            KEYRING_SHA="$(sha256sum -- "$KEYRING_GPG" | awk '{print $1}')"
            if [[ -n "${NOCTALIA_KEYRING_SHA256:-}" ]]; then
                if [[ "$KEYRING_SHA" != "$NOCTALIA_KEYRING_SHA256" ]]; then
                    echo "Error: Noctalia GPG keyring SHA-256 mismatch (got $KEYRING_SHA)." >&2
                    exit 1
                fi
            else
                log "Noctalia APT keyring SHA-256: $KEYRING_SHA"
                if command -v gpg >/dev/null 2>&1; then
                    gpg --show-keys --with-fingerprint "$KEYRING_GPG" 2>/dev/null || true
                fi
                read -r -p "Trust this Noctalia APT signing key to install Umbriel? [y/N]: " key_ans
                if [[ "${key_ans,,}" != "y" && "${key_ans,,}" != "s" ]]; then
                    echo "Aborted by user before trusting external APT keyring." >&2
                    exit 1
                fi
            fi
            sudo install -Dm644 -- "$KEYRING_GPG" /usr/share/keyrings/nickh-archive-keyring.gpg
            cat << EOF > "$SOURCES_TMP"
Enabled: True
Types: deb
URIs: https://pkg.noctalia.dev/deb/
Signed-By: /usr/share/keyrings/nickh-archive-keyring.gpg
Suites: ${NOCTALIA_SUITES}
Architectures: amd64
EOF
            sudo install -Dm644 -- "$SOURCES_TMP" /etc/apt/sources.list.d/noctalia.sources
            sudo apt-get "${APT_OPTS[@]}" update
        fi
    fi
    if ! command -v umbriel >/dev/null 2>&1; then
        run_cmd sudo apt-get "${APT_OPTS[@]}" install -y umbriel
    fi

    # 1b. Quickshell: prefer official Debian/Ubuntu Universe repo; fallback to pinned PPA on Ubuntu with confirmation
    if ! command -v qs >/dev/null 2>&1; then
        if apt-cache show quickshell >/dev/null 2>&1; then
            log "Installing quickshell from official APT repository..."
            run_cmd sudo apt-get "${APT_OPTS[@]}" install -y quickshell
        elif [[ "$DISTRO_ID" == "ubuntu" || "$DISTRO_ID_LIKE" == *"ubuntu"* ]]; then
            log "Quickshell is not in this Ubuntu release's official repos."
            if [[ "$DRY_RUN" -eq 1 ]]; then
                printf '[dry-run] prompt confirmation to add pinned ppa:avengemedia/danklinux (quickshell only) and install quickshell\n'
            else
                read -r -p "Add community PPA ppa:avengemedia/danklinux (pinned strictly to 'quickshell')? [y/N]: " ppa_ans
                if [[ "${ppa_ans,,}" == "y" || "${ppa_ans,,}" == "s" ]]; then
                    sudo apt-get "${APT_OPTS[@]}" install -y software-properties-common
                    sudo add-apt-repository -y ppa:avengemedia/danklinux
                    cat << 'EOF' | sudo tee /etc/apt/preferences.d/kj-quickshell-ppa.pref >/dev/null
Package: *
Pin: release o=LP-PPA-avengemedia-danklinux
Pin-Priority: 100

Package: quickshell
Pin: release o=LP-PPA-avengemedia-danklinux
Pin-Priority: 500
EOF
                    sudo apt-get "${APT_OPTS[@]}" update
                    sudo apt-get "${APT_OPTS[@]}" install -y quickshell
                else
                    warn "Skipped Quickshell PPA. Install Quickshell manually from https://quickshell.org before starting kj-shell."
                fi
            fi
        else
            warn "Quickshell package not found in APT repositories. See https://quickshell.org for Debian/manual installation."
        fi
    fi
}

log "Detected distribution: ${DISTRO_ID:-unknown} (family: $DISTRO_FAMILY)"
if [[ "$DISTRO_FAMILY" == "arch" ]]; then
    install_deps_arch
else
    install_deps_debian
fi

# 2. XDG directories and user configuration
log "Configuring XDG directories in $XDG_CFG..."
run_cmd mkdir -p -- "$XDG_CFG/quickshell" "$XDG_CFG/kj-shell" "$XDG_CFG/umbriel" "$XDG_CFG/xdg-desktop-portal"
if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    run_cmd xdg-user-dirs-update
fi

install_asset       "$REPO_DIR/shell"                 "$XDG_CFG/quickshell/kj-shell"
install_asset       "$REPO_DIR/scripts"               "$XDG_CFG/kj-shell/scripts"
install_user_config "$REPO_DIR/compositor/config.toml" "$XDG_CFG/umbriel/config.toml"

# Ensure executable permissions on helper scripts
run_cmd chmod +x "$REPO_DIR/scripts/kj-"*
if [[ "$DEV_MODE" -eq 0 ]]; then
    run_cmd chmod +x "$XDG_CFG/kj-shell/scripts/kj-"*
fi

# Scoped XDG Desktop Portal config (applies ONLY to Umbriel/kj-shell; preserves GNOME/Plasma/Sway portals)
PORTALS_CONF="$XDG_CFG/xdg-desktop-portal/umbriel-portals.conf"
if [[ ! -f "$PORTALS_CONF" ]]; then
    log "Creating $PORTALS_CONF..."
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '[dry-run] write %s\n' "$PORTALS_CONF"
    else
        cat > "$PORTALS_CONF" << 'EOF'
[preferred]
default=gtk
org.freedesktop.impl.portal.Settings=gtk
org.freedesktop.impl.portal.ScreenCast=wlr
org.freedesktop.impl.portal.Screenshot=wlr
# Luciole's file chooser when installed (Umbriel's default), GTK otherwise
org.freedesktop.impl.portal.FileChooser=luciole;gtk
EOF
    fi
fi

# Register kj-shell as a selectable Wayland session (works with GDM, SDDM, LightDM, and greetd)
if [[ -f "$REPO_DIR/sessions/kj-shell.desktop" ]]; then
    log "Registering Wayland session entry in /usr/share/wayland-sessions/kj-shell.desktop..."
    run_cmd sudo install -Dm644 "$REPO_DIR/sessions/kj-shell.desktop" /usr/share/wayland-sessions/kj-shell.desktop
fi

# Warn about conflicting user notification daemons (common on Sway/Hyprland setups)
for nd in mako dunst swaync; do
    if systemctl --user is-enabled "${nd}.service" >/dev/null 2>&1; then
        warn "Conflicting notification daemon enabled: ${nd}.service (disable it with 'systemctl --user disable --now ${nd}.service' if notifications collide with kj-shell)."
    fi
done

# WirePlumber: avoid broken a2dp-duplex profile on TWS Bluetooth speakers (force clean a2dp-sink)
WP_BT_CONF="$XDG_CFG/wireplumber/wireplumber.conf.d/51-kj-bluetooth-a2dp.conf"
if [[ ! -f "$WP_BT_CONF" ]]; then
    log "Creating $WP_BT_CONF..."
    run_cmd mkdir -p -- "$(dirname -- "$WP_BT_CONF")"
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '[dry-run] write %s\n' "$WP_BT_CONF"
    else
        cat > "$WP_BT_CONF" << 'EOF'
monitor.bluez.properties = {
  bluez5.roles = [ a2dp_source hfp_ag hsp_ag ]
}
EOF
    fi
fi

# Kitty terminal config (only when --with-kitty is passed)
if [[ "$WITH_KITTY" -eq 1 ]]; then
    log "Configuring kitty (--with-kitty)..."
    run_cmd mkdir -p -- "$XDG_CFG/kitty"
    install_asset "$REPO_DIR/kitty/kitty.conf" "$XDG_CFG/kitty/kitty.conf"
    install_asset "$REPO_DIR/kitty/themes"     "$XDG_CFG/kitty/themes"
    if [[ ! -e "$XDG_CFG/kitty/kj-theme.conf" ]]; then
        run_cmd cp -- "$REPO_DIR/kitty/themes/kj-light.conf" "$XDG_CFG/kitty/kj-theme.conf"
    fi
fi

# Validate Umbriel configuration
if command -v umbriel >/dev/null 2>&1; then
    log "Validating Umbriel configuration..."
    run_cmd umbriel config validate -c "$REPO_DIR/compositor/config.toml"
    run_cmd umbriel config validate -c "$REPO_DIR/compositor/greeter.toml"
fi

# Install dedicated minimal PAM profile for LockScreen (safe on both Ubuntu/Debian and Arch)
if [[ ! -f /etc/pam.d/kj-lock ]]; then
    log "Installing dedicated PAM profile /etc/pam.d/kj-lock..."
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '[dry-run] install /etc/pam.d/kj-lock (%s)\n' "$DISTRO_FAMILY"
    else
        PAM_TMP="$(mktemp)"
        TMP_FILES+=("$PAM_TMP")
        if [[ "$DISTRO_FAMILY" == "debian" ]]; then
            printf '# Minimal PAM auth profile for kj-shell LockScreen\n@include common-auth\n' > "$PAM_TMP"
        else
            printf '# Minimal PAM auth profile for kj-shell LockScreen\nauth include system-auth\n' > "$PAM_TMP"
        fi
        sudo install -Dm644 -- "$PAM_TMP" /etc/pam.d/kj-lock
    fi
fi

# 3. Enable NetworkManager, Bluetooth, and PipeWire/WirePlumber services
log "Enabling NetworkManager and Bluetooth services..."
run_cmd sudo systemctl enable --now NetworkManager.service
run_cmd sudo systemctl enable --now bluetooth.service

log "Enabling PipeWire / WirePlumber user services..."
if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[dry-run] systemctl --user enable --now pipewire.service pipewire-pulse.service wireplumber.service\n'
else
    systemctl --user enable --now pipewire.service pipewire-pulse.service wireplumber.service 2>/dev/null \
        || systemctl --user enable pipewire.service pipewire-pulse.service wireplumber.service 2>/dev/null \
        || warn "Could not enable PipeWire in this session; run 'systemctl --user enable --now pipewire pipewire-pulse wireplumber' after logging in."
fi

# 4. Safe greetd setup
if [[ "$SKIP_GREETD" -eq 0 ]]; then
    log "Preparing greetd and greeter assets in /usr/local/share/kj-shell..."
    if [[ "$DRY_RUN" -eq 0 ]] && (! command -v umbriel >/dev/null 2>&1 || ! command -v qs >/dev/null 2>&1); then
        echo "Error: 'umbriel' or 'qs' not found in PATH; skipping greetd configuration." >&2
        exit 1
    fi

    # Detect other enabled display managers (Arch & Debian/Ubuntu service names)
    EXISTING_DMS=()
    for dm in gdm gdm3 sddm lightdm ly lxdm; do
        if systemctl is-enabled "${dm}.service" >/dev/null 2>&1; then
            EXISTING_DMS+=("${dm}.service")
        fi
    done

    # Detect distro greetd user (Arch: 'greeter', Debian/Ubuntu: '_greetd')
    if id -u greeter >/dev/null 2>&1; then
        GREETD_USER="greeter"
    elif id -u _greetd >/dev/null 2>&1; then
        GREETD_USER="_greetd"
    elif [[ "$DISTRO_FAMILY" == "debian" ]]; then
        GREETD_USER="_greetd"
    else
        GREETD_USER="greeter"
    fi

    if [[ "$DRY_RUN" -eq 0 ]] && ! id -u "$GREETD_USER" >/dev/null 2>&1; then
        echo "Error: greetd user '${GREETD_USER}' does not exist. Ensure the 'greetd' package is installed." >&2
        exit 1
    fi

    run_cmd sudo mkdir -p /usr/local/share/kj-shell /etc/greetd
    run_cmd sudo rm -rf /usr/local/share/kj-shell/shell /usr/local/share/kj-shell/compositor
    run_cmd sudo cp -a -- "$REPO_DIR/shell" "$REPO_DIR/compositor" /usr/local/share/kj-shell/
    run_cmd sudo chown -R root:root /usr/local/share/kj-shell
    run_cmd sudo chmod -R u=rwX,go=rX /usr/local/share/kj-shell

    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '[dry-run] install /etc/tmpfiles.d/kj-shell.conf (for user %s, greeter %s)\n' "$(id -un)" "$GREETD_USER"
        printf '[dry-run] install /etc/greetd/config.toml (user %s)\n' "$GREETD_USER"
    else
        TMPFILES_TMP="$(mktemp)"
        GREETD_TMP="$(mktemp)"
        TMP_FILES+=("$TMPFILES_TMP" "$GREETD_TMP")
        TARGET_USER="$(id -un)"
        if [[ ! "$TARGET_USER" =~ ^[a-zA-Z0-9._-]+$ || ! "$GREETD_USER" =~ ^[a-zA-Z0-9._-]+$ ]]; then
            echo "Error: invalid username characters for greetd configuration." >&2
            exit 1
        fi
        sed -e "s/__USER__/${TARGET_USER}/g" -e "s/__GREETD_USER__/${GREETD_USER}/g" \
            "$REPO_DIR/greetd/tmpfiles-kj-shell.conf" > "$TMPFILES_TMP"
        sudo install -Dm644 -- "$TMPFILES_TMP" /etc/tmpfiles.d/kj-shell.conf
        if command -v systemd-tmpfiles >/dev/null 2>&1; then
            sudo systemd-tmpfiles --create /etc/tmpfiles.d/kj-shell.conf
        fi

        # Seed shared greeter theme file with current shell theme if present
        if [[ -f "$XDG_CFG/kj-shell/theme" && -w /var/cache/kj-shell/theme ]]; then
            cp -- "$XDG_CFG/kj-shell/theme" /var/cache/kj-shell/theme
        fi

        sed "s/__GREETD_USER__/${GREETD_USER}/g" "$REPO_DIR/greetd/config.toml" > "$GREETD_TMP"
        if [[ -f /etc/greetd/config.toml ]] && ! cmp -s /etc/greetd/config.toml "$GREETD_TMP"; then
            log "Backing up /etc/greetd/config.toml -> /etc/greetd/config.toml.bak.${STAMP}"
            sudo cp -- /etc/greetd/config.toml "/etc/greetd/config.toml.bak.${STAMP}"
        fi
        sudo install -Dm644 -- "$GREETD_TMP" /etc/greetd/config.toml
    fi

    if [[ "${#EXISTING_DMS[@]}" -gt 0 && "$REPLACE_DM" -eq 0 ]]; then
        warn "Existing Display Manager detected: ${EXISTING_DMS[*]}"
        log "Keeping your current Display Manager. Select 'kj-shell (Umbriel)' at login, or re-run with --replace-dm to switch to greetd."
    elif [[ "$DRY_RUN" -eq 1 ]]; then
        if [[ "${#EXISTING_DMS[@]}" -gt 0 ]]; then
            printf '[dry-run] sudo systemctl disable %s\n' "${EXISTING_DMS[*]}"
        fi
        printf '[dry-run] prompt for confirmation and run: sudo systemctl enable greetd.service\n'
    else
        if [[ "${#EXISTING_DMS[@]}" -gt 0 ]]; then
            read -r -p "Disable ${EXISTING_DMS[*]} and enable greetd.service on boot? [y/N]: " ans
            if [[ "${ans,,}" == "y" || "${ans,,}" == "s" ]]; then
                sudo systemctl disable "${EXISTING_DMS[@]}"
                sudo systemctl enable greetd.service
                log "Switched Display Manager to greetd.service. Reboot to enter kj-shell."
            else
                log "Kept ${EXISTING_DMS[*]}. You can select 'kj-shell (Umbriel)' from your current login screen."
            fi
        else
            read -r -p "Enable greetd.service on boot now? [y/N]: " ans
            if [[ "${ans,,}" == "y" || "${ans,,}" == "s" ]]; then
                sudo systemctl enable greetd.service
                log "greetd.service enabled. Reboot to enter the desktop."
            else
                log "greetd.service was not enabled. You can enable it later with: sudo systemctl enable greetd.service"
            fi
        fi
    fi
else
    log "Skipping greetd (--skip-greetd)."
fi

log "Installation complete. To start manually from a TTY: umbriel"
