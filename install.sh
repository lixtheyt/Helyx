#!/bin/sh
# Helyx installer for Linux and macOS.
#
#   curl -fsSL https://raw.githubusercontent.com/lixtheyt/Helyx/main/install.sh | sh
#
# Running it again over an existing Helyx updates it, reinstalls it or puts an
# older version back, and asks first which of those you meant.
#
# To remove Helyx, run:  helyx-uninstall
#
# Options:
#   --accept-license   accept the MIT license and do not ask anything
#   --version X        install version X instead of the latest one
#   --uninstall        remove Helyx again
#
# Set HELYX_PREFIX to install somewhere other than ~/.local.

set -eu

REPO="lixtheyt/Helyx"
PREFIX="${HELYX_PREFIX:-$HOME/.local}"
APP_DIR="$PREFIX/share/helyx"
BIN_DIR="$PREFIX/bin"
ACCEPT=0
UNINSTALL="${HELYX_UNINSTALL:-0}"
WANTED="${HELYX_VERSION:-}"
RC_MARK="# Added by the Helyx installer"
RC_LINE="export PATH=\"$BIN_DIR:\$PATH\""

usage() {
    cat <<USAGE
Helyx installer for Linux and macOS.

  curl -fsSL https://raw.githubusercontent.com/$REPO/main/install.sh | sh

Options:
  --accept-license   accept the MIT license and do not ask anything
  --version X        install version X instead of the latest one
  --uninstall        remove Helyx again (same as running helyx-uninstall)

Set HELYX_PREFIX to install somewhere other than ~/.local.
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --accept-license|-y|--yes) ACCEPT=1 ;;
        --uninstall|-u|uninstall|remove) UNINSTALL=1 ;;
        --version)
            [ $# -ge 2 ] || { echo "--version needs a version, for example --version 1.5.1" >&2; exit 2; }
            WANTED="$2"
            shift
            ;;
        --version=*) WANTED="${1#--version=}" ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            echo "Run with --help to see the options." >&2
            exit 2
            ;;
    esac
    shift
done

WANTED="${WANTED#v}"

if [ -t 1 ]; then
    BOLD=$(printf '\033[1m')
    DIM=$(printf '\033[2m')
    BLUE=$(printf '\033[34m')
    GREEN=$(printf '\033[32m')
    RED=$(printf '\033[31m')
    YELLOW=$(printf '\033[33m')
    RESET=$(printf '\033[0m')
else
    BOLD="" DIM="" BLUE="" GREEN="" RED="" YELLOW="" RESET=""
fi

step() { printf '%s\n' "${BLUE}>${RESET} $1"; }
ok() { printf '%s\n' "${GREEN}✓${RESET} $1"; }
warn() { printf '%s\n' "${YELLOW}!${RESET} $1"; }
fail() { printf '%s\n' "${RED}x${RESET} $1" >&2; exit 1; }

can_ask() {
    [ "$ACCEPT" = 0 ] || return 1
    [ -t 0 ] && return 0
    (exec </dev/tty) 2>/dev/null
}

ask() {
    printf '%s' "$1"
    if [ -t 0 ]; then
        read -r answer || answer=""
    else
        read -r answer </dev/tty || answer=""
    fi
}

compare_versions() {
    awk -v a="$1" -v b="$2" 'BEGIN {
        n = split(a, x, "."); m = split(b, y, "."); k = n > m ? n : m
        for (i = 1; i <= k; i++) {
            p = x[i] + 0; q = y[i] + 0
            if (p > q) { print 1; exit }
            if (p < q) { print -1; exit }
        }
        print 0
    }'
}

case "$(uname -s)" in
    Linux) OS="linux" ;;
    Darwin) OS="osx" ;;
    *) fail "This installer is for Linux and macOS. On Windows, use the installer from https://github.com/$REPO/releases/latest" ;;
esac

case "$(uname -m)" in
    x86_64|amd64) ARCH="x64" ;;
    aarch64|arm64) ARCH="arm64" ;;
    *) fail "Helyx is not built for this processor ($(uname -m))." ;;
esac

RID="$OS-$ARCH"

