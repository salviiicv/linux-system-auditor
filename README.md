# Linux System Auditor

![Version](https://img.shields.io/badge/version-0.1.0-blue)
![Language](https://img.shields.io/badge/language-Bash-green)
![Platform](https://img.shields.io/badge/platform-Linux-orange)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

## Overview

Linux System Auditor is a lightweight command-line tool
designed to collect system information from Linux machines.

The project aims to simplify system administration and
automate basic system auditing tasks.

## Features

- Hostname detection
- Operating system identification
- Kernel version detection
- System architecture detection
- Current user identification
- Audit date and time
- System uptime

## Requirements

- Linux operating system
- Bash
- Standard Linux utilities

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

```bash
./src/sysaudit.sh
```

## Roadmap

- [x] Basic system information
- [ ] CPU monitoring
- [ ] Memory monitoring
- [ ] Disk usage analysis
- [ ] Network information
- [ ] Service monitoring
- [ ] Security auditing
- [ ] Report generation
- [ ] Automated alerts

## Author

Developed by salviiicv.

## License

This project is licensed under the MIT License.
See the LICENSE file for details.
