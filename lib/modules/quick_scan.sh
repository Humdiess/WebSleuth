#!/bin/bash

# ============================================
# WebSleuth - Quick Scan Module
# ============================================

# ============================================
# QUICK SCAN
# ============================================
quick_scan() {
    echo -e "\n${GREEN}${BOLD}[QUICK WEB SCAN]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    echo -e "\n${CYAN}Starting quick scan of $TARGET...${NC}"
    
    setup_scan_dir "quick"
    
    # 1. Basic checks
    echo -e "\n${WHITE}[1/4]${NC} Running basic checks..."
    run_basic_checks
    
    # 2. Common directories
    echo -e "${WHITE}[2/4]${NC} Checking common directories..."
    check_common_directories
    
    # 3. Technology detection
    echo -e "${WHITE}[3/4]${NC} Detecting technologies..."
    detect_basic_technology
    
    # 4. Generate report
    echo -e "${WHITE}[4/4]${NC} Generating report..."
    generate_quick_text_report
    generate_html_report "quick"
    
    show_quick_results
}

# ============================================
# BASIC CHECKS
# ============================================
run_basic_checks() {
    local LOG_FILE="$SCAN_DIR/basic_checks.txt"
    
    {
        echo "=== BASIC CHECKS FOR $TARGET ==="
        echo "Time: $(date)"
        echo ""
        
        # HTTP/HTTPS Response
        echo "=== HTTP RESPONSE ==="
        curl -s -I "http://$TARGET" --connect-timeout 5 2>&1 || echo "HTTP connection failed"
        echo ""
        
        echo "=== HTTPS RESPONSE ==="
        curl -s -I "https://$TARGET" --connect-timeout 5 2>&1 || echo "HTTPS connection failed"
        echo ""
        
    } > "$LOG_FILE"
    
    # Common endpoints
    log_step "Checking common endpoints..."
    echo "=== COMMON ENDPOINTS ===" >> "$LOG_FILE"
    
    local endpoints=("/robots.txt" "/sitemap.xml" "/.git/HEAD" "/.env" "/admin" "/login" "/wp-admin")
    
    for endpoint in "${endpoints[@]}"; do
        local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET$endpoint" --connect-timeout 3 2>/dev/null)
        echo "$endpoint: HTTP $status" >> "$LOG_FILE"
        
        if [ "$status" = "200" ] || [ "$status" = "301" ] || [ "$status" = "302" ]; then
            log_success "Found: $endpoint (HTTP $status)"
        fi
    done
}

# ============================================
# COMMON DIRECTORIES CHECK
# ============================================
check_common_directories() {
    local LOG_FILE="$SCAN_DIR/directories.txt"
    
    local dirs=(
        "admin" "wp-admin" "login" "dashboard" "cpanel" "webmail"
        "api" "test" "uploads" "images" "css" "js" "assets"
        "static" "backup" "config" "phpmyadmin" "mysql"
    )
    
    echo "=== DIRECTORY CHECK ===" > "$LOG_FILE"
    echo "Target: $TARGET" >> "$LOG_FILE"
    echo "Time: $(date)" >> "$LOG_FILE"
    echo "" >> "$LOG_FILE"
    
    local found=0
    
    for dir in "${dirs[@]}"; do
        local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/$dir/" --connect-timeout 3 2>/dev/null)
        
        if [ "$status" != "000" ] && [ "$status" != "404" ]; then
            echo "/$dir/ - HTTP $status" >> "$LOG_FILE"
            ((found++))
            
            case $status in
                200) log_success "Found: /$dir/ (HTTP 200)" ;;
                301|302) log_success "Redirect: /$dir/ (HTTP $status)" ;;
                403) log_warning "Forbidden: /$dir/ (HTTP 403)" ;;
            esac
        fi
    done
    
    echo "" >> "$LOG_FILE"
    echo "Total found: $found directories" >> "$LOG_FILE"
}