if [ "$OS" = "osx" ]; then
    CONFIG_DIR="$HOME/Library/Application Support/Helyx"
else
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/Helyx"
fi

COLUMNS_NOW=$( (stty size 2>/dev/null </dev/tty || echo "0 80") | awk '{print $2}')

printf '\n'

if [ "$OS" = "osx" ]; then
    printf '%s\n' "  ${BOLD}Helyx Setup${RESET}"
    printf '%s\n' "  ${DIM}───────────${RESET}"
elif ! printf '%s' "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" | grep -qi 'utf-\{0,1\}8'; then
    printf '%s\n' "  ${BOLD}Helyx Setup${RESET}"
    printf '%s\n' "  ${DIM}-----------${RESET}"
elif [ "${COLUMNS_NOW:-80}" -ge 85 ]; then
    printf '%s' "$BLUE"
    cat <<'TITLE'
 ██      ██          ██                     ████████           ██
░██     ░██         ░██  ██   ██           ██░░░░░░           ░██           ██████
░██     ░██  █████  ░██ ░░██ ██  ██   ██  ░██         █████  ██████ ██   ██░██░░░██
░██████████ ██░░░██ ░██  ░░███  ░░██ ██   ░█████████ ██░░░██░░░██░ ░██  ░██░██  ░██
░██░░░░░░██░███████ ░██   ░██    ░░███    ░░░░░░░░██░███████  ░██  ░██  ░██░██████
░██     ░██░██░░░░  ░██   ██      ██░██          ░██░██░░░░   ░██  ░██  ░██░██░░░
░██     ░██░░██████ ███  ██      ██ ░░██   ████████ ░░██████  ░░██ ░░██████░██
░░      ░░  ░░░░░░ ░░░  ░░      ░░   ░░   ░░░░░░░░   ░░░░░░    ░░   ░░░░░░ ░░
TITLE
    printf '%s' "$RESET"
else
    printf '%s' "$BLUE"
    cat <<'TITLE'
 ██      ██          ██
░██     ░██         ░██  ██   ██
░██     ░██  █████  ░██ ░░██ ██  ██   ██
░██████████ ██░░░██ ░██  ░░███  ░░██ ██
░██░░░░░░██░███████ ░██   ░██    ░░███
░██     ░██░██░░░░  ░██   ██      ██░██
░██     ░██░░██████ ███  ██      ██ ░░██
░░      ░░  ░░░░░░ ░░░  ░░      ░░   ░░
TITLE
    printf '%s\n' "$RESET"
    printf '%s\n' "  ${BOLD}Setup${RESET}"
fi

printf '\n'

INSTALLED=0
INSTALLED_VERSION=""

if [ -e "$APP_DIR/Helyx" ] || [ -e "$BIN_DIR/helyx" ]; then
    INSTALLED=1
    [ -f "$APP_DIR/VERSION" ] && INSTALLED_VERSION=$(tr -d ' \r\n' < "$APP_DIR/VERSION")
fi

uninstall() {
    if [ "$INSTALLED" = 0 ] && [ ! -d "$APP_DIR" ]; then
        fail "Helyx is not installed in $PREFIX."
    fi

    rm -f "$BIN_DIR/helyx" "$BIN_DIR/helyx-uninstall"

    for rc in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile"; do
        [ -f "$rc" ] && grep -qxF "$RC_LINE" "$rc" || continue

        MARK="$RC_MARK" LINE="$RC_LINE" awk '
            $0 == ENVIRON["MARK"] {
                if ((getline next_line) > 0) {
                    if (next_line == ENVIRON["LINE"]) { blank = 0; next }
                    if (blank) print ""
                    blank = 0
                    print; print next_line; next
                }
            }
            $0 == "" { if (blank) print ""; blank = 1; next }
            { if (blank) print ""; blank = 0; print }
            END { if (blank) print "" }
        ' "$rc" > "$rc.helyx-tmp" && cat "$rc.helyx-tmp" > "$rc"
        rm -f "$rc.helyx-tmp"
        ok "Took $BIN_DIR back out of PATH in $rc."
    done

    rm -rf "$APP_DIR"

    ok "Helyx was removed from $PREFIX."

    if [ -d "$CONFIG_DIR" ]; then
        if can_ask; then
            printf '\n%s\n' "Your project list, notes, GitHub token, backups and scripts are in"
            printf '%s\n\n' "  $CONFIG_DIR"
            ask "${BOLD}Remove them as well?${RESET} This cannot be undone. [y/N] "

            case "$answer" in
                y|Y|yes|Yes|YES)
                    rm -rf "$CONFIG_DIR"
                    ok "Your Helyx settings were removed."
                    return
                    ;;
            esac
        fi

        printf '%s\n' "  ${DIM}Your projects and settings are still in $CONFIG_DIR${RESET}"
    fi
}

