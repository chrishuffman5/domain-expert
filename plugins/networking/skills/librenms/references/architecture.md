# LibreNMS Architecture Reference

## System Architecture

### Component Stack
```
[User Browser] --> [Nginx/Apache] --> [PHP 8.4+ / Laravel] --> [MySQL/MariaDB]
                                                           --> [Redis]
                                                           --> [RRDtool]  (+ optional export backends)

[Cron / Dispatcher Service] --> [Polling] --> [SNMP] --> [Devices]
               --> [Discovery] --> [SNMP/CDP/LLDP/BGP] --> [Devices]
               --> [Alerting] --> [Alert Rules] --> [Transports]
```

### Web Application
- **Framework**: PHP 8.4+ (8.5 recommended) with Laravel
- **Web server**: Nginx (recommended) or Apache with PHP-FPM
- **Authentication**: Local (mysql), LDAP, Active Directory, RADIUS, HTTP auth, SSO; OAuth/SAML through Socialite; two-factor
- **RBAC**: Roles made of permissions (built-in `admin`, `global-read`, `user`, plus custom roles); devices, device groups, ports and bills are assigned to users
- **Sessions**: Can be moved to Redis (recommended with distributed polling)

### Database
- **MariaDB or MySQL** (InnoDB); the install guide uses MariaDB and the validator floor is MariaDB 10.2.2 / MySQL 5.7.7, so run a currently supported server
- **Schema**: Normalized tables for devices, ports, sensors, storage, processors, mempools, alerts, events
- **Key tables**:
  - `devices` -- All monitored devices (hostname, IP, SNMP credentials, status)
  - `ports` -- Network interfaces with current and historical counters
  - `sensors` -- Environmental sensors (temperature, voltage, current, power)
  - `processors` -- CPU utilization per processor
  - `mempools` -- Memory pool utilization
  - `alerts` -- Active and historical alert states
  - `eventlog` -- System and device events
  - `syslog` -- Collected syslog messages

### Redis
- Required for distributed polling: coordinates nodes and locks
- Can also hold cache, sessions and queues
- Redis Sentinel is supported

## SNMP Polling

### Polling Process
1. **Scheduler** triggers polling for each device (default: every 5 minutes)
2. **SNMP bulk walk** retrieves interface counters, device metrics, sensor readings
3. **Data normalization** converts raw SNMP values to rates (bits/sec, errors/sec)
4. **Database update** writes current values to MySQL
5. **RRD write** stores time-series data for graphing (and copies to any configured export backend)
6. **Alert evaluation** checks current values against alert rules
7. **Health check** updates device availability status

### SNMP Credential Management
- v1/v2c communities and v3 users are stored as secrets (gear menu -> Secrets) and used per device
- `snmp.default_credentials` lists the secrets tried for new devices
- Rotate by updating the secret or the device
- SNMPv3 authPriv recommended for production (strongest SHA-2 and AES the device supports)

### OID Libraries
- Standard MIBs: IF-MIB (interfaces), HOST-RESOURCES-MIB (CPU/mem), ENTITY-MIB (hardware)
- Vendor MIBs: Cisco, Juniper, Arista, HP/Aruba, Dell, Fortinet, Palo Alto, etc.
- Custom OIDs: Add custom SNMP pollers via YAML device definitions

## Auto-Discovery

### Discovery Protocols

#### SNMP-Based
- Probe IP with the default SNMP credentials
- If the device responds, match its sysObjectID/sysDescr to an OS definition
- Discover interfaces, routing protocols, VLANs, sensors, hardware components

#### xDP (CDP, LLDP, FDP)
- Enabled by default (`autodiscovery.xdp`)
- Neighbors are added recursively if they are inside `nets` and answer SNMP
- Exclude by sysName/sysDescr regex, or by CDP platform

#### OSPF, OSPFv3 and BGP Peers
- Enabled by default (`autodiscovery.ospf`, `.ospfv3`, `.bgp`)

#### ARP Table Discovery
- Disabled by default (`discovery_modules.discovery-arp`)

