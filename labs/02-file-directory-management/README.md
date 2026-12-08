
# Lab 02 — File and Directory Management

## Overview

This lab focuses on practical Linux file and directory administration, text processing, filesystem searches, symbolic and hard links, and command-line data processing.

The exercises simulate common administrative tasks, including configuration file management, backup verification, report generation, safe cleanup, and troubleshooting.

## Environment

| Component | Configuration |
| --- | --- |
| Operating System | Ubuntu Server 24.04 LTS |
| Hostname | linux01 |
| User | labadmin |
| Shell | Bash |
| Virtualization | Oracle VirtualBox |
| Remote Access | SSH |
| Working Directory | ~/lab02 |

## Learning Objectives

- Create and organize files and directories.
- Safely copy, move, rename, and remove filesystem objects.
- Create and modify text-based configuration files.
- Preserve file metadata when creating copies.
- Compare files and verify backup contents.
- Understand hard links, symbolic links, and inode relationships.
- Perform advanced filesystem and content searches.
- Combine commands using pipelines and command execution.
- Manage standard input, output, and error streams.
- Generate administrative reports.
- Diagnose common file management problems.

## 1. File and Directory Operations

Created a structured working environment for administrative exercises.

```bash
mkdir -p documents reports/daily reports/weekly backups scripts

touch documents/notes.txt documents/config.txt
```

Practiced copying, moving, renaming, and removing files.

```bash
cp -iv documents/notes.txt backups/notes-backup.txt

cp -av documents/ backups/

mv -iv old.txt new.txt

rm -iv file.txt
```

Compared file contents and directory structures to verify copies.

```bash
diff -q original.txt backup.txt

diff -qr documents/ backups/documents/
```

## 2. Text Creation and Configuration Editing

Created and inspected text files using `echo`, `printf`, and `cat`.

```bash
printf '%s\n' \
  "hostname=linux01" \
  "port=8080" \
  "environment=production" \
  "logging=enabled" > server.conf
```

Practiced safe configuration editing with `sed`.

```bash
sed 's/8080/443/' server.conf

sed -i.bak 's/8080/443/' server.conf

cat -n server.conf

diff server.conf.bak server.conf
```

The editing workflow emphasized previewing changes, preserving previous versions, and verifying results.

## 3. Hard Links and Symbolic Links

Created and inspected filesystem links.

```bash
ln documents/notes.txt documents/notes-hard.txt

ln -s ../documents/notes.txt backups/notes-soft.txt

ls -li documents/notes.txt documents/notes-hard.txt

readlink backups/notes-soft.txt

readlink -f backups/notes-soft.txt
```

Verified the following behaviors:

- Hard links share the same inode and underlying file data.
- Symbolic links store a target path.
- Relative symbolic link targets are resolved from the link's parent directory.
- Removing one hard link does not remove data referenced by another hard link.
- Removing a symbolic link's target can leave a dangling link.
- Recreating a target path does not reconnect existing hard links to the new inode.

Demonstrated why filesystem links are not substitutes for independent backups.

## 4. Advanced Filesystem Searches

Used `find` to locate filesystem objects based on type, name, size, and timestamps.

### File Type and Name

```bash
find . -type f -name "*.txt"

find . -type d

find . -type l
```

### File Size

```bash
find . -type f -size 0c

find . -type f -size +99c -size -151c
```

### File Timestamps

```bash
find . -type f -mtime -1

find . -type f -mmin -60
```

### Logical Expressions

```bash
find . -type f \( -name "*.txt" -o -name "*.conf" \)
```

### Command Execution

```bash
find . -type f -name "*.txt" -exec ls -lh {} +
```

Practiced both individual and batch execution using `-exec`.

## 5. Content Searching

Used `grep` to locate text patterns inside files.

```bash
grep -in "engineering" documents/notes-hard.txt

grep -rin --include="*.conf" "production" assessment/

grep -iv "engineering" documents/notes-hard.txt | wc -l
```

Combined filesystem searches with content inspection.

```bash
find assessment/ -type f -name "*.conf" \
  -exec grep -l "production" {} +
```

This approach ensures that only regular configuration files selected by `find` are inspected.

## 6. Safe File Cleanup

Practiced a preview, delete, and verify workflow.

```bash
find assessment/ -type f -name "*.tmp"

find assessment/ -type f -name "*.tmp" -delete

find assessment/ -type f -name "*.tmp"
```

Inspected broken symbolic links.

```bash
find assessment/ -xtype l
```

The final assessment confirmed that temporary files were removed without affecting existing log files.

## 7. Pipelines and Text Processing

Combined Linux commands to process and filter text.

