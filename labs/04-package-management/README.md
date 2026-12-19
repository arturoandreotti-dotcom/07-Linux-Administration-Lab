# Lab 04 - Package Management

## Overview

This lab explores software package administration on Ubuntu Server using
APT, DPKG, and their associated command-line utilities.

The practical work covers repository investigation, package installation,
dependency management, package recovery, and controlled system maintenance.

## Environment

| Component | Configuration |
|---|---|
| Operating system | Ubuntu Server 24.04.5 LTS |
| Hostname | linux01 |
| Administration | SSH |
| Package format | Debian (.deb) |
| Package manager | APT |
| Initial kernel | 6.8.0-151-generic |
| Final kernel | 6.8.0-155-generic |

## Objectives

- Understand the responsibilities of APT and DPKG.
- Investigate repositories and package metadata.
- Install, remove, and inspect software packages.
- Manage manual and automatic installation marks.
- Apply and remove package holds.
- Download and inspect local Debian archives.
- Diagnose and repair broken dependencies.
- Perform controlled system updates.
- Validate package health and system availability.

## 1. Package Management Architecture

| Utility | Responsibility |
|---|---|
| apt | Interactive package management |
| apt-get | Package management and automation |
| apt-cache | Package metadata and dependency queries |
| apt-mark | Installation marks and package holds |
| dpkg | Local package installation, configuration and database |
| dpkg-deb | Debian package archive inspection |

APT resolves dependencies and retrieves packages from repositories.

DPKG performs lower-level package operations but cannot automatically
download missing dependencies.

### Important Directories

| Path | Purpose |
|---|---|
| /etc/apt/ | APT configuration |
| /etc/apt/sources.list.d/ | Repository definitions |
| /var/lib/apt/lists/ | Retrieved repository indexes |
| /var/lib/dpkg/ | Local DPKG package database |
| /var/cache/apt/archives/ | Downloaded package cache |

## 2. Repository Investigation

The Ubuntu repository configuration was inspected using:

```bash
cat /etc/apt/sources.list
cat /etc/apt/sources.list.d/ubuntu.sources
```

Ubuntu uses Deb822 repository definitions on this installation.

Configured suites:

- noble
- noble-updates
- noble-security
- noble-backports

Configured repository components:

- main
- restricted
- universe
- multiverse

Repository authenticity is validated using signed repository metadata
and the configured Ubuntu archive keyring.

## 3. Package Discovery and Installation

The tree package was selected for practical investigation.

```bash
sudo apt update
apt search '^tree$'
apt show tree
apt-cache policy tree
apt-cache depends tree
apt list --installed tree
```

The available package version was:

```text
2.1.1-2ubuntu3.24.04.2
```

Its required libc6 dependency was already satisfied.

The installation was simulated before execution:

```bash
apt install -s tree
sudo apt install tree
```

Installation was validated using:

```bash
dpkg -l tree
dpkg -s tree
which tree
tree -L 2 ~/lab03
```

The package was successfully removed and installed again during
subsequent exercises.

## 4. Local Package Investigation

| Command | Purpose |
|---|---|
| dpkg -l PACKAGE | Display concise package status |
| dpkg -s PACKAGE | Display installed package metadata |
| dpkg -L PACKAGE | List files belonging to a package |
| dpkg -S PATH | Identify the package owning a file |
| which COMMAND | Locate an executable through PATH |

Example:

```bash
dpkg -L tree
dpkg -S /usr/bin/ls
```

The investigation confirmed that /usr/bin/ls belongs to coreutils.

### Package Status Codes

| Status | Meaning |
|---|---|
| ii | Installed and configured |
| iU | Unpacked but not configured |
| rc | Removed with configuration files remaining |
| hi | Held and installed |

Package status codes represent the desired action and current state.

## 5. Removal and Installation Marks

The following operations were studied:

| Operation | Behaviour |
|---|---|
| apt remove | Remove a package while retaining registered configuration files |
| apt purge | Remove a package and its system configuration |
| apt reinstall | Reinstall a package |
| apt autoremove | Remove automatically installed packages no longer required |

Purge does not necessarily remove personal configuration files or
all application-generated data.

### Manual and Automatic Packages

