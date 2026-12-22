# Lab 06 — Services and Systemd

## Overview

This lab explores Linux service administration using systemd, including unit management, service dependencies, startup configuration, process supervision, automatic recovery and troubleshooting.

## Environment

| Component | Configuration |
|---|---|
| Operating system | Ubuntu Server 24.04 LTS |
| Hostname | linux01 |
| Service manager | systemd 255 |
| Administrative account | labadmin |
| Remote access | SSH |
| Hypervisor | Oracle VirtualBox |

## Learning Objectives

- Understand systemd and its role as PID 1.
- Distinguish units, services, sockets and targets.
- Manage service runtime and startup configuration.
- Inspect unit files and dependencies.
- Investigate service activity using the system journal.
- Create and manage a custom systemd service.
- Configure automatic process recovery.
- Diagnose and repair a failed service.
- Perform administrative validation and cleanup.

## 1. Systemd and PID 1

The system initialization process was inspected using:

```bash
ps -p 1 -o pid,ppid,user,comm,args
ls -l /sbin/init
systemctl --version
```

The inspection confirmed that systemd was running as PID 1 and that /sbin/init was a symbolic link to the systemd executable.

Systemd manages system initialization, units, services and process supervision.

Systemctl provides the command-line interface used to communicate with systemd.

## 2. Units and Services

A unit represents a resource managed by systemd.

| Unit type | Purpose |
|---|---|
| service | Manages services and their processes |
| socket | Manages communication sockets |
| target | Groups and coordinates units |
| timer | Schedules unit activation |
| mount | Manages filesystem mounts |

Available services were inspected with:

```bash
systemctl list-units --type=service --no-pager
systemctl status ssh
```

## 3. Runtime and Startup States

Service runtime state and startup configuration are independent.

| Runtime state | Meaning |
|---|---|
| active | Unit is active |
| inactive | Unit is not active |
| failed | Unit encountered a failure |

| Startup state | Meaning |
|---|---|
| enabled | Configured for activation through installation dependencies |
| disabled | Not explicitly enabled |
| static | Does not provide standard installation configuration |
| masked | Activation is prevented |

An active service may be disabled, and an enabled service may be inactive.

## 4. SSH Socket Activation

The SSH service and its socket were inspected:

```bash
systemctl is-active ssh
systemctl is-enabled ssh
systemctl is-active ssh.socket
systemctl is-enabled ssh.socket
systemctl status ssh.socket --no-pager -l
```

Observed configuration:

| Unit | Runtime | Startup |
|---|---|---|
| ssh.service | Active | Disabled |
| ssh.socket | Active | Enabled |

The enabled socket was listening on TCP port 22 and could trigger ssh.service.

SSH was not stopped during the exercise to preserve remote administrative access.

## 5. Service Lifecycle Management

The cron service was used to demonstrate service operations.

```bash
sudo systemctl stop cron
systemctl is-active cron
systemctl is-enabled cron

sudo systemctl start cron
systemctl status cron
```

Stopping the service changed its runtime state without changing its enabled state.

Cron was subsequently restored to its original running configuration.

Additional administrative commands:

| Command | Purpose |
|---|---|
| systemctl start UNIT | Start a unit |
| systemctl stop UNIT | Stop a unit |
| systemctl restart UNIT | Stop and start a unit |
| systemctl enable UNIT | Enable a unit |
| systemctl disable UNIT | Disable a unit |
| systemctl enable --now UNIT | Enable and start a unit |
| systemctl disable --now UNIT | Disable and stop a unit |
| systemctl is-active UNIT | Inspect activation state |
| systemctl is-enabled UNIT | Inspect enablement state |

## 6. Unit Files and Symbolic Links

The cron unit configuration was inspected with:

```bash
systemctl cat cron
```

Important configuration directories:

| Directory | Purpose |
|---|---|
| /usr/lib/systemd/system/ | Package-provided unit files |
| /etc/systemd/system/ | Administrator configuration and local units |
| /run/systemd/system/ | Runtime configuration |

The relationship between service enablement and symbolic links was investigated:

```bash
ls -l /etc/systemd/system/multi-user.target.wants/cron.service

sudo systemctl disable cron

ls -l /usr/lib/systemd/system/cron.service

sudo systemctl enable cron
```

Disabling cron removed its enablement symbolic link without removing the original unit file.

Enabling cron recreated the link.

## 7. Targets and Dependencies

The system default target and reverse dependencies were inspected:

```bash
systemctl get-default
systemctl list-dependencies --reverse cron.service --no-pager
systemctl cat graphical.target
```

The system default target was graphical.target.

The inspection demonstrated the relationship between cron.service, multi-user.target and graphical.target.

| Directive | Purpose |
|---|---|
| After= | Defines ordering when both units are scheduled |
| Before= | Defines reverse ordering |
| Wants= | Weak dependency |
| Requires= | Strong dependency |
| WantedBy= | Defines installation relationships used during enablement |

Ordering and dependency relationships are separate concepts.

## 8. Journal Investigation

Service activity was investigated using journalctl.

```bash
journalctl -u cron.service -n 15 --no-pager

journalctl -u cron.service --since today --no-pager

journalctl -u cron.service --since today --no-pager | grep -iE 'started|stopped'
```

The journal contained scheduled cron activity and service lifecycle events.

| Option | Purpose |
|---|---|
| -u UNIT | Filter by unit |
| -n COUNT | Display recent entries |
| --since | Filter by starting time |
| -b | Filter by boot |
| -f | Follow new entries |
| --no-pager | Display output directly |

