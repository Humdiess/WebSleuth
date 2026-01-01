#!/bin/bash

# ============================================
# WebSleuth - HTML Report Module (Beautified)
# ============================================

generate_html_report() {
    local scan_type="${1:-quick}"
    local REPORT_FILE="$SCAN_DIR/report.html"
    local duration=$(get_scan_duration)
    
    # Count results
    local sub_count=$(wc -l < "$SCAN_DIR/subdomains_final.txt" 2>/dev/null || echo "0")
    local dir_count=$(count_results "$SCAN_DIR/directory_results.txt" "HTTP" 2>/dev/null || echo "0")
    local file_count=$(count_results "$SCAN_DIR/file_results.txt" "FOUND" 2>/dev/null || echo "0")
    local tech_count=$(grep -c "^✓" "$SCAN_DIR/technologies_detected.txt" 2>/dev/null || echo "0")

    cat > "$REPORT_FILE" << 'HTMLSTART'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>WebSleuth Report</title>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&display=swap" rel="stylesheet">
    <style>
        :root {
            --bg-dark: #0a0a0f;
            --bg-card: rgba(255, 255, 255, 0.03);
            --glass-border: rgba(255, 255, 255, 0.08);
            --glass-shadow: rgba(0, 0, 0, 0.3);
            --text-primary: #ffffff;
            --text-secondary: rgba(255, 255, 255, 0.7);
            --text-muted: rgba(255, 255, 255, 0.4);
            --accent-blue: #3b82f6;
            --accent-purple: #8b5cf6;
            --accent-green: #10b981;
            --accent-red: #ef4444;
            --accent-yellow: #f59e0b;
            --gradient-1: linear-gradient(135deg, #3b82f6, #8b5cf6);
            --gradient-2: linear-gradient(135deg, #10b981, #3b82f6);
        }

        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;
            background: var(--bg-dark);
            color: var(--text-primary);
            min-height: 100vh;
            line-height: 1.6;
        }

        /* Animated Background */
        body::before {
            content: '';
            position: fixed;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            background: 
                radial-gradient(ellipse at 20% 20%, rgba(59, 130, 246, 0.15) 0%, transparent 50%),
                radial-gradient(ellipse at 80% 80%, rgba(139, 92, 246, 0.15) 0%, transparent 50%),
                radial-gradient(ellipse at 50% 50%, rgba(16, 185, 129, 0.05) 0%, transparent 70%);
            pointer-events: none;
            z-index: -1;
        }

        .container {
            max-width: 1400px;
            margin: 0 auto;
            padding: 40px 20px;
        }

        /* Glassmorphism Card */
        .glass-card {
            background: var(--bg-card);
            backdrop-filter: blur(20px);
            -webkit-backdrop-filter: blur(20px);
            border: 1px solid var(--glass-border);
            border-radius: 24px;
            box-shadow: 0 8px 32px var(--glass-shadow);
            overflow: hidden;
        }

        /* Header */
        .header {
            padding: 60px 40px;
            text-align: center;
            background: linear-gradient(180deg, rgba(59, 130, 246, 0.1) 0%, transparent 100%);
            border-bottom: 1px solid var(--glass-border);
        }

        .logo {
            font-size: 3rem;
            margin-bottom: 10px;
        }

        .header h1 {
            font-size: 2.5rem;
            font-weight: 700;
            background: var(--gradient-1);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
            margin-bottom: 10px;
        }

        .header .subtitle {
            color: var(--text-secondary);
            font-size: 1.1rem;
        }

        .target-badge {
            display: inline-flex;
            align-items: center;
            gap: 10px;
            background: rgba(59, 130, 246, 0.2);
            border: 1px solid rgba(59, 130, 246, 0.3);
            padding: 12px 24px;
            border-radius: 50px;
            margin-top: 20px;
            font-family: monospace;
            font-size: 1.1rem;
        }

        /* Stats Grid */
        .stats-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 20px;
            padding: 40px;
        }

        .stat-card {
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid var(--glass-border);
            border-radius: 16px;
            padding: 30px;
            text-align: center;
            transition: all 0.3s ease;
            position: relative;
            overflow: hidden;
        }

        .stat-card::before {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            height: 3px;
            background: var(--gradient-1);
        }

        .stat-card:hover {
            transform: translateY(-5px);
            border-color: rgba(59, 130, 246, 0.3);
            box-shadow: 0 20px 40px rgba(0, 0, 0, 0.3);
        }

        .stat-icon {
            font-size: 2rem;
            margin-bottom: 10px;
        }

        .stat-number {
            font-size: 3rem;
            font-weight: 700;
            background: var(--gradient-1);
            -webkit-background-clip: text;
            -webkit-text-fill-color: transparent;
            background-clip: text;
        }

        .stat-label {
            color: var(--text-muted);
            font-size: 0.9rem;
            text-transform: uppercase;
            letter-spacing: 1px;
            margin-top: 5px;
        }

        /* Section */
        .section {
            padding: 40px;
            border-top: 1px solid var(--glass-border);
        }

        .section h2 {
            display: flex;
            align-items: center;
            gap: 12px;
            font-size: 1.5rem;
            font-weight: 600;
            margin-bottom: 25px;
            color: var(--text-primary);
        }

        .section h2 .icon {
            font-size: 1.3rem;
        }

        /* Table */
        .data-table {
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
        }

        .data-table thead {
            background: rgba(59, 130, 246, 0.1);
        }

        .data-table th {
            padding: 16px 20px;
            text-align: left;
            font-weight: 600;
            color: var(--text-secondary);
            font-size: 0.85rem;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            border-bottom: 1px solid var(--glass-border);
        }

        .data-table td {
            padding: 16px 20px;
            border-bottom: 1px solid rgba(255, 255, 255, 0.03);
            color: var(--text-secondary);
        }

        .data-table tr:hover td {
            background: rgba(255, 255, 255, 0.02);
        }

        .data-table code {
            background: rgba(59, 130, 246, 0.1);
            padding: 4px 10px;
            border-radius: 6px;
            font-family: 'JetBrains Mono', monospace;
            font-size: 0.9rem;
            color: var(--accent-blue);
        }

        /* Status Badges */
        .status-badge {
            display: inline-flex;
            align-items: center;
            padding: 6px 12px;
            border-radius: 20px;
            font-size: 0.8rem;
            font-weight: 500;
        }

        .status-200 {
            background: rgba(16, 185, 129, 0.15);
            color: var(--accent-green);
            border: 1px solid rgba(16, 185, 129, 0.3);
        }

        .status-301, .status-302 {
            background: rgba(245, 158, 11, 0.15);
            color: var(--accent-yellow);
            border: 1px solid rgba(245, 158, 11, 0.3);
        }

        .status-403 {
            background: rgba(239, 68, 68, 0.15);
            color: var(--accent-red);
            border: 1px solid rgba(239, 68, 68, 0.3);
        }

        /* Findings List */
        .findings-list {
            display: flex;
            flex-direction: column;
            gap: 12px;
        }

        .finding-item {
            display: flex;
            align-items: center;
            gap: 15px;
            padding: 16px 20px;
            background: rgba(255, 255, 255, 0.02);
            border: 1px solid var(--glass-border);
            border-radius: 12px;
            transition: all 0.3s ease;
        }

        .finding-item:hover {
            border-color: rgba(59, 130, 246, 0.3);
            transform: translateX(5px);
        }

        .finding-icon {
            width: 40px;
            height: 40px;
            display: flex;
            align-items: center;
            justify-content: center;
            background: var(--gradient-1);
            border-radius: 10px;
            font-size: 1.2rem;
        }

        .finding-content {
            flex: 1;
        }

        .finding-title {
            font-weight: 500;
            margin-bottom: 4px;
        }

        .finding-detail {
            color: var(--text-muted);
            font-size: 0.9rem;
        }

        /* Collapsible Section */
        .collapsible {
            border: 1px solid var(--glass-border);
            border-radius: 12px;
            margin-bottom: 15px;
            overflow: hidden;
        }

        .collapsible-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 20px;
            cursor: pointer;
            background: rgba(255, 255, 255, 0.02);
            transition: background 0.3s ease;
        }

        .collapsible-header:hover {
            background: rgba(255, 255, 255, 0.04);
        }

        .collapsible-content {
            padding: 20px;
            display: none;
            border-top: 1px solid var(--glass-border);
        }

        .collapsible.active .collapsible-content {
            display: block;
        }

        .collapsible-icon {
            transition: transform 0.3s ease;
        }

        .collapsible.active .collapsible-icon {
            transform: rotate(180deg);
        }

        /* Footer */
        .footer {
            text-align: center;
            padding: 40px;
            border-top: 1px solid var(--glass-border);
            color: var(--text-muted);
        }

        .footer a {
            color: var(--accent-blue);
            text-decoration: none;
        }

        /* Responsive */
        @media (max-width: 768px) {
            .header { padding: 40px 20px; }
            .header h1 { font-size: 1.8rem; }
            .stats-grid { grid-template-columns: repeat(2, 1fr); padding: 20px; }
            .section { padding: 20px; }
            .stat-number { font-size: 2rem; }
        }

        /* Print Styles */
        @media print {
            body { background: white; color: black; }
            .glass-card { box-shadow: none; border: 1px solid #ddd; }
        }

        /* Animations */
        @keyframes fadeIn {
            from { opacity: 0; transform: translateY(20px); }
            to { opacity: 1; transform: translateY(0); }
        }

        .glass-card { animation: fadeIn 0.6s ease-out; }
    </style>
</head>
<body>
    <div class="container">
        <div class="glass-card">
HTMLSTART

    # Add header with target info
    cat >> "$REPORT_FILE" << EOF
            <div class="header">
                <div class="logo">🔍</div>
                <h1>WebSleuth Report</h1>
                <p class="subtitle">Web Reconnaissance & Discovery</p>
                <div class="target-badge">
                    <span>🎯</span>
                    <span>${TARGET}</span>
                </div>
            </div>

            <div class="stats-grid">
                <div class="stat-card">
                    <div class="stat-icon">🌐</div>
                    <div class="stat-number">${sub_count}</div>
                    <div class="stat-label">Subdomains</div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon">📁</div>
                    <div class="stat-number">${dir_count}</div>
                    <div class="stat-label">Directories</div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon">📄</div>
                    <div class="stat-number">${file_count}</div>
                    <div class="stat-label">Files</div>
                </div>
                <div class="stat-card">
                    <div class="stat-icon">⏱️</div>
                    <div class="stat-number">${duration}s</div>
                    <div class="stat-label">Duration</div>
                </div>
            </div>

            <div class="section">
                <h2><span class="icon">🎯</span> Scan Information</h2>
                <table class="data-table">
                    <tr><td><strong>Target</strong></td><td><code>${TARGET}</code></td></tr>
                    <tr><td><strong>IP Address</strong></td><td><code>${IP:-Not resolved}</code></td></tr>
                    <tr><td><strong>Scan Type</strong></td><td>${scan_type^} Scan</td></tr>
                    <tr><td><strong>Scan Mode</strong></td><td>${SCAN_MODE}</td></tr>
                    <tr><td><strong>Date</strong></td><td>$(date)</td></tr>
                </table>
            </div>
EOF

    # Add subdomains section if exists
    if [ -f "$SCAN_DIR/subdomains_final.txt" ] && [ -s "$SCAN_DIR/subdomains_final.txt" ]; then
        cat >> "$REPORT_FILE" << 'EOF'
            <div class="section">
                <h2><span class="icon">🌐</span> Discovered Subdomains</h2>
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Subdomain</th>
                            <th>Status</th>
                        </tr>
                    </thead>
                    <tbody>
EOF
        while read -r sub; do
            [ -z "$sub" ] && continue
            cat >> "$REPORT_FILE" << EOF
                        <tr>
                            <td><code>${sub}</code></td>
                            <td><span class="status-badge status-200">Active</span></td>
                        </tr>
EOF
        done < "$SCAN_DIR/subdomains_final.txt"
        
        echo "                    </tbody></table></div>" >> "$REPORT_FILE"
    fi

    # Add directories section
    if [ -f "$SCAN_DIR/directory_results.txt" ]; then
        cat >> "$REPORT_FILE" << 'EOF'
            <div class="section">
                <h2><span class="icon">📁</span> Discovered Directories</h2>
                <div class="findings-list">
EOF
        grep "HTTP" "$SCAN_DIR/directory_results.txt" 2>/dev/null | head -20 | while read -r line; do
            status=$(echo "$line" | grep -oE "HTTP [0-9]+" | awk '{print $2}')
            path=$(echo "$line" | grep -oE "/[^ ]+" | head -1)
            cat >> "$REPORT_FILE" << EOF
                    <div class="finding-item">
                        <div class="finding-icon">📂</div>
                        <div class="finding-content">
                            <div class="finding-title">${path:-$line}</div>
                            <div class="finding-detail">HTTP ${status:-Unknown}</div>
                        </div>
                        <span class="status-badge status-${status:-000}">${status:-?}</span>
                    </div>
EOF
        done
        echo "                </div></div>" >> "$REPORT_FILE"
    fi

    # Add files section
    if [ -f "$SCAN_DIR/file_results.txt" ]; then
        local found_files=$(grep "FOUND:" "$SCAN_DIR/file_results.txt" 2>/dev/null)
        if [ -n "$found_files" ]; then
            cat >> "$REPORT_FILE" << 'EOF'
            <div class="section">
                <h2><span class="icon">📄</span> Discovered Files</h2>
                <div class="findings-list">
EOF
            echo "$found_files" | head -15 | while read -r line; do
                file=$(echo "$line" | sed 's/FOUND: //' | awk '{print $1}')
                cat >> "$REPORT_FILE" << EOF
                    <div class="finding-item">
                        <div class="finding-icon">📄</div>
                        <div class="finding-content">
                            <div class="finding-title">${file}</div>
                            <div class="finding-detail">Accessible</div>
                        </div>
                        <span class="status-badge status-200">200</span>
                    </div>
EOF
            done
            echo "                </div></div>" >> "$REPORT_FILE"
        fi
    fi

    # Add technology section
    if [ -f "$SCAN_DIR/technology.txt" ] || [ -f "$SCAN_DIR/technologies_detected.txt" ]; then
        cat >> "$REPORT_FILE" << 'EOF'
            <div class="section">
                <h2><span class="icon">🛠️</span> Technology Stack</h2>
                <div class="findings-list">
EOF
        tech_file="$SCAN_DIR/technologies_detected.txt"
        [ ! -f "$tech_file" ] && tech_file="$SCAN_DIR/technology.txt"
        
        grep "^✓" "$tech_file" 2>/dev/null | head -10 | while read -r line; do
            tech=$(echo "$line" | sed 's/✓ //')
            cat >> "$REPORT_FILE" << EOF
                    <div class="finding-item">
                        <div class="finding-icon">⚙️</div>
                        <div class="finding-content">
                            <div class="finding-title">${tech}</div>
                            <div class="finding-detail">Detected</div>
                        </div>
                    </div>
EOF
        done
        echo "                </div></div>" >> "$REPORT_FILE"
    fi

    # Add security section if exists
    if [ -f "$SCAN_DIR/security_issues.txt" ]; then
        cat >> "$REPORT_FILE" << 'EOF'
            <div class="section">
                <h2><span class="icon">🔒</span> Security Analysis</h2>
                <div class="findings-list">
EOF
        grep -E "^✓|^✗|^⚠" "$SCAN_DIR/security_issues.txt" 2>/dev/null | while read -r line; do
            if echo "$line" | grep -q "^✓"; then
                icon="✅"
                class="status-200"
            elif echo "$line" | grep -q "^✗"; then
                icon="❌"
                class="status-403"
            else
                icon="⚠️"
                class="status-301"
            fi
            text=$(echo "$line" | sed 's/^[✓✗⚠] //')
            cat >> "$REPORT_FILE" << EOF
                    <div class="finding-item">
                        <div class="finding-icon">${icon}</div>
                        <div class="finding-content">
                            <div class="finding-title">${text}</div>
                        </div>
                    </div>
EOF
        done
        echo "                </div></div>" >> "$REPORT_FILE"
    fi

    # Add footer
    cat >> "$REPORT_FILE" << EOF
            <div class="footer">
                <p>Generated by <strong>WebSleuth v${VERSION}</strong></p>
                <p>Author: <a href="https://github.com/${AUTHOR}">${AUTHOR}</a></p>
                <p style="margin-top: 15px; font-size: 0.85rem;">
                    ⚠️ For authorized testing only. Always obtain proper permission.
                </p>
            </div>
        </div>
    </div>

    <script>
        // Collapsible sections
        document.querySelectorAll('.collapsible-header').forEach(header => {
            header.addEventListener('click', () => {
                header.parentElement.classList.toggle('active');
            });
        });

        // Animate numbers on load
        document.querySelectorAll('.stat-number').forEach(el => {
            const target = parseInt(el.textContent) || 0;
            if (target > 0 && !el.textContent.includes('s')) {
                let current = 0;
                const increment = target / 30;
                const timer = setInterval(() => {
                    current += increment;
                    if (current >= target) {
                        el.textContent = target;
                        clearInterval(timer);
                    } else {
                        el.textContent = Math.floor(current);
                    }
                }, 30);
            }
        });
    </script>
</body>
</html>
EOF

    log_success "HTML report generated: $REPORT_FILE"
}
