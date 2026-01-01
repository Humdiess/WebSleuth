#!/bin/bash

# ============================================
# WebSleuth - Directory Discovery Module
# ============================================

# ============================================
# DIRECTORY DISCOVERY
# ============================================
directory_discovery() {
    echo -e "\n${GREEN}${BOLD}[DIRECTORY & FILE DISCOVERY]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    if [ -z "$TARGET" ]; then
        get_target
    fi
    
    select_mode
    
    echo -e "\n${CYAN}Discovering directories and files on $TARGET...${NC}"
    
    setup_scan_dir "directories"
    
    # Set parameters based on mode
    case $SCAN_MODE in
        "light")   THREADS=5;  DELAY="0.1"; WL_SIZE=50 ;;
        "normal")  THREADS=10; DELAY="0.3"; WL_SIZE=100 ;;
        "deep")    THREADS=15; DELAY="0.5"; WL_SIZE=300 ;;
        "stealth") THREADS=2;  DELAY="2";   WL_SIZE=100 ;;
    esac
    
    echo -e "${DIM}Threads: $THREADS | Delay: ${DELAY}s | Wordlist: $WL_SIZE entries${NC}\n"
    
    # Common directories
    echo -e "${WHITE}[1/3]${NC} Scanning directories..."
    scan_directories
    
    # Common files
    echo -e "${WHITE}[2/3]${NC} Checking common files..."
    scan_files
    
    # Backup files
    echo -e "${WHITE}[3/3]${NC} Looking for backup files..."
    scan_backup_files
    
    # Generate report
    generate_html_report "directories"
    
    show_directory_results
}

# ============================================
# SCAN DIRECTORIES
# ============================================
scan_directories() {
    local DIR_FILE="$SCAN_DIR/directory_results.txt"
    
    # Generate wordlist
    generate_directory_wordlist $WL_SIZE
    
    echo "=== DIRECTORY SCAN RESULTS ===" > "$DIR_FILE"
    echo "Target: $TARGET" >> "$DIR_FILE"
    echo "Mode: $SCAN_MODE" >> "$DIR_FILE"
    echo "Time: $(date)" >> "$DIR_FILE"
    echo "" >> "$DIR_FILE"
    
    # Use ffuf if available
    if check_dependency "ffuf"; then
        log_step "Using FFUF for directory scanning..."
        
        ffuf -u "https://$TARGET/FUZZ/" \
             -w "$SCAN_DIR/directory_wordlist.txt" \
             -t $THREADS \
             -p $DELAY \
             -mc 200,301,302,403 \
             -o "$SCAN_DIR/ffuf_dirs.json" \
             -of json \
             -s 2>/dev/null
        
        # Extract results
        if [ -f "$SCAN_DIR/ffuf_dirs.json" ]; then
            jq -r '.results[] | "\(.status) - \(.url)"' "$SCAN_DIR/ffuf_dirs.json" >> "$DIR_FILE" 2>/dev/null
        fi
    else
        # Fallback to curl
        log_step "Using curl for directory scanning..."
        
        local total=$(wc -l < "$SCAN_DIR/directory_wordlist.txt")
        local current=0
        local found=0
        
        while read -r dir; do
            ((current++))
            
            local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/$dir/" --connect-timeout 3 2>/dev/null)
            
            if [ "$status" = "200" ] || [ "$status" = "301" ] || [ "$status" = "302" ] || [ "$status" = "403" ]; then
                echo "HTTP $status - /$dir/" >> "$DIR_FILE"
                log_success "/$dir/ (HTTP $status)"
                ((found++))
            fi
            
            # Progress
            if ((current % 20 == 0)); then
                echo -ne "\r  ${DIM}Progress: $current/$total | Found: $found${NC}"
            fi
            
            sleep $DELAY
        done < "$SCAN_DIR/directory_wordlist.txt"
        
        echo -e "\r  ${GREEN}Scanned $total directories, found $found${NC}    "
    fi
}

# ============================================
# SCAN FILES
# ============================================
scan_files() {
    local FILE_RESULTS="$SCAN_DIR/file_results.txt"
    
    # Generate files wordlist
    generate_files_wordlist
    
    echo "=== FILE SCAN RESULTS ===" > "$FILE_RESULTS"
    echo "Target: $TARGET" >> "$FILE_RESULTS"
    echo "Time: $(date)" >> "$FILE_RESULTS"
    echo "" >> "$FILE_RESULTS"
    
    local found=0
    
    while read -r file; do
        local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/$file" --connect-timeout 3 2>/dev/null)
        
        if [ "$status" = "200" ]; then
            echo "FOUND: /$file (HTTP $status)" >> "$FILE_RESULTS"
            log_success "Found: /$file"
            ((found++))
        elif [ "$status" = "403" ]; then
            echo "FORBIDDEN: /$file (HTTP 403)" >> "$FILE_RESULTS"
            log_warning "Forbidden: /$file"
        fi
        
        sleep 0.1
    done < "$SCAN_DIR/files_wordlist.txt"
    
    echo "" >> "$FILE_RESULTS"
    echo "Total found: $found files" >> "$FILE_RESULTS"
}

