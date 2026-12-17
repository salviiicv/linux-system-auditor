#!/bin/bash

# Linux System Auditor
# Version: 0.6.0
# License: MIT

VERSION="1.0.0-dev"


# Configuration file location
SCRIPT_DIR=$(CD_PATH='' cd -- "$(/usr/bin/dirname -- "${BASH_SOURCE[0]}")" && pwd -P) || exit 1
CONFIG_FILE="$SCRIPT_DIR/../config/sysaudit.conf"


# Report directory based on execution privileges
if (( EUID == 0 )); then
	REPORT_DIR="/root/linux-system-auditor-reports"
else
	REPORT_DIR="./reports"
fi

# Main system audit function
run_audit() {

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
resource_audit() {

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
	echo "CPU Alert Threshold: $CPU_THRESHOLD%"

	if (( CPU_USAGE >= CPU_THRESHOLD )); then
		echo "[ WARN ] CPU usage threshold reached"
	else
		echo "[ OK ] CPU usage within configured limits"
	fi

else
	echo "CPU Usage: N/A"
	echo "[ N/A ] Unable to calculate CPU usage"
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


# Ram usage alert
echo "RAM Alert Threshold: $RAM_THRESHOLD%"

if (( RAM_TOTAL > 0 )); then

	if (( RAM_USED * 100 / RAM_TOTAL >= RAM_THRESHOLD )); then
		echo "[ WARN ] RAM usage threshold reached"
	else
		echo "[ OK ] RAM usage within configured limits"
	fi

else
	echo "[ N/A ] Unable to calculate RAM usage"
fi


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


# Disk usage alerts
echo ""
echo "Disk Alert Threshold: $DISK_THRESHOLD%"
echo ""

if DISK_DATA=$(LC_ALL=C df -x tmpfs -x devtmpfs --output=pcent,target); then

	while read -r DISK_USAGE MOUNT_POINT; do

		if [[ ! "$DISK_USAGE" =~ ^[0-9]+%$ ]]; then
			continue
		fi

		DISK_PERCENT="${DISK_USAGE%\%}"

		if (( DISK_PERCENT >= DISK_THRESHOLD )); then
			echo "[ WARN ] $MOUNT_POINT disk usage: $DISK_USAGE"
		else
			echo "[ OK ] $MOUNT_POINT disk usage: $DISK_USAGE"
		fi

	done <<< "$DISK_DATA"

else
	echo "[ N/A ] Unable to check disk usage"
fi
}


# Execute resource audit
local RESOURCE_OUTPUT

if ! RESOURCE_OUTPUT=$(resource_audit); then
	echo "Error: Resource audit failed" >&2
	return 1
fi

log_audit_warnings "Resource audit" "$RESOURCE_OUTPUT"

printf '%s\n' "$RESOURCE_OUTPUT"


# Resource alert summary
echo ""
echo "[ RESOURCE ALERT SUMMARY ]"
echo ""

printf '%s\n' "$RESOURCE_OUTPUT" | awk '
	/^\[ OK \]/	{ok++}
	/^\[ WARN \]/	{warn++}
	/^\[ N\/A \]/	{na++}

	END {
		printf "Normal Results:		%d\n", ok
		printf "Resource Alerts:	%d\n", warn
		printf "Unavailable Checks:	%d\n", na
		printf "Total Results:		%d\n", ok+warn+na
	}
'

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
if ! SECURITY_OUTPUT=$(security_audit); then
	echo "Error: Security audit failed" >&2
	return 1
fi

log_audit_warnings "Security audit" "$SECURITY_OUTPUT"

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
}


# Prepare report directory
prepare_report_directory() {

	if [[ -L "$REPORT_DIR" ]]; then
		echo "Error: Report directory is a symbolic link" >&2
		return 1
	fi

	if [[ ! -d "$REPORT_DIR" ]]; then
		if ! mkdir -m 700 -- "$REPORT_DIR"; then
			echo "Error: Unable to create report directory" >&2
			return 1
		fi
	fi

	if [[ ! -O "$REPORT_DIR" ]]; then
		echo "Error: Invalid report directory owner" >&2
		return 1
	fi

	if [[ "$(stat -c '%a' "$REPORT_DIR")" != "700" ]]; then
		echo "Error: Insecure report directory permissions" >&2
		return 1
	fi

	return 0
}


