#!/bin/bash

# Linux System Auditor - Automated Tests
# Author: salviiicv
# License: MIT

TESTS_PASSED=0
TESTS_FAILED=0

# Prevent execution as root
if (( EUID == 0 )); then
	echo "Error: Do not run tests as root" >&2
	exit 1
fi

# Project directory
PROJECT_DIR=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P) || exit 1

# Create an isolated test environment
umask 077

TEST_DIR=$(mktemp -d) || exit 1

trap 'rm -rf -- "${TEST_DIR:?}"' EXIT

# Load application functions
# shellcheck source=/dev/null
source "$PROJECT_DIR/src/sysaudit.sh" || exit 1

# Test configuration and report paths
CONFIG_FILE="$TEST_DIR/sysaudit.conf"
REPORT_DIR="$TEST_DIR/reports"

cp "$PROJECT_DIR/config/sysaudit.conf" "$CONFIG_FILE" || exit 1

mkdir -m 700 "$REPORT_DIR" || exit 1

# Test environment information
echo "========================================"
echo "     LINUX SYSTEM AUDITOR - TESTS"
echo "========================================"
echo ""
echo "Project Directory: $PROJECT_DIR"
echo "Test Directory: $TEST_DIR"
echo "Test Configuration: $CONFIG_FILE"
echo "Test Reports: $REPORT_DIR"
echo ""
echo "[ OK ] Test environment initialized"

# Test result assertion
assert_result() {

	local DESCRIPTION="$1"
	local EXPECTED_STATUS="$2"
	local EXPECTED_TEXT="$3"
	local OUTPUT
	local STATUS

	shift 3

	if OUTPUT=$("$@" 2>&1); then
		STATUS=0
	else
		STATUS=$?
	fi

	if [[ "$STATUS" == "$EXPECTED_STATUS" &&
		"$OUTPUT" == *"$EXPECTED_TEXT"* ]]; then

		echo "[ PASS ] $DESCRIPTION"
		TESTS_PASSED=$((TESTS_PASSED + 1))

	else

		echo "[ FAIL ] $DESCRIPTION"
		echo "	Expected exit code: $EXPECTED_STATUS"
		echo "	Actual exit code: $STATUS"
		echo "	Expected text: $EXPECTED_TEXT"
		echo "	Actual output: $OUTPUT"

		TESTS_FAILED=$((TESTS_FAILED + 1))

	fi
}

# Command-line argument tests
echo ""
echo "[ ARGUMENT TESTS ]"
echo ""

assert_result "Help argument" 0 "Usage:" \
	"$PROJECT_DIR/src/sysaudit.sh" --help

assert_result "Version argument" 0 "Linux System Auditor v$VERSION" \
	"$PROJECT_DIR/src/sysaudit.sh" --version

assert_result "Unknown argument" 2 "Error: Unknown argument" \
	"$PROJECT_DIR/src/sysaudit.sh" --invalid

assert_result "Too many arguments" 2 "Error: Too many arguments" \
	"$PROJECT_DIR/src/sysaudit.sh" --help --version

# Simulate missing configuration
# shellcheck disable=SC2317
main_without_config() (
	CONFIG_FILE="$TEST_DIR/missing.conf"
	main "$@"
)

assert_result "Help without configuration" 0 "Usage:" \
	main_without_config --help

assert_result "Version without configuration" 0 "Linux System Auditor v$VERSION" \
	main_without_config --version

assert_result "Audit without configuration" 1 "Error: Configuration file not available" \
	main_without_config --audit

# Configuration test helper
# shellcheck disable=SC2317
test_config() (

	local MODE="$1"

	shift

	CONFIG_FILE="$TEST_DIR/config-case.conf"

	printf '%s\n' "$@" > "$CONFIG_FILE" || return 1

	chmod "$MODE" "$CONFIG_FILE" || return 1

	load_config || return 1
	validate_config || return 1

	printf "CPU=%s RAM=%s DISK=%s Logging=%s Retention=%s Days=%s\n" \
		"$CPU_THRESHOLD" "$RAM_THRESHOLD" "$DISK_THRESHOLD" \
		"$ENABLE_LOGGING" "$ENABLE_RETENTION" "$REPORT_RETENTION_DAYS"
)

# Configuration tests
echo ""
echo "[ CONFIGURATION TESTS ]"
echo ""

