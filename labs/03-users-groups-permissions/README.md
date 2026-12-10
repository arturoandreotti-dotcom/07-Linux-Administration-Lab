
# Lab 03 - Users, Groups and Permissions

## Overview

This lab explores Linux identity management, account administration,
filesystem permissions, ownership, and access control through practical
system administration exercises.

A simulated company environment was implemented with separate IT Support
and Finance departments to demonstrate realistic employee onboarding,
offboarding, resource isolation, secure collaboration, and permission
troubleshooting.

The lab emphasizes the Principle of Least Privilege, administrative
verification, and understanding the interaction between multiple Linux
security mechanisms.

## Objectives

- Understand Linux users, groups, UIDs, and GIDs.
- Investigate local account databases.
- Create, modify, lock, unlock, and remove user accounts.
- Manage primary and supplementary group memberships.
- Understand active process credentials and group membership changes.
- Configure numeric and symbolic filesystem permissions.
- Manage file and directory ownership.
- Understand directory traversal and deletion permissions.
- Configure password aging and account expiration.
- Identify and remediate orphaned files.
- Configure SUID, SGID, and Sticky Bit permissions.
- Perform permission-based filesystem security audits.
- Understand umask and process inheritance.
- Implement secure departmental resource sharing.
- Diagnose access failures involving multiple security mechanisms.

## Lab Environment

| Component | Configuration |
|---|---|
| Operating system | Ubuntu Server 24.04 LTS |
| Hostname | linux01 |
| Administrative account | labadmin |
| Shell | Bash |
| Virtualization | Oracle VirtualBox |
| Remote administration | SSH |
| Departmental resources | /srv/company |
| Personal practice directory | /home/labadmin/lab03 |

## 1. Linux Identity Fundamentals

Linux identifies users and groups through numerical identifiers.

| Identifier | Description |
|---|---|
| UID | User ID |
| GID | Group ID |
| Primary group | Default group associated with a user |
| Supplementary groups | Additional group memberships |
| UID 0 | Root user |

User and group identifiers belong to separate numerical namespaces.

A UID and GID can have the same numerical value without representing
the same type of identity.

### Identity investigation

```bash
whoami
id
id root
id labadmin
groups
getent passwd labadmin
getent group sudo
getent passwd www-data
getent passwd sshd
```

The `id` command reports identity and group membership information.

The `getent` command queries configured Name Service Switch (NSS)
databases and is not limited to directly reading local account files.

### Service accounts

Existing service accounts, including `www-data` and `sshd`, were
investigated to understand the differences between interactive users
and service identities.

Service accounts can execute processes without requiring an
interactive login shell.

A shell such as `/usr/sbin/nologin` helps prevent interactive login
while allowing services to operate under their assigned identity.

## 2. Linux Account Databases

| File | Purpose | Observed permissions |
|---|---|---|
| /etc/passwd | User account information | 644 |
| /etc/shadow | Password hashes and account aging information | 640 |
| /etc/group | Group information and membership lists | 644 |
| /etc/gshadow | Protected group information | 640 |

### Account record structure

An `/etc/passwd` entry contains seven fields:

```text
username:password-placeholder:UID:GID:GECOS:home:shell
```

Example:

```text
david:x:1006:1006:Finance Employee:/home/david:/bin/bash
```

The primary GID is recorded in the user account entry.

Supplementary memberships can be investigated through the group
database and the `id` command.

### Security considerations

Ordinary users can read `/etc/passwd` because its permissions allow
access to account metadata.

Access to `/etc/shadow` is restricted because password hashes and
related authentication information are sensitive.

The `/etc/passwd` database must not be confused with the
`/usr/bin/passwd` executable.

Password hashes and actual lab passwords are intentionally excluded
from this documentation.

## 3. Simulated Company Environment

Two departmental groups were created:

- itsupport
- finance

### Final employee accounts

| Username | UID | Primary group | Supplementary groups |
|---|---:|---|---|
| alice | 1001 | alice | itsupport |
| bob | 1004 | bob | itsupport, users |
| charlie | 1005 | charlie | finance |
| david | 1006 | david | finance |
| emma | 1007 | emma | finance, itsupport |
| technician | 1008 | technician | itsupport |

