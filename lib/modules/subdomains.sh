#!/bin/bash

# ============================================
# WebSleuth - Subdomain Finder Module
# ============================================

# ============================================
# SUBDOMAIN FINDER
# ============================================
subdomain_finder() {
    echo -e "\n${GREEN}${BOLD}[SUBDOMAIN FINDER]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    echo -e "\n${CYAN}Looking for subdomains of $TARGET...${NC}"
    
    setup_scan_dir "subdomains"
    
    echo -e "${WHITE}Using multiple discovery methods...${NC}\n"
    
    # Method 1: Common subdomains
    echo -e "${WHITE}[1/3]${NC} Checking common subdomains..."
    check_common_subdomains
    
    # Method 2: Certificate transparency
    echo -e "${WHITE}[2/3]${NC} Checking certificate transparency..."
    check_certificate_transparency
    
    # Method 3: DNS brute force
    echo -e "${WHITE}[3/3]${NC} DNS brute force..."
    dns_bruteforce
    
    # Combine results
    combine_subdomain_results
    
    # Generate report
    generate_html_report "subdomains"
    
    show_subdomain_results
}

# ============================================
# CHECK COMMON SUBDOMAINS
# ============================================
check_common_subdomains() {
    local SUB_FILE="$SCAN_DIR/subdomains_common.txt"
    
    generate_subdomain_wordlist
    
    echo "=== COMMON SUBDOMAIN CHECK ===" > "$SUB_FILE"
    echo "Target: $TARGET" >> "$SUB_FILE"
    echo "Time: $(date)" >> "$SUB_FILE"
    echo "" >> "$SUB_FILE"
    
    local found=0
    local total=$(wc -l < "$SCAN_DIR/subdomain_wordlist.txt")
    local current=0
    
    while read -r sub; do
        ((current++))
        
        # Check if subdomain resolves
        if host "$sub.$TARGET" &>/dev/null; then
            # Get IP
            local ip=$(dig +short "$sub.$TARGET" | head -1)
            
            # Check HTTP response
            local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$sub.$TARGET" --connect-timeout 3 2>/dev/null || echo "000")
            
            echo "$sub.$TARGET | IP: $ip | HTTP: $status" >> "$SUB_FILE"
            log_success "$sub.$TARGET (HTTP $status)"
            ((found++))
        fi
        
        # Show progress every 10 items
        if ((current % 10 == 0)); then
            echo -ne "\r  ${DIM}Progress: $current/$total${NC}"
        fi
        
    done < "$SCAN_DIR/subdomain_wordlist.txt"
    
    echo -e "\r  ${GREEN}Checked $total subdomains, found $found${NC}"
}

# ============================================
# CERTIFICATE TRANSPARENCY
# ============================================
check_certificate_transparency() {
    local SUB_FILE="$SCAN_DIR/subdomains_crt.txt"
    
    echo "=== CERTIFICATE TRANSPARENCY ===" > "$SUB_FILE"
    echo "Source: crt.sh" >> "$SUB_FILE"
    echo "" >> "$SUB_FILE"
    
    log_step "Querying crt.sh..."
    
    # Query crt.sh API
    local response=$(curl -s "https://crt.sh/?q=%25.$TARGET&output=json" --connect-timeout 10 2>/dev/null)
    
    if [ -n "$response" ] && [ "$response" != "null" ]; then
        # Extract unique domains
        echo "$response" | jq -r '.[].name_value' 2>/dev/null | \
            sort -u | \
            grep -v "^\*" | \
            grep "$TARGET$" >> "$SUB_FILE" 2>/dev/null
        
        local count=$(grep -c "$TARGET" "$SUB_FILE" 2>/dev/null || echo "0")
        log_success "Found $count domains from certificate transparency"
    else
        log_warning "Could not fetch certificate transparency data"
    fi
}

# ============================================
# DNS BRUTE FORCE
# ============================================
dns_bruteforce() {
    local SUB_FILE="$SCAN_DIR/subdomains_dns.txt"
    
    echo "=== DNS BRUTE FORCE ===" > "$SUB_FILE"
    echo "" >> "$SUB_FILE"
    
    # Extended wordlist for brute force
    local extra_subs=(
        "www" "mail" "ftp" "admin" "api" "dev" "test" "staging"
        "prod" "blog" "forum" "shop" "app" "mobile" "m" "static"
        "cdn" "assets" "media" "images" "ns1" "ns2" "dns" "mx"
        "smtp" "pop" "imap" "webmail" "cpanel" "whm" "remote"
        "vpn" "portal" "secure" "beta" "demo" "qa" "uat" "git"
        "jenkins" "ci" "docker" "monitor" "status" "wiki" "docs"
        "support" "help" "cloud" "backup" "db" "database" "sql"
    )
    
    local found=0
    
    for sub in "${extra_subs[@]}"; do
        if host "$sub.$TARGET" &>/dev/null; then
            local ip=$(dig +short "$sub.$TARGET" | head -1)
            echo "$sub.$TARGET | $ip" >> "$SUB_FILE"
            ((found++))
        fi
    done
    
    log_success "DNS brute force found $found additional subdomains"
}

# ============================================
# COMBINE RESULTS
# ============================================
combine_subdomain_results() {
    local RESULTS_FILE="$SCAN_DIR/subdomains_final.txt"
    
    log_step "Combining and deduplicating results..."
    
    # Create empty file
    > "$RESULTS_FILE"
    
    # Combine all results
    for file in "$SCAN_DIR"/subdomains_*.txt; do
        if [ -f "$file" ] && [ "$file" != "$RESULTS_FILE" ]; then
            # Extract just the domain names
            grep -oE "[a-zA-Z0-9.-]+\.$TARGET" "$file" >> "$RESULTS_FILE" 2>/dev/null
        fi
    done
    
    # Sort and remove duplicates
    sort -u "$RESULTS_FILE" -o "$RESULTS_FILE"
    
    local count=$(wc -l < "$RESULTS_FILE" 2>/dev/null || echo "0")
    log_success "Total unique subdomains: $count"
}

# ============================================
# SHOW RESULTS
# ============================================
show_subdomain_results() {
    local duration=$(get_scan_duration)
    
    echo -e "\n${GREEN}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}${BOLD}║             ✅ SUBDOMAIN SCAN COMPLETED!                 ║${NC}"
    echo -e "${GREEN}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    
    if [ -f "$SCAN_DIR/subdomains_final.txt" ] && [ -s "$SCAN_DIR/subdomains_final.txt" ]; then
        local count=$(wc -l < "$SCAN_DIR/subdomains_final.txt")
        
        echo -e "\n${WHITE}${BOLD}🌐 Found $count subdomain(s):${NC}"
        echo -e "${YELLOW}────────────────────────────────────────────${NC}"
        
        # Display subdomains
        cat "$SCAN_DIR/subdomains_final.txt" | while read -r sub; do
            echo -e "  ${GREEN}•${NC} $sub"
        done
        
        echo -e "\n${WHITE}Results saved to: ${CYAN}$SCAN_DIR/subdomains_final.txt${NC}"
    else
        echo -e "\n${YELLOW}No subdomains found.${NC}"
    fi
    
    echo -e "\n${WHITE}Duration: ${CYAN}${duration}s${NC}"
    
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
