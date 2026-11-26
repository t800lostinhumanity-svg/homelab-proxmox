# Homelab Proxmox — Active Directory, pfSense & Zabbix across 3 VLANs

A small enterprise network rebuilt at home on a single Proxmox VE host, as part of my **TSSR** training (Systems & Network Technician, AFPA Corte, France).

The goal: practise the job end to end — **segment** the network, **centralise** identities, **filter** traffic and **monitor** everything.

> 🇫🇷 Version française plus bas.

---

## Architecture

```mermaid
flowchart TB
    NET((Internet)) --- WAN
    subgraph PVE[Proxmox VE host]
        WAN[pfSense<br/>firewall / router]
        WAN --- V10
        WAN --- V20
        WAN --- V30
        subgraph V10[VLAN 10 · Servers]
            DC[Windows Server 2022<br/>AD DS · DNS · DHCP]
        end
        subgraph V20[VLAN 20 · Users]
            CL[Windows client<br/>domain-joined]
        end
        subgraph V30[VLAN 30 · Management]
            ZBX[Debian<br/>Zabbix server]
        end
    end
```

| VLAN | Role | Example subnet | Main machines |
|---|---|---|---|
| 10 | Servers | 10.0.10.0/24 | Domain controller (AD DS, DNS, DHCP) |
| 20 | Users | 10.0.20.0/24 | Domain-joined Windows clients |
| 30 | Management | 10.0.30.0/24 | Zabbix server, admin access |

*Subnets shown are the lab's addressing plan; adapt them to your own network.*

## What's inside

| Component | What it does in the lab |
|---|---|
| **Proxmox VE** | Hypervisor hosting every VM, with a VLAN-aware bridge |
| **pfSense** | Inter-VLAN routing, firewall rules (default deny between VLANs), DHCP relay, NAT to the Internet |
| **Windows Server 2022** | Active Directory domain, DNS, DHCP scopes for each VLAN, GPOs |
| **Zabbix** (Debian) | Monitoring of the domain controller, pfSense and clients through Zabbix agents and SNMP |
| **PowerShell** | Bulk creation of AD users from a CSV file — see [`scripts/`](scripts/) |

## Security choices

- **Default deny between VLANs**: users only reach the services they need (DNS, AD, file shares), never the management VLAN.
- **Management isolated** in its own VLAN: only the admin workstation can reach Proxmox, pfSense and Zabbix.
- **Least privilege** in AD: users created in dedicated OUs, groups by department, no daily use of the domain admin account.
- **Monitoring and alerts**: Zabbix raises an alert when a host goes down or a disk fills up.

## Repository layout

```
docs/      step-by-step notes for each part of the build
scripts/   PowerShell automation
data/      sample CSV used by the scripts (fake users)
```

## Step-by-step docs

1. [Proxmox and the VLAN-aware bridge](docs/01-proxmox.md)
2. [pfSense: VLANs, routing and firewall rules](docs/02-pfsense.md)
3. [Active Directory, DNS and DHCP](docs/03-active-directory.md)
4. [Zabbix monitoring](docs/04-zabbix.md)

## What I learned

- Designing an addressing plan *before* building saves hours of debugging.
- Most "network is down" problems in the lab were DNS or a missing firewall rule.
- Automating user creation removes typos and makes the result repeatable.

## Next steps

- [ ] Add an OPNsense variant and compare it with pfSense
- [ ] Back up the VMs with Proxmox Backup Server (3-2-1 rule)
- [ ] Centralise logs and add basic intrusion detection
- [x] Analyse firewall and SSH logs with AI, privacy first: see [log-sentinel](https://github.com/t800lostinhumanity-svg/log-sentinel)
- [ ] Use AI to analyse Zabbix alerts

---

## 🇫🇷 En bref

Maquette d'un petit réseau d'entreprise sur un hôte Proxmox VE, réalisée pendant ma formation **TSSR** à l'AFPA de Corte : segmentation en 3 VLAN, routage et filtrage avec pfSense, Active Directory (DNS, DHCP, GPO) sous Windows Server 2022, supervision Zabbix et création d'utilisateurs AD automatisée en PowerShell.

**Auteur :** Antoine Ricci · [LinkedIn](https://www.linkedin.com/in/antoine-ricci-389471452/)
