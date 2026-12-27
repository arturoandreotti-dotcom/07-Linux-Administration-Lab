# Lab 10 — Logs and Troubleshooting

## Overview

This lab focuses on Linux system logging, historical event analysis,
service troubleshooting, log rotation and storage-related incident resolution.

Practical exercises were conducted on Linux01 using Ubuntu Server 24.04 LTS through SSH.

## Learning Objectives

- Inspect traditional Linux log files.
- Query the systemd journal.
- Filter events by service, boot, priority and time.
- Generate custom log messages.
- Investigate authentication events.
- Diagnose service failures using logs and configuration inspection.
- Understand log rotation and retention.
- Identify deleted files that remain allocated.
- Validate incident resolution and restore a clean system state.

## 1. Linux Log Architecture

The contents of `/var/log` were inspected.

```bash
ls -lh /var/log/
```

| Location | Purpose |
|---|---|
| /var/log/syslog | General system messages |
| /var/log/auth.log | Authentication and authorization events |
| /var/log/kern.log | Kernel messages |
| /var/log/dpkg.log | Package installation and removal events |
| /var/log/apt/ | APT package management logs |
| /var/log/journal/ | Persistent systemd journals |
| /var/log/wtmp | Login history database |
| /var/log/btmp | Failed login history database |

Traditional logs are generally accessible as text files, while systemd journals
contain structured event data queried through `journalctl`.

## 2. Authentication Log Analysis

Recent authentication events were inspected.

```bash
tail -n 15 /var/log/auth.log

grep "Accepted" /var/log/auth.log | tail -n 5
```

The output confirmed successful SSH public-key authentication for `labadmin`
from the Windows host, using different client-side ephemeral ports.

Equivalent events were retrieved from the systemd journal.

```bash
journalctl -u ssh.service -g "Accepted publickey" -n 5 --no-pager
```

This demonstrated that an event may be available through both traditional
logging and the systemd journal.

## 3. Journal Filtering

### Boot-based filtering

```bash
journalctl --list-boots
journalctl -b -u ssh.service --no-pager
journalctl -b -1 --no-pager
```

The boot index identifies the current or previous recorded system boot.

The current boot is represented by index 0.

### Priority-based filtering

```bash
sudo journalctl -b -p err --no-pager
sudo journalctl -b -p warning --no-pager
```

| Priority | Name |
|---:|---|
| 0 | emerg |
| 1 | alert |
| 2 | crit |
| 3 | err |
| 4 | warning |
| 5 | notice |
| 6 | info |
| 7 | debug |

A single priority filter includes the selected severity and all more severe levels.

Graphics-driver warnings and errors associated with the virtualized environment
were observed. Their root cause was not independently established.

No critical system changes were performed for these messages.

### Time-based filtering

```bash
journalctl -u ssh.service \
    --since "2026-12-24 02:00:00" \
    --until "2026-12-24 02:05:00" \
    --no-pager
```

The selected period showed a normal SSH service shutdown, a subsequent system
boot, service startup and successful public-key authentication.

## 4. Custom Log Messages

A test event was generated using `logger`.

```bash
logger -t lab10 -p user.notice "Lab 10 logging test"
```

The message was verified through both logging systems.

```bash
journalctl -t lab10 -n 5 --no-pager
grep "lab10" /var/log/syslog
```

| Option | Purpose |
|---|---|
| -t | Assign an identifier or tag |
| -p | Specify facility and priority |

The exercise demonstrated how applications and administrative scripts can
submit messages to the system logging infrastructure.

## 5. Incident 1 — Reporting Service Permission Failure

### Scenario

A temporary infrastructure reporting service was configured to read a
report stored on the secondary filesystem.

### Test configuration

```bash
sudo mkdir -p /mnt/labdata/lab10

echo "Daily infrastructure report" |
    sudo tee /mnt/labdata/lab10/report.txt

sudo chmod 600 /mnt/labdata/lab10/report.txt
```

The service configuration was created at:

```text
/etc/systemd/system/lab10-report.service
```

```ini
[Unit]
Description=Lab 10 Infrastructure Reporting Service

[Service]
Type=oneshot
User=labadmin
ExecStart=/usr/bin/cat /mnt/labdata/lab10/report.txt
RemainAfterExit=yes
```

The unit configuration was loaded and the service started.

```bash
sudo systemctl daemon-reload
sudo systemctl start lab10-report.service
```

### Observed failure

The service failed with exit status 1.

The journal reported:

```text
/usr/bin/cat: /mnt/labdata/lab10/report.txt: Permission denied
```

### Investigation

```bash
systemctl status lab10-report.service
journalctl -u lab10-report.service --no-pager
systemctl cat lab10-report.service
ls -l /mnt/labdata/lab10/report.txt
```

| Component | State |
|---|---|
| Service account | labadmin |
| Report owner | root |
| Report group | root |
| Report permissions | 600 |
| Failure | Service account could not read report |

### Root Cause

The report was readable only by its owner, root.

The service executed as `labadmin` and therefore lacked the required
read permission.

### Resolution

Root ownership was retained, while the report group was changed to `labadmin`.

```bash
sudo chown root:labadmin /mnt/labdata/lab10/report.txt
sudo chmod 640 /mnt/labdata/lab10/report.txt
```

This retained administrative write access while granting the service account
the required read access through its group.

### Validation

```bash
cat /mnt/labdata/lab10/report.txt
sudo systemctl start lab10-report.service
systemctl status lab10-report.service
journalctl -u lab10-report.service --no-pager
```

The service completed successfully.

```text
Active: active (exited)
status=0/SUCCESS
```

The active (exited) state was expected for a successful oneshot service
configured with `RemainAfterExit=yes`.

The original failure and subsequent recovery remained available in the journal.

