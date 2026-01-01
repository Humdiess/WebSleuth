<div align="center">

```
╦ ╦┌─┐┌┐ ╔═╗┬  ┌─┐┬ ┬┌┬┐┬ ┬
║║║├┤ ├┴┐╚═╗│  ├┤ │ │ │ ├─┤
╚╩╝└─┘└─┘╚═╝┴─┘└─┘└─┘ ┴ ┴ ┴
```

# WebSleuth

**Web Reconnaissance & Discovery Tool**

[![Version](https://img.shields.io/badge/version-2.0-blue.svg)](https://github.com/humdiee/websleuth)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Linux-lightgrey.svg)](https://github.com/humdiee/websleuth)
[![Bash](https://img.shields.io/badge/bash-5.0+-orange.svg)](https://www.gnu.org/software/bash/)

*A powerful, modular bash-based web reconnaissance tool for security researchers and penetration testers.*

[Features](#-features) • [Installation](#-installation) • [Usage](#-usage) • [Screenshots](#-screenshots) • [Contributing](#-contributing)

</div>

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| 🔍 **Quick Scan** | Fast website analysis with basic checks |
| 🔬 **Advanced Discovery** | Comprehensive reconnaissance suite |
| 🌐 **Subdomain Finder** | Multi-method subdomain enumeration |
| 📁 **Directory Discovery** | Brute force hidden directories and files |
| 🛠️ **Technology Detection** | Identify CMS, frameworks, and tech stack |
| 🔒 **Security Checks** | Analyze security headers and misconfigurations |
| 📊 **Beautiful Reports** | Modern HTML reports with glassmorphism design |

### Scan Modes

- ⚡ **Light** - Quick checks, minimal traffic
- 🔄 **Normal** - Balanced approach (recommended)
- 🔬 **Deep** - Thorough discovery
- 🥷 **Stealth** - Slow, avoids detection

---

## 📦 Installation

### One-liner Install

```bash
git clone https://github.com/Humdiess/WebSleuth.git && cd websleuth && sudo ./install.sh
```

### Manual Installation

```bash
# Clone the repository
git clone https://github.com/Humdiess/WebSleuth.git
cd websleuth

# Run the installer
sudo ./install.sh
```

### Verify Installation

```bash
websleuth --version
# Output: WebSleuth v2.0
```

### Uninstall

```bash
sudo ./install.sh --uninstall
```

---

## 🚀 Usage

### Interactive Mode

```bash
websleuth
```

This launches the interactive menu where you can select scan options.

### Quick Scan

```bash
websleuth quick
```

Quickly scan a target with basic checks.

### Command Line Options

```
Usage:
  websleuth              # Launch interactive mode
  websleuth quick        # Quick scan mode
  websleuth -t <target>  # Set target
  websleuth --version    # Show version
  websleuth --help       # Show help
```

### Example Workflow

1. **Start WebSleuth**: `websleuth`
2. **Select Quick Scan** (option 1)
3. **Enter target**: `example.com`
4. **View results** in terminal or HTML report

---

## 📸 Screenshots

### Main Menu
```
╔══════════════════════════════════════════════════════════╗
║                    🔍 MAIN MENU                           ║
╠══════════════════════════════════════════════════════════╣
║  1. ⚡ Quick Web Scan                                     ║
║  2. 🔬 Advanced Web Discovery                             ║
║  3. 🌐 Subdomain Finder                                   ║
║  4. 📁 Directory & File Discovery                         ║
║  5. 🛠️  Technology Detection                               ║
╠══════════════════════════════════════════════════════════╣
║  6. 📊 View Previous Scans                                ║
║  7. ⚙️  Settings & Configuration                          ║
║  8. ❓ Help & About                                       ║
║  9. 🚪 Exit                                               ║
╚══════════════════════════════════════════════════════════╝
```

### HTML Report Preview
- 🌙 Dark mode glassmorphism design
- 📊 Animated statistics cards
- 📋 Interactive sortable tables
- 📱 Fully responsive layout

---

## 📂 Project Structure

```
websleuth/
├── bin/
│   └── websleuth          # Main entry point
├── lib/
│   ├── core/
│   │   ├── init.sh        # Config & initialization
│   │   ├── ui.sh          # Colors, banner, menus
│   │   └── utils.sh       # Utility functions
│   ├── modules/
│   │   ├── quick_scan.sh  # Quick scan
│   │   ├── advanced.sh    # Advanced discovery
│   │   ├── subdomains.sh  # Subdomain finder
│   │   ├── directories.sh # Directory discovery
│   │   ├── technology.sh  # Tech detection
│   │   └── security.sh    # Security checks
│   └── reports/
│       ├── text_report.sh # Text reports
│       └── html_report.sh # HTML generation
├── wordlists/             # Custom wordlists
├── install.sh             # Installer
└── README.md              # This file
```

---

## 🔧 Dependencies

| Tool | Required | Purpose |
|------|----------|---------|
| `curl` | ✅ | HTTP requests |
| `dig` / `host` | ✅ | DNS lookups |
| `jq` | ✅ | JSON parsing |
| `ffuf` | ⭕ Optional | Fast fuzzing |
| `whatweb` | ⭕ Optional | Technology detection |
| `wafw00f` | ⭕ Optional | WAF detection |

Dependencies are automatically installed during `./install.sh`.

---

## ⚙️ Configuration

Configuration file: `~/.websleuth.conf`

```bash
# Default Settings
DEFAULT_SCAN_MODE="normal"
DEFAULT_OUTPUT_FORMAT="html"

# Performance
MAX_THREADS=10
DEFAULT_DELAY="0.3-1"
REQUEST_TIMEOUT=10

# Features
AUTO_OPEN_REPORTS=true
SAVE_SCAN_HISTORY=true
```

Scan history and reports: `~/.websleuth/scans/`

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## ⚠️ Disclaimer

**This tool is for educational and authorized testing purposes only.**

- Always obtain proper authorization before scanning any website
- Unauthorized scanning is illegal and unethical
- The author is not responsible for any misuse of this tool
- Use responsibly and ethically

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 👨‍💻 Author

**humdiee** ([@humdiee](https://github.com/Humdiess))

---

<div align="center">

**⭐ Star this repo if you found it useful!**

Made with ❤️ for the security community

</div>
