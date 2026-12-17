# Technical Documentation

## 1. Project Overview

Linux System Auditor is a lightweight command-line tool
designed to monitor and audit Linux systems.

The proyect is written is Bash and uses standard Linux
utilities to collect system, resource, network and
security information.

Python 3 is used for structured report generation.

# 2. Architecture

The application is organized into several functional layers:

- Command-line argument processing.
- Configuration loading and validation.
- System information and validation.
- Resource monitoring.
- Network and service monitoring.
- Security auditing.
- Report generation.
- System logging.
- Report retention management.

Each component has a specific responsibility.

## 3. Execution Flow

1. Initialize the execution environment
2. Process command-line arguments.
3. Load the configuration file when required.
4. Validate configuration parameters.
5. Execute the requested action.
6. Generate output or reports.
7. Return an appropiate exit code.

Help and version information do not require a valid
configuration file.

## 4. Configuration Management

The configuration file is located at:

`config/sysaudit.conf`

Configuration values are parsed as data rather than
executed as Bash commands.

The application validates numeric threshold, boolean
values, retention periods, file ownership and permissions.

Unknown parameters, malformed lines, symbolic links and
insecure file permissions are rejected.

## 5. Report Generation

Three output formats are supported:

- TXT: Human-readable plain text.
- JSON: Structured and machine-readeable data.
- HTML: Styled reports for web browsers.

Report are generated with unique filenames using mktemp.

Regular user reports are stored in the reports directory
relative to the current working directory.

Root reports are stored separately in:

`/root/linux-system-auditor-reports`

Report directories require permissions of 700.

Generated report files uses permissions of 600.

HTML report content is escaped before rendering.

## 6. Security Design

The application implements the following security measures:

- Configuration validation.
- Restricted command search paths when running as root.
- Private report directories.
- Secure temporary report creation.
- File ownership verification.
- Symbolic link rejection for configuration and report directories.
- Controlled report deletion.
- Separation of privileged and unprivileged reports.

Security auditing is designed to inspect the system
without automatically modifying its configuration.

## 7. Report Retention

Automatic deletion is disabled by default.

Expired reports can be previewed before removal.

The cleanup process requires an explicit command and
an enabled retention configuration.

Only files matching the expected report naming pattern,
ownership, permissions, link count and modification age
are selected for removal.

## 8. Automated Testing

The test suite is located at:

`tests/run_tests.sh`

The suite contains 25 automated tests covering:

- Command-line arguments: 7 tests.
- Configuration management: 12 tests.
- Report generation: 3 tests.
- Report retention: 3 tests.

Tests use temporary directories to protect real reports
and configuration files.

The test suits must not be executed as root.

## 9. Continuous Integration

GitHub Actions provides continuous integrantion.

The CI workflow performs the following operations:

1. Prepare an Ubuntu 24.04 environment.
2. Install required dependencies.
3. Validate Bash syntax.
4. Run ShellCheck.
5. Execute the automated test suite.

The workflow runs on pushed and pull requests.

## 10. Exit Codes

| Code | Description |
| 0 | Successful execution |
| 1 | Operational or configuration error |
| 2 | Invalid command-line arguments |

Security warnings do not necessarily indicate an
execution failure.

## 11. Known Limitations

- Primarily developed and tested on Debian and Ubuntu.
- Some security checks require root privileges.
- Package update checks depend on the local APT cache.
- Connectivity checks depend on external network availability.
- Security checks do not replace a professional security audit.
- File validation does not eliminate all race conditions.
- Privileged product deployments require trusted,
  root-owned code and configuration directories.

## 12. Development Environment

The project was developed using:

- Debian GNU/Linux 13.
- Oracle VirtualBox.
- SSH and SCP.
- Bash.
- Python 3.
- Git and GitHub.
- ShellCheck.
- GitHub Actions.

## 13. Demonstration Screenshots

The HTML demonstration screenshot uses simulated data
to avoid exposing private system information.

The testing and CI screenshots show actual project
validation results.
