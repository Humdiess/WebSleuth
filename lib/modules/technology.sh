#!/bin/bash

# ============================================
# WebSleuth - Technology Detection Module
# ============================================

technology_detection() {
    echo -e "\n${GREEN}${BOLD}[TECHNOLOGY DETECTION]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    [ -z "$TARGET" ] && get_target
    
    echo -e "\n${CYAN}Detecting technologies on $TARGET...${NC}"
    
    setup_scan_dir "technology"
    detect_all_technologies
    generate_html_report "technology"
    show_technology_results
}

detect_all_technologies() {
    local TECH_FILE="$SCAN_DIR/technologies_detected.txt"
    
    echo "=== TECHNOLOGY DETECTION ===" > "$TECH_FILE"
    echo "Target: $TARGET" >> "$TECH_FILE"
    echo "Time: $(date)" >> "$TECH_FILE"
    echo "" >> "$TECH_FILE"
    
    local headers=$(curl -s -I "https://$TARGET" --connect-timeout 5 2>/dev/null)
    local html=$(curl -s "https://$TARGET" --connect-timeout 10 2>/dev/null | head -500)
    
    # Server
    log_step "Analyzing headers..."
    echo "=== SERVER ===" >> "$TECH_FILE"
    echo "$headers" | grep -iE "^(server|x-powered):" >> "$TECH_FILE"
    
    # CMS Detection
    log_step "Detecting CMS..."
    echo "" >> "$TECH_FILE"
    echo "=== CMS ===" >> "$TECH_FILE"
    
    echo "$html" | grep -qiE "wp-content|wp-includes" && echo "✓ WordPress" >> "$TECH_FILE"
    echo "$html" | grep -qi "joomla" && echo "✓ Joomla" >> "$TECH_FILE"
    echo "$html" | grep -qi "drupal" && echo "✓ Drupal" >> "$TECH_FILE"
    echo "$html" | grep -qi "shopify" && echo "✓ Shopify" >> "$TECH_FILE"
    
    # Frameworks
    log_step "Detecting frameworks..."
    echo "" >> "$TECH_FILE"
    echo "=== FRAMEWORKS ===" >> "$TECH_FILE"
    
    echo "$html" | grep -qiE "__NEXT|react" && echo "✓ React/Next.js" >> "$TECH_FILE"
    echo "$html" | grep -qiE "vue|nuxt" && echo "✓ Vue.js" >> "$TECH_FILE"
    echo "$html" | grep -qi "angular" && echo "✓ Angular" >> "$TECH_FILE"
    echo "$headers" | grep -qi "laravel" && echo "✓ Laravel" >> "$TECH_FILE"
    
    # CDN
    log_step "Detecting CDN..."
    echo "" >> "$TECH_FILE"
    echo "=== CDN ===" >> "$TECH_FILE"
    
    echo "$headers" | grep -qi "cloudflare" && echo "✓ Cloudflare" >> "$TECH_FILE"
    echo "$headers" | grep -qi "cloudfront" && echo "✓ AWS CloudFront" >> "$TECH_FILE"
    
    # WhatWeb
    if check_dependency "whatweb"; then
        log_step "Running WhatWeb..."
        echo "" >> "$TECH_FILE"
        echo "=== WHATWEB ===" >> "$TECH_FILE"
        whatweb "https://$TARGET" --color=never >> "$TECH_FILE" 2>&1
    fi
    
    log_success "Detection complete"
}

show_technology_results() {
    local duration=$(get_scan_duration)
    
    echo -e "\n${GREEN}${BOLD}✅ TECHNOLOGY DETECTION COMPLETED${NC}"
    echo -e "\n${WHITE}${BOLD}🛠️ Detected:${NC}"
    
    [ -f "$SCAN_DIR/technologies_detected.txt" ] && \
        grep "^✓" "$SCAN_DIR/technologies_detected.txt" | while read -r line; do
            echo -e "  ${GREEN}$line${NC}"
        done
    
    echo -e "\n${WHITE}Duration: ${CYAN}${duration}s${NC}"
    echo -e "${WHITE}Report: ${CYAN}$SCAN_DIR/report.html${NC}"
    
    wait_for_keypress
}
