#!/bin/bash

# Linux System Auditor
# Version: 0.4.0
# License: MIT

VERSION="0.4.0"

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


#################################

# Security auditing
security_audit() {

echo ""
echo "[ SECURITY AUDIT ]"
echo ""


# Execution privileges
if (( EUID == 0 )); then
	echo "[ OK ] Running with root privileges"
else
	echo "[ WARN ] Running without root privileges"
	echo "Some security checks may be limited."
fi


# Local user auditing
echo ""
echo "Local User Accounts:"
echo ""

printf "%-20s %-8s %-25s %-25s\n" \
	"USERNAME" "UID" "HOME DIRECTORY" "SHELL"

awk -F ':' '$3 >= 1000 && $3 < 65534 {
	printf "%-20s %-8s %-25s %-25s\n", $1, $3, $6, $7
}' /etc/passwd

TOTAL_USERS=$(awk -F ':' '$3 >= 1000 && $3 < 65534 {
	count++
} END {print count+0}' /etc/passwd)

echo ""
echo "Total Regular User Accounts: $TOTAL_USERS"


# Privileged accounts auditing
echo ""
echo "Privileged Accounts:"
echo ""

ROOT_ACCOUNTS=$(awk -F ':' '$3 == 0 {print $1}' /etc/passwd)
ROOT_COUNT=$(awk -F ':' '$3 == 0 {count++} END {print count+0}' /etc/passwd)

echo "Accounts with UID 0:"
echo "$ROOT_ACCOUNTS"

if (( ROOT_COUNT == 1 )) && [[ "$ROOT_ACCOUNTS" == "root" ]]; then
	echo "[ OK ] Only root has UID 0"
else
	echo "[ WARN ] Unexpected UID 0 account configuration"
fi


# Sudo group auditing
echo ""

SUDO_MEMBERS=$(getent group sudo | cut -d ':' -f 4)

if [[ -n "$SUDO_MEMBERS" ]]; then
	echo "Sudo Group Members: $SUDO_MEMBERS"
else
	echo "Sudo Group Members: None listed"
fi


# Sensitive file permissions
echo ""
echo "Sensitive File Permissions:"
echo ""

check_file_permissions() {
	local FILE="$1"
	local EXPECTED_PERMISSIONS="$2"
	local EXPECTED_OWNER="$3"
	local EXPECTED_GROUP="$4"

	if [[ ! -e "$FILE" ]]; then
		echo "[ N/A ] $FILE not found"
		return
	fi

	local PERMISSIONS OWNER GROUP

	if ! read -r PERMISSIONS OWNER GROUP < <(
		stat -c "%a %U %G" "$FILE" 2>/dev/null
	); then
		echo "[ WARN ] Unable to inspect $FILE"
		return
	fi

	if [[ "$PERMISSIONS" == "$EXPECTED_PERMISSIONS" &&
		"$OWNER" == "$EXPECTED_OWNER" &&
		"$GROUP" == "$EXPECTED_GROUP" ]]; then
		echo "[ OK ] $FILE ($PERMISSIONS $OWNER:$GROUP)"
	else
		echo "[ WARN ] Unexpected configuration: $FILE"
		echo " Current: $PERMISSIONS $OWNER:$GROUP"
		echo " Expected: $EXPECTED_PERMISSIONS $EXPECTED_OWNER:$EXPECTED_GROUP"
	fi
}

check_file_permissions "/etc/passwd" "644" "root" "root"
check_file_permissions "/etc/shadow" "640" "root" "shadow"
check_file_permissions "/etc/sudoers" "440" "root" "root"


# SSH security auditing
echo ""
echo "SSH Security Configuration:"
echo ""

if [[ ! -x /usr/bin/sshd ]]; then
	echo "[ N/A ] OpenSSH server not installed"

elif (( EUID != 0 )); then
	echo "[ N/A ] Root privileges required"

