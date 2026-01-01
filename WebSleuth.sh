#!/bin/bash

# ============================================
# WebSleuth v1.0 - Web Reconnaissance & Discovery Tool
# Author: @humdiee
# GitHub: github.com/humdiee/websleuth
# ============================================

# ============================================
# CONFIGURATION
# ============================================
CONFIG_FILE="$HOME/.websleuth.conf"
VERSION="1.0"
AUTHOR="humdiee"
TOOL_NAME="WebSleuth"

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
    mkdir -p "$HOME/.websleuth" "$HOME/.websleuth/logs" "$HOME/.websleuth/reports"
    
    # Set default values
    TARGET=""
    IP=""
    SCAN_MODE="normal"
    OUTPUT_FORMAT="html"
    ENABLE_TOR=false
    SAVE_REPORTS=true
    
    # Colors
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    PURPLE='\033[0;35m'
    CYAN='\033[0;36m'
    WHITE='\033[1;37m'
    BOLD='\033[1m'
    UNDERLINE='\033[4m'
    NC='\033[0m'
}

# ============================================
# USER INTERFACE
# ============================================
show_banner() {
    clear
    echo -e "${CYAN}${BOLD}"
    cat << "EOF"
    __          __  _     _____  _         _   _   _     
    \ \        / / | |   / ____|| |       | | | | | |    
     \ \  /\  / /__| |__| (___ | |  ___  | |_| |_| |__  
      \ \/  \/ / _ \ '_ \\___  \| | / _ \ | __| __| '_ \ 
       \  /\  /  __/ |_) |___) || || (_) || |_| |_| | | |
        \/  \/ \___|_.__/_____/ |_| \___/  \__|\__|_| |_|
    
          Web Reconnaissance & Discovery Tool v1.0
EOF
    echo -e "${YELLOW}                  Author: ${AUTHOR}${NC}"
    echo -e "${BLUE}           https://github.com/humdiee/websleuth${NC}"
    echo ""
}

show_menu() {
    echo -e "${WHITE}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${WHITE}${BOLD}║                     WEB SLEUTH MENU                      ║${NC}"
    echo -e "${WHITE}${BOLD}╠══════════════════════════════════════════════════════════╣${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}1.${NC} ${WHITE}Quick Web Scan                              ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}2.${NC} ${WHITE}Advanced Web Discovery                      ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}3.${NC} ${WHITE}Subdomain Finder                            ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}4.${NC} ${WHITE}Directory & File Discovery                  ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}5.${NC} ${WHITE}Technology Detection                        ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}6.${NC} ${WHITE}View Previous Scans                         ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}7.${NC} ${WHITE}Settings & Configuration                     ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}8.${NC} ${WHITE}Help & About                                ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}║  ${CYAN}9.${NC} ${WHITE}Exit                                        ${WHITE}${BOLD}║${NC}"
    echo -e "${WHITE}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    
    if [ -n "$TARGET" ]; then
        echo -e "${YELLOW}Current Target: ${WHITE}${TARGET}${NC}"
    fi
    echo -e "${YELLOW}Mode: ${WHITE}${SCAN_MODE}${NC}"
    echo ""
}

get_target() {
    echo -e "\n${CYAN}${BOLD}[TARGET INPUT]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    while true; do
        echo -e "${WHITE}Enter website URL (without http://):${NC}"
        echo -e "${YELLOW}Example: example.com or sub.example.com${NC}"
        read -p "> " TARGET
        
        if [[ -z "$TARGET" ]]; then
            echo -e "${RED}Target cannot be empty!${NC}"
            continue
        fi
        
        # Clean input
        TARGET=$(echo "$TARGET" | sed 's#https\?://##' | sed 's#/.*##')
        
        # Validate format
        if [[ ! "$TARGET" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
            echo -e "${YELLOW}Warning: This doesn't look like a valid domain${NC}"
            read -p "Continue anyway? (y/n): " -n 1 -r
            echo
            [[ $REPLY =~ ^[Yy]$ ]] || continue
        fi
        
        # Try to resolve
        echo -e "${CYAN}Resolving DNS...${NC}"
        IP=$(dig +short "$TARGET" | head -1)
        
        if [[ -n "$IP" ]]; then
            echo -e "${GREEN}✓ Resolved to: $IP${NC}"
        else
            echo -e "${YELLOW}⚠ Could not resolve IP${NC}"
            IP=""
        fi
        
        # Test connection
        echo -e "${CYAN}Testing connection...${NC}"
        if curl -s -I "https://$TARGET" --connect-timeout 5 2>/dev/null | grep -q "HTTP"; then
            echo -e "${GREEN}✓ Website is accessible${NC}"
        else
            echo -e "${YELLOW}⚠ Could not connect via HTTPS, trying HTTP...${NC}"
            if curl -s -I "http://$TARGET" --connect-timeout 5 2>/dev/null | grep -q "HTTP"; then
                echo -e "${GREEN}✓ Accessible via HTTP${NC}"
            else
                echo -e "${YELLOW}⚠ Website may be down or blocking requests${NC}"
                read -p "Continue anyway? (y/n): " -n 1 -r
                echo
                [[ $REPLY =~ ^[Yy]$ ]] || continue
            fi
        fi
        
        break
    done
}

select_mode() {
    echo -e "\n${CYAN}${BOLD}[SCAN MODE SELECTION]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    echo -e "${WHITE}Select scan intensity:${NC}"
    echo -e "  ${CYAN}1.${NC} ${GREEN}Light${NC}      - Quick, basic checks"
    echo -e "  ${CYAN}2.${NC} ${YELLOW}Normal${NC}    - Balanced (Recommended)"
    echo -e "  ${CYAN}3.${NC} ${BLUE}Deep${NC}       - Thorough, takes longer"
    echo -e "  ${CYAN}4.${NC} ${PURPLE}Stealth${NC}   - Slow, avoids detection"
    
    read -p "Select (1-4): " mode_choice
    
    case $mode_choice in
        1) SCAN_MODE="light" ;;
        2) SCAN_MODE="normal" ;;
        3) SCAN_MODE="deep" ;;
        4) SCAN_MODE="stealth" ;;
        *) SCAN_MODE="normal" ;;
    esac
    
    echo -e "${GREEN}Mode selected: $SCAN_MODE${NC}"
}

