#!/bin/bash

# ============================================
# WebSleuth - Security Checks Module
# ============================================

security_checks() {
    local SEC_FILE="$SCAN_DIR/security_issues.txt"
    
    {
        echo "=== SECURITY CHECKS ==="
        echo "Target: $TARGET"
        echo "Time: $(date)"
        echo ""
    } > "$SEC_FILE"
    
    # Security Headers
    log_step "Checking security headers..."
    echo "=== SECURITY HEADERS ===" >> "$SEC_FILE"
    
    local headers=$(curl -s -I "https://$TARGET" --connect-timeout 5 2>/dev/null)
    
    # Check each header
    local required_headers=(
        "Strict-Transport-Security"
        "X-Frame-Options"
        "X-Content-Type-Options"
        "X-XSS-Protection"
        "Content-Security-Policy"
        "Referrer-Policy"
    )
    
    for header in "${required_headers[@]}"; do
        if echo "$headers" | grep -qi "$header"; then
            echo "✓ $header: Present" >> "$SEC_FILE"
        else
            echo "✗ $header: MISSING" >> "$SEC_FILE"
        fi
    done
    
    # SSL Check
    log_step "Checking SSL/TLS..."
    echo "" >> "$SEC_FILE"
    echo "=== SSL/TLS ===" >> "$SEC_FILE"
    
    if curl -s -I "https://$TARGET" --connect-timeout 5 &>/dev/null; then
        echo "✓ HTTPS enabled" >> "$SEC_FILE"
    else
        echo "✗ HTTPS not accessible" >> "$SEC_FILE"
    fi
    
    # HTTP to HTTPS redirect
    local http_response=$(curl -s -I "http://$TARGET" --connect-timeout 5 2>/dev/null | head -1)
    if echo "$http_response" | grep -qE "301|302"; then
        echo "✓ HTTP redirects to HTTPS" >> "$SEC_FILE"
    else
        echo "⚠ No HTTP to HTTPS redirect" >> "$SEC_FILE"
    fi
    
    # Open Redirect Check
    log_step "Checking for open redirects..."
    echo "" >> "$SEC_FILE"
    echo "=== OPEN REDIRECT CHECK ===" >> "$SEC_FILE"
    
    local params=("redirect" "url" "goto" "next" "return" "redir")
    for param in "${params[@]}"; do
        local status=$(curl -s -o /dev/null -w "%{http_code}" "https://$TARGET/?$param=https://evil.com" --connect-timeout 3 2>/dev/null)
        if [ "$status" = "302" ] || [ "$status" = "301" ]; then
            echo "⚠ Possible open redirect: ?$param" >> "$SEC_FILE"
        fi
    done
    
    log_success "Security checks complete"
}