```bash
apt-mark showmanual
apt-mark showauto
sudo apt-mark manual tree
sudo apt-mark auto tree
apt autoremove -s
```

When tree was marked automatic and was no longer required by another
package, APT proposed removing it.

The simulation was reviewed without performing the removal.

The manual installation mark was subsequently restored.

## 6. Package Holds

Package holds were applied, verified, and removed.

```bash
sudo apt-mark hold tree
apt-mark showhold
dpkg -l tree
sudo apt-mark unhold tree
apt-mark showhold
```

The DPKG status transitioned from ii to hi and back to ii.

A hold prevents normal automatic upgrades of a package without
preventing repository metadata from discovering newer versions.

Long-term holds require review because they can delay security updates.

## 7. Local Debian Archives

Packages were downloaded into ~/lab04 without installing them.

```bash
cd ~/lab04
apt download tree
apt download fortune-mod
apt download htop
```

The downloaded archives were inspected using:

```bash
dpkg-deb --info tree_2.1.1-2ubuntu3.24.04.2_amd64.deb
dpkg-deb --contents tree_2.1.1-2ubuntu3.24.04.2_amd64.deb
```

Equivalent short forms are:

```bash
dpkg -I ARCHIVE.deb
dpkg -c ARCHIVE.deb
```

Archive inspection does not require the package to be installed.

The tree package was removed and successfully installed directly
from its downloaded archive:

```bash
sudo dpkg -i tree_2.1.1-2ubuntu3.24.04.2_amd64.deb
```

The installation succeeded because its required dependency was
already available locally.

## 8. Incident - Broken Package Dependencies

### Scenario

A local fortune-mod package was installed directly using DPKG
while a required dependency was missing.

The package was intentionally selected for a controlled,
non-critical dependency troubleshooting exercise.

### Initial Health Checks

```bash
sudo dpkg --audit
sudo apt-get check
```

No incomplete package installations or broken dependencies were
detected before reproducing the incident.

### Failure

```bash
sudo dpkg -i fortune-mod_1%3a1.99.1-7.3build1_amd64.deb
```

Observed error:

```text
fortune-mod depends on librecode0 (>= 3.6); however:
 Package librecode0 is not installed.

dependency problems - leaving unconfigured
```

The package entered the iU state.

### Root Cause

DPKG successfully unpacked fortune-mod but could not complete its
configuration because librecode0 was missing.

DPKG cannot independently retrieve missing dependencies.

### Diagnosis

```bash
dpkg -l fortune-mod
sudo dpkg --audit
sudo apt-get check
```

Both health checks confirmed the incomplete installation and
missing dependency.

### Repair Simulation

```bash
apt --fix-broken install -s
```

APT proposed:

- Install librecode0.
- Configure librecode0.
- Complete the fortune-mod configuration.
- Remove no packages.

### Remediation

```bash
sudo apt --fix-broken install
```

The first repair attempt was interrupted by an SSH disconnection
at the confirmation prompt.

After reconnecting, the repair was executed successfully.

### Verification

```bash
dpkg -l fortune-mod librecode0
sudo dpkg --audit
sudo apt-get check
```

| Check | Result |
|---|---|
| fortune-mod | ii |
| librecode0 | ii |
| Incomplete installations | None detected |
| Broken dependencies | None detected |

A needrestart warning appeared after the repair. Its exact cause
was not independently established.

Subsequent package health checks passed.

The recommended fortunes-min data package was not installed during
the repair, and fortune application functionality was not separately
validated.

### Alternative Recovery Command

```bash
sudo dpkg --configure -a
```

This attempts to configure unpacked packages awaiting configuration.

It does not retrieve missing dependencies and therefore would not
have resolved the original incident by itself.

### Incident Outcome

The required dependency was installed, the interrupted package
configuration was completed, and package database health was restored.

## 9. Controlled System Maintenance

### Preparation

Package metadata was refreshed and available upgrades reviewed.

```bash
sudo apt update
apt list --upgradable
sudo apt upgrade -s
```

Simulation results:

| Operation | Count |
|---|---:|
| Packages to upgrade | 49 |
| New packages | 7 |
| Packages to remove | 0 |
| Security updates | 47 |

