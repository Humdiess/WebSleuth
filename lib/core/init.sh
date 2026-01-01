#!/bin/bash

# ============================================
# WebSleuth - Core Initialization Module
# ============================================

# Version Info
VERSION="2.0"
AUTHOR="humdiee"
TOOL_NAME="WebSleuth"

# Configuration
CONFIG_FILE="$HOME/.websleuth.conf"
WEBSLEUTH_HOME="$HOME/.websleuth"

# ============================================
# INITIALIZATION
# ============================================
init() {
    # Load or create config
    if [ -f "$CONFIG_FILE" ]; then
        source "$CONFIG_FILE"
    else
        create_default_config
    fi
    
    # Create main directories
    mkdir -p "$WEBSLEUTH_HOME" \
             "$WEBSLEUTH_HOME/scans" \
             "$WEBSLEUTH_HOME/reports" \
             "$WEBSLEUTH_HOME/logs"
    
    # Set default values
    TARGET=""
    IP=""
    SCAN_MODE="normal"
    OUTPUT_FORMAT="html"
    ENABLE_TOR=false
    SAVE_REPORTS=true
    START_TIME=""
    SCAN_DIR=""
}

# ============================================
# CONFIGURATION
# ============================================
create_default_config() {
    cat > "$CONFIG_FILE" << 'EOF'
# WebSleuth Configuration
# ========================

# Default Settings
DEFAULT_SCAN_MODE="normal"
DEFAULT_OUTPUT_FORMAT="html"
ENABLE_TOR=false

# Paths
SCAN_DIR="$HOME/.websleuth/scans"
REPORT_DIR="$HOME/.websleuth/reports"

# Performance
MAX_THREADS=10
DEFAULT_DELAY="0.3-1"
REQUEST_TIMEOUT=10

# Features
ENABLE_NOTIFICATIONS=false
SAVE_SCAN_HISTORY=true
AUTO_OPEN_REPORTS=true
EOF
}

# ============================================
# SETTINGS VIEW
# ============================================
view_settings() {
    echo -e "\n${GREEN}${BOLD}[SETTINGS & CONFIGURATION]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -f "$CONFIG_FILE" ]; then
        echo -e "${WHITE}Current Configuration:${NC}"
        echo -e "${CYAN}"
        cat "$CONFIG_FILE"
        echo -e "${NC}"
    else
        echo -e "${YELLOW}No configuration file found.${NC}"
    fi
    
    echo -e "\n${WHITE}Scan History:${NC}"
    if [ -d "$WEBSLEUTH_HOME/scans" ]; then
        count=$(find "$WEBSLEUTH_HOME/scans" -maxdepth 1 -type d 2>/dev/null | wc -l)
        echo -e "  Scans performed: ${CYAN}$((count - 1))${NC}"
        
        echo -e "\n${WHITE}Recent scans:${NC}"
        ls -lt "$WEBSLEUTH_HOME/scans" 2>/dev/null | head -6 | tail -5 | \
            while read -r line; do
                name=$(echo "$line" | awk '{print $NF}')
                [ -n "$name" ] && echo -e "  ${CYAN}•${NC} $name"
            done
    else
        echo -e "  No scan history found."
    fi
    
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

# ============================================
# VIEW PREVIOUS SCANS
# ============================================
view_previous_scans() {
    echo -e "\n${GREEN}${BOLD}[PREVIOUS SCANS]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -d "$WEBSLEUTH_HOME/scans" ] && [ "$(ls -A "$WEBSLEUTH_HOME/scans" 2>/dev/null)" ]; then
        echo -e "${WHITE}Available scans:${NC}\n"
        
        local i=1
        local scans=()
        
        for dir in "$WEBSLEUTH_HOME/scans"/*; do
            if [ -d "$dir" ]; then
                name=$(basename "$dir")
                scans+=("$dir")
                echo -e "  ${CYAN}$i.${NC} $name"
                ((i++))
            fi
        done
        
        echo ""
        echo -e "${WHITE}Enter scan number to view (0 to cancel):${NC}"
        read -p "> " choice
        
        if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -gt 0 ] && [ "$choice" -le "${#scans[@]}" ]; then
            local selected="${scans[$((choice-1))]}"
            
            echo -e "\n${WHITE}Files in this scan:${NC}"
            ls -la "$selected" | tail -n +4
            
            # Check for HTML report
            if [ -f "$selected/detailed_report.html" ]; then
                echo -e "\n${YELLOW}Open HTML report? (y/n):${NC}"
                read -p "> " -n 1 -r
                echo
                if [[ $REPLY =~ ^[Yy]$ ]]; then
                    xdg-open "$selected/detailed_report.html" 2>/dev/null || \
                    open "$selected/detailed_report.html" 2>/dev/null || \
                    echo -e "${YELLOW}Could not open browser${NC}"
                fi
            fi
        fi
    else
        echo -e "${YELLOW}No previous scans found.${NC}"
    fi
    
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

# ============================================
# HELP & ABOUT
# ============================================
show_help_about() {
    echo -e "\n${GREEN}${BOLD}[HELP & ABOUT WEB SLEUTH]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    cat << EOF
${WHITE}${BOLD}WebSleuth v${VERSION} - Web Reconnaissance Tool${NC}

${CYAN}${BOLD}DESCRIPTION:${NC}
WebSleuth is a specialized tool for web reconnaissance and discovery.
It helps security professionals, developers, and system administrators
discover information about websites for authorized testing purposes.

${CYAN}${BOLD}MAIN FEATURES:${NC}
• Quick Web Scan - Basic website analysis
• Advanced Discovery - Comprehensive reconnaissance
• Subdomain Finder - Discover associated subdomains
• Directory & File Discovery - Find hidden resources
• Technology Detection - Identify web technologies

${CYAN}${BOLD}SCAN MODES:${NC}
1. ${GREEN}Light${NC}    - Quick checks, minimal traffic
2. ${YELLOW}Normal${NC}  - Balanced approach (default)
3. ${BLUE}Deep${NC}     - Thorough discovery
4. ${PURPLE}Stealth${NC} - Slow, avoids detection

${CYAN}${BOLD}USAGE TIPS:${NC}
• Always obtain proper authorization before scanning
• Start with Quick Scan for initial assessment
• Use Advanced Discovery for comprehensive analysis
• Check subdomains for complete attack surface
• Review discovered directories for sensitive info

${CYAN}${BOLD}AUTHOR:${NC}
Created by ${AUTHOR} (@humdiee)
GitHub: github.com/humdiee/websleuth

${CYAN}${BOLD}LEGAL DISCLAIMER:${NC}
This tool is for EDUCATIONAL and AUTHORIZED testing only.
Unauthorized scanning is illegal and unethical.
The author is not responsible for misuse.

${YELLOW}Press Enter to return to menu...${NC}
EOF
    
    read
}
