# Lab 12 - Security and Final Challenge

## Overview

This lab combines Linux security administration, maintenance, access control,
remote administration, automation, and infrastructure troubleshooting.

The objective was to audit and harden an existing Ubuntu server while
preserving administrative access and operational functionality.

An integrated final challenge combined skills developed throughout
the previous eleven labs.

## Environment

| Component | Configuration |
|---|---|
| Server | Linux01 |
| Operating system | Ubuntu Server 24.04 LTS |
| Hypervisor | Oracle VirtualBox |
| Administrative account | labadmin |
| Monitoring account | monitoruser |
| NAT interface | enp0s3 |
| Host-only interface | enp0s8 |
| Host-only server address | 192.168.56.10 |
| Windows host address | 192.168.56.1 |

## 1. Recovery Preparation

A VirtualBox snapshot was created before security configuration
and system maintenance.

Snapshot name:

`Lab-12-Pre-Security`

The snapshot provides a rollback point for the lab environment.

Snapshots do not replace independent backups.

## 2. Administrative Access Audit

The administrative identity, group membership and sudo privileges
were inspected.

```bash
whoami
id labadmin
groups labadmin
getent group sudo
sudo -l
```

The `labadmin` account was confirmed to have administrative privileges.

The distinction between local account databases, effective group
membership and sudo authorization was reinforced.

## 3. Network Exposure Audit

Network interfaces and listening sockets were inspected.

```bash
ip addr
sudo ss -ltnpu
echo "$SSH_CONNECTION"
```

The audit identified:

- SSH listening on TCP port 22.
- Local DNS resolver sockets on port 53.
- DHCP client communication on UDP port 68.
- Local VS Code remote administration sockets.

The active SSH connection originated from the Windows host
through the host-only network.

## 4. Firewall Configuration

UFW was initially inactive.

```bash
sudo ufw status verbose
sudo ufw show added
```