#### SNMP Scan
- `lnms scan:network [<cidr>...]`; defaults to `nets` and honors `autodiscovery.nets-exclude`

### Device Definitions (YAML)
```yaml
# resources/definitions/os_detection/ios.yaml (abridged)
os: ios
type: network
group: cisco
text: 'Cisco IOS'
mib_dir: cisco
over:
    - { graph: device_bits, text: 'Device Traffic' }
    - { graph: device_processor, text: 'CPU Usage' }
    - { graph: device_mempool, text: 'Memory Usage' }
discovery:
    - sysDescr:
        - 'Cisco IOS Software'
      sysDescr_except:
        - 'IOS-XE'
```

## Alert Engine

### Rule Evaluation
- Alert rules are conditions on database fields and macros, built in the web UI (an SQL override is available)
- Evaluated after each polling cycle for each device/component matching the rule scope
- States include OK, alert and acknowledged; alerts recover automatically when the condition clears

### Rule Syntax
```text
-- Basic threshold
ports.ifOperStatus = "down" AND ports.ifAdminStatus = "up"

-- Numeric comparison
processors.processor_usage > 90

-- String matching
devices.sysDescr LIKE "%IOS XE%"

-- Multiple conditions
ports.ifInErrors_rate > 100 AND ports.ifOutErrors_rate > 100

-- Aggregate
ports.ifInOctets_rate > 1000000000  -- > 1 Gbps inbound
```

### Alert Lifecycle
1. **Trigger**: Rule condition becomes true
2. **Notification**: Alert transports fire (email, Slack, webhook, etc.)
3. **Active**: Alert remains active until condition clears or is acknowledged
4. **Acknowledge**: Admin marks alert as acknowledged (stops repeated notifications)
5. **Clear**: Condition returns to normal; alert auto-closes
6. **Recovery notification**: Optional notification on alert clear

### Transport Configuration
Each transport type has specific configuration requirements:

#### Slack
```
Webhook URL: https://hooks.slack.com/services/T.../B.../xxx
Channel: #network-alerts
Bot name: LibreNMS
```

#### PagerDuty
```
Configured from the PagerDuty transport in the web UI (see the transport's documentation page)
```

#### Generic Webhook
```
URL: https://automation.example.com/librenms-alert
Method: POST
Headers: Content-Type: application/json, Authorization: Bearer xxx
Body template: JSON with alert variables
```

## Oxidized Integration

### Architecture
```
[LibreNMS] --API--> [Oxidized] --SSH/Telnet--> [Network Devices]
                         |
                    [Git Repository]
                         |
                    [Config History]
```

### LibreNMS -> Oxidized Data Flow
1. Oxidized queries LibreNMS API: `GET /api/v0/oxidized`
2. LibreNMS returns the device list (hostname, OS model, group, optional overrides); it does not supply login credentials
3. LibreNMS maps its OS names to Oxidized model names where they differ
4. Oxidized connects to each device with its own credentials and retrieves the config
5. Config committed to Git (one file per device)
6. On config change: diff generated, optionally alert

### Config Display in LibreNMS
- The device Configs tab shows the current config, history and diffs (`oxidized.enabled`, `oxidized.url`, `oxidized.features.versioning`)
- Config search across devices requires oxidized-web 0.8.0 or newer
- `oxidized.reload_nodes` reloads Oxidized's node list when a device is added

### Oxidized Model Support
Oxidized models include:
- Cisco IOS, IOS XE, NX-OS, ASA
- Juniper Junos
- Arista EOS
- Palo Alto PAN-OS
- Fortinet FortiOS
- HP/Aruba OS
- Dell OS10, FTOS
- MikroTik RouterOS
- Linux (generic)
- Many more

## Distributed Polling

### Architecture
Multiple poller nodes share one database, one RRDCached and one Redis:

```
[Poller 1]  ----+
[Poller 2]  ----|----> [MySQL/MariaDB] [Redis] [RRDCached] <---- [Web Server]
[Poller 3]  ----+                                  |
                                             [RRD files]
```

