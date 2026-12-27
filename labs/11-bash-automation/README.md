# Lab 11 — Bash Automation

## Overview

This lab focuses on Bash scripting and administrative automation on Ubuntu Server 24.04 LTS.

A system health reporting script was developed incrementally, tested manually, validated through exit statuses, and scheduled through cron.

## Learning Objectives

- Create and execute Bash scripts.
- Understand shebangs and execution permissions.
- Use variables and command substitution.
- Implement conditions, arithmetic comparisons and loops.
- Define reusable functions and local variables.
- Manage function and script exit statuses.
- Validate scripts with Bash and ShellCheck.
- Redirect command output into report files.
- Configure and troubleshoot scheduled tasks.
- Transfer scripts securely with SCP.

## Environment

| Component | Configuration |
|---|---|
| Server | Linux01 |
| Operating system | Ubuntu Server 24.04 LTS |
| Shell | Bash 5.2 |
| User | labadmin |
| Remote access | SSH |
| Editor | VS Code Remote SSH |
| Static analysis | ShellCheck |
| Formatter | shfmt |
| Scheduler | cron |

## 1. Script Creation and Execution

The administrative workspace was created inside the user's home directory.

```bash
mkdir -p ~/lab11/scripts
cd ~/lab11/scripts
```

The script was initialized with a Bash shebang:

```bash
#!/bin/bash
```

Scripts can be executed through Bash:

```bash
bash system-health.sh
```

Direct execution requires executable permissions:

```bash
chmod u+x system-health.sh
./system-health.sh
```

A permission-denied error during direct execution was resolved by assigning executable permissions.

## 2. Variables and Command Substitution

System information was collected dynamically.

```bash
server_name=$(hostname)
report_time=$(date)
```

Command substitution captures standard output and assigns it to a variable.

Variables were expanded inside quoted strings:

```bash
echo "Hostname: $server_name"
echo "Date: $report_time"
```

The distinction between command execution, literal strings and variable expansion was investigated.

## 3. Resource Monitoring

The script collects:

- Hostname and report timestamp.
- System uptime and load averages.
- Memory and swap usage.
- Root filesystem utilization.

Commands used:

```bash
hostname
date
uptime
free -h
df -h /
```

The root filesystem percentage was extracted using a pipeline:

```bash
disk_usage=$(df --output=pcent / | tail -n 1 | tr -d ' %')
```

The pipeline selects the usage percentage, removes the header, and strips spaces and the percentage symbol.

## 4. Conditional Disk Monitoring

A disk utilization threshold was introduced.

```bash
disk_threshold=80
health_status=0

if ((disk_usage >= disk_threshold)); then
    echo "WARNING: High disk usage"
    health_status=1
else
    echo "OK: Disk usage is within limits"
fi
```

Arithmetic conditions were used to evaluate storage consumption.

Both normal and warning conditions were tested without artificially filling the filesystem.

## 5. Functions and Service Monitoring

A reusable function was implemented to check service availability.

```bash
check_service() {
    local service_name="$1"
    systemctl is-active --quiet "$service_name"
}
```

The function receives the service name as its first argument and returns the exit status of systemctl.

The verification logic was separated from output presentation.

```bash
for service in ssh.service cron.service systemd-resolved.service; do
    if check_service "$service"; then
        echo "OK: $service"
    else
        echo "WARNING: $service is not active"
        health_status=1
    fi
done
```

Each service is checked independently.

## 6. Exit Status Management

The script returns an overall health status:

```bash
exit "$health_status"
```

| Exit status | Meaning |
|---|---|
| 0 | All implemented health checks passed |
| 1 | At least one implemented health check generated a warning |

The exit status was inspected immediately after execution:

```bash
~/lab11/scripts/system-health.sh
echo $?
```

This allows other scripts and automation tools to evaluate the result programmatically.

## 7. Script Validation

The following tools were used:

