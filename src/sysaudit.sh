#!/bin/bash

# Linux System Auditor
# Version: 0.2.0
# License: MIT

VERSION="0.2.0"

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


#######################################

# Resource monitoring
echo ""
echo "[ RESOURCE MONITORING ]"
echo ""


# CPU model
CPU_MODEL=$(LC_ALL=C lscpu | awk -F ': *' '/^Model name:/ {print $2}')

echo "CPU_Model: $CPU_MODEL"


# CPU topology
CPU_CORES=$(LC_ALL=C lscpu | awk -F ': *' '/^Core\(s\) per socket:/ {print $2}')
CPU_SOCKETS=$(LC_ALL=C lscpu | awk -F ': *' '/^Socket\(s\):/ {print $2}')
CPU_THREADS=$(nproc)

echo "CPU Cores per Socket: $CPU_CORES"
echo "CPU Sockets: $CPU_SOCKETS"
echo "Logical CPUs Available: $CPU_THREADS"


# CPU usage
get_cpu_stats() {
	awk '/^cpu / {
		idle = $5 + $6
		total = 0

		for (i = 2; i <= 9; i++) {
			total += $i
		}

		print total, idle
	}' /proc/stat
}

read -r TOTAL1 IDLE1 < <(get_cpu_stats)

sleep 1

read -r TOTAL2 IDLE2 < <(get_cpu_stats)

TOTAL_DIFF=$((TOTAL2 - TOTAL1))
IDLE_DIFF=$((IDLE2 - IDLE1))

if (( TOTAL_DIFF > 0 )); then
	CPU_USAGE=$((100 * (TOTAL_DIFF - IDLE_DIFF) / TOTAL_DIFF))
	echo "CPU Usage: $CPU_USAGE%"
else
	echo "CPU Usage: N/A"
fi


# RAM monitoring
read -r RAM_TOTAL RAM_USED RAM_AVAILABLE < <(
	LC_ALL=C free -m | awk '/^Mem:/ {print $2, $3, $7}'
)

if (( RAM_TOTAL > 0 )); then
	RAM_USAGE="$((RAM_USED * 100 / RAM_TOTAL))%"
else
	RAM_USAGE="N/A"
fi

echo ""
echo "RAM Total: $RAM_TOTAL MiB"
echo "RAM Used: $RAM_USED MiB"
echo "RAM Available: $RAM_AVAILABLE MiB"
echo "RAM Usage: $RAM_USAGE"


# Swap monitoring
read -r SWAP_TOTAL SWAP_USED SWAP_FREE < <(
	LC_ALL=C free -m | awk '/^Swap:/ {print $2, $3, $4}'
)

echo ""
echo "Swap Total: $SWAP_TOTAL MiB"
echo "Swap Used: $SWAP_USED MiB"
echo "Swap Free: $SWAP_FREE MiB"

if (( SWAP_TOTAL > 0 )); then
	SWAP_USAGE=$((SWAP_USED * 100 / SWAP_TOTAL))
	echo "Swap Usage: $SWAP_USAGE%"
else
	echo "Swap Usage: N/A (No swap configured)"
fi


########################################

# Disk monitoring
echo ""
echo "[ DISK USAGE ]"
echo ""
LC_ALL=C df -h -x tmpfs -x devtmpfs
