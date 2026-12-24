# Lab 09 — Storage and Filesystems

## Overview

This lab focuses on Linux storage administration, disk partitioning,
filesystem creation, persistent mounting and Logical Volume Management.

Practical exercises were performed on Linux01 using Ubuntu Server
24.04 LTS through SSH.

## Learning Objectives

- Inspect block devices, partitions and filesystems.
- Understand traditional partitioning and LVM.
- Create GPT partition tables.
- Format partitions and logical volumes with ext4.
- Mount and unmount filesystems.
- Configure persistent mounting using UUIDs.
- Troubleshoot filesystem access permissions.
- Create and extend logical volumes.
- Validate storage configuration and reboot persistence.

## 1. Initial Storage Inventory

The existing storage configuration was inspected using:

```bash
lsblk
lsblk -f
df -h
sudo pvs
sudo vgs
sudo lvs
```

| Component | Initial configuration |
|---|---|
| System disk | /dev/sda — 40 GiB |
| Boot partition | /dev/sda2 — 2 GiB |
| LVM physical volume | /dev/sda3 — approximately 38 GiB |
| Volume group | ubuntu-vg |
| Root logical volume | ubuntu-lv — approximately 19 GiB |
| Unallocated VG capacity | 19 GiB |

The system disk remained unchanged during secondary disk configuration.

## 2. Swap and Virtual Memory

The active swap configuration was inspected:

```bash
swapon --show
free -h
```

Linux01 uses a swap file located at `/swap.img`, with approximately
2.9 GiB of capacity.

The Windows host pagefile was also inspected using PowerShell:

```powershell
Get-CimInstance Win32_PageFileUsage |
    Select-Object Name,AllocatedBaseSize,CurrentUsage,PeakUsage
```

Paging and swapping support virtual memory management.
Excessive paging activity may cause performance degradation,
commonly referred to as thrashing.

## 3. Virtual Disk Deployment

A recovery snapshot named `Lab-09-Pre-Storage` was created
before storage configuration.

A secondary virtual disk was attached through VirtualBox.

| Property | Configuration |
|---|---|
| Disk filename | Linux01-Lab09-Data.vdi |
| Format | VDI |
| Allocation | Dynamically allocated |
| Capacity | 5 GiB |
| Controller | SATA |
| Linux device | /dev/sdb |

The new disk was identified without modifying the original system disk.

## 4. GPT Partitioning

The secondary disk was inspected before modification:

```bash
sudo fdisk -l /dev/sdb
sudo fdisk /dev/sdb
```

The following interactive commands were used:

| Command | Purpose |
|---|---|
| m | Display help |
| g | Create GPT partition table |
| n | Create partition |
| p | Preview partition table |
| v | Verify partition table |
| w | Write changes |
| q | Exit without saving |

A single partition, `/dev/sdb1`, was created using almost the
entire disk capacity.

The partition table was verified before changes were written.

## 5. Filesystem Creation and Mounting

An ext4 filesystem was created on the new partition:

```bash
sudo mkfs.ext4 -L labdata /dev/sdb1
sudo mkdir -p /mnt/labdata
sudo mount /dev/sdb1 /mnt/labdata
```

Verification:

```bash
lsblk -f
findmnt /mnt/labdata
df -h /mnt/labdata
```

Formatting and mounting were treated as separate operations.

Formatting creates filesystem metadata on a block device.
Mounting makes an existing filesystem accessible through a directory.

## 6. Permission Troubleshooting

The initial mounted filesystem was owned by root.

An attempt to create a file as labadmin returned:

```text
Permission denied
```

The directory permissions were inspected:

```bash
ls -ld /mnt/labdata
```

Ownership was corrected:

```bash
sudo chown labadmin /mnt/labdata
sudo chgrp labadmin /mnt/labdata
```

The equivalent combined operation is:

```bash
sudo chown labadmin:labadmin /mnt/labdata
```

A functional write test was performed:

```bash
echo "Storage test" > /mnt/labdata/test.txt
cat /mnt/labdata/test.txt
```

The issue was caused by Unix filesystem permissions,
not a read-only mount.

## 7. Persistent Mounting

The filesystem UUID was retrieved:

```bash
sudo blkid /dev/sdb1
```

The existing filesystem table was backed up:

```bash
sudo cp -a /etc/fstab /etc/fstab.lab09.bak
```

The following entry was added:

```text
UUID=3a12a0ce-99c3-47d2-b941-bfa8fb5080a2 /mnt/labdata ext4 defaults,nofail 0 2
```

