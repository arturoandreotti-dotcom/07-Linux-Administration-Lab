# Lab 07 — Linux Networking

## Overview

This lab explores Linux network administration, including interface configuration, routing, neighbour discovery, DNS resolution, socket inspection and connectivity troubleshooting.

The exercises build upon the networking configuration established in Lab 00 and the networking fundamentals developed in Project 05.

## Environment

| Component | Configuration |
|---|---|
| Host OS | Windows 11 Home |
| Guest OS | Ubuntu Server 24.04 LTS |
| Hostname | linux01 |
| Hypervisor | Oracle VirtualBox |
| Network adapters | NAT and Host-only |
| Remote administration | SSH |
| Network configuration | Netplan |
| DNS resolver | systemd-resolved |

## Learning Objectives

- Inspect network interfaces and IP addresses.
- Interpret Linux routing tables.
- Understand default gateways and next-hop selection.
- Inspect ARP and IPv6 neighbour information.
- Diagnose connectivity problems.
- Investigate DNS resolution and local caching.
- Inspect listening sockets and established connections.
- Understand persistent network configuration.
- Perform network validation without disrupting remote access.

## 1. Network Interface Inspection

```bash
ip address
ip link
ip -br address
```

The server uses three principal interfaces:

| Interface | IPv4 address | Purpose |
|---|---|---|
| lo | 127.0.0.1/8 | Local loopback communication |
| enp0s3 | 10.0.2.15/24 | VirtualBox NAT |
| enp0s8 | 192.168.56.10/24 | Host-only administration |

The NAT interface receives its IPv4 configuration through DHCP.

The host-only interface uses a statically configured IPv4 address.

Both network interfaces were operational.

VirtualBox networking modes are configured at the hypervisor level and cannot be definitively identified from Linux interface information alone.

## 2. Routing and Default Gateway

The routing table was inspected:

```bash
ip route
```

Observed routes:

| Destination | Interface | Next hop |
|---|---|---|
| 10.0.2.0/24 | enp0s3 | Directly connected |
| 10.0.2.2/32 | enp0s3 | Directly connected |
| 192.168.56.0/24 | enp0s8 | Directly connected |
| 0.0.0.0/0 | enp0s3 | 10.0.2.2 |

The default gateway provides the next hop for destinations without a more specific matching route.

Linux automatically installs connected routes based on configured interface addresses and subnet prefixes.

Routes installed through DHCP were identified by proto dhcp, while automatically generated connected routes were identified by proto kernel.

## 3. Route Selection

Individual routing decisions were inspected using:

```bash
ip route get 192.168.56.1
ip route get 8.8.8.8
```

Observed results:

```text
192.168.56.1 dev enp0s8 src 192.168.56.10
8.8.8.8 via 10.0.2.2 dev enp0s3 src 10.0.2.15
```

The Windows host is reachable through a directly connected subnet.

External destinations use the NAT interface and default gateway.

The ip route get command performs a routing lookup but does not independently verify destination connectivity.

## 4. Connectivity Testing

Connectivity was tested progressively:

```bash
ping -c 4 192.168.56.1
ping -c 4 10.0.2.2
ping -c 4 8.8.8.8
```

| Destination | Result |
|---|---|
| Windows host | 100% packet loss |
| NAT gateway | 0% packet loss |
| External IPv4 address | 0% packet loss |

The server successfully reached its default gateway and external IPv4 addresses.

The failed Windows ping was investigated separately.

## 5. ARP and Neighbour Discovery

```bash
ip neigh
```

Observed IPv4 neighbours:

| IP address | Interface | MAC address |
|---|---|---|
| 192.168.56.1 | enp0s8 | 0a:00:27:00:00:04 |
| 10.0.2.2 | enp0s3 | 52:54:00:12:35:00 |

The neighbour table also contained IPv6 entries.

ARP resolves IPv4 addresses to link-layer addresses on the local network.

IPv6 uses Neighbour Discovery rather than ARP.

## 6. Neighbour States

| State | Meaning |
|---|---|
| REACHABLE | Reachability recently confirmed |
| STALE | Known address without recent reachability confirmation |
| DELAY | Waiting before reachability probing |
| INCOMPLETE | Address resolution is pending |
| FAILED | Address resolution or reachability verification failed |

A stale neighbour entry does not necessarily indicate a connectivity problem.

## 7. Asymmetric ICMP Troubleshooting

Although Linux could not ping the Windows host, the existing SSH connection remained functional.

The Windows host successfully pinged Linux01:

```powershell
ping 192.168.56.10
```

Results:

- Four packets transmitted.
- Four replies received.
- Zero packet loss.

Additional evidence included a valid Windows MAC address in the Linux neighbour table.

These observations suggested that incoming ICMP traffic was being filtered on Windows.

Windows Defender Firewall was identified as a possible cause, but the specific filtering rule was not independently verified.

No firewall settings were modified because the required administrative connectivity was working.

## 8. DNS Resolution

The DNS resolver was inspected using:

```bash
systemctl status systemd-resolved --no-pager
resolvectl status
resolvectl dns
```

The service was active and running.

The configured DNS servers associated with enp0s3 included:

- 1.1.1.1
- 8.8.8.8
- fd17:625c:f037:2::3

The current DNS server was 1.1.1.1.

## 9. DNS Queries and Local Resolution

```bash
resolvectl query google.com
getent hosts google.com
cat /etc/resolv.conf
```

The DNS query returned multiple IPv4 and IPv6 addresses.

A domain name can resolve to multiple addresses to support availability, redundancy and traffic distribution.

| DNS record | Purpose |
|---|---|
| A | IPv4 address |
| AAAA | IPv6 address |
| PTR | Reverse DNS resolution |

The resolv.conf file referenced the local stub resolver:

```text
nameserver 127.0.0.53
```

Systemd-resolved can answer cached queries or communicate with upstream DNS servers when necessary.

The inspected query reported that its answer was obtained from the network.

The local resolver, upstream DNS server and default gateway perform different functions.

## 10. Network Sockets

Listening TCP and UDP sockets were inspected:

```bash
sudo ss -tulnp
```

| Option | Purpose |
|---|---|
| -t | TCP sockets |
| -u | UDP sockets |
| -l | Listening sockets |
| -n | Numeric addresses and ports |
| -p | Associated processes |
| -a | All sockets of the selected types |

Observed services:

| Service | Protocol | Port |
|---|---|---|
| SSH | TCP | 22 |
| DNS resolver | TCP and UDP | 53 |
| DHCP client | UDP | 68 |

The SSH service listened on IPv4 and IPv6 wildcard addresses.

The local DNS resolver listened on loopback addresses.

## 11. SSH Socket Activation

The SSH listening sockets were associated with sshd and systemd.

This was consistent with the socket activation configuration investigated in Lab 06.

```bash
sudo ss -ltnp | grep ':22'
```

Observed SSH listeners:

```text
0.0.0.0:22
[::]:22
```

These represent listening sockets, not separate established SSH sessions.

## 12. Established Connections

The active SSH connection was inspected:

```bash
sudo ss -tnp | grep ':22'
```

Observed connection:

```text
ESTAB 192.168.56.10:22 192.168.56.1:60542
```

| Endpoint | IP address | Port |
|---|---|---|
| Linux SSH server | 192.168.56.10 | 22 |
| Windows SSH client | 192.168.56.1 | 60542 |

The client used a dynamically allocated ephemeral port.

Multiple simultaneous TCP connections can use the same server listening port while remaining distinguishable through their endpoint addresses and ports.

## 13. Persistent Network Configuration

The Netplan configuration files were inspected:

```bash
ls -l /etc/netplan/
sudo cat /etc/netplan/50-cloud-init.yaml
sudo cat /etc/netplan/99-lab-dns.yaml
```

Both configuration files were owned by root with permissions 600.

The original configuration contained:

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

The DNS override contained:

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

The DHCP IPv4 address and gateway were retained, while DNS servers supplied through IPv4 DHCP were overridden.

## 14. Netplan Configuration Validation

```bash
sudo netplan get
```

The merged configuration confirmed:

- DHCP enabled on enp0s3.
- Manually configured IPv4 DNS servers.
- Static IPv4 addressing on enp0s8.

Relevant administration commands:

| Command | Purpose |
|---|---|
| netplan get | Inspect merged configuration |
| netplan generate | Generate backend configuration |
| netplan try | Test configuration with rollback protection |
| netplan apply | Apply configuration |

Netplan try temporarily applies a configuration and attempts rollback if the administrator does not confirm it before the timeout.

Network settings were not changed during this lab because the existing configuration was functioning correctly.

## 15. Final Practical Assessment

A simulated network connectivity support ticket was investigated.

The assessment included interface inspection, routing analysis, gateway connectivity, external connectivity, DNS resolution, SSH listener inspection and persistent configuration validation.

Final results:

| Validation | Result |
|---|---|
| Network interfaces | Operational |
| Default gateway | Reachable |
| External IPv4 connectivity | 0% packet loss |
| Hostname resolution | Successful |
| SSH listener | TCP port 22 |
| Persistent configuration | Verified |
| Remote access | Preserved |

## 16. Areas for Further Practice

- Independent recall of network inspection commands.
- Interpretation of routing and neighbour table fields.
- Socket filtering and process identification.
- DNS troubleshooting and packet encapsulation.
- Differences between Windows and Linux networking utilities.

## Conclusion

This lab established practical foundations in Linux networking and demonstrated how routing, neighbour discovery, DNS resolution and service connectivity interact.

The exercises emphasized evidence-based troubleshooting, configuration verification and preservation of remote administrative access.

**Status — Practical work and final assessment completed.**

## Navigation

- [Previous Lab - Services and Systemd](../06-services-systemd/README.md)
- [Next Lab - SSH and Remote Administration](../08-ssh-remote-administration/README.md)
- [Project Overview](../../README.md)
