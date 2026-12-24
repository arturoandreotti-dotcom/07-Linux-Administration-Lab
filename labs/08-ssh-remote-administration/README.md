# Lab 08 — SSH and Remote Administration

## Overview

This lab explores secure remote Linux administration using
OpenSSH, including host identity verification, public-key
authentication, server configuration, secure file transfer
and authentication troubleshooting.

## Environment

| Component | Configuration |
|---|---|
| Client | Windows 11 / PowerShell |
| Server | Ubuntu Server 24.04 LTS |
| Hostname | Linux01 |
| Server IP | 192.168.56.10 |
| Client IP | 192.168.56.1 |
| Transport | TCP |
| SSH port | 22 |
| Authentication | Ed25519 public key |

## Objectives

- Inspect OpenSSH packages and service state.
- Understand host and user authentication.
- Generate and authorize an SSH key pair.
- Harden SSH authentication settings.
- Preserve recovery access during configuration changes.
- Configure a reusable SSH client profile.
- Transfer files securely using SCP.
- Troubleshoot SSH authentication and configuration errors.

## 1. Package and Service Inspection

```bash
dpkg -l openssh-server openssh-client
which ssh sshd
systemctl status ssh
systemctl is-active ssh
systemctl is-enabled ssh
sudo ss -lntp
```

Both OpenSSH packages were installed.

SSH was active and listening on TCP port 22 through IPv4
and IPv6 sockets.

The server used systemd socket activation.

## 2. OpenSSH Configuration Files

```bash
ls -l /etc/ssh/
```

| Path | Purpose |
|---|---|
| /etc/ssh/ssh_config | System-wide client configuration |
| /etc/ssh/ssh_config.d/ | Additional client configuration |
| /etc/ssh/sshd_config | Server configuration |
| /etc/ssh/sshd_config.d/ | Additional server configuration |

The ssh program initiates remote connections.

The sshd daemon accepts and manages incoming SSH connections.

## 3. Host Authentication

The server contained RSA, ECDSA and Ed25519 host key pairs.

Private host keys had permissions of 600 and public host
keys had permissions of 644.

The Ed25519 host fingerprint was inspected:

```bash
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

On Windows:

```powershell
ssh-keygen -F 192.168.56.10
ssh-keygen -F 192.168.56.10 -l
```

The server and client fingerprints matched.

The known_hosts file records previously trusted remote
server identities. Unexpected host key changes must be
investigated before trusting replacement keys.

## 4. User Authentication

The existing SSH directory was examined:

```bash
ls -la ~/.ssh
```

| Item | Permissions |
|---|---|
| ~/.ssh | 700 |
| ~/.ssh/authorized_keys | 600 |

The authorized_keys file was initially empty.

A dedicated Ed25519 key pair was generated on Windows:

```powershell
ssh-keygen -t ed25519 -C "labadmin@linux01" -f "$env:USERPROFILE\.ssh\linux01_lab_ed25519"
```

The private key was protected with a passphrase.

The private key remained on the Windows client. Only the
public key was transferred to Linux01.

## 5. Public Key Deployment

```powershell
scp "$env:USERPROFILE\.ssh\linux01_lab_ed25519.pub" labadmin@192.168.56.10:~/.ssh/
```

The transferred key fingerprint was verified:

```bash
ssh-keygen -lf ~/.ssh/linux01_lab_ed25519.pub
```

The normal method for adding a public key while preserving
existing entries is:

```bash
cat ~/.ssh/linux01_lab_ed25519.pub >> ~/.ssh/authorized_keys
```

During the exercise, a fingerprint was incorrectly redirected
into authorized_keys instead of the actual public key.

Because authorized_keys originally contained no other keys,
the incorrect entry was replaced:

```bash
cat ~/.ssh/linux01_lab_ed25519.pub > ~/.ssh/authorized_keys
```

An existing authorized_keys file should not be overwritten
when other authorized keys must be preserved.

## 6. Public-Key Authentication Testing

Before disabling password authentication, a new connection
was tested using the generated private key:

```powershell
ssh -i "$env:USERPROFILE\.ssh\linux01_lab_ed25519" -o IdentitiesOnly=yes -o PreferredAuthentications=publickey labadmin@192.168.56.10
```

The connection succeeded.

The authentication method was confirmed through server logs:

```bash
sudo journalctl -u ssh.service -n 20 --no-pager
```

The journal recorded successful public-key authentication.

The passphrase unlocks the private key locally. SSH uses a
digital signature to prove possession of the private key.

Neither the private key nor its passphrase is transmitted
to the remote server.

## 7. Server Configuration Investigation

```bash
sudo sshd -T | grep authentication
sudo sshd -T | grep permitrootlogin
ls -l /etc/ssh/sshd_config.d/
sudo cat /etc/ssh/sshd_config.d/50-cloud-init.conf
grep -i '^Include' /etc/ssh/sshd_config
dpkg -S /etc/ssh/sshd_config.d
```

The cloud-init configuration enabled password authentication.

The additional SSH configuration directory belonged to the
openssh-server package.

## 8. SSH Hardening

A dedicated configuration file was created:

```text
/etc/ssh/sshd_config.d/10-lab-hardening.conf
```

Configuration:

```text
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
```

The filename was chosen to precede 50-cloud-init.conf.

OpenSSH generally uses the first configured value for a setting.
The original cloud-init configuration file was retained.

## 9. Configuration Validation and Recovery

```bash
sudo sshd -t
```

The initial validation detected an invalid pasted character
sequence. The configuration was corrected and validated again.

The effective settings were verified:

```bash
sudo sshd -T | grep authentication
sudo sshd -T | grep permitrootlogin
```

The VirtualBox console was used to verify direct local access
before applying changes.

```bash
sudo systemctl reload ssh.service
systemctl is-active ssh.service
```

The SSH service remained active.

A fresh public-key connection succeeded.

A normal SSH connection without the configured key was rejected:

```text
Permission denied (publickey).
```

Direct remote root login was disabled in the effective
configuration but was not separately tested.

### Recovery Procedure

If recovery becomes necessary, remove the lab-specific override
using an existing administrative session or the local VM console:

```bash
sudo rm /etc/ssh/sshd_config.d/10-lab-hardening.conf
sudo sshd -t && sudo systemctl reload ssh.service
```

This rollback procedure was documented but was not required
during the successful deployment.

## 10. Client Configuration

A reusable profile was configured in the Windows user's
SSH configuration file, ~/.ssh/config:

```text
Host linux01
    HostName 192.168.56.10
    User labadmin
    IdentityFile ~/.ssh/linux01_lab_ed25519
    IdentitiesOnly yes