Each node runs the Dispatcher Service; it replaces the cron entries.

### Device Assignment
- Devices belong to a poller group (default 0); each node serves one or more groups
- Set the default group for new devices with `default_poller_group`
- Give every node a unique `NODE_ID` in `.env` and the same `APP_KEY` (it encrypts stored secrets)

### rrdcached
- Caching daemon that batches RRD writes to cut disk I/O
- Required for distributed polling; run one active instance, with a standby for HA
- rrdtool/rrdcached 1.5.5+ allows creating and tuning RRDs over the daemon
- Point LibreNMS at it with `lnms config:set rrdcached "<host>:42217"` or a local socket

### Storage
- Pollers reach RRD data through RRDCached; an HA pair needs shared storage (for example NFS or GlusterFS)
- InfluxDB export does not remove the RRD requirement

## REST API

### Design
- RESTful endpoints under `/api/v0/`
- JSON response format
- Authentication: `Authorization: Bearer <token>` or `X-Auth-Token`, per-user tokens with optional expiry

### Device Management
```
GET    /api/v0/devices                    # List all devices
GET    /api/v0/devices/{hostname}         # Get device details
POST   /api/v0/devices                    # Add device
PATCH  /api/v0/devices/{hostname}         # Update device
DELETE /api/v0/devices/{hostname}         # Delete device
GET    /api/v0/devices/{hostname}/ports   # List device ports
GET    /api/v0/devices/{hostname}/health  # Available health graphs
```

### Alert Management
```
GET    /api/v0/alerts                     # List all alerts
GET    /api/v0/alerts/{id}               # Get alert details
PUT    /api/v0/alerts/{id}               # Acknowledge alert
GET    /api/v0/rules                     # List alert rules
POST   /api/v0/rules                     # Create alert rule
PUT    /api/v0/rules                     # Edit alert rule
DELETE /api/v0/rules/{id}                # Delete alert rule
```

### Graph and Data Retrieval
```
GET    /api/v0/devices/{hostname}/graphs          # List available graphs
GET    /api/v0/devices/{hostname}/{type}          # Device graph image, e.g. device_bits
GET    /api/v0/devices/{hostname}/ports/{ifname}/port_bits  # Port traffic graph
GET    /api/v0/resources/sensors          # All sensor readings
```

## Performance Tuning

### Database Optimization
- InnoDB buffer pool: Set to 50-70% of available RAM on database server
- Enable slow query log; optimize queries taking >1 second
- Regular table maintenance: `OPTIMIZE TABLE ports, devices, eventlog`
- Event log and syslog purge: configure retention to prevent unbounded growth

### Polling Performance
- **rrdcached**: Enable to reduce disk I/O
- **Polling threads**: `poller-wrapper.py` defaults to 16 (about 2 per core is a starting point); with the Dispatcher Service tune `service_poller_workers` and `service_discovery_workers`
- **Fast ping**: `ping.php`, or `schedule_type.ping dispatcher` with `service_ping_frequency 60`, detects down devices faster than the 5-minute poll
- **Poller modules**: Disable unused modules per device group (e.g., disable wireless polling for non-wireless devices)

### SNMP Performance
- Use SNMP v2c or v3 GET-BULK (more efficient than v1 GET-NEXT)
- Increase SNMP timeout for slow WAN links
- Reduce polling interval for non-critical devices (5 min -> 10 min)
- Use 64-bit counters (ifXTable) for high-speed interfaces

## Deployment Options

### Bare Metal / VM
- Install guide covers Ubuntu 24.04 and 26.04, Debian 12 and 13, and RHEL derivatives
- PHP 8.4 minimum

### Docker
- Official Docker image: `librenms/librenms`
- Docker Compose for full stack (LibreNMS + MariaDB + Redis + rrdcached)
- Suitable for single-server and small deployments

### Community Support
- GitHub: https://github.com/librenms/librenms
- Discord: Active community support channel
- Documentation: https://docs.librenms.org
- Community-maintained project
