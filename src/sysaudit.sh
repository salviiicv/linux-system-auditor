#!/bin/bash

# Linux System Auditor
# Version: 0.3.0
# License: MIT

VERSION="0.3.0"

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


########################################

# Network monitoring
echo ""
echo "[ NETWORK INFORMATION ]"
echo ""


# Network interfaces
echo "Network Interfaces:"
echo ""

printf "%-20s %-15s\n" "INTERFACE" "STATE"

ip -br link | awk '{printf "%-20s %-15s\n", $1, $2}'


# IP addresses
echo ""
echo "IPv4 Addresses:"
echo ""

ip -br -4 addr show

echo ""
echo "IPv6 Addresses:"
echo ""

ip -br -6 addr show


# MAC addresses
echo ""
echo "MAC Addresses:"
echo ""

printf "%-20s %-20s\n" "INTERFACE" "MAC ADDRESS"

ip -br link | awk '{printf "%-20s %-20s\n", $1, $3}'


# Default gateway
DEFAULT_GATEWAY=$(ip -4 route show default | awk '/^default via/ {print $3; exit}')

echo ""

if [[ -n "$DEFAULT_GATEWAY" ]]; then
	echo "Default Gateway: $DEFAULT_GATEWAY"
else
	echo "Default Gateway: N/A"
fi


# DNS servers
DNS_SERVERS=$(awk '/^nameserver/ {print $2}' /etc/resolv.conf)

echo ""
echo "DNS Servers:"
echo ""

if [[ -n "$DNS_SERVERS" ]]; then
	echo "$DNS_SERVERS"
else
	echo "N/A"
fi


######################################333

# Conectivity checks
echo ""
echo "[ CONNECTIVITY CHECKS ]"
echo ""


# Gateway connectivity
if [[ -z "$DEFAULT_GATEWAY" ]]; then
	echo "[ N/A ] No default gateway detected"
elif ping -c 2 -W 2 "$DEFAULT_GATEWAY" > /dev/null 2>&1; then
	echo "[ OK ] Gateway reachable"
else
	echo "[ WARN ] Gateway did not respond"
fi


# Internet connectivity
if ping -c 2 -W 2 1.1.1.1 > /dev/null 2>&1; then
	echo "[ OK ] External IP reachable"
else
	echo "[ WARN ] External IP did not respond"
fi


# DNS resolution
if timeout 5 getent ahosts example.com > /dev/null 2>&1; then
	echo "[ OK ] Name resolution successful"
else
	echo "[ WARN ] Name resolution failed"
fi


#####################################

# Listening ports
echo ""
echo "[ LISTENING PORTS ]"
echo ""

LC_ALL=C ss -tuln


######################################

# Service monitoring
echo ""
echo "[ SERVICE MONITORING ]"
echo ""

SERVICES=("ssh" "cron" "systemd-journald")

if command -v systemctl > /dev/null 2>&1 && [[ -d /run/systemd/system ]]; then

	for SERVICE in "${SERVICES[@]}"; do
		LOAD_STATE=$(systemctl show -p LoadState --value "$SERVICE.service" 2>/dev/null)
		SERVICE_STATUS=$(systemctl is-active "$SERVICE.service" 2>/dev/null)

		if [[ "$LOAD_STATE" == "not-found" ]]; then
			echo "[ N/A ] $SERVICE is not installed"
		elif [[ "$SERVICE_STATUS" == "active" ]]; then
			echo "[ OK ] $SERVICE is active"
		elif [[ -z "$SERVICE_STATUS" ]]; then
			echo "[ WARN ] Unable to determine $SERVICE status"
		else
			echo "[ WARN ] $SERVICE status: $SERVICE_STATUS"
		fi
	done

else
	echo "[ N/A ] Systemd is not available"
fi
