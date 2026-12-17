# Linux System Auditor

![Version](https://img.shields.io/badge/version-0.6.0-blue)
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

### Configuration and Automation

- External configuration file
- Safe configuration parsing
- Configuration parameter validation
- Configurable CPU usage alerts
- Configurable RAM usage alerts
- Configurable disk usage alerts
- Resource alert summary
- System logging integration
- Security and resource warning logging
- Configurable report retention
- Expired report preview
- Controlled report cleanup
- Scheduled audits using Cron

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
- logger (for system logging)
- Cron (for scheduled audits)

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
| --retention-preview | List expired reports |
| --retention-cleanup | Remove expired reports |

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

## Configuration

The configuration file is located at:

`config/sysaudit.conf`

| Parameter | Default | Description |
|-----------|---------|-------------|
| CPU_THRESHOLD | 80 | CPU usage alert threshold (%) |
| RAM_THRESHOLD | 95 | RAM usage alert threshold (%) |
| DISK_THRESHOLD | 90 | Disk usage alert threshold (%) |
| ENABLE_LOGGING | true | Enable system logging |
| ENABLE_RETENTION | false | Enable report cleanup |
| REPORT_RETENTION_DAYS | 30 | Report retention period in days |

Configuration values are validated before execution.

Resource thresholds must be integers between 1 and 100.

The report retention period must be between 1 and 3650 days.

## System Logging

View recent application logs:

```bash
sudo journalctl -t linux-system-auditor -n 20 --no-pager
```

The aplication logs execution events, action failures,
resource alerts and security warning counts.

## Report Retention

Preview expired reports:

```bash
./src/sysaudit.sh --retention-preview
```

Remove expired reports:

```bash
./src/sysaudit.sh --retention-cleanup
```

Report cleanup requires ENABLE_RETENTION=true.

Always preview expired reports before running cleanup.

Deleted reports cannot be recovered through this tool

## Scheduled Audits

Edit the user crontab:

```bash
crontab -e
```

Example daily audit at 08:00:

```cron
0 8 * * * cd /path/to/linux-system-auditor && /bin/bash ./src/sysaudit.sh --txt >/dev/null
```

Replace the example path with the actual repository path.

Scheduled audits run with the privilege of the
crontab owner. Report cleanup is not scheduled automatically.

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
- [x] Configuration management
- [x] Configuration validation
- [x] Resource alerts
- [x] System logging
- [x] Report retention
- [x] Cron automation
- [ ] Automated testing
- [ ] Final code review and optimization
- [ ] Stable release v1.0.0

## Author

Developed by salviiicv.

## License

This project is licensed under the MIT License.
See the LICENSE file for details.
