#!/bin/bash

# ============================================
# WebSleuth Installer v2.0
# ============================================

VERSION="2.0"
AUTHOR="humdiee"
INSTALL_DIR="/opt/websleuth"
BIN_LINK="/usr/local/bin/websleuth"
USER_HOME="$HOME"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m'

show_banner() {
    echo -e "${CYAN}"
    cat << "EOF"
    ╦ ╦┌─┐┌┐ ╔═╗┬  ┌─┐┬ ┬┌┬┐┬ ┬
    ║║║├┤ ├┴┐╚═╗│  ├┤ │ │ │ ├─┤
    ╚╩╝└─┘└─┘╚═╝┴─┘└─┘└─┘ ┴ ┴ ┴
EOF
    echo -e "${NC}"
    echo -e "${WHITE}Web Reconnaissance Tool v${VERSION}${NC}"
    echo -e "${CYAN}─────────────────────────────────${NC}"
    echo ""
}

check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${RED}[!] Please run as root: sudo ./install.sh${NC}"
        exit 1
    fi
}

install_deps() {
    echo -e "${CYAN}[1/4]${NC} Installing dependencies..."
    
    # Detect package manager
    if command -v apt &> /dev/null; then
        apt-get update -qq
        apt-get install -y -qq curl dnsutils jq host 2>/dev/null
        apt-get install -y -qq ffuf whatweb wafw00f 2>/dev/null || true
    elif command -v yum &> /dev/null; then
        yum install -y -q curl bind-utils jq 2>/dev/null
    elif command -v pacman &> /dev/null; then
        pacman -Sy --noconfirm curl bind-tools jq 2>/dev/null
    fi
    
    echo -e "${GREEN}  ✓ Dependencies installed${NC}"
}

install_files() {
    echo -e "${CYAN}[2/4]${NC} Installing WebSleuth..."
    
    # Get script directory
    SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
    
    # Create install directory
    mkdir -p "$INSTALL_DIR"
    
    # Copy all files
    cp -r "$SCRIPT_DIR/bin" "$INSTALL_DIR/" 2>/dev/null || mkdir -p "$INSTALL_DIR/bin"
    cp -r "$SCRIPT_DIR/lib" "$INSTALL_DIR/" 2>/dev/null || mkdir -p "$INSTALL_DIR/lib"
    cp -r "$SCRIPT_DIR/wordlists" "$INSTALL_DIR/" 2>/dev/null || mkdir -p "$INSTALL_DIR/wordlists"
    
    # Set permissions
    chmod +x "$INSTALL_DIR/bin/websleuth"
    chmod +x "$INSTALL_DIR/lib/"*/*.sh 2>/dev/null
    
    echo -e "${GREEN}  ✓ Files installed to $INSTALL_DIR${NC}"
}

create_symlink() {
    echo -e "${CYAN}[3/4]${NC} Creating command symlink..."
    
    # Remove old symlink if exists
    rm -f "$BIN_LINK"
    
    # Create new symlink
    ln -sf "$INSTALL_DIR/bin/websleuth" "$BIN_LINK"
    
    echo -e "${GREEN}  ✓ Command 'websleuth' available${NC}"
}

setup_user_dirs() {
    echo -e "${CYAN}[4/4]${NC} Setting up user directories..."
    
    # Create user dirs (as actual user, not root)
    REAL_USER="${SUDO_USER:-$USER}"
    REAL_HOME=$(eval echo "~$REAL_USER")
    
    mkdir -p "$REAL_HOME/.websleuth"/{scans,reports,logs}
    chown -R "$REAL_USER:$REAL_USER" "$REAL_HOME/.websleuth"
    
    echo -e "${GREEN}  ✓ User directories created${NC}"
}

uninstall() {
    echo -e "${YELLOW}Uninstalling WebSleuth...${NC}"
    
    rm -rf "$INSTALL_DIR"
    rm -f "$BIN_LINK"
    
    echo -e "${GREEN}✓ WebSleuth uninstalled${NC}"
    echo -e "${YELLOW}Note: User data in ~/.websleuth was preserved${NC}"
    exit 0
}

show_success() {
    echo ""
    echo -e "${GREEN}════════════════════════════════════════${NC}"
    echo -e "${GREEN}   ✅ WebSleuth installed successfully!${NC}"
    echo -e "${GREEN}════════════════════════════════════════${NC}"
    echo ""
    echo -e "${WHITE}Usage:${NC}"
    echo -e "  ${CYAN}websleuth${NC}        # Interactive mode"
    echo -e "  ${CYAN}websleuth quick${NC}  # Quick scan"
    echo -e "  ${CYAN}websleuth --help${NC} # Show help"
    echo ""
    echo -e "${WHITE}Author:${NC} ${AUTHOR}"
    echo -e "${CYAN}Happy sleuthing! 🔍${NC}"
    echo ""
}

# Main
show_banner

case "$1" in
    --uninstall|-u)
        check_root
        uninstall
        ;;
    --help|-h)
        echo "Usage: ./install.sh [options]"
        echo ""
        echo "Options:"
        echo "  --uninstall, -u   Uninstall WebSleuth"
        echo "  --help, -h        Show this help"
        exit 0
        ;;
    *)
        check_root
        install_deps
        install_files
        create_symlink
        setup_user_dirs
        show_success
        ;;
esac