# ============================================
# SCAN MODULES
# ============================================
quick_scan() {
    echo -e "\n${GREEN}${BOLD}[QUICK WEB SCAN]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    echo -e "\n${CYAN}Starting quick scan of $TARGET...${NC}"
    
    # Create scan directory
    SCAN_DIR="$HOME/.websleuth/scans/quick_$(date +%Y%m%d_%H%M%S)_${TARGET}"
    mkdir -p "$SCAN_DIR"
    
    START_TIME=$(date +%s)
    
    # 1. Basic checks
    echo -e "${WHITE}[1/4] Running basic checks...${NC}"
    run_basic_checks
    
    # 2. Common directories
    echo -e "${WHITE}[2/4] Checking common directories...${NC}"
    check_common_directories
    
    # 3. Technology detection
    echo -e "${WHITE}[3/4] Detecting technologies...${NC}"
    detect_technology
    
    # 4. Generate report
    echo -e "${WHITE}[4/4] Generating report...${NC}"
    generate_quick_report
    
    show_results
}

advanced_discovery() {
    echo -e "\n${GREEN}${BOLD}[ADVANCED WEB DISCOVERY]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    select_mode
    
    echo -e "\n${CYAN}Starting advanced discovery on $TARGET...${NC}"
    
    # Create scan directory
    SCAN_DIR="$HOME/.websleuth/scans/advanced_$(date +%Y%m%d_%H%M%S)_${TARGET}"
    mkdir -p "$SCAN_DIR"
    
    START_TIME=$(date +%s)
    
    # Run all modules
    echo -e "${WHITE}[1/6] Comprehensive reconnaissance...${NC}"
    run_full_recon
    
    echo -e "${WHITE}[2/6] Subdomain enumeration...${NC}"
    find_subdomains
    
    echo -e "${WHITE}[3/6] Directory brute force...${NC}"
    directory_bruteforce
    
    echo -e "${WHITE}[4/6] File discovery...${NC}"
    discover_files
    
    echo -e "${WHITE}[5/6] Security checks...${NC}"
    security_checks
    
    echo -e "${WHITE}[6/6] Generating detailed report...${NC}"
    generate_detailed_report
    
    show_results
}

subdomain_finder() {
    echo -e "\n${GREEN}${BOLD}[SUBDOMAIN FINDER]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    echo -e "\n${CYAN}Looking for subdomains of $TARGET...${NC}"
    
    SCAN_DIR="$HOME/.websleuth/scans/subs_$(date +%Y%m%d_%H%M%S)_${TARGET}"
    mkdir -p "$SCAN_DIR"
    
    echo -e "${WHITE}Using multiple discovery methods...${NC}"
    
    # Method 1: Common subdomains
    echo -e "${CYAN}[1] Checking common subdomains...${NC}"
    check_common_subdomains
    
    # Method 2: Certificate transparency
    echo -e "${CYAN}[2] Checking certificate transparency...${NC}"
    check_certificate_transparency
    
    # Method 3: DNS brute force
    echo -e "${CYAN}[3] DNS brute force...${NC}"
    dns_bruteforce
    
    # Combine results
    combine_subdomain_results
    
    show_subdomain_results
}

directory_discovery() {
    echo -e "\n${GREEN}${BOLD}[DIRECTORY & FILE DISCOVERY]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    select_mode
    
    echo -e "\n${CYAN}Discovering directories and files on $TARGET...${NC}"
    
    SCAN_DIR="$HOME/.websleuth/scans/dirs_$(date +%Y%m%d_%H%M%S)_${TARGET}"
    mkdir -p "$SCAN_DIR"
    
    # Set parameters based on mode
    case $SCAN_MODE in
        "light") THREADS=5; DELAY="0.1-0.3" ;;
        "normal") THREADS=10; DELAY="0.3-1" ;;
        "deep") THREADS=15; DELAY="0.5-2" ;;
        "stealth") THREADS=2; DELAY="2-5" ;;
    esac
    
    # Run scans
    echo -e "${WHITE}Running with $THREADS threads...${NC}"
    
    # Common directories
    echo -e "${CYAN}[1] Common directories...${NC}"
    scan_directories
    
    # Common files
    echo -e "${CYAN}[2] Common files...${NC}"
    scan_files
    
    # Backup files
    echo -e "${CYAN}[3] Backup files...${NC}"
    scan_backup_files
    
    show_directory_results
}

technology_detection() {
    echo -e "\n${GREEN}${BOLD}[TECHNOLOGY DETECTION]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    echo -e "\n${CYAN}Detecting technologies on $TARGET...${NC}"
    
    SCAN_DIR="$HOME/.websleuth/scans/tech_$(date +%Y%m%d_%H%M%S)_${TARGET}"
    mkdir -p "$SCAN_DIR"
    
    # Run detection
    detect_all_technologies
    
    show_technology_results
}

# ============================================
# SCAN FUNCTIONS
# ============================================
run_basic_checks() {
    LOG_FILE="$SCAN_DIR/basic_checks.txt"
    
    echo "=== BASIC CHECKS FOR $TARGET ===" > "$LOG_FILE"
    echo "Time: $(date)" >> "$LOG_FILE"
    echo "" >> "$LOG_FILE"
    
    # HTTP/HTTPS
    echo -e "${WHITE}  ↳ Checking HTTP/HTTPS...${NC}"
    echo "HTTP Response:" >> "$LOG_FILE"
    curl -s -I "http://$TARGET" --connect-timeout 5 >> "$LOG_FILE" 2>&1
    echo "" >> "$LOG_FILE"
    
    echo "HTTPS Response:" >> "$LOG_FILE"
    curl -s -I "https://$TARGET" --connect-timeout 5 >> "$LOG_FILE" 2>&1
    echo "" >> "$LOG_FILE"
    
    # Common endpoints
    echo -e "${WHITE}  ↳ Checking common endpoints...${NC}"
    echo "Common Endpoints:" >> "$LOG_FILE"
    for endpoint in /robots.txt /sitemap.xml /.git/HEAD /.env /admin; do
        status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET$endpoint" --connect-timeout 3)
        echo "$endpoint: HTTP $status" >> "$LOG_FILE"
    done
}