```bash
sort -r documents/notes-hard.txt

head -n 5 documents/notes-hard.txt | tail -n 3

grep -iv "engineering" documents/notes-hard.txt | wc -l
```

Practiced:

- Alphabetical and reverse sorting.
- Line and word counting.
- Extracting specific line ranges.
- Filtering matching and non-matching text.
- Passing standard output between commands.

## 8. Standard Streams and Redirection

Worked with the three standard file descriptors.

| Stream | File Descriptor |
| --- | --- |
| stdin | 0 |
| stdout | 1 |
| stderr | 2 |

Captured standard output and errors independently.

```bash
ls assessment/configs/ missing-directory \
  > assessment/logs/output.log \
  2> assessment/logs/errors.log
```

Combined both output streams.

```bash
ls assessment/configs/ missing-directory \
  &> assessment/logs/combined.log
```

Practiced discarding unwanted output using `/dev/null`.

```bash
ls assessment/configs/ missing-directory 2> /dev/null

ls assessment/configs/ missing-directory &> /dev/null
```

Examined how Bash processes redirections from left to right.

```bash
COMMAND > output.txt 2>&1

COMMAND 2>&1 > output.txt
```

Verified that these commands produce different stream destinations.

## 9. Input Redirection

Used files as standard input without unnecessary pipelines.

```bash
wc -l < documents/notes-hard.txt

wc -w < documents/notes-hard.txt

sort < documents/notes-hard.txt \
  > assessment/logs/sorted.log
```

## 10. Administrative Report Generation

Generated a sorted configuration file inventory using `find`, `sort`, and `tee`.

```bash
find assessment/ -type f -name "*.conf" \
  | sort \
  | tee assessment/logs/inventory.log
```

Appended a completion message.

```bash
echo "Inventory completed successfully" \
  | tee -a assessment/logs/inventory.log
```

Practiced displaying and saving command output simultaneously.

## Troubleshooting Experience

| Issue | Cause | Resolution |
| --- | --- | --- |
| Relative path not found | Incorrect working directory | Verified location with `pwd` and navigated to the correct directory |
| Broken symbolic link | Incorrect relative target | Inspected and recreated the link |
| Symbolic link returned unexpected contents | Moving the link changed relative path resolution | Inspected the resolved target and corrected the link |
| Original file accidentally replaced | Reversed arguments when using `ln -sf` | Removed the incorrect link and reconstructed the original file |
| Unexpected search results | Missing file type or filename conditions | Refined the `find` expression |
| Incorrect pipeline count | Upstream command failed | Corrected the command syntax and inspected its output |
| Unexpected recursive content search | `grep -r` searched independently of `find` | Used `find -exec` to pass matching filenames |
| Incorrect command options | Confusion between command-specific switches | Consulted `--help` and manual pages |

## Validation

| Test | Result |
| --- | --- |
| Nested directory creation | Passed |
| Text file creation and inspection | Passed |
| Configuration editing and comparison | Passed |
| Independent file copying | Passed |
| Hard link behavior | Verified |
| Relative and absolute symbolic links | Verified |
| Broken symbolic link detection | Passed |
| Advanced filesystem searches | Passed |
| Content searching | Passed |
| Safe temporary file removal | Passed |
| Standard stream separation | Passed |
| Combined output redirection | Passed |
| Input redirection | Passed |
| Report generation | Passed |

All practical objectives were completed, with corrective guidance where necessary.

## Final Assessment

A 15-question practical and theoretical assessment was completed.

| Metric | Result |
| --- | --- |
| Questions completed | 15/15 |
| Total score | 116/150 |
| Percentage | 77.3% |
| Final grade | 7.73/10 |

### Strongest Areas

- Standard streams and output redirection.
- Input redirection.
- File and directory creation.
- Report generation using `tee`.

### Areas for Continued Practice

- Relative symbolic link resolution.
- Safe configuration editing with `sed`.
- Advanced `find` expressions.
- Combining `find` and `grep` using `-exec`.
- Command-specific option syntax.

## Key Lessons Learned

- Always verify the working directory when using relative paths.
- Inspect search results before performing destructive operations.
- Preserve independent backups before modifying important files.
- Hard links and symbolic links are not independent backups.
- Redirection order affects stream destinations.
- A pipeline passes text, while `find -exec` passes matching paths as command arguments.
- Suppressing errors does not resolve their underlying causes.
- Consult command documentation instead of guessing unfamiliar options.


## Status

**Completed**

The next lab focuses on Linux users, groups, ownership, and permissions.

---

Previous: [Lab 01 — Linux and Terminal Fundamentals](../01-linux-fundamentals/README.md)

Next: [Lab 03 — Users, Groups and Permissions](../03-users-groups-permissions/README.md)

[Back to Project Overview](../../README.md)