```bash
bash -n ~/lab11/scripts/system-health.sh
shellcheck ~/lab11/scripts/system-health.sh
```

- bash -n checks Bash syntax without executing the script.
- ShellCheck performs static analysis.
- Functional testing verifies actual behavior.

Formatting tools were also introduced through shfmt.

### Functional Test Results

| Test | Result |
|---|---|
| Bash syntax validation | Passed |
| ShellCheck analysis | Passed |
| Normal disk threshold of 80% | Exit status 0 |
| Simulated threshold of 30% | Exit status 1 |
| Nonexistent service detection | Warning generated |
| Normal service checks | Passed |

The disk threshold was restored to 80% after testing.

## 8. Report Generation

A reporting directory was created:

```bash
mkdir -p ~/lab11/reports
```

The script output can be saved without modifying the script:

```bash
~/lab11/scripts/system-health.sh > ~/lab11/reports/health-report.txt
```

Output append behavior was also tested using the >> operator.

Standard output and standard error can be directed to the same report:

```bash
~/lab11/scripts/system-health.sh > ~/lab11/reports/health-report.txt 2>&1
```

## 9. Scheduled Automation

Cron service availability was verified:

```bash
systemctl is-active cron.service
crontab -l
```

The user crontab was edited using:

```bash
crontab -e
```

VS Code Remote SSH was also used as an alternative editor:

```bash
EDITOR="code --wait" crontab -e
```

### Temporary Test Schedule

The script was initially scheduled to execute every minute.

```cron
* * * * * /home/labadmin/lab11/scripts/system-health.sh > /home/labadmin/lab11/reports/health-report.txt 2>&1
```

Automatic report generation was confirmed through file timestamps, report content and cron service logs.

### Final Daily Schedule

```cron
0 6 * * * /home/labadmin/lab11/scripts/system-health.sh > /home/labadmin/lab11/reports/health-report.txt 2>&1
```

The report is scheduled daily at 06:00 server time.

The every-minute execution was validated. The final daily schedule was configured, but a subsequent daily execution was not observed during the lab.

The report is overwritten on each execution to avoid unlimited file growth.

## 10. Automation Troubleshooting

The following diagnostic workflow was established:

| Command | Purpose |
|---|---|
| systemctl is-active cron.service | Verify scheduler availability |
| crontab -l | Inspect scheduled jobs |
| stat FILE | Inspect file metadata and timestamps |
| cat FILE | Inspect generated output |
| bash -n SCRIPT | Validate syntax |
| shellcheck SCRIPT | Analyze script quality |
| echo $? | Inspect the preceding exit status |
| journalctl -u cron.service | Investigate scheduled executions |

The script was executed successfully by cron under the unprivileged labadmin account.

## 11. Secure Script Transfer

The completed script was transferred from Linux01 to the local Windows repository through SCP.

```powershell
scp linux01:/home/labadmin/lab11/scripts/system-health.sh ".\scripts\system-health.sh"
```

The SSH client configuration alias established during Lab 08 was reused.

## Repository Script

[system-health.sh](../../scripts/system-health.sh)

Generated reports, credentials and private SSH keys are excluded from the repository.

## Limitations and Future Improvements

This is a foundational administrative reporting script.

Potential improvements include:

- Configurable thresholds.
- Explicit error handling for failed data collection.
- Numeric validation of filesystem utilization.
- Historical reports and retention policies.
- Structured monitoring output.
- Alerting and persistent scheduling mechanisms.

Cron requires the server to be running at the scheduled time.

## Conclusion

Bash scripting, conditional monitoring, reusable functions, exit statuses and scheduled execution were implemented and tested.

The final assessment demonstrated understanding of scripting fundamentals and the automation troubleshooting workflow.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Logs and Troubleshooting](../10-logs-troubleshooting/README.md)
- [Next Lab - Security and Final Challenge](../12-security-final-challenge/README.md)
- [Project Overview](../../README.md)