check_common_directories() {
    LOG_FILE="$SCAN_DIR/directories.txt"
    
    # Common directory list
    cat > "$SCAN_DIR/dir_list.txt" << 'EOF'
admin
wp-admin
login
dashboard
cpanel
webmail
api
test
uploads
images
css
js
assets
static
backup
config
EOF
    
    echo "Checking common directories..." > "$LOG_FILE"
    
    while read -r dir; do
        status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/$dir/" --connect-timeout 3)
        if [ "$status" != "000" ] && [ "$status" != "404" ]; then
            echo "/$dir/ - HTTP $status" >> "$LOG_FILE"
        fi
    done < "$SCAN_DIR/dir_list.txt"
}

detect_technology() {
    LOG_FILE="$SCAN_DIR/technology.txt"
    
    echo -e "${WHITE}  ↳ Running WhatWeb...${NC}"
    whatweb "https://$TARGET" --color=never > "$LOG_FILE" 2>&1
    
    # Additional checks
    echo "" >> "$LOG_FILE"
    echo "=== ADDITIONAL CHECKS ===" >> "$LOG_FILE"
    
    # Check for WordPress
    if curl -s "https://$TARGET/wp-login.php" | grep -q "WordPress"; then
        echo "WordPress detected" >> "$LOG_FILE"
    fi
    
    # Check for common headers
    echo "Server Header:" >> "$LOG_FILE"
    curl -s -I "https://$TARGET" | grep -i "server:" >> "$LOG_FILE" 2>&1
}

run_full_recon() {
    # WhatWeb
    whatweb "https://$TARGET" --color=never > "$SCAN_DIR/whatweb.txt" 2>&1
    
    # WAF detection
    wafw00f "https://$TARGET" 2>/dev/null | grep -v "Checking" > "$SCAN_DIR/waf.txt"
    
    # Headers analysis
    curl -s -I "https://$TARGET" > "$SCAN_DIR/headers.txt"
    curl -s -I "http://$TARGET" > "$SCAN_DIR/headers_http.txt"
    
    # DNS info
    dig ANY "$TARGET" +noall +answer > "$SCAN_DIR/dns.txt" 2>&1
}

check_common_subdomains() {
    SUB_FILE="$SCAN_DIR/subdomains_common.txt"
    
    # Common subdomain list
    cat > "$SCAN_DIR/sub_list.txt" << 'EOF'
www
mail
webmail
ftp
sftp
cpanel
whm
plesk
webdisk
admin
portal
api
dev
test
staging
blog
forum
shop
app
secure
vpn
EOF
    
    echo "Checking common subdomains..." > "$SUB_FILE"
    
    while read -r sub; do
        # Check if subdomain resolves
        if host "$sub.$TARGET" &>/dev/null; then
            # Check HTTP response
            status=$(curl -s -o /dev/null -w "%{http_code}" "https://$sub.$TARGET" --connect-timeout 3 2>/dev/null || echo "000")
            echo "$sub.$TARGET - HTTP $status" >> "$SUB_FILE"
        fi
    done < "$SCAN_DIR/sub_list.txt"
}

check_certificate_transparency() {
    SUB_FILE="$SCAN_DIR/subdomains_crt.txt"
    
    echo "Checking certificate transparency..." > "$SUB_FILE"
    
    # Use crt.sh if available
    if command -v curl &>/dev/null; then
        curl -s "https://crt.sh/?q=$TARGET&output=json" 2>/dev/null | \
            jq -r '.[].name_value' 2>/dev/null | \
            sort -u | grep -v "^*" >> "$SUB_FILE" 2>/dev/null || true
    fi
}

dns_bruteforce() {
    SUB_FILE="$SCAN_DIR/subdomains_dns.txt"
    
    echo "DNS brute force..." > "$SUB_FILE"
    
    # Small wordlist for DNS brute force
    cat > "$SCAN_DIR/dns_wordlist.txt" << 'EOF'
www
mail
ftp
admin
api
dev
test
staging
prod
blog
forum
shop
app
mobile
m
static
cdn
assets
media
images
EOF
    
    while read -r sub; do
        if host "$sub.$TARGET" &>/dev/null; then
            echo "$sub.$TARGET" >> "$SUB_FILE"
        fi
    done < "$SCAN_DIR/dns_wordlist.txt"
}

combine_subdomain_results() {
    RESULTS_FILE="$SCAN_DIR/all_subdomains.txt"
    
    > "$RESULTS_FILE"
    
    # Combine all results
    for file in "$SCAN_DIR"/subdomains_*.txt; do
        if [ -f "$file" ]; then
            cat "$file" >> "$RESULTS_FILE"
        fi
    done
    
    # Sort and remove duplicates
    sort -u "$RESULTS_FILE" > "$SCAN_DIR/subdomains_final.txt"
}

scan_directories() {
    DIR_FILE="$SCAN_DIR/directory_results.txt"
    
    # Create wordlist based on mode
    case $SCAN_MODE in
        "light") WL_SIZE=50 ;;
        "normal") WL_SIZE=100 ;;
        "deep") WL_SIZE=300 ;;
        "stealth") WL_SIZE=100 ;;
    esac
    
    # Generate wordlist
    generate_directory_wordlist $WL_SIZE
    
    echo "Scanning directories..." > "$DIR_FILE"
    
    # Use ffuf if available
    if command -v ffuf &>/dev/null; then
        ffuf -u "https://$TARGET/FUZZ/" \
             -w "$SCAN_DIR/directory_wordlist.txt" \
             -t $THREADS \
             -p $DELAY \
             -mc 200,301,302,403 \
             -o "$SCAN_DIR/ffuf_dirs.json" \
             -of json \
             2>/dev/null
        
        # Extract results
        if [ -f "$SCAN_DIR/ffuf_dirs.json" ]; then
            jq -r '.results[] | "\(.status) - \(.url)"' "$SCAN_DIR/ffuf_dirs.json" >> "$DIR_FILE" 2>/dev/null
        fi
    else
        # Fallback to curl
        echo "FFUF not found, using basic method..." >> "$DIR_FILE"
        while read -r dir; do
            status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/$dir/" --connect-timeout 3)
            if [ "$status" = "200" ] || [ "$status" = "301" ] || [ "$status" = "302" ] || [ "$status" = "403" ]; then
                echo "HTTP $status - /$dir/" >> "$DIR_FILE"
            fi
            sleep 0.1
        done < "$SCAN_DIR/directory_wordlist.txt"
    fi
}