if [ "$UNINSTALL" = 1 ]; then
    uninstall
    exit 0
fi

if [ "$OS" = "linux" ] && (ldd --version 2>&1 || true) | grep -qi musl; then
    fail "This system uses musl (Alpine), and Helyx is only built for glibc."
fi

WORK=$(mktemp -d 2>/dev/null || mktemp -d -t helyx)
trap 'rm -rf "$WORK"' EXIT INT TERM

HERE=""
SOURCE=""
NEW_VERSION=""
NEW_SCRIPT=""

case "$0" in
    *install.sh)
        HERE=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd || echo "")
        [ -n "$HERE" ] && NEW_SCRIPT="$HERE/$(basename -- "$0")"
        ;;
esac

if [ -z "$WANTED" ] && [ -n "$HERE" ] && [ -f "$HERE/Helyx" ]; then
    SOURCE="$HERE/Helyx"
    [ -f "$HERE/VERSION" ] && NEW_VERSION=$(tr -d ' \r\n' < "$HERE/VERSION")
else
    if [ -n "$WANTED" ]; then
        BASE="https://github.com/$REPO/releases/download/v$WANTED"
    else
        BASE="https://github.com/$REPO/releases/latest/download"
    fi

    SUMS=""
    ARCHIVE=""

    if command -v curl >/dev/null 2>&1; then
        fetch() { curl -fsSL "$1" -o "$2"; }
    elif command -v wget >/dev/null 2>&1; then
        fetch() { wget -q "$1" -O "$2"; }
    else
        fail "Neither curl nor wget is installed, so Helyx cannot be downloaded."
    fi

    if fetch "$BASE/SHA256SUMS" "$WORK/SHA256SUMS" 2>/dev/null; then
        SUMS="$WORK/SHA256SUMS"
        ARCHIVE=$(awk -v tail="-$RID.tar.gz" 'substr($2, length($2) - length(tail) + 1) == tail { print $2; exit }' "$SUMS")
    fi

    [ -n "$ARCHIVE" ] || ARCHIVE="Helyx-$RID.tar.gz"

    case "$ARCHIVE" in
        Helyx-*-"$RID".tar.gz)
            NEW_VERSION="${ARCHIVE#Helyx-}"
            NEW_VERSION="${NEW_VERSION%-"$RID".tar.gz}"
            ;;
    esac

    [ -n "$NEW_VERSION" ] || NEW_VERSION="$WANTED"
fi

SHOWN_VERSION="${NEW_VERSION:-the new version}"