Temporary accounts named `intern` and `contractor` were also created
and subsequently removed during offboarding exercises.

### Departmental group creation

```bash
sudo groupadd itsupport
sudo groupadd finance

getent group itsupport
getent group finance
```

## 4. User Account Administration

### Creating accounts

Both low-level and Debian-specific account management utilities
were explored.

```bash
sudo useradd -m -s /bin/bash -c "IT Support Technician" alice
sudo passwd alice
sudo usermod -aG itsupport alice
```

The higher-level `adduser` utility was also used to create Bob's
account.

### Important useradd options

| Option | Purpose |
|---|---|
| -m | Create the home directory |
| -d | Specify the home directory path |
| -s | Specify the login shell |
| -c | Set the account description |
| -g | Specify the primary group |
| -G | Specify supplementary groups |
| -e | Specify the account expiration date |
| -U | Create a matching private user group |

### Account verification

```bash
id alice
getent passwd alice
ls -ld /home/alice
sudo passwd -S alice
```

Authentication was verified by establishing a login shell:

```bash
su - alice
whoami
id
pwd
exit
```

### Password security

The `useradd -p` option expects a password hash rather than a
plaintext password.

An incorrect use of this option during the assessment resulted in
authentication failure.

The account was recovered by setting its password interactively
with `passwd` and verifying successful authentication.

Passwords should not be passed as plaintext command-line arguments
or included in repository documentation.

## 5. Home Directory Recovery

Charlie was initially created without explicitly requesting a
home directory or Bash login shell.

Investigation revealed:

- The account existed.
- The configured home directory did not exist.
- The configured shell was `/bin/sh`.

The account was repaired without deleting or recreating it.

### Recovery procedure

```bash
sudo mkdir /home/charlie
sudo cp -a /etc/skel/. /home/charlie/
sudo chown -R charlie:charlie /home/charlie
sudo chmod 750 /home/charlie
sudo usermod -s /bin/bash charlie
```

The account was subsequently verified through a successful login,
identity inspection, home directory inspection, and file creation.

### Lessons learned

- Account creation does not guarantee that a home directory exists.
- `/etc/skel` provides default home directory configuration files.
- Archive-mode copying can preserve source ownership.
- Changing directory ownership without recursion does not change
  ownership of its existing contents.
- Account configuration and actual filesystem state must both
  be verified.

## 6. Group Membership Management

Several methods of managing supplementary group membership were
explored.

```bash
sudo usermod -aG itsupport alice
sudo gpasswd -a bob finance
sudo gpasswd -d bob finance
```

On Debian-based systems, the following syntax is also available:

```bash
sudo adduser alice itsupport
```

The `-aG` combination appends supplementary group memberships
without replacing existing memberships.

Using `usermod -G` without `-a` can remove memberships that are
not included in the replacement list.

### Primary group management

```bash
sudo usermod -g finance david
sudo usermod -g david david
```

Changing David's primary group also affected the group ownership
of his home directory.

Files outside the home directory must be investigated separately
when changing account identifiers or primary groups.

## 7. Active Sessions and Group Credentials

A two-session experiment demonstrated the difference between
configured group memberships and active process credentials.

An existing Bob login session remained open while his group
membership was changed from a separate administrative SSH session.

```bash
id
id bob
```

Observed behaviour:

| Operation | Existing session | Account database |
|---|---|---|
| Add Bob to finance | Old membership retained | Finance membership present |
| Establish new login | Finance membership active | Finance membership present |
| Remove Bob from finance | Finance membership retained | Finance membership removed |
| Establish new login | Finance membership removed | Finance membership removed |

An existing process does not automatically receive updated
supplementary group credentials when account databases change.

A new login session normally initializes credentials using the
updated account configuration.

This distinction is important during both employee onboarding
and access revocation.

## 8. Ordinary Filesystem Permissions

Linux permissions are divided into three categories:

- Owner
- Group
- Others

### Numeric permissions

| Value | Symbolic permissions |
|---:|---|
| 0 | --- |
| 1 | --x |
| 2 | -w- |
| 3 | -wx |
| 4 | r-- |
| 5 | r-x |
| 6 | rw- |
| 7 | rwx |

