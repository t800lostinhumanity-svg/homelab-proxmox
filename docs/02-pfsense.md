# 2. pfSense: VLANs, routing and firewall rules

## Goal
pfSense is the only door between the VLANs and towards the Internet. Everything is denied unless a rule allows it.

## VLAN interfaces
1. **Interfaces → Assignments → VLANs → Add**: parent interface = the LAN card (trunk), tags 10, 20 and 30.
2. **Interfaces → Assignments**: add the three VLAN interfaces, name them `SERVERS`, `USERS`, `MGMT` and enable them.
3. Give each one a static address that acts as the gateway: `10.0.10.1/24`, `10.0.20.1/24`, `10.0.30.1/24`.

## DHCP
The domain controller serves DHCP for every VLAN. On pfSense:
**Services → DHCP Relay**: enable it on `USERS` (and other client VLANs) and point it to the DC (`10.0.10.10`).
DHCP Relay only works when the pfSense DHCP server is disabled on those interfaces.

## Firewall rules (principle: least privilege)

| Interface | Allowed | Blocked |
|---|---|---|
| USERS | DNS, Kerberos, LDAP, SMB to the DC · HTTP/HTTPS to the Internet | Everything to MGMT |
| SERVERS | Updates to the Internet · replies to clients | Starting connections to USERS |
| MGMT | Admin access to everything (Proxmox, pfSense, DC) · Zabbix polling (TCP 10050) | — |

Tip: create **aliases** (groups of IPs or ports) so the rules stay readable.

## Checks
- `nslookup` from the client resolves through the DC.
- The client cannot reach `10.0.30.0/24`.
- **Status → System Logs → Firewall** shows the blocked attempts.
