# Lab 01 — Linux & Terminal Fundamentals

## Overview

This lab develops foundational Linux command-line skills required for system administration, troubleshooting, and future automation exercises.

All practical exercises were performed remotely through SSH on the Ubuntu Server environment established in Lab 00.

## Objectives

- Understand the relationship between the terminal, shell, and kernel.
- Navigate the Linux filesystem confidently.
- Understand absolute and relative paths.
- Inspect files and directories.
- Identify hidden files and filesystem entry types.
- Understand basic inodes, hard links, and symbolic links.
- Search the filesystem using find.
- Identify shell built-ins, aliases, and external executables.
- Understand environment variables and PATH.
- Use Linux documentation independently.
- Improve terminal productivity.

## Environment

| Component | Configuration |
|---|---|
| Server | Linux01 |
| Operating system | Ubuntu Server 24.04.5 LTS |
| Shell | Bash |
| Administration method | SSH |
| Terminal | VS Code integrated terminal |
| Management IP | 192.168.56.10 |

## 1. Shell and Environment Identification

The configured login shell, current user, and working directory were inspected.

```bash
echo $SHELL
echo $USER
pwd
getent passwd labadmin
file /bin/bash
```

Results:

| Property | Value |
|---|---|
| Username | labadmin |
| Home directory | /home/labadmin |
| Login shell | /bin/bash |
| UID | 1000 |
| GID | 1000 |
| Bash executable format | ELF 64-bit |
| Architecture | x86-64 |

The distinction between the terminal, shell, operating system, and kernel was examined.

## 2. Linux Filesystem Hierarchy

The root filesystem was explored using:

```bash
ls /
```

Important filesystem locations:

| Directory | Purpose |
|---|---|
| / | Root of the filesystem hierarchy |
| /etc | System configuration |
| /home | Regular users' home directories |
| /root | Root user's home directory |
| /usr/bin | Standard executable programs |
| /var | Variable application and system data |
| /var/log | System and application logs |
| /boot | Kernel and boot files |
| /dev | Device files |
| /proc | Runtime process and kernel information |
| /sys | Kernel and device information |
| /tmp | Temporary files |

## 3. Directory Navigation

Absolute and relative paths were tested through practical navigation exercises.

```bash
pwd
cd /
cd
cd ~
cd $HOME
cd ..
cd -
```

Example of relative navigation from the home directory:

```bash
cd ../../etc/netplan
```

Reverse navigation:

```bash
cd ../../home/labadmin
```

Key concepts:

- Absolute paths begin at the filesystem root.
- Relative paths are interpreted from the current working directory.
- A single dot represents the current directory.
- Two dots represent the parent directory.
- The cd - command returns to the previous working directory.

## 4. File and Directory Inspection

The ls command was used to inspect filesystem entries.

| Option | Purpose |
|---|---|
| -a | Include hidden entries |
| -l | Long listing format |
| -h | Human-readable sizes |
| -d | Display directories themselves |
| -i | Display inode numbers |
| -t | Sort by time, newest first |
| -S | Sort by size, largest first |
| -r | Reverse sorting order |
| -R | List directories recursively |

Examples:

```bash
ls -lah
ls -lahS
ls -lahtr
ls -ld /bin
```

Hidden files were identified by their leading dot.

The long listing format was examined to identify:

- File type.
- Permissions.
- Hard link count.
- Owner.
- Group.
- File size.
- Modification timestamp.
- Filename.

Detailed permission management is reserved for Lab 03.

## 5. Filesystem Search

The find command was introduced to search and filter filesystem entries.

```bash
find /home/labadmin -mindepth 1 -maxdepth 1 -type d
```

Observed results:

```text
/home/labadmin/.cache
/home/labadmin/.ssh
```

Important distinctions:

- mindepth controls the minimum search depth.
- maxdepth controls the maximum search depth.
- type d matches directories.
- type f matches regular files.
- Hidden entries are included by default.

Shell wildcard expansion was also examined:

```bash
ls -d */
ls -d .*/
```

## 6. Inodes and Filesystem Links

Basic inode and link concepts were investigated using existing system files.

```bash
ls -ld /bin
ls -li /bin/ls /usr/bin/ls
```

Observed results:

```text
/bin -> usr/bin

754 -rwxr-xr-x 1 root root 142312 Aug 25 15:09 /bin/ls
754 -rwxr-xr-x 1 root root 142312 Aug 25 15:09 /usr/bin/ls
```

Both executable paths resolved to the same inode because the /bin directory is a symbolic link to /usr/bin.

The executable's hard link count remained one.

Key concepts:

- An inode stores filesystem metadata and references to file data.
- Hard links directly reference the same inode.
- Symbolic links reference another filesystem path.
- Multiple paths to a file do not necessarily imply multiple hard links.

Directory hard link counts were also examined using the home directory.

On the lab's ext4 filesystem, ordinary directory link counts generally correspond to two initial links plus the number of immediate subdirectories.

Practical creation and removal of hard links and symbolic links will be covered in Lab 02.

## 7. Command Resolution

Bash built-ins, aliases, and external executables were inspected.

```bash
type -a cd
type -a ls
type -a pwd
which ls
which pwd
```

Observed results:

| Command | Available implementations |
|---|---|
| cd | Bash built-in |
| ls | Alias and external executable |
| pwd | Bash built-in and external executable |

Bash normally resolves command names through alias expansion, shell functions, built-ins, and external command lookup.

The difference between which and type was examined.

## 8. Environment Variables and PATH

Environment variables were inspected using:

```bash
echo $HOME
echo $USER
echo $SHELL
echo $PATH
```

The PATH variable contains colon-separated directories used for external command lookup.

Directories are normally searched in order, subject to Bash command caching and other command-resolution rules.

The distinction between PATH-based command execution and explicit executable paths was examined.

Example:

```bash
./maintenance.sh
```

Providing an explicit relative or absolute path bypasses the normal PATH search.

Script execution was examined conceptually. Bash scripting and executable permission management will be addressed in subsequent labs.

## 9. Documentation and Command Syntax

Linux documentation was used to independently discover command options.

```bash
man ls
man find
ls --help
help cd
```

The following options were identified through manual-page exercises:

- -t: sort by time.
- -S: sort by size.
- -r: reverse sorting order.

Different command syntax conventions were also examined.

```text
ls [options] [paths]

find [starting paths] [expression]
```

## 10. Terminal Productivity

Command history and interactive terminal shortcuts were practised.

```bash
history
history 10
```

| Shortcut | Purpose |
|---|---|
| Tab | Command and path completion |
| Ctrl + R | Reverse history search |
| Ctrl + C | Cancel input or interrupt a command |
| Ctrl + L | Clear the terminal screen |
| Up arrow | Retrieve previous command |

Manual-page navigation using the less pager was also examined.

## 11. Troubleshooting and Lessons Learned

Several command-line errors were investigated during practical exercises.

| Issue | Explanation |
|---|---|
| Incorrect relative path | Insufficient parent directory traversal |
| Wildcard returned no matches | Hidden directories excluded by default |
| Incorrect find depth | Search extended beyond the required directory level |
| Incorrect ls option capitalization | Linux options are case-sensitive |
| Incorrect command arguments | Commas interpreted as literal filename characters |
| Incorrect PATH inspection | Colon-separated variable interpreted as one filesystem path |
| Incorrect command resolution assumption | External executable identified instead of the Bash built-in |

These exercises reinforced the importance of understanding command behavior rather than relying exclusively on memorized syntax.

## 12. Practical Assessment

A ten-part assessment was completed following the guided exercises.

| Topic | Score |
|---|---:|
| Directory navigation | 10/10 |
| Listing and sorting | 8/10 |
| Filesystem search | 8/10 |
| Command resolution | 5/10 |
| Inodes and links | 6/10 |
| Environment variables | 7/10 |
| Filesystem hierarchy | 7/10 |
| Documentation | 7/10 |
| Terminal productivity | 10/10 |
| PATH and script execution | 10/10 |
| Total | 78/100 |

The assessment included independent attempts, corrections, and guided retries.

### Areas for Reinforcement

- Bash command resolution.
- Inodes, hard links, and symbolic links.
- Environment variable inspection.
- Filesystem search depth.
- Linux filesystem hierarchy.

These topics will be reinforced through subsequent practical administration exercises.

## Skills Developed

- Linux command-line navigation.
- Filesystem inspection and searching.
- Command syntax interpretation.
- Environment variable inspection.
- Bash command resolution.
- Basic filesystem link identification.
- Independent documentation research.
- Terminal productivity.
- Command-line troubleshooting.

## Completion Criteria

- [x] Shell and terminal concepts understood.
- [x] Linux filesystem hierarchy explored.
- [x] Absolute and relative navigation practised.
- [x] File and directory listings inspected.
- [x] Hidden entries identified.
- [x] Basic filesystem search performed.
- [x] Inodes and symbolic links introduced.
- [x] Built-ins and external commands identified.
- [x] PATH search behavior examined.
- [x] Manual pages and built-in help used.
- [x] Command history and completion practised.
- [x] Practical assessment completed.
- [x] Revision priorities identified.

## Status

Completed.