# ============================================
# BASIC TECHNOLOGY DETECTION
# ============================================
detect_basic_technology() {
    local LOG_FILE="$SCAN_DIR/technology.txt"
    
    {
        echo "=== TECHNOLOGY DETECTION ==="
        echo "Target: $TARGET"
        echo "Time: $(date)"
        echo ""
    } > "$LOG_FILE"
    
    # Server headers
    log_step "Checking server headers..."
    echo "=== SERVER HEADERS ===" >> "$LOG_FILE"
    curl -s -I "https://$TARGET" 2>/dev/null | grep -iE "^(server|x-powered|x-aspnet|x-generator):" >> "$LOG_FILE"
    
    # HTML analysis
    log_step "Analyzing HTML..."
    local html=$(curl -s "https://$TARGET" --connect-timeout 5 2>/dev/null | head -200)
    
    echo "" >> "$LOG_FILE"
    echo "=== CMS DETECTION ===" >> "$LOG_FILE"
    
    # WordPress
    if echo "$html" | grep -qi "wp-content\|wp-includes\|wordpress"; then
        echo "✓ WordPress detected" >> "$LOG_FILE"
        log_success "CMS: WordPress"
    fi
    
    # Joomla
    if echo "$html" | grep -qi "joomla"; then
        echo "✓ Joomla detected" >> "$LOG_FILE"
        log_success "CMS: Joomla"
    fi
    
    # Drupal
    if echo "$html" | grep -qi "drupal"; then
        echo "✓ Drupal detected" >> "$LOG_FILE"
        log_success "CMS: Drupal"
    fi
    
    # Laravel
    if echo "$html" | grep -qi "laravel"; then
        echo "✓ Laravel framework detected" >> "$LOG_FILE"
        log_success "Framework: Laravel"
    fi
    
    # React
    if echo "$html" | grep -qi "react\|__NEXT"; then
        echo "✓ React/Next.js detected" >> "$LOG_FILE"
        log_success "Framework: React/Next.js"
    fi
    
    # Use whatweb if available
    if check_dependency "whatweb"; then
        log_step "Running WhatWeb..."
        echo "" >> "$LOG_FILE"
        echo "=== WHATWEB RESULTS ===" >> "$LOG_FILE"
        whatweb "https://$TARGET" --color=never >> "$LOG_FILE" 2>&1
    fi
}

# ============================================
# SHOW RESULTS
# ============================================
show_quick_results() {
    local duration=$(get_scan_duration)
    
    echo -e "\n${GREEN}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}${BOLD}║               ✅ QUICK SCAN COMPLETED!                    ║${NC}"
    echo -e "${GREEN}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    
    echo -e "\n${WHITE}${BOLD}📊 Scan Summary:${NC}"
    echo -e "  ${WHITE}├─${NC} Target: ${CYAN}$TARGET${NC}"
    echo -e "  ${WHITE}├─${NC} IP: ${CYAN}${IP:-Not resolved}${NC}"
    echo -e "  ${WHITE}├─${NC} Duration: ${CYAN}${duration}s${NC}"
    echo -e "  ${WHITE}└─${NC} Results: ${CYAN}$SCAN_DIR${NC}"
    
    # Show key findings
    echo -e "\n${WHITE}${BOLD}🔍 Key Findings:${NC}"
    
    if [ -f "$SCAN_DIR/directories.txt" ]; then
        local dir_count=$(grep -c "HTTP" "$SCAN_DIR/directories.txt" 2>/dev/null || echo "0")
        echo -e "  ${WHITE}├─${NC} Directories: ${GREEN}$dir_count found${NC}"
    fi
    
    if [ -f "$SCAN_DIR/technology.txt" ]; then
        grep "✓" "$SCAN_DIR/technology.txt" | while read -r line; do
            echo -e "  ${WHITE}├─${NC} ${GREEN}$line${NC}"
        done
    fi
    
    # Report files
    echo -e "\n${WHITE}${BOLD}📁 Reports:${NC}"
    [ -f "$SCAN_DIR/quick_report.txt" ] && echo -e "  ${CYAN}•${NC} Text: $SCAN_DIR/quick_report.txt"
    [ -f "$SCAN_DIR/report.html" ] && echo -e "  ${CYAN}•${NC} HTML: $SCAN_DIR/report.html"
    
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