UUID-based identification was used because Linux device names
may change when storage hardware is added or reordered.

The configuration was validated and applied:

```bash
sudo findmnt --verify --verbose
sudo systemctl daemon-reload
sudo umount /mnt/labdata
sudo mount -a
```

The test file remained accessible after remounting.

## 8. LVM Logical Volume Creation

The available volume group capacity was inspected:

```bash
sudo pvs
sudo vgs
sudo lvs
```

A new logical volume was allocated from ubuntu-vg:

```bash
sudo lvcreate -L 2G -n lab-lv ubuntu-vg
```

The existing root logical volume was not resized.

The new logical volume was formatted and mounted:

```bash
sudo mkfs.ext4 -L lvdata /dev/ubuntu-vg/lab-lv
sudo mkdir -p /mnt/lvdata
sudo mount /dev/ubuntu-vg/lab-lv /mnt/lvdata
sudo chown labadmin:labadmin /mnt/lvdata
echo "LVM storage test" > /mnt/lvdata/test.txt
```

Volume group free capacity decreased from 19 GiB to 17 GiB.

## 9. Online Logical Volume Expansion

The mounted logical volume and its filesystem were expanded:

```bash
sudo lvextend -r -L +1G /dev/ubuntu-vg/lab-lv
```

The -r option also resized the ext4 filesystem using resize2fs.

| Measurement | Before | After |
|---|---:|---:|
| Logical volume capacity | 2 GiB | 3 GiB |
| VG free capacity | 17 GiB | 16 GiB |
| Reported filesystem size | 2.0 GiB | 2.9 GiB |

Validation:

```bash
sudo lvs
sudo vgs
df -h /mnt/lvdata
cat /mnt/lvdata/test.txt
```

The expansion completed without unmounting the filesystem
or losing the test file.

## 10. Persistent LVM Mounting

The following entry was added to `/etc/fstab`:

```text
UUID=86b0b63c-09f8-40c2-a968-ced6d9e34531 /mnt/lvdata ext4 defaults,nofail 0 2
```

The filesystem UUID remained unchanged after expansion.

Both mount entries were validated:

```bash
sudo systemctl daemon-reload
sudo findmnt --verify --verbose
```

Validation returned zero parse errors and zero errors.

One warning remained associated with the existing regular swap file.

## 11. Reboot Validation

Linux01 was restarted to verify configuration persistence.

```bash
sudo reboot
```

After reconnecting through SSH:

```bash
lsblk -f
df -h
cat /mnt/labdata/test.txt
cat /mnt/lvdata/test.txt
systemctl --failed
```

| Validation | Result |
|---|---|
| Secondary disk mounted automatically | Passed |
| Logical volume mounted automatically | Passed |
| Expanded capacity retained | Passed |
| Both test files remained accessible | Passed |
| Failed systemd units | 0 |

## 12. Final Storage Configuration

| Device | Size | Filesystem | Mount point |
|---|---:|---|---|
| /dev/sda2 | 2 GiB | ext4 | /boot |
| ubuntu-lv | 19 GiB | ext4 | / |
| lab-lv | 3 GiB | ext4 | /mnt/lvdata |
| /dev/sdb1 | 5 GiB | ext4 | /mnt/labdata |

Remaining unallocated capacity in ubuntu-vg: 16 GiB.

## 13. Troubleshooting and Safety

The following administrative principles were reinforced:

- Verify device identities before partitioning or formatting.
- Create a recovery point before significant storage changes.
- Back up fstab before editing it.
- Validate mount configuration before rebooting.
- Distinguish filesystem permissions from mount permissions.
- Distinguish logical volume capacity from filesystem capacity.
- Use UUIDs for reliable persistent filesystem identification.
- Verify data accessibility after storage changes.

## 14. Final Assessment

Conceptual assessment result: 8/10.

Demonstrated understanding:

- Disk, partition and filesystem relationships.
- UUID-based persistent mounting.
- Logical volume and filesystem expansion.
- Ownership and permission troubleshooting.

Areas for further practice:

- Independent recall of storage management command syntax.
- Clear distinction between PV, VG and LV responsibilities.
- Repeated practical storage troubleshooting.

## Conclusion

This lab established practical foundations in Linux storage administration.

Traditional partitioning and LVM were both configured and tested.
Successful online filesystem expansion and reboot persistence
demonstrated practical storage management and validation skills.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - SSH and Remote Administration](../08-ssh-remote-administration/README.md)
- [Next Lab - Logs and Troubleshooting](../10-logs-troubleshooting/README.md)
- [Project Overview](../../README.md)
