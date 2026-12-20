# Lab 05 — Processes and Resource Management

## Overview

This lab focuses on Linux process administration, job control, process scheduling and system resource monitoring.

Practical exercises were conducted on Linux01 using Ubuntu Server 24.04 LTS through SSH.

## Learning Objectives

- Inspect processes and parent-child relationships.
- Understand process states and job control.
- Suspend, resume and terminate processes using signals.
- Investigate process ownership and signal permissions.
- Modify process scheduling priorities.
- Inspect the /proc virtual filesystem.
- Monitor CPU, memory, swap and disk utilization.
- Perform basic system performance assessments.

## 1. Process Inspection

Processes were inspected using ps, pgrep and pstree.

```bash
ps
ps -ef
ps -C sleep
ps -p $$ -o pid,ppid,user,stat,comm
```

The relationship between systemd, SSH sessions, Bash and child processes was investigated.

### Process States

| State | Description |
|---|---|
| R | Running or runnable |
| S | Interruptible sleep |
| D | Uninterruptible sleep |
| T | Stopped |
| Z | Zombie |
| I | Idle kernel thread |

### Process Identifiers

| Identifier | Description |
|---|---|
| PID | Process identifier |
| PPID | Parent process identifier |
| $$ | Current shell PID |
| $! | Most recent background job PID |

## 2. Bash Job Control

Foreground and background processes were managed using controlled sleep workloads.

```bash
sleep 600 &
jobs -l
```

The exercises demonstrated the difference between shell job identifiers and operating system process identifiers.

| Command or shortcut | Purpose |
|---|---|
| & | Start a background job |
| jobs -l | Display jobs and their PIDs |
| fg %1 | Bring job 1 to the foreground |
| bg %1 | Resume job 1 in the background |
| Ctrl+Z | Suspend a foreground job |
| Ctrl+C | Interrupt a foreground job |

Job identifiers are specific to individual shell sessions.

## 3. Process Signals

Process suspension, resumption and termination were tested using the kill command.

| Signal | Number | Purpose |
|---|---:|---|
| SIGINT | 2 | Interrupt |
| SIGKILL | 9 | Force termination |
| SIGTERM | 15 | Request termination |
| SIGCONT | 18 | Continue execution |
| SIGSTOP | 19 | Suspend execution |
| SIGTSTP | 20 | Terminal suspension |

Available signals were inspected using:

```bash
kill -l
help kill
```

SIGTERM is generally preferred because applications can handle the signal and perform cleanup.

SIGKILL forcibly terminates a process without allowing application-level cleanup.

A practical troubleshooting exercise also demonstrated that SIGTERM can remain pending while a process is suspended.

## 4. Process Ownership and Permissions

Process signal permissions were investigated using the existing lab accounts alice, bob and labadmin.

```bash
sudo -u alice sleep 900 &
ps -C sudo,sleep -o pid,ppid,ruid,euid,user,comm
```

The real and effective UIDs of the sudo wrapper processes were compared with the identity of the sleep process.

### Validation Results

| Signal sender | Target | Result |
|---|---|---|
| labadmin | Alice's process | Operation not permitted |
| bob | Alice's process | Operation not permitted |
| root | Alice's process | Successful termination |

The exercise demonstrated the importance of verifying the actual target PID and process identity before performing administrative actions.

## 5. Process Scheduling Priority

The nice and renice commands were used to modify CPU scheduling priority.

Nice values range from -20 to 19 for ordinary scheduling policies.

| Nice value | Relative priority |
|---:|---|
| -20 | Highest |
| 0 | Normal |
| 19 | Lowest |

```bash
sleep 600 &
nice -n 10 sleep 600 &
ps -C sleep -o pid,user,ni,stat,comm
```

An ordinary user successfully increased the nice value of an existing process from 0 to 15.

Restoring the original nice value required elevated privileges.

The changes were verified using ps.

## 6. The /proc Virtual Filesystem

Process information was inspected directly through the kernel's virtual filesystem.