scan_files() {
    FILE_RESULTS="$SCAN_DIR/file_results.txt"
    
    # Common files to check
    cat > "$SCAN_DIR/file_list.txt" << 'EOF'
robots.txt
sitemap.xml
sitemap.html
crossdomain.xml
security.txt
humans.txt
ads.txt
google*.html
bing*.html
.htaccess
.htpasswd
web.config
phpinfo.php
test.php
info.php
debug.php
adminer.php
config.php
wp-config.php
.env
EOF
    
    echo "Checking common files..." > "$FILE_RESULTS"
    
    while read -r file; do
        status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/$file" --connect-timeout 3)
        if [ "$status" = "200" ]; then
            echo "FOUND: /$file (HTTP $status)" >> "$FILE_RESULTS"
        fi
    done < "$SCAN_DIR/file_list.txt"
}

scan_backup_files() {
    BACKUP_FILE="$SCAN_DIR/backup_results.txt"
    
    # Common backup extensions
    cat > "$SCAN_DIR/backup_patterns.txt" << 'EOF'
.bak
.backup
.old
.orig
.original
.copy
.tmp
.temp
.swp
.swo
.save
.bak~
~backup
_backup
-backup
backup.zip
backup.tar
backup.tar.gz
database.sql
database.sql.gz
dump.sql
EOF
    
    # Check for discovered files with backup extensions
    if [ -f "$SCAN_DIR/file_results.txt" ]; then
        echo "Checking backup versions of discovered files..." > "$BACKUP_FILE"
        
        while read -r line; do
            if echo "$line" | grep -q "FOUND:"; then
                file=$(echo "$line" | awk '{print $2}' | sed 's/\// /')
                filename=$(echo "$file" | awk '{print $1}')
                
                while read -r ext; do
                    status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/${filename}${ext}" --connect-timeout 3)
                    if [ "$status" = "200" ]; then
                        echo "BACKUP FOUND: /${filename}${ext} (HTTP $status)" >> "$BACKUP_FILE"
                    fi
                done < "$SCAN_DIR/backup_patterns.txt"
            fi
        done < "$SCAN_DIR/file_results.txt"
    fi
}

security_checks() {
    SEC_FILE="$SCAN_DIR/security_issues.txt"
    
    echo "Security Checks for $TARGET" > "$SEC_FILE"
    echo "============================" >> "$SEC_FILE"
    
    # Check for HTTP security headers
    echo -e "${WHITE}  ↳ Checking security headers...${NC}"
    echo "" >> "$SEC_FILE"
    echo "Security Headers:" >> "$SEC_FILE"
    curl -s -I "https://$TARGET" | grep -i -E "strict-transport-security|x-frame-options|x-content-type-options|x-xss-protection" >> "$SEC_FILE" 2>&1
    
    # Check for open redirects
    echo "" >> "$SEC_FILE"
    echo "Open Redirect Check:" >> "$SEC_FILE"
    for param in redirect url goto next return; do
        status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/?$param=https://google.com" --connect-timeout 3)
        if [ "$status" = "302" ] || [ "$status" = "301" ]; then
            echo "Possible open redirect: ?$param" >> "$SEC_FILE"
        fi
    done
}

detect_all_technologies() {
    TECH_FILE="$SCAN_DIR/technologies_detected.txt"
    
    echo "Technology Stack Detection" > "$TECH_FILE"
    echo "==========================" >> "$TECH_FILE"
    
    # WhatWeb
    echo -e "${WHITE}  ↳ Running WhatWeb...${NC}"
    echo "" >> "$TECH_FILE"
    echo "WhatWeb Results:" >> "$TECH_FILE"
    whatweb "https://$TARGET" --color=never >> "$TECH_FILE" 2>&1
    
    # Check specific technologies
    echo "" >> "$TECH_FILE"
    echo "Specific Technology Checks:" >> "$TECH_FILE"
    
    # WordPress
    if curl -s "https://$TARGET/" | grep -q "wp-content\|wp-includes\|WordPress"; then
        echo "✓ WordPress" >> "$TECH_FILE"
    fi
    
    # Joomla
    if curl -s "https://$TARGET/" | grep -q "joomla\|Joomla"; then
        echo "✓ Joomla" >> "$TECH_FILE"
    fi
    
    # Drupal
    if curl -s "https://$TARGET/" | grep -q "Drupal\|drupal"; then
        echo "✓ Drupal" >> "$TECH_FILE"
    fi
    
    # Check server software
    echo "" >> "$TECH_FILE"
    echo "Server Software:" >> "$TECH_FILE"
    curl -s -I "https://$TARGET" | grep -i "server:" >> "$TECH_FILE" 2>&1
    
    # Check for CDN
    echo "" >> "$TECH_FILE"
    echo "CDN Detection:" >> "$TECH_FILE"
    if curl -s -I "https://$TARGET" | grep -i -E "cloudflare|akamai|fastly|cloudfront"; then
        curl -s -I "https://$TARGET" | grep -i -E "cloudflare|akamai|fastly|cloudfront" >> "$TECH_FILE"
    else
        echo "No CDN detected or not identifiable" >> "$TECH_FILE"
    fi
}