### Common permission configurations

| Mode | Typical use |
|---|---|
| 600 | Private file |
| 640 | Owner-writable, group-readable file |
| 644 | Owner-writable, generally readable file |
| 660 | Collaborative group file |
| 700 | Private directory |
| 750 | Restricted group-readable directory |
| 770 | Collaborative group directory |

### Permission management

```bash
chmod 640 server.conf
chmod u+x server.conf
chmod g-w server.conf
chmod o= server.conf
chmod g=rw server.conf
```

The applicable permission category is selected according to the
process identity and the object's ownership.

Permissions are not combined across owner, group, and others
categories to grant additional access.

## 9. Directory Permissions

Directory permissions have different meanings from regular file
permissions.

| Permission | Regular file | Directory |
|---|---|---|
| Read | Read file contents | List entry names |
| Write | Modify file contents | Modify directory entries |
| Execute | Execute the file | Traverse and access known entries |

Directory entry creation, deletion, and renaming generally require
both write and execute permissions on the parent directory.

Additional security restrictions may also apply.

### Traversal experiments

| Directory mode | List names | Traverse | Read known readable file |
|---|---|---|---|
| 400 | Yes | No | No |
| 100 | No | Yes | Yes |
| 700 | Yes | Yes | Yes |

A directory with read permission but without execute permission
allowed entry names to be retrieved but prevented access to
their metadata.

An example observed output was:

```text
-????????? ? ? ? ? ? document.txt
```

A directory with execute permission but without read permission
allowed access to a known filename while preventing enumeration
of directory contents.

### Deletion experiment

A file was configured with mode `400`.

Writing to the file failed, but deleting it succeeded because the
parent directory granted the necessary permissions.

This demonstrated that making a file read-only does not
necessarily protect it against deletion.

## 10. Filesystem Ownership

### Ownership management commands

```bash
chgrp adm server.conf
sudo chown root:root server.conf
sudo chown labadmin:labadmin server.conf
sudo chmod 640 server.conf
```

| Command | Purpose |
|---|---|
| chown | Change user and/or group ownership |
| chgrp | Change group ownership |
| chmod | Change permission bits |
| ls -l | Inspect file metadata |
| ls -ld | Inspect directory metadata |
| ls -ln | Display numerical ownership |

An ordinary file owner can generally change the file's group
to a group of which they are a member.

Changing user ownership normally requires elevated privileges.

### Administrative privileges

The `sudo` command grants privileges to a specific authorized
operation rather than permanently elevating the current shell.

This was demonstrated by comparing:

```bash
id
sudo id
id
```

## 11. Executing Commands as Other Users

Two approaches were practiced.

### Interactive login shell

```bash
su - david
whoami
exit
```

### Individual command execution

```bash
sudo -u david id
sudo -u www-data whoami
```

Executing a command under a service account does not necessarily
require that account to have an interactive login shell.

### Shell redirection troubleshooting

The following command failed when the administrative shell
did not have permission to open the destination file:

```bash
sudo -u david echo "Example" >> /srv/company/finance/payroll.txt
```

The current shell performs output redirection before `sudo`
executes the requested command.

A correctly scoped alternative is:

```bash
sudo -u david bash -c 'echo "Example" >> /path/to/authorized-file'
```

In this case, both the command and its redirection are handled
by a Bash process running as the target user.

This technique was subsequently demonstrated successfully in
the Finance collaborative directory.

## 12. Password and Account Lifecycle Management

### Password status

```bash
sudo passwd -S david
```

| Status | Meaning |
|---|---|
| P | Account has a usable password |
| L | Password is locked |
| NP | No password |

### Password locking and unlocking

```bash
sudo usermod -L david
sudo usermod -U david
```

Alternative commands:

```bash
sudo passwd -l david
sudo passwd -u david
```

David's password was locked and password authentication was
observed to fail.

After unlocking the password, authentication succeeded again
using the original password.

Password locking does not automatically terminate existing
sessions or necessarily prevent other authentication methods,
such as SSH public-key authentication.

The latter depends on the system's authentication configuration
and was discussed theoretically rather than tested.

### Password aging

