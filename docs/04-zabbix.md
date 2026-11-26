# 4. Zabbix monitoring

## Goal
Know a problem exists before a user calls.

## Server
1. Debian VM in VLAN 30 (management).
2. Install Zabbix server, frontend and agent by following the official Zabbix download page for your Debian and Zabbix versions (database: MariaDB or PostgreSQL).
3. Open the web UI and change the default `Admin` password straight away.

## Agents
- **Windows (DC01, CLIENT01)**: install Zabbix Agent 2 with `Server=` and `ServerActive=` set to the Zabbix server IP.
- **pfSense**: enable SNMP (or install the Zabbix agent package) and allow only the Zabbix server to query it.
- Firewall: allow **TCP 10050** from the Zabbix server to the monitored hosts, nothing else.

## Hosts and templates
| Host | Template |
|---|---|
| DC01 | Windows by Zabbix agent active + Active Directory checks |
| CLIENT01 | Windows by Zabbix agent active |
| pfSense | pfSense by SNMP |

## Alerts worth having
- Host unreachable for more than 3 minutes
- Disk over 85 %
- AD / DNS service stopped on DC01

## Checks
- Stop the DNS service on DC01: the alert appears in Zabbix, then disappears once the service restarts.