# Generate a unique report file
create_report_file() {

	local FORMAT="${1:-}"
	local HOST
	local TIMESTAMP

	case "$FORMAT" in
		txt|json|html)
			;;
		*)
			echo "Error: Invalid report format" >&2
			return 1
			;;
	esac

	prepare_report_directory || return 1

	HOST=$(hostname) || return 1

	HOST=$(printf '%s' "$HOST" | LC_ALL=C tr -c 'A-Za-z0-9._-' '_')

	TIMESTAMP=$(date "+%Y%m%d -%H%M%S") || return 1

	mktemp --suffix=".$FORMAT" \
		"$REPORT_DIR/sysaudit-$HOST-$TIMESTAMP-XXXXXX"
}


# Export audit report to TXT
export_txt_report() {

	local REPORT_FILE

	REPORT_FILE=$(create_report_file txt) || return 1

	if run_audit > "$REPORT_FILE"; then
		echo "[ OK ] TXT report generated successfully"
		echo "Report saved to: $REPORT_FILE"
	else
		rm -f -- "$REPORT_FILE"
		echo "Error: Unable to generate TXT report" >&2
		return 1
	fi
}


# Export audit report to JSON
export_json_report() {

	local REPORT_FILE
	local AUDIT_OUTPUT

	if ! command -v python3 > /dev/null 2>&1; then
		echo "Error: Python3 is required" >&2
		return 1
	fi

	REPORT_FILE=$(create_report_file json) || return 1

	if AUDIT_OUTPUT=$(run_audit) &&
		python3 -c '
import json
import re
import sys

sections = {}
section = "HEADER"
sections[section] = []
summary = {}

for line in sys.stdin.read().splitlines():
	match = re.fullmatch(r"\[ ([A-Z ]+) \]", line)

	if match:
		section = match.group(1)
		sections[section] = []

	elif line.strip():
		sections[section].append(line)

		if section == "SECURITY SUMMARY":
			key, _, value = line.partition(":")

			if value.strip().isdigit():
				summary[key] = int(value.strip())

report = {
	"schema_version": 1,
	"version": sys.argv[1],
	"sections": sections,
	"security_summary": summary
}

json.dump(report, sys.stdout, indent=4)
print()
' "$VERSION" <<< "$AUDIT_OUTPUT" > "$REPORT_FILE"; then

	echo "[ OK ] JSON report generated successfully"
	echo "Report saved to: $REPORT_FILE"

	else
		rm -f -- "$REPORT_FILE"
		echo "Error: Unable to generate JSON report" >&2
		return 1
	fi
}


# Export audit report to HTML
export_html_report() {

    local REPORT_FILE
    local AUDIT_OUTPUT

    if ! command -v python3 > /dev/null 2>&1; then
        echo "Error: Python 3 is required" >&2
        return 1
    fi

    REPORT_FILE=$(create_report_file html) || return 1

    if AUDIT_OUTPUT=$(run_audit) &&
        python3 -c '
import html
import re
import sys

version = html.escape(sys.argv[1])

print("""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Linux System Auditor</title>
<style>
body {
    font-family: Arial, sans-serif;
    background: #0f172a;
    color: #e2e8f0;
    max-width: 1100px;
    margin: auto;
    padding: 30px;
}
header {
    text-align: center;
    padding: 25px;
    margin-bottom: 20px;
}
section {
    background: #1e293b;
    border: 1px solid #334155;
    border-radius: 10px;
    padding: 20px;
    margin-bottom: 20px;
}
h1 { color: #38bdf8; }
h2 { color: #7dd3fc; }
pre {
    white-space: pre-wrap;
    overflow-wrap: anywhere;
    line-height: 1.6;
}
.ok { color: #4ade80; }
.warn { color: #fbbf24; }
.na { color: #94a3b8; }
.info { color: #60a5fa; }
footer {
    text-align: center;
    color: #94a3b8;
    padding: 20px;
}
</style>
</head>
<body>
<header>
<h1>Linux System Auditor</h1>
""")

print(f"<p>Version {version}</p>")
print("<p>System Audit Report</p>")
print("</header>")

section_open = False

for line in sys.stdin.read().splitlines():

    match = re.fullmatch(r"\[ ([A-Z ]+) \]", line)

    if match:
        if section_open:
            print("</pre></section>")

        title = html.escape(match.group(1).title())

        print(f"<section><h2>{title}</h2><pre>")
        section_open = True

    elif section_open:
        content = html.escape(line)

        if line.startswith("[ OK ]"):
            print(f"<span class=\"ok\">{content}</span>")
        elif line.startswith("[ WARN ]"):
            print(f"<span class=\"warn\">{content}</span>")
        elif line.startswith("[ N/A ]"):
            print(f"<span class=\"na\">{content}</span>")
        elif line.startswith("[ INFO ]"):
            print(f"<span class=\"info\">{content}</span>")
        else:
            print(content)

if section_open:
    print("</pre></section>")

print("""<footer>
Generated by Linux System Auditor
</footer>
</body>
</html>""")
' "$VERSION" <<< "$AUDIT_OUTPUT" > "$REPORT_FILE"; then

        echo "[ OK ] HTML report generated successfully"
        echo "Report saved to: $REPORT_FILE"

    else
        rm -f -- "$REPORT_FILE"
        echo "Error: Unable to generate HTML report" >&2
        return 1
    fi
}