The status file provided information about:

- Process name and state.
- PID and PPID.
- User and group identifiers.
- Umask.
- Virtual and resident memory usage.

An example process hierarchy observed during the lab was:

```text
systemd(1) → sshd → sshd → bash → sleep
```

The disappearance of the process directory after termination was also verified.

## 7. Process Lifecycle Concepts

Orphan processes and zombie processes were studied.

An orphan process remains alive after its original parent terminates.

A zombie process has terminated but retains a process table entry until its exit status is collected.

Zombie processes were investigated using:

```bash
ps -eo stat,pid,ppid,comm | grep '^Z'
```

## 8. CPU Monitoring

System load and available processing units were examined using:

```bash
uptime
nproc
top
```

A controlled CPU-intensive workload was generated using:

```bash
timeout 180s yes > /dev/null &
```

The yes process reached 100% CPU utilization in top, representing approximately one logical CPU's capacity.

The VM contains two vCPUs.

Load averages and instantaneous CPU utilization were compared.

## 9. Memory Monitoring

System memory and swap usage were inspected using:

```bash
free -h
```

Process memory consumption was investigated using:

```bash
ps -eo pid,user,%mem,rss,comm --sort=-rss | head -n 10
```

The exercise covered:

- Virtual memory.
- Resident memory.
- Shared memory.
- Available memory.
- Filesystem caching.
- Swap utilization.

Available memory was identified as an important indicator when evaluating memory pressure.

## 10. Resource Activity and I/O

Resource statistics were collected at one-second intervals.

```bash
vmstat 1 5
```

| Column | Description |
|---|---|
| r | Runnable tasks |
| b | Blocked tasks |
| si | Swap-in activity |
| so | Swap-out activity |
| id | Idle CPU time |
| wa | I/O wait |

This exercise introduced basic interpretation of CPU, memory, swap and storage activity.

## 11. Disk Capacity

Filesystem utilization was inspected using:

```bash
df -h
```

The root filesystem was approximately 37% utilized, with approximately 12 GB available.

Storage expansion and LVM administration will be covered in a subsequent lab.

## 12. Troubleshooting

During the practical exercises, several issues were investigated.

| Issue | Finding or resolution |
|---|---|
| Background sudo command suspended | Authentication was performed in the foreground |
| Signal sent to an incorrect PID | Process ownership and hierarchy were verified |
| SIGTERM sent to a suspended process | The process was resumed to allow termination |
| Bash completion issue | Completion configuration and a fresh SSH session were verified |
| Intermittent top and VM responsiveness issues | Pausing and resuming the VM temporarily restored functionality. The underlying cause remains unconfirmed |

## 13. Final Assessment

Two practical scenarios were completed.

### Process Administration

- Process creation and identification.
- Process hierarchy inspection.
- Priority modification.
- Signal-based suspension and resumption.
- Graceful termination.
- Process and filesystem verification.

### Server Performance Investigation

| Resource | Observation |
|---|---|
| Logical CPUs | 2 |
| CPU idle | 85–98% during sampled observations |
| Available RAM | Approximately 2.6 GiB |
| Swap usage | 0 bytes |
| I/O wait | 0–1% |
| Root filesystem utilization | 37% |
| Boot filesystem utilization | 11% |

No evidence of sustained resource saturation was identified during the assessment period.

### Areas for Further Practice

- Independent recall of process inspection commands.
- Process priority management.
- Interpretation of vmstat statistics.
- Identification of CPU, memory and storage bottlenecks.

Resource monitoring and performance troubleshooting will be reinforced in subsequent labs.

## Conclusion

This lab established practical foundations in Linux process management, job control, scheduling and basic resource monitoring.

The exercises demonstrated the importance of verifying process identities, selecting appropriate signals and interpreting multiple system performance indicators.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Package Management](../04-package-management/README.md)
- [Next Lab - Services and Systemd](../06-services-systemd/README.md)
- [Project Overview](../../README.md)