assert_result "Default configuration" 0 \
	"CPU=80 RAM=85 DISK=90 Logging=true Retention=false Days=30" \
	test_config 600 ""

assert_result "Custom configuration" 0 \
	"CPU=70 RAM=75 DISK=80 Logging=false Retention=true Days=15" \
	test_config 600 \
	"CPU_THRESHOLD=70" \
	"RAM_THRESHOLD=75" \
	"DISK_THRESHOLD=80" \
	"ENABLE_LOGGING=false" \
	"ENABLE_RETENTION=true" \
	"REPORT_RETENTION_DAYS=15"

assert_result "Invalid CPU threshold" 1 \
	"Error: Invalid value for CPU_THRESHOLD" \
	test_config 600 "CPU_THRESHOLD=150"

assert_result "Invalid RAM threshold" 1 \
	"Error: Invalid value for RAM_THRESHOLD" \
	test_config 600 "RAM_THRESHOLD=0"

assert_result "Invalid disk threshold" 1 \
	"Error: Invalid value for DISK_THRESHOLD" \
	test_config 600 "DISK_THRESHOLD=invalid"

assert_result "Invalid logging value" 1 \
	"Error: Invalid ENABLE_LOGGING value" \
	test_config 600 "ENABLE_LOGGING=yes"

assert_result "Invalid retention value" 1 \
	"Error: Invalid ENABLE_RETENTION value" \
	test_config 600 "ENABLE_RETENTION=yes"

assert_result "Invalid retention period" 1 \
	"Error: Invalid REPORT_RETENTION_DAYS value" \
	test_config 600 "REPORT_RETENTION_DAYS=0"

assert_result "Excesive retention period" 1 \
	"Error: Invalid REPORT_RETENTION_DAYS value" \
	test_config 600 "REPORT_RETENTION_DAYS=3651"

assert_result "Unknown configuration key" 1 \
	"Error: Unknown configuration key" \
	test_config 600 "UNKNOWN_PARAMETER=123"

assert_result "Malformed configuration line" 1 \
	"Error: Invalid configuration line" \
	test_config 600 "INVALID_LINE"

assert_result "Insecure configuration permissions" 1 \
	"Error: Insecure configuration file permissions" \
	test_config 664 "CPU_THRESHOLD=80"

# Report generation test helper
# shellcheck disable=SC2317
test_report() (

	local FORMAT="$1"
	local FILE
	local -a FILES

	REPORT_DIR=$(mktemp -d "$TEST_DIR/report-$FORMAT-XXXXXX") || return 1

	CONFIG_FILE="$TEST_DIR/report-case.conf"

	printf '%s\n' "ENABLE_LOGGING=false" > "$CONFIG_FILE" || return 1

	main "--$FORMAT" > /dev/null || return 1

	FILES=("$REPORT_DIR"/sysaudit-*."$FORMAT")

	if (( ${#FILES[@]} != 1 )); then
		echo "Error: Unexpected number of reports"
		return 1
	fi

	FILE="${FILES[0]}"

	if [[ ! -f "$FILE" || ! -s "$FILE" ]]; then
		echo "Error: Report missing or empty"
		return 1
	fi

	if [[ "$(stat -c '%a' "$FILE")" != "600" || ! -O "$FILE" ]]; then
		echo "Error: Insecure report permissions or owner"
		return 1
	fi

	case "$FORMAT" in

		txt)
			grep -Fq '[ SECURITY SUMMARY ]' "$FILE" || return 1
			;;

		json)
			python3 -c '
import json
import sys

with open(sys.argv[1], encoding="utf-8") as file:
	data = json.load(file)

assert data["schema_version"] == 1
assert "SYSTEM INFORMATION" in data["sections"]
assert isinstance(data["security_summary"]["Total Results"], int)
' "$FILE" || return 1
			;;

		html)
			grep -Fq '<!DOCTYPE html>' "$FILE" || return 1
			grep -Fq '<h2>Security Summary</h2>' "$FILE" || return 1
			grep -Fq '</html>' "$FILE" || return 1
			;;

		*)
			return 1
			;;
	esac

	echo "Report validation successful"
)

# Report generation tests
echo ""
echo "[ REPORT TESTS ]"
echo ""

assert_result "TXT report generation" 0 \
	"Report validation successful" \
	test_report txt

assert_result "JSON report generation" 0 \
	"Report validation successful" \
	test_report json