elif SSH_CONFIG=$(/usr/bin/sshd -T 2>/dev/null); then

	SSH_ROOT=$(awk '$1 == "permitrootlogin" {print $2}' <<< "SSH_CONFIG")
	SSH_PASSWORD=$(awk '$1 == "passwordauthentication" {print $2}' <<< "$SSH_CONFIG")
	SSH_PUBKEY=$(awk '$1 == "pubkeyauthentication" {print $2}' <<< "$SSH_CONFIG")

	if [[ "$SSH_ROOT" == "no" ]]; then
		echo "[ OK ] SSH root login disabled"
	else
		echo "[ WARN ] SSH PermitRootLogin: ${SSH_ROOT: -unknown}"
	fi

	if [[ "$SSH_PASSWORD" == "no" ]]; then
		echo "[ OK ] SSH password authentication disabled"
	else
		echo "[ WARN ] SSH PasswordAuthentication: ${SSH_PASSWORD: -unknown}"
	fi

	if [[ "$SSH_PUBKEY" == "yes" ]]; then
		echo "[ OK ] SSH public key authentication enabled"
	else
		echo "[ WARN ] SSH PubkeyAuthentication: ${SSH_PUBKEY: -unknown}"
	fi

else
	echo "[ WARN ] Unable to inspect SSH configuration"
fi


# Firewall auditing
echo ""
echo "Firewall Status:"
echo ""

if (( EUID != 0 )); then
	echo "[ N/A ] Root privileges required"
else

	# UFW firewall
	if command -v ufw > /dev/null 2>&1; then
		if UFW_STATUS=$(LC_ALL=C ufw status 2>/dev/null); then
			if [[ "$UFW_STATUS" == "Status: active"* ]]; then
				echo "[ OK ] UFW is active"
			elif [[ "$UFW_STATUS" == "Status: inactive"* ]]; then
				echo "[ WARN ] UFW is inactive"
			else
				echo "[ WARN ] Unknown UFW status"
			fi
		else
			echo "[ WARN ] Unable to inspect UFW"
		fi
	else
		echo "[ N/A ] UFW is not installed"
	fi

	# Nftables firewall
	if command -v nft > /dev/null 2>&1; then
		if NFT_RULESET=$(nft list ruleset 2>/dev/null); then
			if [[ -n "$NFT_RULESET" ]]; then
				echo "[ INFO ] nftables ruleset detected"
			else
				echo "[ WARN ] nftables ruleset is empty"
			fi
		else
			echo "[ WARN ] Unable to inspect nftables"
		fi
	else
		echo "[ N/A ] nftables command not available"
	fi
fi


# Failed SSH authentication auditing
echo ""
echo "Failed SSH Authentication:"
echo ""

if ! command -v journalctl > /dev/null 2>&1; then
	echo "[ N/A ] journalctl is not available"

elif (( EUID != 0 )); then
	echo "[ N/A ] Root privileges required"

elif SSH_LOGS=$(journalctl -u ssh.service --since "24 hours ago" --no-pager -o cat 2>/dev/null); then

	FAILED_LOGINS=$(awk '/Failed password/ {
		count++
	} END {print count+0}' <<< "$SSH_LOGS")

	echo "Failed SSH Password Attempts (24h): $FAILED_LOGINS"

	if (( FAILED_LOGINS == 0 )); then
		echo "[ OK ] No failed SSH password attempts found"
	else
		echo "[ WARN ] Failed SSH password attempts detected"
	fi

else
	echo "[ WARN ] Unable to inspect SSH logs"
fi


# Pending package updates
echo ""
echo "Pending System Updates:"
echo ""

if ! command -v apt > /dev/null 2>&1; then
	echo "[ N/A ] APT package manager not available"

elif AVAILABLE_UPDATES=$(LC_ALL=C apt list --upgradable 2>/dev/null); then

	UPDATE_COUNT=$(awk '/\[upgradable from:/ {
		count++
	} END {print count+0}' <<< "$AVAILABLE_UPDATES")

	echo "Available Package Updates: $UPDATE_COUNT"

	if (( UPDATE_COUNT == 0 )); then
		echo "[ OK ] No pending updates found in local cache"
	else
		echo "[ WARN ] Pending package updates detected"
	fi

else
	echo "[ WARN ] Unable to check package updates"
fi
}


# Execute security audit
SECURITY_OUTPUT=$(security_audit)

printf '%s\n' "$SECURITY_OUTPUT"


######################################

# Security summary
echo ""
echo "[ SECURITY SUMMARY ]"
echo ""

printf '%s\n' "$SECURITY_OUTPUT" | awk '
	/^\[ OK \]/ {ok++}
	/^\[ WARN \]/ {warn++}
	/^\[ N\/A \]/ {na++}
	/^\[ INFO \]/ {info++}

	END {
		printf "Successful Checks:	%d\n", ok
		printf "Warnings:		%d\n", warn
		printf "Unavailable:		%d\n", na
		printf "Informational:		%d\n", info
		printf "Total Results:		%d\n", ok+warn+na+info
	}
'