```

Connection command:

```powershell
ssh linux01
```

Notepad initially saved the file as config.txt.

The file was renamed to config, resolving the connection issue.

The alias is interpreted by the local SSH client and does not
require changes to the server hostname or DNS configuration.

## 11. Secure File Transfer

The public key was successfully uploaded from Windows to Linux.

A test file was created on Linux01:

```bash
echo "SSH file transfer test" > ~/ssh.text
cat ~/ssh.text
```

The file was downloaded from Windows:

```powershell
scp linux01:~/ssh.text "$env:USERPROFILE\Downloads"
Get-Content "$env:USERPROFILE\Downloads\ssh.text"
```

The transfer completed successfully and the downloaded
contents were verified.

```text
SSH file transfer test
```

SCP supports transfers in either direction over an
SSH connection.

## 12. Troubleshooting Exercises

| Issue | Resolution |
|---|---|
| Incorrect hidden directory path | Corrected ~/ssh/ to ~/.ssh/ |
| Fingerprint stored in authorized_keys | Replaced with actual public key |
| Stray local files | Identified and removed |
| Invalid SSH configuration | Detected with sshd -t and corrected |
| Client alias failed | Removed unintended .txt extension |
| Missing SCP remote-path colon | Corrected remote destination syntax |
| SCP attempted to resolve nonexistent user | Corrected ~filename to ~/filename |

## 13. Troubleshooting Toolkit

| Command | Purpose |
|---|---|
| systemctl status ssh | Inspect service health |
| sudo ss -lntp | Inspect listening TCP ports |
| sudo journalctl -u ssh.service | Inspect authentication logs |
| sudo sshd -t | Validate server configuration |
| sudo sshd -T | Display effective configuration |
| ssh -G linux01 | Inspect client configuration |
| ssh -v linux01 | Debug client-side connection |

## 14. Final Validation

| Validation | Result |
|---|---|
| OpenSSH packages | Installed |
| Host fingerprint | Matched |
| Client key deployment | Successful |
| Public-key authentication | Successful |
| Configuration syntax | Valid |
| Password authentication | Disabled |
| Direct root login | Disabled in effective configuration |
| SSH reload | Successful |
| Local recovery access | Confirmed |
| Client alias | Working |
| Windows-to-Linux transfer | Successful |
| Linux-to-Windows transfer | Successful |
| Downloaded file contents | Verified |

## 15. Final Assessment

The practical objectives were completed with guidance.

The conceptual assessment demonstrated understanding of
authorized keys and the importance of preventing remote
administrative lockout.

Areas requiring further reinforcement:

- Host authentication versus user authentication.
- Account passwords versus private-key passphrases.
- Independent command and option selection.
- SSH configuration validation and troubleshooting.

Kernel watchdog soft-lockup messages were observed in the
VM console. Their cause has not been established and will
be revisited during the logs and troubleshooting lab.

## Conclusion

This lab established practical foundations in secure remote
Linux administration, SSH authentication, configuration management
and secure file transfer.

The exercises demonstrated the importance of validating changes,
preserving recovery access and testing authorized connections
and rejected authentication attempts.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Linux Networking](../07-linux-networking/README.md)
- [Next Lab - Storage and Filesystems](../09-storage-filesystems/README.md)
- [Project Overview](../../README.md)
