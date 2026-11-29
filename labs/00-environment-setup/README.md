# Lab 00 — Environment Setup

## Overview

This lab establishes a functional Linux server environment for subsequent system administration exercises.

Ubuntu Server was manually deployed in Oracle VirtualBox, configured with dedicated internet and management interfaces, updated, and validated.

The deployment also involved troubleshooting DNS resolution and system time synchronization issues.

## Objectives

- Deploy Ubuntu Server in a virtualized environment.
- Verify installation media integrity using SHA-256.
- Configure virtual hardware and storage.
- Implement NAT and Host-only networking.
- Establish remote administration through SSH.
- Configure persistent DNS settings using Netplan.
- Troubleshoot network and system time issues.
- Apply system and security updates.
- Validate system health and hardware resources.
- Create a clean baseline snapshot.

## Host Environment

| Component | Configuration |
|---|---|
| Operating system | Windows 11 Home |
| Processor | Intel Core 5 120U |
| Physical cores | 10 |
| Logical processors | 12 |
| RAM | 16 GB |
| Hypervisor | Oracle VirtualBox |
| Administration tools | PowerShell, VS Code, OpenSSH |

## Virtual Machine Configuration

| Component | Configuration |
|---|---|
| VM name | Linux01 |
| Hostname | linux01 |
| Operating system | Ubuntu Server 24.04.5 LTS |
| Kernel | 6.8.0-151-generic |
| Architecture | x86_64 |
| CPU | 2 vCPUs |
| RAM | 3 GiB |
| Virtual disk | 40 GiB |
| Disk format | VDI |
| Disk allocation | Dynamic |
| Storage management | LVM |
| Boot mode | Legacy BIOS |
| Administrative user | labadmin |
| Shell | Bash |
| Time zone | UTC |

## Installation Media Verification

The Ubuntu Server ISO was downloaded from the official Ubuntu website.

ISO filename:

`ubuntu-24.04.5-live-server-amd64.iso`

The SHA-256 checksum was calculated using PowerShell:

```powershell
Get-FileHash "$HOME\Downloads\ubuntu-24.04.5-live-server-amd64.iso" -Algorithm SHA256
```

The calculated checksum matched the officially published checksum.

Result: Passed.

## Operating System Installation

Ubuntu Server was installed manually using the Subiquity installer.

Installation decisions:

- English system language.
- Italian keyboard layout.
- Standard Ubuntu Server installation.
- Guided storage configuration using LVM.
- LUKS encryption disabled for the isolated lab.
- OpenSSH Server installed.
- Password authentication temporarily enabled.
- Ubuntu Pro skipped.
- Optional server snaps not installed.

## Network Architecture

The virtual machine uses two network adapters with separate responsibilities.

| Interface | Network mode | IPv4 address | Assignment | Purpose |
|---|---|---|---|---|
| enp0s3 | NAT | 10.0.2.15/24 | DHCP | Internet connectivity |
| enp0s8 | Host-only | 192.168.56.10/24 | Static | Remote administration |

Additional network parameters:

| Parameter | Value |
|---|---|
| NAT gateway | 10.0.2.2 |
| Host-only network | 192.168.56.0/24 |
| Windows management IP | 192.168.56.1 |
| Custom DNS servers | 1.1.1.1, 8.8.8.8 |

The management interface does not have a default gateway, preventing unnecessary competing default routes.

## Remote Administration

OpenSSH Server was installed during the operating system deployment.

Remote access was established from the Windows host:

```powershell
ssh labadmin@192.168.56.10
```

The SSH server's ED25519 host fingerprint was independently verified through the VirtualBox console.

VS Code integrated terminals are used for separate Windows and Linux administration sessions.

Password authentication is currently enabled within the private lab environment. SSH key-based authentication and further hardening will be implemented in a subsequent lab.

## Persistent Network Configuration

Ubuntu uses Netplan with systemd-networkd for network configuration.

Original configuration file:

`/etc/netplan/50-cloud-init.yaml`

```yaml
network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4: true
    enp0s8:
      addresses:
        - "192.168.56.10/24"
```

A separate administrative override was created to preserve the original configuration.

Custom configuration file:

`/etc/netplan/99-lab-dns.yaml`

```yaml
network:
  version: 2
  ethernets:
    enp0s3:
      dhcp4-overrides:
        use-dns: false
      nameservers:
        addresses:
          - 1.1.1.1
          - 8.8.8.8
```

File permissions were restricted:

```bash
sudo chmod 600 /etc/netplan/99-lab-dns.yaml
```

The configuration was validated and inspected:

```bash
sudo netplan generate
sudo netplan get
```

The resulting network configuration was verified after rebooting.

## Troubleshooting

### INC-001 — DNS Resolution Failure

#### Symptoms

- SSH connectivity was functional.
- External IPv4 connectivity was functional.
- Domain name resolution failed.
- An unexpected DNS server appeared in the routing table.

#### Investigation

```bash
ip addr
ip route
ip route get 8.8.8.8
resolvectl status
ping -c 4 1.1.1.1
ping -c 4 10.13.173.17
resolvectl query ubuntu.com
```

The guest was configured to use DNS server `10.13.173.17`, while the Windows host was using `192.168.1.1`.

Connectivity to the public IP address succeeded, but DNS resolution failed.