# ============================================
# REPORT GENERATION
# ============================================
generate_quick_report() {
    REPORT_FILE="$SCAN_DIR/quick_report.txt"
    
    cat > "$REPORT_FILE" << EOF
╔══════════════════════════════════════════════════════════╗
║                 WEB SLEUTH - QUICK SCAN REPORT           ║
╠══════════════════════════════════════════════════════════╣
║ Target:        $TARGET
║ Scan Date:     $(date)
║ Scan Type:     Quick Scan
║ Duration:      $(($(date +%s) - START_TIME)) seconds
║ Tool:          WebSleuth v$VERSION by $AUTHOR
╚══════════════════════════════════════════════════════════╝

📊 FINDINGS SUMMARY
──────────────────
EOF
    
    # Add basic checks
    if [ -f "$SCAN_DIR/basic_checks.txt" ]; then
        echo "Basic Connectivity:" >> "$REPORT_FILE"
        grep -E "HTTP|HTTPS Response" "$SCAN_DIR/basic_checks.txt" | head -2 >> "$REPORT_FILE"
        echo "" >> "$REPORT_FILE"
    fi
    
    # Add directories
    if [ -f "$SCAN_DIR/directories.txt" ] && [ -s "$SCAN_DIR/directories.txt" ]; then
        echo "Discovered Directories:" >> "$REPORT_FILE"
        grep -v "Checking" "$SCAN_DIR/directories.txt" >> "$REPORT_FILE"
        echo "" >> "$REPORT_FILE"
    fi
    
    # Add technology
    if [ -f "$SCAN_DIR/technology.txt" ]; then
        echo "Technology Detection:" >> "$REPORT_FILE"
        head -5 "$SCAN_DIR/technology.txt" >> "$REPORT_FILE"
        echo "" >> "$REPORT_FILE"
    fi
    
    cat >> "$REPORT_FILE" << EOF
📈 RECOMMENDATIONS
──────────────────
• Review discovered directories for sensitive information
• Check technology stack for known vulnerabilities
• Implement proper security headers
• Regular monitoring recommended

⚠️  DISCLAIMER
──────────────
This report is for educational and authorized testing purposes only.
Always obtain proper authorization before scanning websites.

──────────────────────────────────────────────────────────
Generated by WebSleuth v$VERSION
Author: $AUTHOR
EOF
}