```bash
sudo chage -m 1 -M 90 -W 14 -I 7 david
sudo chage -l david
```

| Option | Purpose |
|---|---|
| -m | Minimum password age |
| -M | Maximum password age |
| -W | Expiration warning period |
| -I | Inactivity period after password expiration |
| -E | Account expiration date |
| -l | Display account aging information |

Account expiration was configured and removed during the guided
exercises:

```bash
sudo chage -E 2026-12-31 david
sudo chage -E -1 david
```

Password expiration and account expiration are separate
administrative controls.

The password aging policies used in this lab are educational
examples rather than universal production security recommendations.

## 13. Account Creation Defaults

The following configuration sources were investigated:

```bash
useradd -D

cat /etc/default/useradd

grep -Ei '^(pass_max_days|pass_min_days|pass_warn_age|uid_min|uid_max|gid_min|gid_max)' /etc/login.defs

grep -Ev '^#|^$' /etc/adduser.conf
```

These investigations demonstrated how account creation utilities
use configuration files and built-in defaults.

The difference between `useradd` and Debian's higher-level
`adduser` utility was also explored.

## 14. Employee Offboarding and Orphaned Files

Temporary employees were created to simulate account removal
and investigate files located outside their home directories.

### Account removal

```bash
sudo userdel -r intern
```

The home directory and account were removed, but a file located
under `/tmp` remained.

Its ownership was displayed numerically because the corresponding
user and group no longer existed.

### Orphan detection

```bash
sudo find /tmp -type f \( -nouser -o -nogroup \) -exec ls -l {} +
```

A specific numerical owner can also be investigated:

```bash
sudo find /tmp -uid 1008 -exec ls -ld {} +
```

### Ownership remediation

```bash
sudo chown alice:itsupport /tmp/intern-work.txt
sudo chmod 660 /tmp/intern-work.txt
```

During the final assessment, another temporary account named
`contractor` was removed.

Its remaining file was located and reassigned:

```bash
sudo chown labadmin:labadmin /tmp/contractor-work.txt
```

### UID and GID reuse

Numerical identifier reuse was observed directly.

| Removed account | Identifier | New account |
|---|---:|---|
| intern | UID/GID 1007 | emma |
| contractor | UID/GID 1008 | technician |

An additional group creation exercise also demonstrated GID reuse.

If orphaned files retain an old numerical owner or group, a newly
created identity receiving that identifier may unintentionally
gain access.

### Offboarding considerations

A professional offboarding process should consider:

1. Revoking account access.
2. Investigating existing sessions and credentials.
3. Identifying files and resources owned by the employee.
4. Preserving required business data.
5. Transferring ownership where appropriate.
6. Removing the account.
7. Auditing remaining orphaned resources.

The exercises demonstrated scoped auditing under `/tmp`, not
a comprehensive system-wide offboarding audit.

## 15. Departmental Access Control

A company resource hierarchy was implemented under `/srv`.

```text
/srv/company/
├── finance/
└── itsupport/
```

### Initial configuration

| Directory | Ownership | Initial mode |
|---|---|---|
| /srv/company | root:root | 755 |
| /srv/company/itsupport | root:itsupport | 770 |
| /srv/company/finance | root:finance | 770 |

The configuration allowed departmental employees to access
their own resources while preventing access by employees
outside their groups.

The administrative account was also denied ordinary access
because it was not a member of either departmental group.

Authorized administrative access remained available through sudo.

### Initial collaboration problem

Files created inside the departmental directories initially
inherited the creators' private primary groups.

For example:

```text
-rw-rw-r-- alice alice report.txt
```

Although Bob could access the IT Support directory, he did
not receive the file's group write permissions.

This motivated the implementation of SGID directories.

## 16. Special Permissions

Linux supports three additional permission bits.

| Value | Permission | Purpose |
|---:|---|---|
| 4 | SUID | Execute with the file owner's effective UID |
| 2 | SGID | Effective GID on executables; group inheritance on directories |
| 1 | Sticky Bit | Restrict deletion and renaming in shared directories |

### Symbolic representation

| Character | Meaning |
|---|---|
| s | SUID or SGID enabled, execute permission present |
| S | SUID or SGID enabled, execute permission absent |
| t | Sticky Bit enabled, others' execute permission present |
| T | Sticky Bit enabled, others' execute permission absent |

