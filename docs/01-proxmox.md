# 1. Proxmox and the VLAN-aware bridge

## Goal
One physical host, several isolated networks. Every VM plugs into the same Linux bridge; the VLAN tag decides which network it lands in.

## Steps
1. Install Proxmox VE on the host and reach the web UI on `https://<host-ip>:8006`.
2. **System → Network → vmbr0 → Edit**: tick **VLAN aware** and apply the configuration.
3. Create the VMs:

| VM | OS | Network card on vmbr0 |
|---|---|---|
| pfSense | pfSense CE | **no tag** (it receives every VLAN as a trunk) + a second card for the WAN |
| DC01 | Windows Server 2022 | VLAN tag **10** |
| CLIENT01 | Windows 10/11 | VLAN tag **20** |
| ZABBIX01 | Debian | VLAN tag **30** |

4. Use **VirtIO** disks and network cards for performance (install the VirtIO drivers on Windows).
5. Take a **snapshot** of each VM once it is installed and working, before every big change.

## Checks
- Each VM only gets an address from its own VLAN.
- Without firewall rules, a client in VLAN 20 cannot ping VLAN 30: isolation works.