## 6. Log Rotation

The rsyslog rotation policy was inspected.

```bash
cat /etc/logrotate.d/rsyslog
systemctl status logrotate.timer --no-pager
```

| Directive | Purpose |
|---|---|
| rotate 4 | Retain four rotated generations |
| weekly | Rotate on a weekly schedule |
| missingok | Ignore missing log files |
| notifempty | Do not rotate empty logs |
| compress | Compress rotated logs |
| delaycompress | Delay compression until the following rotation |
| sharedscripts | Execute the rotation script once for the group |
| postrotate | Execute a command after rotation |

The logrotate timer was enabled and waiting.

Daily timer execution evaluates the configured policies; it does not mean
every log file is rotated daily.

### Historical compressed logs

```bash
zgrep "Failed password" /var/log/auth.log.*.gz | head -n 5
```

Historical authentication failures were retrieved from compressed logs.

The examples originated from the lab's Windows host and predated SSH
password authentication hardening.

## 7. Log Storage Analysis

```bash
sudo du -sh /var/log/
sudo journalctl --disk-usage
sudo du -h --max-depth=1 /var/log | sort -hr
```

| Measurement | Observed value |
|---|---:|
| Total log directory usage | 538 MiB |
| Journal disk usage | 532.4 MiB |
| Journal directory usage | Approximately 533 MiB |

The systemd journal accounted for approximately 99% of the log directory usage.

No historical logs were deleted during this investigation.

## 8. Incident 2 — Deleted File Retaining Disk Space

### Scenario

A process retains an open file descriptor after the associated file is deleted.

The secondary filesystem was used to reproduce this behavior without
consuming significant system disk capacity.

### Baseline

```bash
df -m /mnt/labdata/
```

Initial filesystem usage was approximately 1 MiB.

### File allocation

```bash
fallocate -l 64M /mnt/labdata/lab10-open-demo.log

ls -lh /mnt/labdata/lab10-open-demo.log
du -h /mnt/labdata/lab10-open-demo.log
df -m /mnt/labdata/
```

The file occupied 64 MiB of filesystem storage.

### Open file simulation

```bash
sleep 1800 < /mnt/labdata/lab10-open-demo.log &
```

The shell opened the file as standard input for a background process.

```bash
lsof /mnt/labdata/lab10-open-demo.log
```

Observed attributes:

| Attribute | Value |
|---|---|
| Process | sleep |
| PID | 2514 |
| User | labadmin |
| File descriptor | 0r |
| File size | 67108864 bytes |
| Inode | 13 |

### Reproducing the incident

```bash
rm /mnt/labdata/lab10-open-demo.log
ls -l /mnt/labdata/
df -m /mnt/labdata/
```

The directory entry disappeared, but the filesystem usage remained unchanged.

### Investigation

```bash
sudo lsof +L1
```

The output identified the deleted file, its holding process and a link count of zero.

```text
sleep 2514 labadmin 0r REG ... 67108864 0 13 ... (deleted)
```

### Root Cause

Deleting a file removes its directory entry.

When its final hard link is removed, an open file descriptor can still
keep the underlying inode and data allocated.

Disk space is reclaimed after the remaining open references are released.

### Resolution

The verified temporary sleep process was terminated using SIGTERM.

Correct command syntax:

```bash
kill -TERM 2514
```

The PID shown was specific to this exercise and must not be reused without
verifying the current process.

In production, service impact must be evaluated before terminating a process.

### Validation

```bash
jobs
df -m /mnt/labdata/
sudo lsof +L1
```

| Stage | Used space | Available space |
|---|---:|---:|
| Initial filesystem | 1 MiB | 4682 MiB |
| After allocation | 65 MiB | 4618 MiB |
| After deletion | 65 MiB | 4618 MiB |
| After process termination | 1 MiB | 4682 MiB |

The full allocated capacity was reclaimed.

## 9. Cleanup and Final Validation

The temporary reporting service and test data were removed.

```bash
sudo systemctl stop lab10-report.service
sudo rm /etc/systemd/system/lab10-report.service
sudo systemctl daemon-reload

sudo rm /mnt/labdata/lab10/report.txt
sudo rmdir /mnt/labdata/lab10

systemctl --failed
sudo lsof +L1
df -h /mnt/labdata/
```

Final observations:

- No failed systemd units.
- Temporary reporting service removed.
- Temporary storage allocation reclaimed.
- Secondary persistent filesystem remained available.
- Original storage exercises and data were preserved.

During final validation, two unrelated deleted files associated with the
unattended-upgrades process were observed. No intervention was performed,
as no associated storage incident had been established.

Historical reporting-service events remained available through:

```bash
journalctl -u lab10-report.service --no-pager
```

This confirmed that service removal does not automatically erase previously
recorded journal entries.

## 10. Final Assessment

| Area | Result |
|---|---|
| Logging architecture | Partial |
| Journal filtering | Correct |
| Service permission troubleshooting | Partial |
| Deleted-file storage troubleshooting | Correct |
| Log rotation and scheduling | Correct |

Both practical incidents were successfully investigated and resolved.

### Areas for Further Practice

- Independent recall of diagnostic commands and options.
- Interpretation of structured journal data.
- Selecting appropriate file permissions.
- Recognizing open-file storage retention.
- Evaluating operational impact before terminating processes.

## Conclusion

This lab established practical foundations in Linux logging, historical
event investigation and evidence-based infrastructure troubleshooting.

The permission and storage incidents demonstrated how logs, service
configuration, filesystem inspection and process analysis can be combined
to identify root causes and validate corrective actions.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Storage and Filesystems](../09-storage-filesystems/README.md)
- [Next Lab - Bash Automation](../11-bash-automation/README.md)
- [Project Overview](../../README.md)