assert_result "HTML report generation" 0 \
	"Report validation successful" \
	test_report html

# Report retention test helper
# shellcheck disable=SC2317
test_retention() (

	local ACTION="$1"
	local OUTPUT
	local STATUS
	local FILE

	REPORT_DIR=$(mktemp -d "$TEST_DIR/retention-XXXXXX") || return 1

	CONFIG_FILE="$TEST_DIR/retention-$ACTION.conf"

	if [[ "$ACTION" == "disabled" ]]; then
		printf '%s\n' \
			"ENABLE_LOGGING=false" \
			"ENABLE_RETENTION=false" \
			"REPORT_RETENTION_DAYS=30" > "$CONFIG_FILE"
	else
		printf '%s\n' \
			"ENABLE_LOGGING=false" \
			"ENABLE_RETENTION=true" \
			"REPORT_RETENTION_DAYS=30" > "$CONFIG_FILE"
	fi

	local OLD="$REPORT_DIR/sysaudit-test-20260101-080000-ABC123.txt"
	local FRESH="$REPORT_DIR/sysaudit-test-20260101-080000-DEF456.txt"
    	local UNRELATED="$REPORT_DIR/sysaudit-notes.txt"
    	local OPEN="$REPORT_DIR/sysaudit-test-20260101-080000-GHI789.txt"
    	local SYMLINK="$REPORT_DIR/sysaudit-test-20260101-080000-JKL123.txt"
    	local HARDLINK="$REPORT_DIR/sysaudit-test-20260101-080000-MNO456.txt"
    	local TARGET="$REPORT_DIR/hardlink-target"

	touch -- "$OLD" "$FRESH" "$UNRELATED" "$OPEN" "$TARGET" || return 1

	chmod 600 "$OLD" "$FRESH" "$UNRELATED" "$TARGET" || return 1
	chmod 644 "$OPEN" || return 1

	ln -s "$FRESH" "$SYMLINK" || return 1
	ln "$TARGET" "$HARDLINK" || return 1

	touch -d "31 days ago" \
		"$OLD" "$UNRELATED" "$OPEN" "$TARGET" || return 1

	touch -h -d "31 days ago" "$SYMLINK" || return 1

	case "$ACTION" in

		preview)
			OUTPUT=$(main --retention-preview) || return 1

			[[ "$OUTPUT" == *"$OLD"* ]] || return 1
			[[ -f "$OLD" ]] || return 1

			for FILE in "$FRESH" "$UNRELATED" "$OPEN" "$SYMLINK" "$HARDLINK"; do
				[[ "$OUTPUT" != *"$FILE"* ]] || return 1
			done
			;;

		cleanup)
			main --retention-cleanup || return 1

			[[ ! -e "$OLD" ]] || return 1
			;;

		disabled)
			if OUTPUT=$(main --retention-cleanup 2>&1); then
				return 1
			else
				STATUS=$?
			fi

			[[ "$STATUS" == "1" ]] || return 1
			[[ "$OUTPUT" == *"Error: Report retention is disabled"* ]] || return 1
			[[ -f "$OLD" ]] || return 1
			;;

		*)
			return 1
			;;

	esac

	for FILE in "$FRESH" "$UNRELATED" "$OPEN" "$HARDLINK" "$TARGET"; do

		if [[ ! -f "$FILE" ]]; then
			echo "Error: Protected file is missing: $FILE"
			return 1
		fi

	done

	[[ -L "$SYMLINK" ]] || return 1

	echo "Retention validation successful"
)

# Report retention tests
echo ""
echo "[ RETENTION TESTS ]"
echo ""

assert_result "Retention preview" 0 \
	"Retention validation successful" \
	test_retention preview

assert_result "Retention cleanup" 0 \
	"Retention validation successful" \
	test_retention cleanup

assert_result "Retention disabled protection" 0 \
	"Retention validation successful" \
	test_retention disabled

# Test summary
echo ""
echo "[ TEST SUMMARY ]"
echo ""

echo "Tests Passed: $TESTS_PASSED"
echo "Test Failed: $TESTS_FAILED"
echo "Total Tests: $((TESTS_PASSED + TESTS_FAILED))"

echo ""

if (( TESTS_FAILED > 0 )); then
	echo "[ FAIL ] Some tests failed"
	exit 1
fi

echo "[ OK ] All tests passed"
exit 0