### SGID directories

```bash
sudo chmod 2770 /srv/company/itsupport
sudo chmod 2770 /srv/company/finance
```

New files created within these directories inherited the
departmental group rather than the creator's private group.

New subdirectories also inherited the SGID bit.

Existing files were not retroactively modified.

### Sticky Bit

```bash
sudo chmod 3770 /srv/company/itsupport
sudo chmod 3770 /srv/company/finance
```

The resulting permission representation was:

```text
drwxrws--T
```

The Sticky Bit prevented ordinary departmental users from
deleting or renaming entries owned by their colleagues,
unless another permitted ownership condition applied.

It did not independently prohibit modification of file contents.

### SUID executable investigation

```bash
ls -l /usr/bin/passwd
ls -l /etc/shadow
```

Observed permissions:

```text
-rwsr-xr-x root root   /usr/bin/passwd
-rw-r----- root shadow /etc/shadow
```

The SUID bit allows the password management executable to
obtain the file owner's effective UID during normal execution.

The program can perform authorized password changes while
the invoking user's shell remains unprivileged.

SUID executable permissions were inspected but not modified.

## 17. Special Permissions Security Audit

Permission-based filesystem searches were performed using `find`.

### SUID executables

```bash
find /usr/bin -type f -perm -4000 -exec ls -l {} +
```

### SGID executables

```bash
find /usr/bin -type f -perm -2000 -exec ls -l {} +
```

### SUID or SGID executables

```bash
find /usr/bin -type f -perm /6000 -exec ls -l {} +
```

### Sticky Bit directories

```bash
sudo find /srv/company -type d -perm -1000 -exec ls -ld {} +
```

### SGID and Sticky Bit directories

Reference command:

```bash
sudo find /srv/company -type d -perm -3000 -exec ls -ld {} +
```

### Permission matching semantics

| Condition | Matching behaviour |
|---|---|
| -perm 644 | Exact permission mode |
| -perm -644 | All specified permission bits present |
| -perm /644 | At least one specified permission bit present |

### Observed guided audit results

| Audit | Matches |
|---|---:|
| SUID executables in /usr/bin | 10 |
| SGID executables in /usr/bin | 4 |
| SUID or SGID executables | 14 |
| Departmental Sticky Bit directories | 2 |

The audit was read-only and did not modify privileged executables.

## 18. Kernel Security Troubleshooting

### Problem

Bob could read a file created by Alice inside the IT Support
directory but could not append content using ordinary shell
redirection.

This occurred despite:

- Correct departmental group membership.
- Group write permission on the file.
- Write and execute permission on the parent directory.

### Investigation

```bash
id
ls -l /srv/company/itsupport/alice-new.txt
ls -ld /srv/company/itsupport
cat /proc/sys/fs/protected_regular
```

The kernel parameter returned:

```text
2
```

### Root cause

The Linux `fs.protected_regular` setting adds protection
against certain file-opening operations in writable
directories with the Sticky Bit enabled.

| Value | Additional protection |
|---|---|
| 0 | Disabled |
| 1 | World-writable Sticky Bit directories |
| 2 | Group-writable and world-writable Sticky Bit directories |

Bash append redirection uses the `O_CREAT` flag even when
the destination file already exists.

With the relevant kernel protection enabled, this operation
can be denied when the existing file is owned by neither
the calling user nor the directory owner.

Ordinary filesystem permissions alone were therefore
insufficient to explain the failure.

### Controlled diagnostic experiment

An existing file was opened for appending without requesting
file creation:

```bash
echo "Updated by Bob" | dd of=/srv/company/itsupport/alice-new.txt oflag=append conv=nocreat,notrunc status=none
```

The operation succeeded, confirming that the file could
still be modified through an appropriately scoped file open.

This was a diagnostic experiment, not the recommended
general-purpose collaboration workflow.

### Administrative decision

The system-wide kernel protection setting was retained.

Instead of weakening the security policy globally, separate
directory configurations were used for protected resources
and collaborative working areas.

This preserves the existing kernel protection while allowing
ordinary collaboration in explicitly designated directories.