if [ "$INSTALLED" = 1 ] && can_ask; then
    if [ -z "$INSTALLED_VERSION" ] || [ -z "$NEW_VERSION" ]; then
        HEADING="Helyx is already installed"
        DETAIL="This installer carries ${NEW_VERSION:-a new copy of Helyx}."
        KEEP="Install $SHOWN_VERSION over it"
        HINT="Replaces the copy you have."
    else
        case "$(compare_versions "$INSTALLED_VERSION" "$NEW_VERSION")" in
            -1)
                HEADING="Helyx $INSTALLED_VERSION is already installed"
                DETAIL="This installer carries version $NEW_VERSION."
                KEEP="Update to $NEW_VERSION"
                HINT="Replaces the copy you have."
                ;;
            1)
                HEADING="A newer Helyx is already installed"
                DETAIL="You have $INSTALLED_VERSION, and this installer carries $NEW_VERSION."
                KEEP="Install $NEW_VERSION over it"
                HINT="This puts the older version back."
                ;;
            *)
                HEADING="Helyx $NEW_VERSION is already installed"
                DETAIL="This is the same version you already have."
                KEEP="Reinstall $NEW_VERSION"
                HINT="Puts the same files back in place."
                ;;
        esac
    fi

    printf '%s\n' "${BOLD}$HEADING${RESET}"
    printf '%s\n\n' "$DETAIL"
    printf '%s\n' "  ${BOLD}1${RESET}  $KEEP"
    printf '%s\n' "     ${DIM}$HINT${RESET}"
    printf '%s\n' "  ${BOLD}2${RESET}  Remove Helyx from this computer"
    printf '%s\n' "     ${DIM}Your settings, notes and backups are kept unless you say otherwise.${RESET}"
    printf '%s\n\n' "  ${BOLD}3${RESET}  Cancel"

    ask "${BOLD}Choose 1, 2 or 3${RESET} [1] "

    case "$answer" in
        ""|1) printf '\n' ;;
        2)
            printf '\n'
            uninstall
            exit 0
            ;;
        *) fail "Setup was cancelled. Nothing was changed." ;;
    esac
fi

printf '%s\n\n' "${BOLD}License${RESET}"

cat <<'LICENSE'
  MIT License

  Copyright (c) 2026 lixtheyt

  Permission is hereby granted, free of charge, to any person obtaining a copy
  of this software and associated documentation files (the "Software"), to deal
  in the Software without restriction, including without limitation the rights
  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  copies of the Software, and to permit persons to whom the Software is
  furnished to do so, subject to the following conditions:

  The above copyright notice and this permission notice shall be included in all
  copies or substantial portions of the Software.

  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
  SOFTWARE.
LICENSE

printf '\n'

if [ "$ACCEPT" = 1 ]; then
    ok "License accepted with --accept-license."
else
    if can_ask; then
        ask "${BOLD}Do you accept the license?${RESET} [y/N] "
    else
        fail "There is no terminal to ask on. Run the installer again with --accept-license to accept the MIT license."
    fi

    case "$answer" in
        y|Y|yes|Yes|YES) ok "License accepted." ;;
        *) fail "Setup was cancelled, because the license was not accepted." ;;
    esac
fi

printf '\n'

if [ -n "$SOURCE" ]; then
    step "Using the Helyx that came with this installer."
else
    step "Downloading Helyx ${NEW_VERSION:+$NEW_VERSION }for $RID..."

    if ! fetch "$BASE/$ARCHIVE" "$WORK/$ARCHIVE"; then
        [ -z "$WANTED" ] || fail "Helyx $WANTED for $RID was not found. See https://github.com/$REPO/releases for the versions there are."
        fail "Could not download $BASE/$ARCHIVE"
    fi

    if [ -n "$SUMS" ]; then
        expected=$(grep " $ARCHIVE\$" "$SUMS" | awk '{print $1}')

        if command -v sha256sum >/dev/null 2>&1; then
            actual=$(sha256sum "$WORK/$ARCHIVE" | awk '{print $1}')
        elif command -v shasum >/dev/null 2>&1; then
            actual=$(shasum -a 256 "$WORK/$ARCHIVE" | awk '{print $1}')
        else
            actual=""
        fi

        if [ -z "$expected" ] || [ -z "$actual" ]; then
            warn "The download could not be verified, because there is no checksum tool or no checksum for $ARCHIVE."
        elif [ "$expected" != "$actual" ]; then
            fail "The download does not match its checksum. Nothing was installed."
        else
            ok "Download verified."
        fi
    else
        warn "This release has no checksums, so the download was not verified."
    fi

    tar -xzf "$WORK/$ARCHIVE" -C "$WORK" || fail "Could not unpack $ARCHIVE"

    [ -f "$WORK/Helyx" ] || fail "$ARCHIVE does not contain Helyx."

    SOURCE="$WORK/Helyx"

    if [ -z "$NEW_SCRIPT" ]; then
        if fetch "https://raw.githubusercontent.com/$REPO/main/install.sh" "$WORK/install-main.sh" 2>/dev/null &&
            grep -q helyx-uninstall "$WORK/install-main.sh"; then
            NEW_SCRIPT="$WORK/install-main.sh"
        else
            NEW_SCRIPT="$WORK/install.sh"
        fi
    fi
