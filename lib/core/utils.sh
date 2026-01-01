#!/bin/bash

# ============================================
# WebSleuth - Utility Functions
# ============================================

# ============================================
# TARGET INPUT & VALIDATION
# ============================================
get_target() {
    echo -e "\n${CYAN}${BOLD}[TARGET INPUT]${NC}"
    echo -e "${YELLOW}────────────────────────────────────────────${NC}"
    
    while true; do
        echo -e "${WHITE}Enter website URL (without http://):${NC}"
        echo -e "${DIM}Example: example.com or sub.example.com${NC}"
        read -p "> " TARGET
        
        if [[ -z "$TARGET" ]]; then
            log_error "Target cannot be empty!"
            continue
        fi
        
        # Clean input
        TARGET=$(echo "$TARGET" | sed 's#https\?://##' | sed 's#/.*##')
        
        # Validate format
        if [[ ! "$TARGET" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
            log_warning "This doesn't look like a valid domain"
            read -p "Continue anyway? (y/n): " -n 1 -r
            echo
            [[ $REPLY =~ ^[Yy]$ ]] || continue
        fi
        
        # Try to resolve
        log_step "Resolving DNS..."
        IP=$(dig +short "$TARGET" | head -1)
        
        if [[ -n "$IP" ]]; then
            log_success "Resolved to: $IP"
        else
            log_warning "Could not resolve IP"
            IP=""
        fi
        
        # Test connection
        log_step "Testing connection..."
        if curl -s -I "https://$TARGET" --connect-timeout 5 2>/dev/null | grep -q "HTTP"; then
            log_success "Website is accessible (HTTPS)"
        else
            log_warning "Could not connect via HTTPS, trying HTTP..."
            if curl -s -I "http://$TARGET" --connect-timeout 5 2>/dev/null | grep -q "HTTP"; then
                log_success "Accessible via HTTP"
            else
                log_warning "Website may be down or blocking requests"
                read -p "Continue anyway? (y/n): " -n 1 -r
                echo
                [[ $REPLY =~ ^[Yy]$ ]] || continue
            fi
        fi
        
        break
    done
}

# ============================================
# SCAN DIRECTORY SETUP
# ============================================
setup_scan_dir() {
    local scan_type=$1
    SCAN_DIR="$WEBSLEUTH_HOME/scans/${scan_type}_$(date +%Y%m%d_%H%M%S)_${TARGET}"
    mkdir -p "$SCAN_DIR"
    START_TIME=$(date +%s)
}

get_scan_duration() {
    echo $(($(date +%s) - START_TIME))
}

# ============================================
# WORDLIST GENERATION
# ============================================
generate_directory_wordlist() {
    local size=$1
    local output_file="$SCAN_DIR/directory_wordlist.txt"
    
    # Check for external wordlist first
    if [ -f "$WEBSLEUTH_ROOT/wordlists/directories.txt" ]; then
        head -n $size "$WEBSLEUTH_ROOT/wordlists/directories.txt" > "$output_file"
        return
    fi
    
    # Generate built-in wordlist
    cat > "$output_file" << 'EOF'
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
settings
system
tools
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
blog
news
forum
download
downloads
administrator
wp-login
mysql
phpmyadmin
db
database
sql
git
.git
svn
ftp
sftp
ssh
vpn
remote
vnc
rdp
office
bin
cgi-bin
scripts
include
includes
tmp
temp
cache
logs
log
private
public
hidden
secret
secure
auth
oauth
sso
portal
panel
manager
management
console
terminal
shell
exec
run
deploy
staging
dev
development
prod
production
beta
alpha
old
new
bak
backup
archive
EOF

    if [ "$size" -gt 100 ]; then
        cat >> "$output_file" << 'EOF'
wordpress
joomla
drupal
magento
prestashop
opencart
laravel
symfony
django
flask
rails
express
angular
react
vue
node
nodejs
npm
bower
vendor
packages
modules
plugins
extensions
themes
templates
skins
media
files
docs
documentation
wiki
help
faq
kb
knowledge
support
ticket
tickets
issue
issues
bug
bugs
track
tracker
project
projects
task
tasks
todo
todos
note
notes
comment
comments
review
reviews
rating
ratings
vote
votes
poll
polls
survey
surveys
form
forms
submit
upload
uploads
download
downloads
export
import
EOF
    fi
}

generate_subdomain_wordlist() {
    local output_file="$SCAN_DIR/subdomain_wordlist.txt"
    
    if [ -f "$WEBSLEUTH_ROOT/wordlists/subdomains.txt" ]; then
        cat "$WEBSLEUTH_ROOT/wordlists/subdomains.txt" > "$output_file"
        return
    fi
    
    cat > "$output_file" << 'EOF'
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
remote
cdn
static
assets
images
media
files
ns1
ns2
dns
mx
smtp
pop
imap
mobile
m
beta
alpha
demo
sandbox
qa
uat
prod
production
intranet
extranet
wiki
docs
support
help
status
monitor
backup
git
svn
jenkins
ci
docker
k8s
cloud
aws
azure
gcp
EOF
}

generate_files_wordlist() {
    local output_file="$SCAN_DIR/files_wordlist.txt"
    
    cat > "$output_file" << 'EOF'
robots.txt
sitemap.xml
sitemap.html
crossdomain.xml
security.txt
humans.txt
ads.txt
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
.env.local
.env.production
.env.backup
.git/HEAD
.git/config
.gitignore
.svn/entries
.DS_Store
Thumbs.db
package.json
composer.json
Gemfile
requirements.txt
README.md
README.txt
CHANGELOG.md
LICENSE
TODO.txt
backup.sql
database.sql
dump.sql
error.log
access.log
debug.log
EOF
}

# ============================================
# HELPER FUNCTIONS
# ============================================
check_dependency() {
    local cmd=$1
    if ! command -v "$cmd" &> /dev/null; then
        return 1
    fi
    return 0
}

check_all_dependencies() {
    local missing=()
    
    for dep in curl dig host jq; do
        if ! check_dependency "$dep"; then
            missing+=("$dep")
        fi
    done
    
    if [ ${#missing[@]} -gt 0 ]; then
        log_warning "Missing dependencies: ${missing[*]}"
        return 1
    fi
    return 0
}

url_encode() {
    local string="$1"
    printf '%s' "$string" | jq -sRr @uri
}

# ============================================
# RESULT HELPERS
# ============================================
count_results() {
    local file=$1
    local pattern=$2
    
    if [ -f "$file" ]; then
        grep -c "$pattern" "$file" 2>/dev/null || echo "0"
    else
        echo "0"
    fi
}

wait_for_keypress() {
    echo -e "\n${YELLOW}Press Enter to continue...${NC}"
    read
}