## 19. Umask and Process Inheritance

The user file-creation mode mask determines which requested
permission bits are removed when an object is created.

Typical requested permissions are:

- Regular files: 666
- Directories: 777

### Inspecting the current mask

```bash
umask
umask -S
```

### Observed and reference configurations

| Umask | Regular files | Directories |
|---|---|---|
| 0002 | 664 | 775 |
| 0022 | 644 | 755 |
| 0007 | 660 | 770 |
| 0027 | 640 | 750 |
| 0077 | 600 | 700 |

The configurations `0002`, `0007`, and `0027` were tested
through actual file and directory creation.

Umask removes permission bits rather than performing
ordinary mathematical subtraction.

For example, `0001` does not remove any permissions from
a regular file requested with mode `666`, because the
execute bit is already absent.

### Process inheritance

Umask is a process attribute inherited by child processes.

Changing the mask in one shell:

- Affects subsequent object creation by that shell and
  processes inheriting its mask.
- Does not automatically affect other existing SSH sessions.
- Does not retroactively modify existing objects.

### Combining SGID and umask

Alice configured a session umask of `0007` and created:

```text
-rw-rw---- alice itsupport ticket.txt
drwxrws--- alice itsupport tickets/
```

This demonstrated:

- Departmental group inheritance.
- Restricted permissions for newly created files.
- SGID inheritance by new subdirectories.
- No automatic Sticky Bit inheritance.

The administrative shell's original umask was restored to
`0002` after the experiments.

## 20. Final Departmental Architecture

The resulting departmental environment included protected
parent directories and collaborative subdirectories.

```text
/srv/company/                    root:root          755
├── itsupport/                   root:itsupport    3770
│   ├── alice-new.txt            alice:itsupport    660
│   ├── bob-new.txt              bob:itsupport      660
│   ├── report.txt               alice:itsupport    660
│   ├── ticket.txt               alice:itsupport    660
│   └── tickets/                 alice:itsupport   2770
└── finance/                     root:finance     3770
    ├── charlie-new.txt          charlie:finance    664
    ├── report.txt               charlie:charlie    664
    ├── payroll.txt              david:finance      640
    └── projects/                root:finance     2770
        ├── budge.txt            charlie:finance    660
        └── 2027/                charlie:finance   2770
```

The IT Support files were remediated to use consistent group
ownership and restricted permissions.

The Finance report intentionally retained its original
configuration for a diagnostic assessment scenario.

A proposed remediation involved correcting its group
ownership and moving it into the collaborative projects
directory. This proposal was not implemented.

The assessment file `budge.txt` retains its original
filename, including the spelling error.

### Security design trade-offs

Protected directories use SGID and Sticky Bit to maintain
group inheritance and restrict deletion of colleagues' files.

Collaborative directories use SGID without Sticky Bit to
support ordinary shared editing.

Members with write and execute permissions on these
collaborative directories can also delete or rename entries.

Production environments should address this risk through
appropriate backups, versioning, access policies, and
recovery procedures.

## 21. Final Integrated Challenge

A temporary IT technician account was provisioned according
to a simulated business requirement.

### Verified configuration

| Property | Configuration |
|---|---|
| Username | technician |
| UID | 1008 |
| Primary group | technician |
| Supplementary group | itsupport |
| Description | Temporary IT Technician |
| Home directory | /home/technician |
| Home permissions | 700 |
| Login shell | /bin/bash |
| Account expiration | 2027-12-31 |
| Password status | P |
| Administrative privileges | Denied |

### Access validation

| Test | Result |
|---|---|
| Interactive authentication | Successful |
| Active IT Support membership | Verified |
| Read IT Support ticket.txt | Allowed |
| Traverse Finance directory | Denied |
| Execute command through sudo | Denied |

The account demonstrated the Principle of Least Privilege
by granting departmental access without granting unrelated
resources or administrative permissions.

## 22. Troubleshooting Summary