fi

step "Installing into $APP_DIR..."

mkdir -p "$APP_DIR" "$BIN_DIR"
cp "$SOURCE" "$APP_DIR/Helyx.new"
chmod 755 "$APP_DIR/Helyx.new"
mv -f "$APP_DIR/Helyx.new" "$APP_DIR/Helyx"

if [ -n "$NEW_VERSION" ]; then
    printf '%s\n' "$NEW_VERSION" > "$APP_DIR/VERSION"
else
    rm -f "$APP_DIR/VERSION"
fi

if [ "$OS" = "osx" ]; then
    xattr -d com.apple.quarantine "$APP_DIR/Helyx" 2>/dev/null || true

    if command -v codesign >/dev/null 2>&1; then
        codesign --force --sign - "$APP_DIR/Helyx" 2>/dev/null ||
            warn "Helyx could not be signed. If macOS refuses to start it, allow it in System Settings > Privacy & Security."
    fi
fi

ln -sf "$APP_DIR/Helyx" "$BIN_DIR/helyx"

if [ -n "$NEW_SCRIPT" ] && [ -f "$NEW_SCRIPT" ] && grep -q helyx-uninstall "$NEW_SCRIPT"; then
    if [ "$NEW_SCRIPT" != "$APP_DIR/install.sh" ]; then
        cp "$NEW_SCRIPT" "$APP_DIR/install.sh.new"
        mv -f "$APP_DIR/install.sh.new" "$APP_DIR/install.sh"
    fi

    QUOTED_PREFIX=$(printf '%s' "$PREFIX" | sed "s/'/'\\\\''/g")
    cat > "$BIN_DIR/helyx-uninstall" <<UNINSTALLER
#!/bin/sh
HELYX_PREFIX='$QUOTED_PREFIX'
export HELYX_PREFIX
exec sh "\$HELYX_PREFIX/share/helyx/install.sh" --uninstall "\$@"
UNINSTALLER
    chmod 755 "$BIN_DIR/helyx-uninstall"
    UNINSTALL_HINT="helyx-uninstall"
else
    rm -f "$APP_DIR/install.sh" "$BIN_DIR/helyx-uninstall"
    UNINSTALL_HINT="this installer with --uninstall"
fi

case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *)
        case "$(basename "${SHELL:-sh}")" in
            zsh) RC="$HOME/.zshrc" ;;
            bash) if [ "$OS" = "osx" ]; then RC="$HOME/.bash_profile"; else RC="$HOME/.bashrc"; fi ;;
            fish) RC="" ;;
            *) RC="$HOME/.profile" ;;
        esac

        if [ -z "$RC" ]; then
            warn "$BIN_DIR is not on your PATH. Add it with: fish_add_path $BIN_DIR"
        elif [ -f "$RC" ] && grep -qF "$RC_LINE" "$RC"; then
            warn "$BIN_DIR is already in $RC. Open a new terminal to use it."
        else
            printf '\n%s\n%s\n' "$RC_MARK" "$RC_LINE" >> "$RC"
            ok "Added $BIN_DIR to your PATH in $RC. Open a new terminal to use it."
        fi
        ;;
esac

if [ "$OS" = "linux" ]; then
    LIBRARIES=$( (ldconfig -p || /sbin/ldconfig -p) 2>/dev/null || true)

    if [ -n "$LIBRARIES" ] && ! printf '%s' "$LIBRARIES" | grep -q libicu; then
        warn "The ICU library was not found. If Helyx does not start, install it (libicu on Debian, Ubuntu and Fedora, icu on Arch)."
    fi
fi

printf '\n'
ok "${BOLD}Helyx ${NEW_VERSION:+$NEW_VERSION }is installed.${RESET}"
printf '%s\n' "  Start it with: ${BOLD}helyx${RESET}"
printf '%s\n\n' "  ${DIM}To remove it later, run $UNINSTALL_HINT${RESET}"