# Load configuration safety
load_config() {

	# Default configuration values
	CPU_THRESHOLD=80
	RAM_THRESHOLD=85
	DISK_THRESHOLD=90
	ENABLE_LOGGING=true
	ENABLE_RETENTION=false
	REPORT_RETENTION_DAYS=30

	local LINE
	local KEY
	local VALUE

	if [[ ! -f "$CONFIG_FILE" || ! -r "$CONFIG_FILE" ]]; then
		echo "Error: Configuration file not available" >&2
		return 1
	fi

	# Validate configuration file security
	local CONFIG_OWNER
	local CONFIG_MODE
	local CONFIG_METADATA

	if [[ -L "$CONFIG_FILE" ]]; then
		echo "Error: Configuration file is a symbolic link" >&2
		return 1
	fi

	CONFIG_METADATA=$(stat -c '%u %a' "$CONFIG_FILE") || return 1

	read -r CONFIG_OWNER CONFIG_MODE <<< "$CONFIG_METADATA"

	if [[ "$CONFIG_OWNER" != "$EUID" && "$CONFIG_OWNER" != "0" ]]; then
		if (( EUID != 0 )) || [[ "$CONFIG_OWNER" != "${SUDO_UID:-}" ]]; then
			echo "Error: Invalid configuration file owner" >&2
			return 1
		fi
	fi

	if [[ ! "$CONFIG_MODE" =~ ^[0-7]{3,4}$ ]]; then
		echo "Error: Invalid configuration file permissions" >&2
		return 1
	fi

	if (( (8#$CONFIG_MODE & 022) != 0 )); then
		echo "Error: Insecure configuration file permissions" >&2
		return 1
	fi

	while IFS= read -r LINE || [[ -n "$LINE" ]]; do

		if [[ -z "$LINE" || "$LINE" == \#* ]]; then
			continue
		fi

		if [[ "$LINE" != *=* ]]; then
			echo "Error: Invalid configuration line" >&2
			return 1
		fi

		KEY="${LINE%%=*}"
		VALUE="${LINE#*=}"

		case "$KEY" in
			CPU_THRESHOLD)
				CPU_THRESHOLD="$VALUE"
				;;

			RAM_THRESHOLD)
				RAM_THRESHOLD="$VALUE"
				;;

			DISK_THRESHOLD)
				DISK_THRESHOLD="$VALUE"
				;;

			ENABLE_LOGGING)
				ENABLE_LOGGING="$VALUE"
				;;

			ENABLE_RETENTION)
				ENABLE_RETENTION="$VALUE"
				;;

			REPORT_RETENTION_DAYS)
				REPORT_RETENTION_DAYS="$VALUE"
				;;

			*)
				echo "Error: Unknown configuration key: $KEY" >&2
				return 1
				;;
		esac

	done < "$CONFIG_FILE" || return 1

	return 0
}


# Validate configuration parameters
validate_config() {

	local KEY
	local VALUE

	# Validate resource threshold
	for KEY in CPU_THRESHOLD RAM_THRESHOLD DISK_THRESHOLD; do

		VALUE="${!KEY}"

		if [[ ! "$VALUE" =~ ^([1-9][0-9]?|100)$ ]]; then
			echo "Error: Invalid value for $KEY" >&2
			return 1
		fi
	done

	# Validation logging configuration
	if [[ "$ENABLE_LOGGING" != "true" && "$ENABLE_LOGGING" != "false" ]]; then
		echo "Error: Invalid ENABLE_LOGGING value" >&2
		return 1
	fi

	# Validate retention configuration
	if [[ "$ENABLE_RETENTION" != "true" && "$ENABLE_RETENTION" != "false" ]]; then
		echo "Error: Invalid ENABLE_RETENTION value" >&2
		return 1
	fi

	# Validate retention period
	if [[ ! "$REPORT_RETENTION_DAYS" =~ ^[1-9][0-9]{0,3}$ ]] ||
		(( REPORT_RETENTION_DAYS > 3650 )); then
		echo "Error: Invalid REPORT_RETENTION_DAYS value" >&2
		return 1
	fi

	return 0
}