The firewall was configured with a restrictive incoming policy
while preserving outbound connectivity.

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
```

SSH access was restricted to the Windows administration host
on the host-only interface.

```bash
sudo ufw allow in on enp0s8 from 192.168.56.1 to 192.168.56.10 port 22 proto tcp
```

The firewall was then enabled.

```bash
sudo ufw enable
sudo ufw status verbose
```

Final configuration:

| Policy | Result |
|---|---|
| Incoming traffic | Deny by default |
| Outgoing traffic | Allow by default |
| SSH source | 192.168.56.1 |
| SSH destination | 192.168.56.10 |
| Interface | enp0s8 |
| Protocol | TCP |
| Port | 22 |

A new SSH session from Windows was successfully established
after enabling the firewall.

### Connectivity Validation

```bash
ping -c 4 1.1.1.1
resolvectl query google.com
dig google.com
nslookup google.com
curl https://example.com
```

IP connectivity, DNS resolution and outbound HTTPS requests
remained functional.

The authorized administration path was tested successfully.
Connections from an unauthorized external host were not separately tested.

## 5. SSH Security Audit

Existing SSH server configuration was inspected.

```bash
systemctl is-active ssh.service
ls -l /etc/ssh/sshd_config.d/
sudo cat /etc/ssh/sshd_config.d/*.conf
```

The previously configured hardening file was:

`/etc/ssh/sshd_config.d/10-lab-hardening.conf`

```text
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
```

A later cloud-init configuration file contained a conflicting
password authentication setting.

The effective global server configuration was therefore inspected
instead of relying on individual configuration files.

```bash
sudo sshd -T | grep -E 'passwordauthentication|pubkeyauthentication|permitrootlogin|kbdinteractiveauthentication'
```

Effective configuration:

| Setting | Value |
|---|---|
| permitrootlogin | no |
| pubkeyauthentication | yes |
| passwordauthentication | no |
| kbdinteractiveauthentication | no |

A password-only authentication attempt was performed from Windows.

```powershell
ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no linux01
```

The authentication attempt was rejected.

Normal key-based SSH authentication remained functional.

No additional SSH configuration changes were necessary.

### SSH File Permissions

The administrative account's SSH directory and authorized keys
were inspected.

```bash
ls -ld ~/.ssh/
ls -l ~/.ssh/authorized_keys
```

| Object | Permissions |
|---|---|
| SSH directory | 700 |
| authorized_keys | 600 |

Both objects were owned by `labadmin`.

## 6. Automatic Security Updates

The installed unattended-upgrades package was inspected.

```bash
dpkg -l unattended-upgrades
dpkg -L unattended-upgrades
```

Automatic update configuration:

```bash
cat /etc/apt/apt.conf.d/20auto-upgrades
```

```text
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
```

The configured update origins were inspected.

```bash
grep -A 15 'Allowed-Origins' /etc/apt/apt.conf.d/50unattended-upgrades
```

The configuration included the Ubuntu release and security origins,
with ESM security origins where available.

The general updates, proposed and backports origins were commented out.

Automatic reboot settings were also inspected.

```bash
grep 'Automatic-Reboot' /etc/apt/apt.conf.d/50unattended-upgrades
```

No explicit automatic reboot override was configured in this file.

The associated systemd timers were inspected.

```bash
systemctl list-timers --all | grep apt
```

Both `apt-daily.timer` and `apt-daily-upgrade.timer` were present.

## 7. System Maintenance and Kernel Upgrade

Package metadata was refreshed and pending updates inspected.

```bash
sudo apt update
apt list --upgradable
apt -s upgrade
```

The simulation reported:

- 18 packages to upgrade.
- 7 new packages to install.
- No package removals.

The system upgrade was then performed.

```bash
sudo apt upgrade
```

The running kernel was inspected before and after maintenance.

```bash
uname -r
```

| Stage | Kernel release |
|---|---|
| Before upgrade | 6.8.0-155-generic |
| After reboot | 6.8.0-163-generic |

The reboot-required marker was inspected before rebooting.

```bash
ls -l /var/run/reboot-required*
```

Following the reboot, the new kernel was running and the
reboot-required marker was absent.

### Post-maintenance Validation

```bash
uname -r
sudo ufw status
systemctl --failed
lsblk
df -h
```

The firewall remained active, configured storage remained mounted,
and no failed systemd units were reported.

## 8. Least Privilege Configuration

A dedicated monitoring account and group were created.

```bash
sudo useradd -m -s /bin/bash monitoruser
sudo groupadd lab12-monitoring
sudo usermod -aG lab12-monitoring monitoruser
```

Account configuration was verified.

```bash
id monitoruser
getent passwd monitoruser
sudo -l -U monitoruser
```

The monitoring account had no sudo authorization.

The initial report directory was configured with root ownership and
read-only access for the monitoring group.

The monitoring account could read the report but could not
modify it or create additional files.

## 9. Integrated Final Challenge

### Scenario

An infrastructure monitoring team requires access to a shared
system health report.

The administrative automation must update the report without sudo,
while monitoring personnel must have read-only access.

### Requirements

- `labadmin` owns and updates the report.
- `monitoruser` can read the report.
- Monitoring personnel cannot modify or delete the report.
- Other ordinary users have no access through the configured permissions.
- The report is refreshed automatically every hour.
- Existing daily automation remains functional.

### Final Access Control Design

Directory:

`/srv/lab12-reports/`

Report:

`/srv/lab12-reports/health-report.txt`

| Object | Owner | Group | Mode |
|---|---|---|---|
| Report directory | labadmin | lab12-monitoring | 750 |
| Health report | labadmin | lab12-monitoring | 640 |

Directory permissions:

```text
drwxr-x---
```

File permissions:

```text
-rw-r-----
```

The individual administrative owner has write access.
The monitoring group has directory traversal and file read access,
without write access.

The administrative account does not require membership in the
monitoring group.

### Report Generation

The Bash script developed in Lab 11 was reused.

```bash
~/lab11/scripts/system-health.sh > /srv/lab12-reports/health-report.txt 2>&1
```

This operation was performed without administrative elevation.

### Scheduled Execution

The administrative user's crontab was configured with two jobs.

```cron
# Lab 11 - Daily system health report
0 6 * * * /home/labadmin/lab11/scripts/system-health.sh > /home/labadmin/lab11/reports/health-report.txt 2>&1

# Lab 12 - Hourly shared monitoring report
0 * * * * /home/labadmin/lab11/scripts/system-health.sh > /srv/lab12-reports/health-report.txt 2>&1
```

The new job was initially tested using a one-minute schedule.

Execution was verified through the report timestamp, report contents
and cron journal entries.

```bash
crontab -l
stat /srv/lab12-reports/health-report.txt
journalctl -u cron.service -n 5 --no-pager
```

The hourly schedule was restored after successful testing.

The original daily report also contained a new report generated
at 06:00 server time.

## 10. Access Control Validation

The monitoring account successfully read the report.

```bash
sudo -u monitoruser cat /srv/lab12-reports/health-report.txt
```

A write attempt was rejected.

```bash
sudo -u monitoruser sh -c 'echo "test" >> /srv/lab12-reports/health-report.txt'
```

A deletion attempt was also rejected.

Final results:

| Operation | Identity | Result |
|---|---|---|
| Generate report | labadmin | Allowed |
| Read report | monitoruser | Allowed |
| Modify report | monitoruser | Denied |
| Delete report | monitoruser | Denied |
| Create files in report directory | monitoruser | Denied with the tested directory restrictions |

## 11. Troubleshooting and Lessons Learned

### Group Permissions

An initial configuration granted write permissions to the monitoring
group unnecessarily.

The design was corrected by assigning ownership to `labadmin`
and retaining read-only group access.

This demonstrated the difference between ownership-based
administration and shared group access.

### Shell Redirection and sudo

The following command initially appeared to allow monitoruser
to modify a protected file:

```bash
sudo -u monitoruser echo "test" >> /srv/lab12-reports/health-report.txt
```

However, only echo was executed as monitoruser.

The output redirection was performed by the existing labadmin shell.

The corrected test executed the entire shell expression under
the monitoring identity.

```bash
sudo -u monitoruser sh -c 'echo "test" >> /srv/lab12-reports/health-report.txt'
```

The corrected operation failed with Permission denied.

### Cron Execution Identity

The scheduled task initially included unnecessary sudo commands.

Because the crontab belongs to labadmin and labadmin owns the
report, no privilege escalation is required.

The final scheduled command executes directly as labadmin.

## 12. Final Infrastructure Audit

| Verification | Result |
|---|---|
| Updated kernel running | Passed |
| Root filesystem capacity | 41% used |
| Traditional storage mount | Passed |
| LVM storage mount | Passed |
| Failed systemd units | None |
| Firewall active after reboot | Passed |
| Key-based SSH access | Passed |
| Password-only SSH attempt | Rejected |
| Monitoring group membership | Passed |
| Monitoring report access control | Passed |
| Automated report generation | Passed during accelerated testing |
| Final hourly schedule | Configured |
| System health checks | Passed |

## 13. Limitations and Future Improvements

This configuration is intended for a controlled learning environment,
not a complete production security baseline.

Potential improvements include:

- Reliable report group inheritance when a file is recreated.
- Explicit umask configuration.
- Atomic report publishing.
- Improved script error handling.
- Automated alerting and centralized monitoring.
- Broader firewall and security validation.

## Conclusion

The final lab integrated Linux security, identity management,
filesystem permissions, networking, package maintenance,
systemd, troubleshooting and Bash automation.

The practical assessment included independent configuration,
documentation-assisted command discovery and corrective retries.

The resulting server retains restricted administrative access,
functional storage, automated reporting and a dedicated
read-only monitoring account.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Bash Automation](../11-bash-automation/README.md)
- [Project Overview](../../README.md)
