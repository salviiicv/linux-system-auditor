# Linux System Auditor

![Version](https://img.shields.io/badge/version-1.0.0-blue)
![Language](https://img.shields.io/badge/language-Bash-green)
![Platform](https://img.shields.io/badge/platform-Linux-orange)
![Tests](https://img.shields.io/badge/tests-25-blue)
![License](https://img.shields.io/badge/license-MIT-lightgrey)
[![CI](https://github.com/salviiicv/linux-system-auditor/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/salviiicv/linux-system-auditor/actions/workflows/ci.yml)

A lightweight command-line tool for Linux system monitoring,
security auditing, automated reporting and report management.

Developed in Bash with Python 3 support for structured reports.

## Overview

Linux System Auditor provides system administrators with
a centralized tool to inspect Linux systems, monitor
resources, identify potential security issues and generate
reports in multiple formats.

The project focuses on automation, maintainability,
security-conscious design and continuous integration.

## Features

### System Information

- Hostname and operating system.
- Kernet version and architecture.
- Current user and system uptime.

### Resource Monitoring

- CPU information and usage.
- RAM and swap utilization.
- Disk usage monitoring.
- Configurable resource alert threshold.

### Network Monitoring

- Network interfaces.
- IPv4 and IPv6 addresses.
- MAC addresses.
- Default gateway and DNS servers.
- Connectivity checks.
- Listening TCP and UDP ports.
- Systemd service monitoring.

### Security Auditing

- Privilege detection.
- Local user inspection.
- UID 0 account detection.
- Sudo group inspection.
- Critical file permission checks.
- SSH configuration inspection.
- Firewall status checks.
- Failed SSH authentication detection.
- Pending package update detection.

### Reporting and Automation

- TXT, JSON and HTML report generation.
- Configurable monitoring threshold.
- System logging.
- Secure report storage.
- Report retention management.
- Scheduled execution using Cron.
- Automated testing and continuous integration.

## Screenshots

### HTML Report

![HTML Report](docs/screenshots/html-report.png)

The demonstration report uses simulated system data
to avoid exposing private information.

### Automated Testing

![Automated Tests](docs/screenshots/automated-tests.png)

### Continuous Integration

![GitHub Actions](docs/screenshots/github-actions.png)

## Requirements

- Linux operating system.
- Bash.
- Standard GNU/Linux utilities.
- iproute2.
- iputils-ping.
- procps.
- util-linux.
- Python 3 for JSON and HTML reports.

Optional components:

- Systemd for service monitoring.
- OpenSSH Server for SSH security checks.
- UFW or nftables for firewall inspection.
- Cron for scheduled execution.
- ShellCheck for development and static analysis.

The project was developed on Debian 13 and tested
through GitHub Actions on Ubuntu 24.04.

## Installation

Install the main dependencies on Debian or Ubuntu:

```bash
sudo apt update
sudo apt install -y git bash python3 coreutils findutils grep iproute2 iputils-ping procps util-linux
```

Clone the repository:

```bash
git clone https://www.github.com/salviiicv/linux-system-auditor.git
```

Enter the project directory:

```bash
cd linux-system-auditor
```

Grant execution permissions:

```bash
chmod +x src/sysaudit.sh
```

Verify the installation:

```bash
./src/sysaudit.sh --version
```

## Usage

Run a standard system audit:

```bash
./src/sysaudit.sh
```

### Command-Line Options

| Option | Description |
|--------|-------------|
| `--audit` | Run a complete system audit |
| `--help` | Display help information |
| `--version` | Display the current version |
| `--txt` | Generate a TXT report |
| `--json` | Generate a JSON report |
| `--html` | Generate HTML report |
| `--retention-preview` | Preview expired reports |
| `--retention-cleanup` | Remove expired reports |

Running the script without arguments starts a complete audit.

Some security checks require administrator privileges.
Only execute the auditor as root from a trusted installation
with protected code and configuration directories.

### Report Generation

Generate reports using the following commands:

```bash
./src/sysaudit.sh --txt
./src/sysaudit.sh --json
./src/sysaudit.sh --html
```

Regular user reports are stored in:

```text
./reports/
```

This path is relative to the current working directory.

Administrative reports are stored separately in:

```text
/root/linux-system-auditor-reports/
```

Report directories require permissions of 700.

Generated report files use permissions of 600.

Reports may contain sensitive system information and
should not be published without review.

## Configuration

The configuration file is located at:

```text
config/sysaudit.conf
```

| Parameter | Default | Description |
|-----------|---------|-------------|
| CPU_THRESHOLD | 80 | CPU usage alert threshold |
| RAM_THRESHOLD | 95 | RAM usage alert threshold |
| DISK_THRESHOLD | 90 | Disk usage alert threshold |
| ENABLE_LOGGING | true | Enable system logging |
| ENABLE_RETENTION | false | Enable report cleanup |
| REPORT_RETENTION_DAYS | 30 | Report retention period in days |

Resource threshold accept values from 1 to 100.

Retention periods accept values from 1 to 3650 days.

Configuration values are validated before execution.

## System Logging

The application can record execution events and
audit warning counts through the system logger.

View application logs on systemd using journald:

```bash
journalctl -t linux-system-auditor
```

Access to system logs depends on user permissions.

## Report Retention

Report cleanup is disabled by default.

Preview expired reports:

```bash
./src/sysaudit.sh --retention-preview
```

To enable cleanup, set the following configuration value:

```text
ENABLE_RETENTION=true
```

After reviewing the expired reports, execute:

```bash
./src/sysaudit.sh --retention-cleanup
```

Cleanup applies filename, ownership, permissions,
link count and modification age filters.

## Scheduled Audits

Linux System Auditor can be executed automatically
using Cron.

Edit the regular user's crontab:

```bash
crontab -e
```

Example daily audit at 08:00:

```cron
0 8 * * * cd /path/to/linux-system-auditor && /bin/bash ./src/sysaudit.sh --txt >/dev/null
```

Replace the example path with the actual installation path.

## Automated Testing

The project includes 25 automated tests.

| Test Category | Tests |
|---------------|------:|
| Command-line arguments | 7 |
| Configuration management | 12 |
| Report generation | 3 |
| Report retention | 3 |
| Total | 25 |

Run the test suite as a regular user:

```bash
./tests/run_tests.sh
```

Tests use temporary directories to avoid modifying
real reports and configuration files.

Run static analysis:

```bash
shellcheck src/sysaudit.sh tests/run_tests.sh
```

## Continuous Integration

GitHub Actions automatically validates the project
on pushes and pull requests.

The CI pipeline includes:

- Dependency installation.
- Bash syntax validation.
- ShellCheck static analysis.
- Automated test execution.

## Project Structure

```text
linux-system-auditor/
├── .github/
│   └── workflows/
│       └── ci.yml
├── config/
│   └── sysaudit.conf
├── docs/
│   ├── screenshots/
│   │   ├── automated-tests.png
│   │   ├── github-actions.png
│   │   └── html-report.png
│   └── technical-documentation.md
├── src/
│   └── sysaudit.sh
├── tests/
│   └── run_tests.sh
├── .gitignore
├── LICENSE
└── README.md
```

## Technical Documentation

For more information about the application architecture,
execution flow, security design and testing strategy,
see [Technical Documentation](docs/technical-documentation.md)

## Security and Limitations

Linux System Auditor is designed for system inspection
rather than automatic security remediation.

The application does not replace professional security
audits, vulnerability scanners or enterprise monitoring
platforms.

Some checks depend on system privileges, installed
utilities and network availability.

## Roadmap

- [x] System information collection.
- [x] Resource monitoring.
- [x] Network and service monitoring.
- [x] Security auditing.
- [x] TXT, JSON and HTML reporting.
- [x] Configuration management.
- [x] Logging and scheduled audits.
- [x] Report retention.
- [x] Automated testing.
- [x] Continuous integration.
- [x] Technical documentation.
- [ ] Extended Linux distribution compatibility.
- [ ] Additional security checks.
- [ ] Historical resource monitoring.

## Author

** Salvador Caro **
Developed by salviiicv.

Systems and Network Administration (ASIR) student.

Interested in Linux system administration, infrastructure,
automotion and DevOps.

Developed as a practical portfolio project to demonstrate
system administration and software development skills.

## License

This project is distributed under the MIT License.

See the [LICENSE](LICENSE) file for more information.