generate_detailed_report() {
    REPORT_FILE="$SCAN_DIR/detailed_report.html"
    
    cat > "$REPORT_FILE" << EOF
<!DOCTYPE html>
<html>
<head>
    <title>WebSleuth Detailed Report - $TARGET</title>
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            line-height: 1.6;
            color: #333;
            max-width: 1200px;
            margin: 0 auto;
            padding: 20px;
            background: #f5f5f5;
        }
        .header {
            background: linear-gradient(135deg, #2c3e50 0%, #4a6491 100%);
            color: white;
            padding: 30px;
            border-radius: 10px;
            margin-bottom: 30px;
            box-shadow: 0 4px 6px rgba(0,0,0,0.1);
        }
        .header h1 {
            margin: 0;
            font-size: 2.5em;
        }
        .header .subtitle {
            opacity: 0.9;
            margin-top: 5px;
        }
        .section {
            background: white;
            padding: 25px;
            border-radius: 8px;
            margin-bottom: 25px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.05);
        }
        .section h2 {
            color: #2c3e50;
            border-bottom: 2px solid #3498db;
            padding-bottom: 10px;
            margin-top: 0;
        }
        .finding {
            padding: 12px 15px;
            margin: 8px 0;
            background: #f8f9fa;
            border-left: 4px solid #3498db;
            border-radius: 4px;
        }
        .finding.critical { border-left-color: #e74c3c; }
        .finding.warning { border-left-color: #f39c12; }
        .finding.success { border-left-color: #2ecc71; }
        .stats-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 20px;
            margin: 20px 0;
        }
        .stat-card {
            background: white;
            padding: 20px;
            text-align: center;
            border-radius: 8px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        .stat-number {
            font-size: 2.5em;
            font-weight: bold;
            color: #3498db;
        }
        .stat-label {
            color: #7f8c8d;
            margin-top: 5px;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
        }
        th {
            background: #2c3e50;
            color: white;
            padding: 15px;
            text-align: left;
        }
        td {
            padding: 12px 15px;
            border-bottom: 1px solid #eee;
        }
        tr:hover {
            background: #f5f7fa;
        }
        .footer {
            text-align: center;
            margin-top: 40px;
            color: #7f8c8d;
            font-size: 0.9em;
            padding: 20px;
            border-top: 1px solid #eee;
        }
    </style>
</head>
<body>
    <div class="header">
        <h1>🔍 WebSleuth Detailed Report</h1>
        <div class="subtitle">
            <strong>Target:</strong> $TARGET | 
            <strong>Scan Date:</strong> $(date) |
            <strong>Mode:</strong> $SCAN_MODE
        </div>
        <div class="subtitle">
            Generated by WebSleuth v$VERSION | Author: $AUTHOR
        </div>
    </div>
    
    <div class="stats-grid">
        <div class="stat-card">
            <div class="stat-number" id="subdomain-count">0</div>
            <div class="stat-label">Subdomains Found</div>
        </div>
        <div class="stat-card">
            <div class="stat-number" id="directory-count">0</div>
            <div class="stat-label">Directories Found</div>
        </div>
        <div class="stat-card">
            <div class="stat-number" id="file-count">0</div>
            <div class="stat-label">Files Found</div>
        </div>
        <div class="stat-card">
            <div class="stat-number">$(($(date +%s) - START_TIME))s</div>
            <div class="stat-label">Scan Duration</div>
        </div>
    </div>
    
    <div class="section">
        <h2>🎯 Target Information</h2>
        <table>
            <tr><td><strong>Domain</strong></td><td>$TARGET</td></tr>
            <tr><td><strong>IP Address</strong></td><td>${IP:-Not resolved}</td></tr>
            <tr><td><strong>Scan Type</strong></td><td>Advanced Discovery</td></tr>
            <tr><td><strong>Scan Mode</strong></td><td>$SCAN_MODE</td></tr>
            <tr><td><strong>Scan Time</strong></td><td>$(date)</td></tr>
        </table>
    </div>
EOF
    
    # Add subdomains section
    if [ -f "$SCAN_DIR/subdomains_final.txt" ] && [ -s "$SCAN_DIR/subdomains_final.txt" ]; then
        cat >> "$REPORT_FILE" << EOF
    <div class="section">
        <h2>🌐 Discovered Subdomains</h2>
        <table>
            <thead>
                <tr>
                    <th>Subdomain</th>
                    <th>Status</th>
                </tr>
            </thead>
            <tbody>
EOF
        
        while read -r line; do
            if [[ "$line" == *"HTTP"* ]]; then
                sub=$(echo "$line" | cut -d' ' -f1)
                status=$(echo "$line" | grep -o "HTTP [0-9]*")
                cat >> "$REPORT_FILE" << EOF
                <tr>
                    <td>$sub</td>
                    <td>$status</td>
                </tr>
EOF
            else
                cat >> "$REPORT_FILE" << EOF
                <tr>
                    <td>$line</td>
                    <td>DNS Only</td>
                </tr>
EOF
            fi
        done < "$SCAN_DIR/subdomains_final.txt"
        
        cat >> "$REPORT_FILE" << EOF
            </tbody>
        </table>
    </div>
EOF
    fi
    
    # Add directory findings
    if [ -f "$SCAN_DIR/directory_results.txt" ] && [ -s "$SCAN_DIR/directory_results.txt" ]; then
        cat >> "$REPORT_FILE" << EOF
    <div class="section">
        <h2>📁 Discovered Directories</h2>
        <table>
            <thead>
                <tr>
                    <th>Directory</th>
                    <th>Status</th>
                </tr>
            </thead>
            <tbody>
EOF
        
        while read -r line; do
            if [[ "$line" == *" - "* ]]; then
                status=$(echo "$line" | cut -d' ' -f1)
                dir=$(echo "$line" | cut -d' ' -f3-)
                cat >> "$REPORT_FILE" << EOF
                <tr>
                    <td>$dir</td>
                    <td>HTTP $status</td>
                </tr>
EOF
            fi
        done < "$SCAN_DIR/directory_results.txt"
        
        cat >> "$REPORT_FILE" << EOF
            </tbody>
        </table>
    </div>
EOF
    fi
    
    # Add technology detection
    if [ -f "$SCAN_DIR/technologies_detected.txt" ]; then
        cat >> "$REPORT_FILE" << EOF
    <div class="section">
        <h2>⚙️ Technology Stack</h2>
        <div class="finding success">
            <strong>Detected Technologies:</strong><br>
EOF
        
        # Extract key findings
        grep -E "✓|Server:|WhatWeb|CDN" "$SCAN_DIR/technologies_detected.txt" | head -10 | \
            while read -r line; do
                echo "$line<br>" >> "$REPORT_FILE"
            done
        
        cat >> "$REPORT_FILE" << EOF
        </div>
    </div>
EOF
    fi
    
    # Add recommendations
    cat >> "$REPORT_FILE" << EOF
    <div class="section">
        <h2>📈 Recommendations</h2>
        <div class="finding warning">
            <strong>Immediate Actions:</strong><br>
            • Review all discovered endpoints for sensitive information<br>
            • Check for exposed configuration files<br>
            • Verify subdomain security
        </div>
        <div class="finding">
            <strong>Security Improvements:</strong><br>
            • Implement proper HTTP security headers<br>
            • Regular security assessments<br>
            • Monitor for new subdomains<br>
            • Keep all software updated
        </div>
    </div>
    
    <div class="section">
        <h2>📊 Scan Statistics</h2>
        <table>
            <tr><td>Total Scan Time</td><td>$(($(date +%s) - START_TIME)) seconds</td></tr>
            <tr><td>Scan Directory</td><td>$SCAN_DIR</td></tr>
            <tr><td>Tool Version</td><td>WebSleuth v$VERSION</td></tr>
            <tr><td>Generated</td><td>$(date)</td></tr>
        </table>
    </div>
    
    <div class="footer">
        <p>Generated by WebSleuth - Web Reconnaissance Tool</p>
        <p>Author: $AUTHOR | Version: $VERSION | For authorized testing only</p>
    </div>
    
    <script>
        // Update statistics
        document.getElementById('subdomain-count').textContent = 
            document.querySelectorAll('table tbody tr').length || '0';
        
        // Count directories
        const dirTables = document.querySelectorAll('table');
        if (dirTables.length > 1) {
            document.getElementById('directory-count').textContent = 
                dirTables[1].querySelectorAll('tbody tr').length || '0';
        }
    </script>
</body>
</html>
EOF
}

# ============================================
# RESULTS DISPLAY
# ============================================
show_results() {
    local duration=$(($(date +%s) - START_TIME))
    
    echo -e "\n${GREEN}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}${BOLD}║                    SCAN COMPLETED!                        ║${NC}"
    echo -e "${GREEN}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    
    echo -e "${WHITE}${BOLD}📊 Scan Summary:${NC}"
    echo -e "${WHITE}  ├─ Target: ${CYAN}$TARGET${NC}"
    echo -e "${WHITE}  ├─ Duration: ${CYAN}${duration} seconds${NC}"
    echo -e "${WHITE}  ├─ Results saved in: ${CYAN}$SCAN_DIR${NC}"
    
    # Show key findings
    echo -e "\n${WHITE}${BOLD}🔍 Key Findings:${NC}"
    
    # Check for interesting discoveries
    if [ -f "$SCAN_DIR/directory_results.txt" ]; then
        interesting=$(grep -i "admin\|login\|dashboard\|cpanel\|wp-admin" "$SCAN_DIR/directory_results.txt" | head -3)
        if [ -n "$interesting" ]; then
            while read -r line; do
                echo -e "${GREEN}  •${NC} $line"
            done <<< "$interesting"
        fi
    fi
    
    if [ -f "$SCAN_DIR/file_results.txt" ]; then
        sensitive=$(grep -i "FOUND:" "$SCAN_DIR/file_results.txt" | head -3)
        if [ -n "$sensitive" ]; then
            while read -r line; do
                echo -e "${YELLOW}  •${NC} $line"
            done <<< "$sensitive"
        fi
    fi
    
    # Report location
    echo -e "\n${WHITE}${BOLD}📁 Report Files:${NC}"
    if [ -f "$SCAN_DIR/quick_report.txt" ]; then
        echo -e "${CYAN}  •${NC} Text Report: $SCAN_DIR/quick_report.txt"
    fi
    if [ -f "$SCAN_DIR/detailed_report.html" ]; then
        echo -e "${CYAN}  •${NC} HTML Report: $SCAN_DIR/detailed_report.html"
    fi
    
    # Open report option
    echo -e "\n${YELLOW}Open HTML report in browser? (y/n):${NC}"
    read -p "> " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if command -v xdg-open &>/dev/null; then
            xdg-open "$SCAN_DIR/detailed_report.html" 2>/dev/null
        elif command -v open &>/dev/null; then
            open "$SCAN_DIR/detailed_report.html" 2>/dev/null
        else
            echo -e "${YELLOW}Could not open browser automatically${NC}"
        fi
    fi
    
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

show_subdomain_results() {
    if [ -f "$SCAN_DIR/subdomains_final.txt" ] && [ -s "$SCAN_DIR/subdomains_final.txt" ]; then
        local count=$(wc -l < "$SCAN_DIR/subdomains_final.txt")
        
        echo -e "\n${GREEN}${BOLD}Found $count subdomain(s):${NC}"
        echo -e "${YELLOW}────────────────────────────────────────────${NC}"
        
        # Display in a nice format
        column -t "$SCAN_DIR/subdomains_final.txt" 2>/dev/null || cat "$SCAN_DIR/subdomains_final.txt"
        
        echo -e "\n${WHITE}Results saved to: ${CYAN}$SCAN_DIR/subdomains_final.txt${NC}"
    else
        echo -e "${YELLOW}No subdomains found.${NC}"
    fi
    
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

show_directory_results() {
    echo -e "\n${GREEN}${BOLD}[DIRECTORY SCAN RESULTS]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    # Count results
    local dir_count=0
    local file_count=0
    local backup_count=0
    
    if [ -f "$SCAN_DIR/directory_results.txt" ]; then
        dir_count=$(grep -c "HTTP" "$SCAN_DIR/directory_results.txt" 2>/dev/null || echo "0")
    fi
    
    if [ -f "$SCAN_DIR/file_results.txt" ]; then
        file_count=$(grep -c "FOUND:" "$SCAN_DIR/file_results.txt" 2>/dev/null || echo "0")
    fi
    
    if [ -f "$SCAN_DIR/backup_results.txt" ]; then
        backup_count=$(grep -c "BACKUP FOUND:" "$SCAN_DIR/backup_results.txt" 2>/dev/null || echo "0")
    fi
    
    echo -e "${WHITE}📊 Statistics:${NC}"
    echo -e "  Directories found: ${CYAN}$dir_count${NC}"
    echo -e "  Files found: ${CYAN}$file_count${NC}"
    echo -e "  Backup files: ${CYAN}$backup_count${NC}"
    
    # Show interesting findings
    if [ "$dir_count" -gt 0 ]; then
        echo -e "\n${WHITE}🎯 Interesting directories:${NC}"
        grep -i "admin\|login\|dashboard\|cpanel\|wp-admin\|api" "$SCAN_DIR/directory_results.txt" | head -5 | \
            while read -r line; do
                echo -e "  ${GREEN}•${NC} $line"
            done
    fi
    
    if [ "$file_count" -gt 0 ]; then
        echo -e "\n${WHITE}📄 Important files found:${NC}"
        grep -i "FOUND:" "$SCAN_DIR/file_results.txt" | head -5 | \
            while read -r line; do
                echo -e "  ${YELLOW}•${NC} $line"
            done
    fi
    
    echo -e "\n${WHITE}📁 Full results in: ${CYAN}$SCAN_DIR/${NC}"
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

show_technology_results() {
    if [ -f "$SCAN_DIR/technologies_detected.txt" ]; then
        echo -e "\n${GREEN}${BOLD}[TECHNOLOGY DETECTION RESULTS]${NC}"
        echo -e "${YELLOW}────────────────────────────────────────────${NC}"
        
        # Show key findings
        echo -e "${WHITE}🛠️ Detected Technologies:${NC}"
        
        # Extract and display interesting info
        grep -E "✓|Server:|WhatWeb|CDN|WordPress|Joomla|Drupal" "$SCAN_DIR/technologies_detected.txt" | \
            head -10 | while read -r line; do
                if echo "$line" | grep -q "✓"; then
                    echo -e "  ${GREEN}✓${NC} $(echo "$line" | sed 's/✓ //')"
                elif echo "$line" | grep -qi "server:"; then
                    echo -e "  ${BLUE}🖥️${NC} $line"
                elif echo "$line" | grep -qi "WordPress\|Joomla\|Drupal"; then
                    echo -e "  ${PURPLE}📱${NC} $line"
                else
                    echo -e "  ${CYAN}•${NC} $line"
                fi
            done
        
        echo -e "\n${WHITE}📄 Full report: ${CYAN}$SCAN_DIR/technologies_detected.txt${NC}"
    else
        echo -e "${YELLOW}No technology information gathered.${NC}"
    fi
    
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

# ============================================
# UTILITY FUNCTIONS
# ============================================
generate_directory_wordlist() {
    local size=$1
    
    # Generate wordlist based on size
    case $size in
        50)
            # Small wordlist
            cat > "$SCAN_DIR/directory_wordlist.txt" << 'EOF'
admin
login
wp-admin
cpanel
webmail
api
test
uploads
images
css
js
assets
static
backup
config
dashboard
controlpanel
user
users
account
accounts
profile
profiles
settings
options
preferences
system
sys
tools
tool
help
support
contact
about
services
products
shop
store
cart
checkout
search
find
result
results
blog
news
forum
forums
download
downloads
EOF
            ;;
        100)
            # Medium wordlist (small + more)
            generate_directory_wordlist 50
            cat >> "$SCAN_DIR/directory_wordlist.txt" << 'EOF'
administrator
wp-login
mysql
phpmyadmin
db
database
sql
oracle
mssql
postgres
mongodb
redis
memcache
elasticsearch
solr
git
svn
hg
cvs
ftp
sftp
ssh
telnet
vpn
remote
remoteaccess
vnc
rdp
teamviewer
anydesk
zoom
meet
conference
webinar
webex
googledrive
dropbox
onedrive
box
sharepoint
share
shared
sharing
collab
collaborate
collaboration
workspace
workplace
office
offices
corporate
company
business
enterprise
EOF
            ;;
        300)
            # Large wordlist
            # This would be generated or loaded from file
            # For now, use medium
            generate_directory_wordlist 100
            ;;
    esac
}

create_default_config() {
    cat > "$CONFIG_FILE" << 'EOF'
# WebSleuth Configuration
# Created: $(date)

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
AUTO_OPEN_REPORTS=false
EOF
}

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
    if [ -d "$HOME/.websleuth/scans" ]; then
        count=$(find "$HOME/.websleuth/scans" -maxdepth 1 -type d 2>/dev/null | wc -l)
        echo -e "  Scans performed: ${CYAN}$((count - 1))${NC}"
        
        # Show recent scans
        echo -e "\n${WHITE}Recent scans:${NC}"
        ls -lt "$HOME/.websleuth/scans" 2>/dev/null | head -5 | grep -v "^total" | \
            while read -r line; do
                echo -e "  ${CYAN}•${NC} $(echo "$line" | awk '{for(i=6;i<=NF;i++) printf $i" "; print ""}')"
            done
    else
        echo -e "  No scan history found."
    fi
    
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}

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

# ============================================
# MAIN PROGRAM
# ============================================
main() {
    init
    
    while true; do
        show_banner
        show_menu
        
        echo -e "${WHITE}Select an option (1-9):${NC}"
        read -p "> " choice
        
        case $choice in
            1)
                quick_scan
                ;;
            2)
                advanced_discovery
                ;;
            3)
                subdomain_finder
                ;;
            4)
                directory_discovery
                ;;
            5)
                technology_detection
                ;;
            6)
                view_settings
                ;;
            7)
                show_help_about
                ;;
            8)
                echo -e "\n${GREEN}Thank you for using WebSleuth!${NC}"
                echo -e "${CYAN}Author: ${AUTHOR}${NC}"
                echo -e "${YELLOW}Stay curious, stay ethical! 🔍${NC}"
                exit 0
                ;;
            *)
                echo -e "${RED}Invalid option! Please select 1-9.${NC}"
                sleep 1
                ;;
        esac
    done
}

