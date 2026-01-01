#!/bin/bash

# ============================================
# WebSleuth - Advanced Discovery Module
# ============================================

# ============================================
# ADVANCED DISCOVERY
# ============================================
advanced_discovery() {
    echo -e "\n${GREEN}${BOLD}[ADVANCED WEB DISCOVERY]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    select_mode
    
    echo -e "\n${CYAN}Starting advanced discovery on $TARGET...${NC}"
    echo -e "${DIM}Mode: $SCAN_MODE${NC}"
    
    setup_scan_dir "advanced"
    
    # Run all modules
    echo -e "\n${WHITE}[1/6]${NC} Comprehensive reconnaissance..."
    run_full_recon
    
    echo -e "${WHITE}[2/6]${NC} Subdomain enumeration..."
    run_subdomain_scan
    
    echo -e "${WHITE}[3/6]${NC} Directory brute force..."
    run_directory_scan
    
    echo -e "${WHITE}[4/6]${NC} File discovery..."
    run_file_scan
    
    echo -e "${WHITE}[5/6]${NC} Security checks..."
    run_security_scan
    
    echo -e "${WHITE}[6/6]${NC} Generating detailed report..."
    generate_html_report "advanced"
    
    show_advanced_results
}

# ============================================
# FULL RECON
# ============================================
run_full_recon() {
    # WhatWeb
    if check_dependency "whatweb"; then
        log_step "Running WhatWeb..."
        whatweb "https://$TARGET" --color=never > "$SCAN_DIR/whatweb.txt" 2>&1
    fi
    
    # WAF detection
    if check_dependency "wafw00f"; then
        log_step "Checking for WAF..."
        wafw00f "https://$TARGET" 2>/dev/null | grep -v "Checking" > "$SCAN_DIR/waf.txt"
    fi
    
    # Headers analysis
    log_step "Analyzing headers..."
    curl -s -I "https://$TARGET" > "$SCAN_DIR/headers.txt" 2>&1
    curl -s -I "http://$TARGET" > "$SCAN_DIR/headers_http.txt" 2>&1
    
    # DNS info
    log_step "Gathering DNS information..."
    {
        echo "=== DNS RECORDS ==="
        dig ANY "$TARGET" +noall +answer 2>&1
        echo ""
        echo "=== NAMESERVERS ==="
        dig NS "$TARGET" +short 2>&1
        echo ""
        echo "=== MX RECORDS ==="
        dig MX "$TARGET" +short 2>&1
    } > "$SCAN_DIR/dns.txt"
    
    log_success "Reconnaissance complete"
}

# ============================================
# RUN SUBDOMAIN SCAN (wrapper)
# ============================================
run_subdomain_scan() {
    check_common_subdomains
    check_certificate_transparency
    dns_bruteforce
    combine_subdomain_results
}

# ============================================
# RUN DIRECTORY SCAN (wrapper)
# ============================================
run_directory_scan() {
    scan_directories
}

# ============================================
# RUN FILE SCAN (wrapper)
# ============================================
run_file_scan() {
    scan_files
    scan_backup_files
}

# ============================================
# RUN SECURITY SCAN (wrapper)
# ============================================
run_security_scan() {
    security_checks
}

# ============================================
# SHOW ADVANCED RESULTS
# ============================================
show_advanced_results() {
    local duration=$(get_scan_duration)
    
    echo -e "\n${GREEN}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}${BOLD}║            ✅ ADVANCED DISCOVERY COMPLETED!              ║${NC}"
    echo -e "${GREEN}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    
    echo -e "\n${WHITE}${BOLD}📊 Scan Summary:${NC}"
    echo -e "  ${WHITE}├─${NC} Target: ${CYAN}$TARGET${NC}"
    echo -e "  ${WHITE}├─${NC} IP: ${CYAN}${IP:-Not resolved}${NC}"
    echo -e "  ${WHITE}├─${NC} Mode: ${CYAN}$SCAN_MODE${NC}"
    echo -e "  ${WHITE}├─${NC} Duration: ${CYAN}${duration}s${NC}"
    echo -e "  ${WHITE}└─${NC} Results: ${CYAN}$SCAN_DIR${NC}"
    
    # Statistics
    echo -e "\n${WHITE}${BOLD}📈 Statistics:${NC}"
    
    local sub_count=$(wc -l < "$SCAN_DIR/subdomains_final.txt" 2>/dev/null || echo "0")
    local dir_count=$(count_results "$SCAN_DIR/directory_results.txt" "HTTP")
    local file_count=$(count_results "$SCAN_DIR/file_results.txt" "FOUND")
    local backup_count=$(count_results "$SCAN_DIR/backup_results.txt" "BACKUP FOUND")
    
    echo -e "  ${WHITE}├─${NC} Subdomains: ${GREEN}$sub_count${NC}"
    echo -e "  ${WHITE}├─${NC} Directories: ${GREEN}$dir_count${NC}"
    echo -e "  ${WHITE}├─${NC} Files: ${GREEN}$file_count${NC}"
    echo -e "  ${WHITE}└─${NC} Backups: ${GREEN}$backup_count${NC}"
    
    # Key findings
    echo -e "\n${WHITE}${BOLD}🔍 Key Findings:${NC}"
    
    # Interesting directories
    if [ -f "$SCAN_DIR/directory_results.txt" ]; then
        grep -iE "admin|login|dashboard|cpanel|wp-admin|api" "$SCAN_DIR/directory_results.txt" 2>/dev/null | head -3 | \
            while read -r line; do
                echo -e "  ${GREEN}•${NC} $line"
            done
    fi
    
    # Sensitive files
    if [ -f "$SCAN_DIR/file_results.txt" ]; then
        grep "FOUND:" "$SCAN_DIR/file_results.txt" 2>/dev/null | head -3 | \
            while read -r line; do
                echo -e "  ${YELLOW}•${NC} $line"
            done
    fi
    
    # Security issues
    if [ -f "$SCAN_DIR/security_issues.txt" ]; then
        grep -i "missing\|vulnerable\|exposed" "$SCAN_DIR/security_issues.txt" 2>/dev/null | head -3 | \
            while read -r line; do
                echo -e "  ${RED}•${NC} $line"
            done
    fi
    
    # Report files
    echo -e "\n${WHITE}${BOLD}📁 Reports:${NC}"
    [ -f "$SCAN_DIR/report.html" ] && echo -e "  ${CYAN}•${NC} HTML Report: $SCAN_DIR/report.html"
    
    # Open report option
    if [ -f "$SCAN_DIR/report.html" ]; then
        echo -e "\n${YELLOW}Open HTML report in browser? (y/n):${NC}"
        read -p "> " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            xdg-open "$SCAN_DIR/report.html" 2>/dev/null || \
            open "$SCAN_DIR/report.html" 2>/dev/null || \
            log_warning "Could not open browser automatically"
        fi
    fi
    
    wait_for_keypress
}
