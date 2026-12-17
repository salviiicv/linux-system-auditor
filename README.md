# Linux System Auditor

![Version](https://img.shields.io/badge/version-0.5.0-blue)
![Language](https://img.shields.io/badge/language-Bash-green)
![Platform](https://img.shields.io/badge/platform-Linux-orange)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

## Overview

Linux System Auditor is a lightweight command-line tool
designed to collect system information from Linux machines.

The project aims to simplify system administration and
automate basic system auditing tasks.

## Features

### System Information

- Hostname detection
- Operating system identification
- Kernel version detection
- System architecture detection
- Current user identification
- Audit date and time
- System uptime

### Resource Monitoring

- CPU model identification
- CPU cores and sockets detection
- Available logical CPUs
- CPU usage percentage
- RAM usage and availability
- Swap memory monitoring
- Disk space and filesystem usage

### Network Monitoring

- Network interface detection
- IPv4 and IPv6 address identification
- MAC address detection
- IPv4 default gateway detection
- DNS resolver identification
- Gateway connectivity checks
- External IP connectivity checks
- Name resolution checks
- TCP and UDP listening sockets

### Service Monitoring

- SSH service status
- Cron service status
- Systemd Journald service status
- Missing service detection
- Systemd availability checks

### Security Auditing

- Execution privilege detection
- Local user account auditing
- Privileged account detection
- Sudo group membership inspection
- Sensitive file permission auditing
- SSH security configuration auditing
- UFW and nftables inspection
- Failed SSH password attempts (last 24 hours)
- Pending package updates detection
- Security audit summary

### Report Generation

- Command-line argument processing
- Built-in help menu
- Program version information
- TXT report export
- JSON report export
- HTML report export with CSS styling
- Automatic report directory creation
- Unique report filenames
- Secure file and directory permissions
- Separate administrative reports

## Requirements

- Linux operating system
- Bash
- Standard Linux utilities
- iproute2
- iputils-ping

### Optional Dependencies

- systemd and journalctl
- OpenSSH Server
- UFW
- nftables
- APT package manager
- Python 3 (required for JSON and HTML export)

Tested on Debian 13.

Root privileges are required for some security checks.

## Installation

Clone the repository:

```bash
git clone https://www.github.com/salviiicv/linux-system-auditor.git
cd linux-system-auditor
```

Grant execution permissions:

```bash
chmod +x src/sysaudit.sh
```

## Usage

Run a standard system audit:

```bash
./src/sysaudit.sh
```

Run an extended audit with administrative privileges:

```bash
sudo ./src/sysaudit.sh
```

### Command-Line Options

| Option | Description |
|--------|-------------|
| --audit | Run a complete system audit |
| --help | Display help information |
| --version | Display program version |
| --txt | Export audit report to TXT |
| --json | Export audit report to JSON |
| --html | Export audit report to HTML |

### Report Generation

```bash
./src/sysaudit.sh --txt
./src/sysaudit.sh --json
./src/sysaudit.sh --html
```

Generate reports with administrative privileges:

```bash
sudo ./src/sysaudit.sh --txt
sudo ./src/sysaudit.sh --json
sudo ./src/sysaudit.sh --html
```

### Report Storage

Standard reports are stored in:

```text
./reports/
```

Administrative reports are stored in:

```text
/root/linux-system-auditor-reports/
```

Report filenames include the hostname, date, time
and a randomly generated identifier.

### Security Considerations

- System auditing is read-only
- Report directories use permissions 700.
- Report files use permissions 600.
- Administrative reports are stored outside the repository.
- Reports are not encrypted.
- Only execute trusted code with root privileges.
- Never publish sensitive audit results without reviewing them.
- Security checks do not guarantee complete system protection.

## Roadmap

- [x] Basic system information
- [x] CPU monitoring
- [x] Memory monitoring
- [x] Swap monitoring
- [x] Disk usage analysis
- [x] Network information
- [x] Connectivity checks
- [x] Listening ports detection
- [x] Service monitoring
- [x] Security auditing
- [x] Command-line arguments
- [x] TXT report generation
- [x] JSON report generation
- [x] HTML report generation
- [x] Secure report storage
- [ ] Configuration management
- [ ] Automated alerts
- [ ] Automated testing

## Author

Developed by salviiicv.

## License

This project is licensed under the MIT License.
See the LICENSE file for details.
