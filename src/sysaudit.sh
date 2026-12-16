#!/bin/bash

# Linux System Auditor
# Version: 0.1.0
# License: MIT

VERSION="0.1.0"

echo "========================================"
echo "       LINUX SYSTEM AUDITOR"
echo "           Version $VERSION"
echo "========================================"
echo ""


# System information
echo "[ SYSTEM INFORMATION ]"
echo ""

HOSTNAME_VALUE=$(hostname)

echo "Hostname: $HOSTNAME_VALUE"


# Operating system
# shellcheck source=/dev/null
source /etc/os-release
OS_NAME="$PRETTY_NAME"

echo "Operating system: $OS_NAME"


# Kernet version
KERNEL_VERSION=$(uname -r)

echo "Kernel version: $KERNEL_VERSION"


# System architecture
ARCHITECTURE=$(uname -m)

echo "Architecture: $ARCHITECTURE"


# Current user
CURRENT_USER=$(whoami)

echo "Current user: $CURRENT_USER"


# Audit date and time
AUDIT_DATE=$(date "+%Y-%m-%d %H:%M:%S")

echo "Audit date: $AUDIT_DATE"


# System uptime
UPTIME=$(LC_ALL=C uptime -p)
echo "Uptime: $UPTIME"