# ============================================
# SCAN BACKUP FILES
# ============================================
scan_backup_files() {
    local BACKUP_FILE="$SCAN_DIR/backup_results.txt"
    
    echo "=== BACKUP FILE SCAN ===" > "$BACKUP_FILE"
    echo "Time: $(date)" >> "$BACKUP_FILE"
    echo "" >> "$BACKUP_FILE"
    
    # Backup extensions
    local extensions=(".bak" ".backup" ".old" ".orig" ".copy" ".tmp" ".swp" "~" ".save")
    
    # Check common backup files
    local backup_files=(
        "backup.zip" "backup.tar.gz" "backup.sql" "database.sql"
        "db.sql" "dump.sql" "site.zip" "www.zip" "public.zip"
        "config.php.bak" "wp-config.php.bak" ".env.backup"
    )
    
    local found=0
    
    for file in "${backup_files[@]}"; do
        local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/$file" --connect-timeout 3 2>/dev/null)
        
        if [ "$status" = "200" ]; then
            echo "BACKUP FOUND: /$file (HTTP 200)" >> "$BACKUP_FILE"
            log_success "Backup: /$file"
            ((found++))
        fi
    done
    
    # Check discovered files with backup extensions
    if [ -f "$SCAN_DIR/file_results.txt" ]; then
        while read -r line; do
            if echo "$line" | grep -q "FOUND:"; then
                local file=$(echo "$line" | awk '{print $2}' | sed 's#^/##')
                
                for ext in "${extensions[@]}"; do
                    local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/${file}${ext}" --connect-timeout 3 2>/dev/null)
                    
                    if [ "$status" = "200" ]; then
                        echo "BACKUP FOUND: /${file}${ext}" >> "$BACKUP_FILE"
                        log_success "Backup: /${file}${ext}"
                        ((found++))
                    fi
                done
            fi
        done < "$SCAN_DIR/file_results.txt"
    fi
    
    echo "" >> "$BACKUP_FILE"
    echo "Total backups found: $found" >> "$BACKUP_FILE"
}

# ============================================
# SHOW RESULTS
# ============================================
show_directory_results() {
    local duration=$(get_scan_duration)
    
    echo -e "\n${GREEN}${BOLD}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}${BOLD}║            ✅ DIRECTORY SCAN COMPLETED!                  ║${NC}"
    echo -e "${GREEN}${BOLD}╚══════════════════════════════════════════════════════════╝${NC}"
    
    # Count results
    local dir_count=$(count_results "$SCAN_DIR/directory_results.txt" "HTTP")
    local file_count=$(count_results "$SCAN_DIR/file_results.txt" "FOUND")
    local backup_count=$(count_results "$SCAN_DIR/backup_results.txt" "BACKUP FOUND")
    
    echo -e "\n${WHITE}${BOLD}📊 Statistics:${NC}"
    echo -e "  ${WHITE}├─${NC} Directories: ${GREEN}$dir_count${NC}"
    echo -e "  ${WHITE}├─${NC} Files: ${GREEN}$file_count${NC}"
    echo -e "  ${WHITE}├─${NC} Backups: ${YELLOW}$backup_count${NC}"
    echo -e "  ${WHITE}└─${NC} Duration: ${CYAN}${duration}s${NC}"
    
    # Interesting findings
    if [ "$dir_count" -gt 0 ]; then
        echo -e "\n${WHITE}${BOLD}🎯 Interesting directories:${NC}"
        grep -iE "admin|login|dashboard|cpanel|wp-admin|api|phpmyadmin" "$SCAN_DIR/directory_results.txt" 2>/dev/null | head -5 | \
            while read -r line; do
                echo -e "  ${GREEN}•${NC} $line"
            done
    fi
    
    if [ "$file_count" -gt 0 ]; then
        echo -e "\n${WHITE}${BOLD}📄 Files found:${NC}"
        grep "FOUND:" "$SCAN_DIR/file_results.txt" 2>/dev/null | head -5 | \
            while read -r line; do
                echo -e "  ${YELLOW}•${NC} $line"
            done
    fi
    
    if [ "$backup_count" -gt 0 ]; then
        echo -e "\n${WHITE}${BOLD}💾 Backup files:${NC}"
        grep "BACKUP FOUND:" "$SCAN_DIR/backup_results.txt" 2>/dev/null | head -5 | \
            while read -r line; do
                echo -e "  ${RED}•${NC} $line"
            done
    fi
    
    echo -e "\n${WHITE}📁 Full results: ${CYAN}$SCAN_DIR/${NC}"
    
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