# ============================================
# INSTALLATION
# ============================================
install_websleuth() {
    echo -e "${GREEN}${BOLD}"
    cat << "EOF"
    __          __  _     _____  _         _   _   _     
    \ \        / / | |   / ____|| |       | | | | | |    
     \ \  /\  / /__| |__| (___ | |  ___  | |_| |_| |__  
      \ \/  \/ / _ \ '_ \\___  \| | / _ \ | __| __| '_ \ 
       \  /\  /  __/ |_) |___) || || (_) || |_| |_| | | |
        \/  \/ \___|_.__/_____/ |_| \___/  \__|\__|_| |_|
    
          Web Reconnaissance & Discovery Tool v1.0
EOF
    echo -e "${NC}"
    
    echo -e "${WHITE}Installing WebSleuth v${VERSION}...${NC}"
    echo ""
    
    # Install dependencies
    echo -e "${CYAN}[1/4] Installing dependencies...${NC}"
    sudo apt update
    sudo apt install -y ffuf curl nmap whatweb wafw00f jq
    
    # Create directories
    echo -e "${CYAN}[2/4] Setting up directories...${NC}"
    mkdir -p ~/.websleuth ~/.websleuth/scans ~/.websleuth/reports ~/.websleuth/logs
    
    # Install script
    echo -e "${CYAN}[3/4] Installing WebSleuth...${NC}"
    sudo cp "$0" /usr/local/bin/websleuth
    sudo chmod +x /usr/local/bin/websleuth
    
    # Create config
    echo -e "${CYAN}[4/4] Creating configuration...${NC}"
    create_default_config
    
    echo -e "\n${GREEN}✅ WebSleuth installed successfully!${NC}"
    echo ""
    echo -e "${WHITE}${BOLD}Usage:${NC}"
    echo -e "  ${CYAN}websleuth${NC}        # Launch interactive mode"
    echo -e "  ${CYAN}websleuth quick${NC}  # Quick scan with prompts"
    echo ""
    echo -e "${GREEN}Author: ${AUTHOR}${NC}"
    echo -e "${BLUE}Happy sleuthing! 🔍${NC}"
    echo ""
    
    read -p "Launch WebSleuth now? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        main
    fi
}