The seven additional packages were associated with the new kernel,
its modules, headers, and tools.

### Pre-Upgrade Checks

```bash
df -h
uname -r
```

| Filesystem | Usage | Available |
|---|---:|---:|
| Root | 34% | 12 GiB |
| Boot | 6% | 1.7 GiB |

Running kernel:

```text
6.8.0-151-generic
```

A powered-off VirtualBox recovery snapshot was created:

```text
Lab-04-Pre-Upgrade
```

The snapshot provides a rollback point but is not an independent
backup.

### Upgrade Execution

```bash
sudo apt upgrade
```

Observed results:

| Operation | Result |
|---|---:|
| Packages upgraded | 49 |
| New packages installed | 7 |
| Packages removed | 0 |
| Security updates | 47 |
| Downloaded data | 217 MB |
| Additional disk space | 305 MB |

The actual package changes matched the simulation.

The new kernel and its initramfs were installed, and GRUB detected
both the previous and new kernel versions.

Some service restarts were deferred until reboot.

### Pre-Reboot Validation

```bash
uname -r
apt list --upgradable
sudo dpkg --audit
sudo apt-get check
df -h
```

Results:

- No remaining upgrades were listed.
- No incomplete installations were detected.
- No broken dependencies were detected.
- Root filesystem usage increased to 36%.
- Boot filesystem usage increased to 11%.
- The old kernel remained active until reboot.

### Reboot and Final Validation

```bash
sudo reboot
```

After reconnecting through SSH:

```bash
uname -r
systemctl --failed
```

Observed results:

```text
6.8.0-155-generic
```

```text
0 loaded units listed.
```

| Validation | Result |
|---|---|
| New kernel running | Passed |
| SSH connectivity | Passed |
| Failed systemd units | None |
| Package health before reboot | Passed |

Package database health was validated before reboot, while kernel,
SSH, and systemd health were validated afterward.

## 10. Administrative Lessons

- Refreshing package indexes does not upgrade installed software.
- Package names and executable names are not always identical.
- A downloaded archive is distinct from an installed package.
- DPKG queries are case-sensitive.
- Simulations should be reviewed before administrative changes.
- Simulations cannot guarantee successful execution.
- Package holds and automatic installation marks serve different purposes.
- Missing dependencies and incomplete configurations require different
  recovery approaches.
- Installing a new kernel does not immediately replace the running kernel.
- Recovery planning and post-maintenance validation are essential.

## 11. Final Assessment

The assessment combined theoretical understanding, practical
administration, documentation usage, and troubleshooting scenarios.

| Topic | Score |
|---|---:|
| Package management fundamentals | 8/10 |
| Update and upgrade | 8/10 |
| Package investigation | 8/10 |
| DPKG file queries | 6/10 |
| Manual and automatic packages | 10/10 |
| Package holds | 10/10 |
| Local package archives | 8/10 |
| Dependency troubleshooting | 7/10 |
| Removal and reinstallation | 9/10 |
| System maintenance | 8/10 |
| **Total** | **82/100** |

Documentation was permitted during the assessment.

Tasks requiring direct guidance were scored accordingly.

### Strengths

- Understanding package dependencies.
- Understanding automatic and manual installation marks.
- Managing package holds.
- Understanding system maintenance workflows.
- Independently consulting command documentation.

### Areas for Reinforcement

- Selecting the appropriate package management utility.
- Distinguishing installed package queries from archive inspection.
- Retrieving DPKG switches.
- Recalling dependency repair commands.
- Performing complete post-maintenance validation.

These areas will be revisited through spaced practical reinforcement
in subsequent Linux administration labs.

## Conclusion

This lab established practical foundations in Ubuntu package
management, dependency troubleshooting, and controlled maintenance.

A deliberately incomplete package installation was successfully
diagnosed and repaired.

The server was subsequently updated and rebooted into its new
kernel, with SSH connectivity restored and no failed systemd units
reported.

The completed work provides a foundation for process administration,
system services, automation, and infrastructure maintenance.

**Status: Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Users, Groups and Permissions](../03-users-groups-permissions/README.md)
- [Project Overview](../../README.md)
- [Next Lab - Processes and Resource Management](../05-processes-resource-management/README.md)
