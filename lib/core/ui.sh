#!/bin/bash

# ============================================
# WebSleuth - UI Module (Colors, Banner, Menu)
# ============================================

# ============================================
# COLORS
# ============================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
BOLD='\033[1m'
DIM='\033[2m'
UNDERLINE='\033[4m'
NC='\033[0m'

# ============================================
# BANNER
# ============================================
show_banner() {
    clear
    echo -e "${CYAN}${BOLD}"
    cat << "EOF"
    ╦ ╦┌─┐┌┐ ╔═╗┬  ┌─┐┬ ┬┌┬┐┬ ┬
    ║║║├┤ ├┴┐╚═╗│  ├┤ │ │ │ ├─┤
    ╚╩╝└─┘└─┘╚═╝┴─┘└─┘└─┘ ┴ ┴ ┴
EOF
    echo -e "${NC}"
    echo -e "${WHITE}${BOLD}    Web Reconnaissance & Discovery Tool v${VERSION}${NC}"
    echo -e "${DIM}    ─────────────────────────────────────────${NC}"
    echo -e "${YELLOW}    Author: ${WHITE}${AUTHOR}${NC}"
    echo -e "${BLUE}    https://github.com/humdiee/websleuth${NC}"
    echo ""
}

# ============================================
# MAIN MENU
# ============================================
show_menu() {
    echo -e "${WHITE}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${WHITE}${BOLD}║                    🔍 MAIN MENU                           ║${NC}"
    echo -e "${WHITE}${BOLD}╠══════════════════════════════════════════════════════════╣${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}1.${NC} ${WHITE}⚡ Quick Web Scan                             ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}2.${NC} ${WHITE}🔬 Advanced Web Discovery                     ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}3.${NC} ${WHITE}🌐 Subdomain Finder                           ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}4.${NC} ${WHITE}📁 Directory & File Discovery                 ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}5.${NC} ${WHITE}🛠️  Technology Detection                       ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}╠══════════════════════════════════════════════════════════╣${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}6.${NC} ${WHITE}📊 View Previous Scans                        ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}7.${NC} ${WHITE}⚙️  Settings & Configuration                  ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}8.${NC} ${WHITE}❓ Help & About                               ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}9.${NC} ${WHITE}🚪 Exit                                       ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    if [ -n "$TARGET" ]; then
        echo -e "${GREEN}🎯 Target: ${WHITE}${BOLD}${TARGET}${NC}"
    fi
    if [ -n "$IP" ]; then
        echo -e "${GREEN}📍 IP: ${WHITE}${IP}${NC}"
    fi
    echo -e "${BLUE}Mode: ${WHITE}${SCAN_MODE}${NC}"
    echo ""
}

# ============================================
# MODE SELECTION
# ============================================
select_mode() {
    echo -e "\n${CYAN}${BOLD}[SCAN MODE SELECTION]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    echo -e "${WHITE}Select scan intensity:${NC}"
    echo -e "  ${CYAN}1.${NC} ${GREEN}⚡ Light${NC}     - Quick, basic checks"
    echo -e "  ${CYAN}2.${NC} ${YELLOW}🔄 Normal${NC}   - Balanced (Recommended)"
    echo -e "  ${CYAN}3.${NC} ${BLUE}🔬 Deep${NC}      - Thorough, takes longer"
    echo -e "  ${CYAN}4.${NC} ${PURPLE}🥷 Stealth${NC}  - Slow, avoids detection"
    
    read -p "Select (1-4): " mode_choice
    
    case $mode_choice in
        1) SCAN_MODE="light" ;;
        2) SCAN_MODE="normal" ;;
        3) SCAN_MODE="deep" ;;
        4) SCAN_MODE="stealth" ;;
        *) SCAN_MODE="normal" ;;
    esac
    
    echo -e "${GREEN}✓ Mode selected: $SCAN_MODE${NC}"
}

# ============================================
# PROGRESS INDICATORS
# ============================================
show_progress() {
    local current=$1
    local total=$2
    local label=$3
    local width=40
    local percentage=$((current * 100 / total))
    local filled=$((current * width / total))
    local empty=$((width - filled))
    
    printf "\r${WHITE}[${GREEN}"
    printf "%${filled}s" | tr ' ' '█'
    printf "${DIM}"
    printf "%${empty}s" | tr ' ' '░'
    printf "${NC}${WHITE}] ${percentage}%% ${CYAN}${label}${NC}"
}

show_spinner() {
    local pid=$1
    local delay=0.1
    local spinstr='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    
    while [ "$(ps a | awk '{print $1}' | grep $pid)" ]; do
        local temp=${spinstr#?}
        printf " ${CYAN}[%c]${NC} " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b"
    done
    printf "    \b\b\b\b"
}

# ============================================
# STATUS MESSAGES
# ============================================
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
}

log_step() {
    echo -e "${WHITE}  ↳${NC} $1"
}