# System logging
log_event() {

	local MESSAGE="$1"

	if [[ "$ENABLE_LOGGING" != "true" ]]; then
		return 0
	fi

	if ! logger -t linux-system-auditor -- "$MESSAGE"; then
		echo "Warning: Unable to write system log" >&2
	fi

	return 0
}


# Log audit warnings
log_audit_warnings() {

	local CATEGORY="$1"
	local AUDIT_OUTPUT="$2"
	local WARNING_COUNT

	WARNING_COUNT=$(printf '%s\n' "$AUDIT_OUTPUT" | awk '
		/^\[ WARN \]/ {count++}
		END {print count+0}
	')

	if (( WARNING_COUNT > 0 )); then
		log_event "WARN: $CATEGORY detected $WARNING_COUNT warning(s)"
	fi

	return 0
}


# Execute an action with logging
run_logged_action() {

	local STATUS

	log_event "INFO: Starting $1"

	if "$@"; then
		log_event "INFO: Completed $1 successfully"
		return 0
	else
		STATUS=$?
		log_event "ERROR: $1 failed with exit code $STATUS"
		return "$STATUS"
	fi
}


# Find expired reports safely
find_expired_reports() {

	find -P "$REPORT_DIR" -regextype posix-extended \
		-maxdepth 1 \
		-type f \
		-uid "$EUID" \
		-links 1 \
		-perm 600 \
		-regex '.*/sysaudit-[A-Za-z0-9._-]+-[0-9]{8}-[0-9]{6}-[A-Za-z0-9]{6}\.(txt|json|html)' \
		-mtime "+$((REPORT_RETENTION_DAYS - 1))" \
		"$@"
}


# Preview expired reports
preview_expired_reports() {

	prepare_report_directory || return 1

	echo "Retention Enabled: $ENABLE_RETENTION"
	echo "Retention Period: $REPORT_RETENTION_DAYS days"
	echo "Report Directory: $REPORT_DIR"
	echo ""
	echo "Expired Reports:"
	echo ""

	find_expired_reports -print
}


# Remove expired reports
cleanup_expired_reports() {

	if [[ "$ENABLE_RETENTION" != "true" ]]; then
		echo "Error: Report retention is disabled" >&2
		return 1
	fi

	prepare_report_directory || return

	echo "Removing reports older than $REPORT_RETENTION_DAYS days..."
	echo ""

	if find_expired_reports -delete -print; then
		echo ""
		echo "[ OK ] Report cleanup completed"
		log_event "INFO: Report retention cleanup completed"

	else
		echo "Error: Report cleanup failed" >&2
		return 1
	fi
}


# Display help information
show_help() {

	echo "Linux System Auditor v$VERSION"
	echo ""
	echo "Usage: $0 [OPTION]"
	echo ""
	echo "Options:"
	echo " --audit		Run a complete system audit"
	echo " --help			Display this help message"
	echo " --version		Display program version"
	echo " --txt			Export audit report to TXT"
	echo " --json			Export audit report to JSON"
	echo " --html			Export audit report to HTML"
	echo " --retention-preview	List expired reports"
	echo " --retention-cleanup	Remove expired reports"
	echo ""
	echo "Running without arguments starts a system audit."
	echo "Some security checks require root privileges."
}


# Command-line argument processing
main () {

	umask 077

	# Restrict command search paths when running as root
	if (( EUID == 0 )); then
		local -x PATH="/usr/sbin:/usr/bin:/sbin:/bin"
	fi

	local ACTION

	if (( $# > 1 )); then
		echo "Error: Too many arguments" >&2
		return 2
	fi

	if (( $# == 0 )); then
		set -- --audit
	fi

	case "$1" in

		--help)
			show_help
			return 0
			;;

		--version)
			echo "Linux System Auditor v$VERSION"
			return 0
			;;

		--audit)
			ACTION=run_audit
			;;

		--txt)
			ACTION=export_txt_report
			;;

		--json)
			ACTION=export_json_report
			;;

		--html)
			ACTION=export_html_report
			;;

		--retention-preview)
			ACTION=preview_expired_reports
			;;

		--retention-cleanup)
			ACTION=cleanup_expired_reports
			;;

		*)
			echo "Error: Unknown argument: $1" >&2
			return 2
			;;

	esac

	load_config || return 1
	validate_config || return 1

	if [[ "$ACTION" == "preview_expired_reports" ]]; then
		preview_expired_reports
	else
		run_logged_action "$ACTION"
	fi
}


# Program entry point
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
	main "$@"
fi