#### Likely Root Cause

Outdated DHCP-provided DNS information following a change in the Windows host's Wi-Fi network.

#### Temporary Resolution

```bash
sudo resolvectl dns enp0s3 1.1.1.1 8.8.8.8
```

DNS resolution was restored successfully.

#### Persistent Resolution

A dedicated Netplan configuration file was created to override IPv4 DHCP-provided DNS servers.

#### Validation

- Successful external IPv4 connectivity.
- Successful DNS resolution.
- Functional SSH connectivity.
- Persistent configuration after reboot.
- Removal of the obsolete IPv4 DNS-specific route.

An IPv6 DNS server remained advertised on the NAT interface. IPv6 configuration was left unchanged because name resolution was functional.

Public DNS availability may depend on the upstream network's access policies.

Status: Resolved.

### INC-002 — APT Repository Timestamp Validation Failure

#### Symptoms

APT successfully contacted Ubuntu repositories but rejected repository metadata as not yet valid.

Example error:

```text
Release file is not valid yet.
Updates for this repository will not be applied.
```

#### Likely Root Cause

System clock discrepancy following a paused virtual machine.

#### Resolution

The virtual machine was restarted and system time synchronization was restored.

APT security validation was not disabled.

#### Validation

```bash
timedatectl
sudo apt update
```

Results:

- System clock synchronized: yes.
- NTP service: active.
- Repository metadata validation: successful.
- Package index refresh: successful.

Status: Resolved.

### Additional Observations

A temporary boot stall occurred during the initramfs stage. Subsequent startup and SSH access were successful, but the exact cause of the stall was not established.

An AppArmor post-installation script warning was also observed during package upgrades. Subsequent package and service health checks detected no operational failure.

## System Maintenance

The package index was refreshed and installed packages were upgraded.

```bash
sudo apt update
apt list --upgradable
sudo apt upgrade
```

Upgrade results:

| Metric | Result |
|---|---|
| Packages upgraded | 45 |
| Security updates | 10 |
| Newly installed packages | 0 |
| Removed packages | 0 |
| Packages not upgraded | 0 |
| Download size | 39.6 MB |
| Disk space recovered | 51.7 MB |

The server was rebooted following the upgrade.

## Post-Upgrade Health Validation

```bash
sudo dpkg --audit
systemctl --failed
systemctl is-active apparmor
apt list --upgradable
sudo aa-status
```

| Validation | Result |
|---|---|
| Package database consistency | Passed |
| Failed systemd units | 0 |
| AppArmor service | Active |
| AppArmor kernel module | Loaded |
| Remaining package upgrades | 0 |

## System Inventory

The following commands were used to inspect the deployed server:

```bash
whoami
hostname
pwd
cat /etc/os-release
uname -r
lscpu
free -h
lsblk
df -h
```

### CPU and Memory

| Resource | Observed value |
|---|---|
| Virtual CPUs | 2 |
| Usable RAM | 2.9 GiB |
| RAM usage | 329 MiB |
| Available RAM | 2.6 GiB |
| Swap capacity | 2.9 GiB |
| Swap usage | 0 B |

Resource utilization represents a point-in-time measurement.

### Storage Architecture

```text
sda — 40 GiB
├── sda1 — 1 MiB (BIOS boot partition)
├── sda2 — 2 GiB (/boot)
└── sda3 — 38 GiB (LVM Physical Volume)
    └── ubuntu-vg (Volume Group)
        ├── ubuntu-lv — 19 GiB (/)
        └── Unallocated capacity — approximately 19 GiB
```

### Filesystem Utilization

| Mount point | Capacity | Used | Available | Usage |
|---|---|---|---|---|
| / | 19 GiB | 5.6 GiB | 13 GiB | 32% |
| /boot | 2 GiB | 104 MiB | 1.7 GiB | 6% |

Unallocated LVM capacity was intentionally preserved for future storage administration exercises.

## Baseline Snapshot

A powered-off VirtualBox snapshot was created after completing system configuration, maintenance, and validation.

Snapshot name:

`Lab-00-Clean-Baseline`

The snapshot provides a recovery point for subsequent administration exercises.

It is not an independent backup and remains dependent on the underlying virtual storage.

## Skills Developed

- Linux server deployment.
- Virtual machine resource allocation.
- SHA-256 integrity verification.
- Linux network interface identification.
- Routing table interpretation.
- DNS troubleshooting.
- Persistent network configuration with Netplan.
- YAML configuration syntax.
- SSH remote administration and host verification.
- NTP and system time validation.
- APT package management.
- Systemd service health inspection.
- Linux system inventory.
- LVM and filesystem fundamentals.
- Virtual machine recovery planning.
- Structured technical troubleshooting.

## Completion Criteria

- [x] Ubuntu Server installed.
- [x] Installation media verified.
- [x] Virtual hardware validated.
- [x] NAT networking functional.
- [x] Host-only networking functional.
- [x] SSH remote access validated.
- [x] SSH host fingerprint verified.
- [x] DNS troubleshooting completed.
- [x] Persistent DNS configuration validated.
- [x] System clock synchronized.
- [x] Operating system packages upgraded.
- [x] Post-upgrade health checks passed.
- [x] System inventory collected.
- [x] Baseline snapshot created.

## Status

Completed.