# ============================================
# CLI MODE
# ============================================
cli_mode() {
    if [ "$1" = "quick" ]; then
        get_target
        quick_scan
        exit 0
    fi
    
    echo "WebSleuth v$VERSION"
    echo "Usage:"
    echo "  websleuth          # Interactive mode"
    echo "  websleuth quick    # Quick scan"
    echo "  websleuth --help   # Show help"
    exit 0
}

# ============================================
# SCRIPT START
# ============================================
if [ "$1" = "--install" ]; then
    install_websleuth
    exit 0
elif [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    echo "WebSleuth v$VERSION - Web Reconnaissance Tool"
    echo "Author: $AUTHOR"
    echo ""
    echo "Usage:"
    echo "  websleuth          # Launch interactive mode"
    echo "  websleuth --install # Install WebSleuth"
    echo "  websleuth quick    # Quick scan mode"
    echo ""
    echo "Interactive mode provides full menu with all features."
    exit 0
elif [ -n "$1" ]; then
    cli_mode "$@"
fi

# Check if installed
if [ ! -f "/usr/local/bin/websleuth" ] && [ "$0" != "./websleuth.sh" ]; then
    echo -e "${YELLOW}WebSleuth not installed. Run with --install first.${NC}"
    exit 1
fi

# Start main program
main