## 9. Custom Systemd Service

A temporary service was created at:

```text
/etc/systemd/system/lab-monitor.service
```

Configuration:

```ini
[Unit]
Description=Linux Administration Lab Monitoring Service

[Service]
Type=simple
User=labadmin
ExecStart=/usr/bin/sleep infinity
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

The sleep command provided a harmless persistent process for testing service administration.

The service did not perform actual infrastructure monitoring.

The service was configured to run as labadmin rather than root, applying the principle of least privilege.

## 10. Configuration Reload and Activation

```bash
sudo systemctl daemon-reload

systemctl status lab-monitor.service
systemctl is-active lab-monitor.service
systemctl is-enabled lab-monitor.service

sudo systemctl enable lab-monitor.service
sudo systemctl start lab-monitor.service
```

Before activation, the unit was loaded, inactive and disabled.

After activation and enablement, it was active and enabled.

Daemon-reload reloads systemd's unit configuration without automatically restarting services.

## 11. Process Ownership and Supervision

The service's main process was inspected:

```bash
ps -p 4604 -o pid,ppid,user,args,stat
```

Observed result:

| Property | Value |
|---|---|
| PID | 4604 |
| Parent PID | 1 |
| User | labadmin |
| Command | /usr/bin/sleep infinity |
| State | Ss |

The process was launched and supervised by systemd rather than the interactive Bash shell.

The administrative request was privileged, but the service process itself ran without root permissions.

## 12. Service Restart and Automatic Recovery

A normal restart was performed:

```bash
sudo systemctl restart lab-monitor.service
systemctl status lab-monitor.service --no-pager
```

The service received a new process ID.

Automatic recovery was then tested by terminating the service process with SIGKILL:

```bash
kill -KILL 4655
systemctl status lab-monitor.service --no-pager
journalctl -u lab-monitor.service -n 10 --no-pager
```

Observed sequence:

1. PID 4655 was terminated.
2. Systemd detected the unexpected process termination.
3. The failure was recorded in the journal.
4. Systemd scheduled an automatic restart.
5. The replacement process was assigned PID 4686.

No elevated privileges were required to signal the process because it belonged to labadmin.

The automatic recovery behavior was provided by Restart=on-failure.

## 13. Intentional Service Shutdown

The service was stopped through systemctl.

The resulting state was inactive but enabled.

Unlike an unexpected process termination, an intentional shutdown did not trigger the automatic restart policy.

The journal recorded successful service deactivation.

## 14. Controlled Failure Scenario

A configuration error was deliberately introduced:

```ini
ExecStart=/usr/bin/nonexistent-program
Restart=no
```

Automatic restart was temporarily disabled to prevent repeated failed startup attempts.

After reloading the configuration and attempting activation, the service entered a failed state.

Observed error:

```text
Active: failed (Result: exit-code)
status=203/EXEC
```

The 203/EXEC status indicated that systemd could not execute the configured program.

## 15. Troubleshooting and Recovery

The following diagnostic workflow was applied:

```bash
systemctl --failed

systemctl status lab-monitor.service --no-pager

journalctl -u lab-monitor.service --no-pager

systemctl cat lab-monitor.service

ls -l /usr/bin/nonexistent-program
```

The filesystem inspection confirmed that the configured executable did not exist.

The original configuration was restored:

```ini
ExecStart=/usr/bin/sleep infinity
Restart=on-failure
```

The service was recovered:

```bash
sudo systemctl daemon-reload
sudo systemctl start lab-monitor.service

systemctl status lab-monitor.service
systemctl --failed
```

The recovered service was active with PID 5312.

No failed units remained.

## 16. Authorization and Least Privilege

During service administration, privileged operations were sometimes attempted without sudo.

Polkit requested administrator authentication for system service management.

This demonstrated that service management privileges and service process ownership are separate security concepts.

The lab subsequently used sudo consistently for system configuration changes.

## 17. Cleanup and Final Validation

The temporary service was stopped and its unit file removed.

A remaining enablement symbolic link was identified and removed separately.

```bash
sudo rm /etc/systemd/system/multi-user.target.wants/lab-monitor.service
sudo systemctl daemon-reload

systemctl --failed
systemctl status lab-monitor.service --no-pager
```

The final result confirmed that the temporary unit could no longer be found.

The preferred workflow for removing an enabled custom service is to disable and stop it before deleting its configuration file:

```bash
sudo systemctl disable --now lab-monitor.service
```

Final validation:

| Check | Result |
|---|---|
| Failed systemd units | 0 |
| Custom service | Removed |
| Custom enablement symlink | Removed |
| Cron service | Active and enabled |
| SSH administrative access | Preserved |

## 18. Assessment

A conceptual and practical assessment covered:

- Systemd and systemctl.
- Runtime state and enablement.
- Unit ordering and dependencies.
- Configuration reload.
- Service failure investigation and recovery.

The practical recovery exercise was completed with limited guidance.

Further reinforcement is required in:

- Independent recall of management commands.
- Complete log-based troubleshooting procedures.
- Unit dependency relationships.
- Configuration cleanup and final validation.

## Conclusion

This lab established practical foundations in Linux service administration, systemd configuration, process supervision and service troubleshooting.

The custom service demonstrated the relationship between process ownership, least privilege, service configuration, automatic recovery and administrative validation.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Processes and Resource Management](../05-processes-resource-management/README.md)
- [Next Lab - Linux Networking](../07-linux-networking/README.md)
- [Project Overview](../../README.md)