| Issue | Root cause | Resolution |
|---|---|---|
| Account home missing | Home creation not requested | Reconstruct home and ownership |
| New group membership inactive | Existing process credentials | Establish fresh login session |
| Account authentication failure | Plaintext supplied to hash option | Set password interactively |
| Cannot modify another user's files | Incorrect ownership or privileges | Inspect identity and permissions |
| Read-only file can be deleted | Parent directory controls entry removal | Apply appropriate directory policy |
| sudo redirection failure | Original shell opens output file | Execute redirection under target identity |
| Departmental files use private groups | Missing SGID inheritance | Configure SGID directories |
| Append fails despite write permission | Kernel protected_regular restriction | Diagnose file open and directory policy |
| Numerical file ownership after deletion | Account removed while files remain | Audit and transfer ownership |
| find permission searches return no results | Incorrect matching semantics | Distinguish exact, AND, and OR matching |
| Directory listing shows question marks | Read permission without traversal | Investigate directory execute permission |

## 23. Independent Assessment

The final assessment consisted of 15 practical and theoretical
questions covering the main learning objectives.

| Question | Topic | Score |
|---:|---|---:|
| 1 | Identity investigation | 9/10 |
| 2 | Employee onboarding | 7/10 |
| 3 | Group membership and active sessions | 8/10 |
| 4 | Ownership and permissions | 6/10 |
| 5 | Directory permissions | 10/10 |
| 6 | Account lifecycle management | 10/10 |
| 7 | Password aging policy | 8/10 |
| 8 | Employee offboarding | 7/10 |
| 9 | Special permissions audit | 6/10 |
| 10 | Umask and process inheritance | 9/10 |
| 11 | Collaborative directories | 8/10 |
| 12 | Directory traversal | 8/10 |
| 13 | Access troubleshooting | 7/10 |
| 14 | Account databases and security | 6/10 |
| 15 | Final integrated challenge | 8/10 |
| | Total | 117/150 |

**Final assessment score: 78%**

The assessment permitted independent use of manual pages,
command help, and command history.

The score reflects demonstrated results, independent recovery,
conceptual understanding, and completeness of verification.

### Strongest areas

- Ordinary filesystem permissions.
- Directory permissions and deletion behaviour.
- Numeric and symbolic permission interpretation.
- Password locking and unlocking.
- Umask calculation and inheritance.
- Understanding departmental access isolation.

### Areas requiring reinforcement

- Selecting the appropriate account management command.
- Distinguishing account management from filesystem ownership.
- Permission-based and ownership-based find searches.
- Executing shell redirections under another identity.
- Account database structures.
- Password aging and account expiration commands.
- Consistent post-configuration verification.

### Assessment limitations

The following verification gaps were identified:

- Emma's updated group memberships were inspected in the
  account database, but a fresh login was not tested in
  that assessment exercise.
- Emma's password aging settings were verified, but her
  account expiration date was not separately displayed.
- The payroll access tests succeeded as demonstrated, but
  the requested confidential text was not added.
- Charlie's failed append test did not isolate ordinary
  permissions from the additional kernel restriction.
- Contractor account removal was verified, but the
  absolute home directory path was not separately inspected.
- Some special permission searches required correction.
- The Finance report remediation was proposed but not executed.

These limitations are retained to accurately represent the
assessment rather than imply that every test was independently
completed without errors.

## 24. Documentation and Knowledge Retention

Important concepts from this lab are maintained in the
associated IT Knowledge Base.

Future reinforcement will focus on applying identity,
ownership, and permission management during service
administration, SSH configuration, scripting, and security
troubleshooting.

The emphasis is on independent operation and effective use
of Linux documentation rather than memorizing every
available command-line option.

## Conclusion

This lab established practical foundations in Linux identity
management, filesystem access control, account lifecycle
administration, and security troubleshooting.

The simulated company environment demonstrated how ordinary
permissions, ownership, supplementary groups, SGID, Sticky Bit,
umask, and kernel-level protection mechanisms interact.

The final assessment also identified areas requiring additional
practice, particularly command selection and complete
administrative verification.

These skills provide an essential foundation for subsequent
Linux administration labs involving package management,
processes, system services, remote administration,
automation, and security.

**Status: Practical work and final assessment completed.**

## Navigation

- [Previous Lab - File and Directory Management](../02-file-directory-management/README.md)
- [Next Lab - Package Management](../04-package-management/README.md)
- [Project Overview](../../README.md)
