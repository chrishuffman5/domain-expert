# HAProxy Architecture Reference

## Core Design

HAProxy is a high-performance, event-driven TCP/HTTP load balancer designed for maximum reliability and throughput.

### Single-Process Model
- One worker process serves traffic; in master-worker mode (`-W`/`-Ws`) a master process supervises it and handles reloads
- Multi-threaded: `nbthread` directive scales across CPU cores
- Threads share a single process address space with fine-grained locking
- No inter-process communication overhead (vs multi-process models)

### Event-Driven I/O
- Uses epoll (Linux) / kqueue (BSD) for non-blocking I/O
- Single event loop per thread; each thread handles its share of connections
- No file I/O in the data path: all logging is asynchronous (syslog over UDP/TCP or local socket)
- This design principle ensures predictable latency even under heavy load

### Memory Architecture
- Pre-allocates buffers at startup based on `tune.bufsize` and `maxconn`
- Size memory from `maxconn` and `tune.bufsize` (each connection uses buffers, plus more for TLS)
- Buffer pool eliminates runtime allocation overhead
- Stick tables use dedicated memory with configurable size limits

## Frontend / Backend Model

### Frontend (Listener)

A frontend defines how HAProxy accepts incoming connections:
- **bind**: IP address, port, SSL parameters
- **ACLs**: Named conditions for routing decisions
- **use_backend**: Conditional backend selection based on ACLs
- **default_backend**: Fallback when no ACL matches
- **http-request**: Request manipulation rules (headers, redirect, deny)

```
Client -> [bind *:443 ssl] -> [ACL evaluation] -> [use_backend] -> Backend
```

Multiple frontends can coexist, each listening on different ports or IPs.

### Backend (Server Pool)

A backend defines a group of servers and how traffic is distributed:
- **balance**: Load balancing algorithm
- **server**: Individual backend server with health check and weight
- **option httpchk**: HTTP-based health checking
- **stick-table**: Session tracking and rate limiting
- **cookie**: Session persistence via cookie

```
Frontend -> Backend -> [balance algorithm] -> [health check filter] -> Server
```

### Listen (Combined)

The `listen` section combines frontend and backend:
- Simpler configuration for straightforward deployments
- Same capabilities as separate frontend/backend
- Commonly used for the stats page

## ACL System Internals

### ACL Processing

ACLs are evaluated in order within `use_backend` directives:

```
frontend http_front
    acl is_api path_beg /api/         # ACL 1
    acl is_admin path_beg /admin/     # ACL 2
    acl is_internal src 10.0.0.0/8    # ACL 3
    
    use_backend api_backend if is_api           # Rule 1 (checked first)
    use_backend admin_backend if is_admin is_internal  # Rule 2
    default_backend web_backend                 # Rule 3 (fallback)
```

Evaluation:
1. Check Rule 1: is_api? If yes -> api_backend. Stop.
2. Check Rule 2: is_admin AND is_internal? If yes -> admin_backend. Stop.
3. No rule matched -> default_backend -> web_backend.

### ACL Fetch Methods

HAProxy provides extensive fetch methods for ACL conditions:

**Layer 3/4 fetches**:
- `src`: Client source IP
- `dst`: Destination IP
- `src_port`, `dst_port`: Port numbers
- `ssl_fc`: Boolean, true if SSL/TLS connection

**Layer 7 fetches (HTTP mode only)**:
- `path`, `path_beg`, `path_end`, `path_reg`: URL path
- `url_param(name)`: URL query parameter
- `hdr(name)`, `hdr_beg()`, `hdr_sub()`, `hdr_reg()`: HTTP headers
- `method`: HTTP method (GET, POST, etc.)
- `req.body`: Request body content
- `cookie(name)`: Cookie value

**Sample fetches (stick table)**:
- `sc_http_req_rate(0)`: HTTP request rate for tracked source
- `sc_conn_cur(0)`: Current connections for tracked source
- `sc_http_err_rate(0)`: HTTP error rate for tracked source
- `sc_gpc0_rate(0)`: General purpose counter rate

## Stick Table Architecture

### How Stick Tables Work

Stick tables are in-memory hash tables storing per-key data:

```
Key (e.g., client IP) -> Data Stores (conn_cur, http_req_rate, gpc0, ...)
                       -> Expiration timer
                       -> Sticky server assignment (optional)
```

### Data Types

| Type | Description | Use Case |
|---|---|---|
| `conn_cur` | Current concurrent connections | Connection limiting |
| `conn_rate(period)` | Connection rate | Connection rate limiting |
| `http_req_rate(period)` | HTTP request rate | Request rate limiting |
| `http_err_rate(period)` | HTTP error rate | Error detection |
| `bytes_in_rate(period)` | Incoming bandwidth rate | Bandwidth limiting |
| `bytes_out_rate(period)` | Outgoing bandwidth rate | Bandwidth monitoring |
| `gpc0`, `gpc1` | General purpose counters | Custom counters (failed logins, etc.) |
| `gpt0` | General purpose tag | Marking (blocklist, whitelist) |
| `server_id` | Server assignment | Session persistence |

### Key Types

| Type | Description | Size |
|---|---|---|
| `ip` | IPv4 address | 4 bytes |
| `ipv6` | IPv6 address | 16 bytes |
| `integer` | 32-bit integer | 4 bytes |
| `string len N` | String up to N bytes | Variable |
| `binary len N` | Binary data up to N bytes | Variable |

### Stick Table Peer Synchronization

Stick tables can be synchronized between HAProxy instances:
```haproxy
peers HAPROXY_PEERS
    peer haproxy1 192.168.1.10:10000
    peer haproxy2 192.168.1.11:10000

backend app_backend
    stick-table type ip size 100k expire 10m store http_req_rate(1m) peers HAPROXY_PEERS
```

**HAProxy 3.0**: Keys are split across multiple shards with separate locks to reduce contention.

**HAProxy 3.2**: A single dedicated thread updates the peer-sync tree; the vendor measured 5-8 million updates/second (up from 500k-1M) on a 128-thread server.

## Runtime API Architecture

### How the Runtime API Works

The runtime API operates through a Unix domain socket:
```
haproxy process <-> Unix socket <-> socat/haproxy-cli client
```

- All commands are text-based (line-oriented protocol)
- Commands are processed synchronously (blocking until complete)
- Changes modify the running process state but do NOT update haproxy.cfg
- After a reload, runtime API changes are lost (config file is authoritative)

### Command Categories

**Information commands** (read-only):
- `show info`: Process-level information
- `show stat`: Per-frontend/backend/server statistics
- `show backend`: List all backends
- `show servers state`: Server states and health
- `show table`: Stick table contents
- `show errors`: Recent error details

**Management commands** (state-changing):
- `disable server`: Put the server in maintenance (checks stop); use `set server ... state drain` to drain
- `enable server`: Resume traffic
- `set weight`: Change server weight dynamically
- `set maxconn server`: Change server connection limit
- `clear table`: Remove all stick table entries
- `clear counters`: Reset statistics counters

**3.2 enhancements**:
- `show events -0`: NUL-delimited events, allowing multi-line messages
- `set table`, `clear table` and `show table` accept array syntax such as `data.gpt[1]`

### Socket Configuration
```haproxy
global
    stats socket /run/haproxy/admin.sock mode 660 level admin expose-fd listeners
    stats socket ipv4@127.0.0.1:9999 level operator
    stats timeout 30s
```

**Access levels**:
- `user`: Read-only statistics
- `operator` (default): Read all data; only non-sensitive changes such as clearing max counters
- `admin`: Everything, including enable/disable server, weights and tables

**`expose-fd listeners`**: Lets a new process fetch the listener file descriptors (`-x <socket>`). Not needed in master-worker mode.

## Multi-Threading Architecture

### Thread Model (HAProxy 2.x+)

```haproxy
global
    nbthread 4    # 4 threads
```

- All threads share the same process address space
- Each thread runs its own event loop
- Connections are distributed across threads via accept queue
- Shared data (stick tables, DNS cache) uses fine-grained locking

### Thread-Local vs Shared State

**Thread-local** (no contention):
- Connection handling
- Buffer management
- Most per-connection state

**Shared** (requires locking):
- Stick tables (sharded locks in 3.0+)
- Server health state
- Statistics counters
- DNS resolver cache
- Peers synchronization

### Thread Scaling

Practical thread count guidelines:
- Start with `nbthread` equal to CPU core count
- Monitor per-thread activity with `show activity`
- For SSL-heavy workloads, threads scale nearly linearly up to ~16 cores
- Beyond 16 cores, stick table locking becomes the bottleneck (improved in 3.0/3.2)

## Zero-Downtime Reload Architecture

### How Reload Works

```
1. systemctl reload haproxy signals the master process (master-worker mode)
2. A new worker starts with the new configuration
3. Listener sockets are passed over internally (without a master: expose-fd listeners + -x)
4. Old worker stops accepting new connections
5. Old worker drains existing connections
6. Old worker exits after all connections complete (or hard-stop-after timeout)
```

**Outside master-worker mode**: without `expose-fd listeners` and `-x`, a reload leaves a brief window where connections can be reset. The `master-worker` global keyword was removed in 3.5; use `-W` or `-Ws`.

### hard-stop-after

```haproxy
global
    hard-stop-after 30s    # Force-kill old process after 30 seconds
```

If the old process has long-lived connections (WebSocket, streaming), they would keep the old process alive indefinitely. `hard-stop-after` sets a maximum drain time.

## Logging Architecture

### No File I/O in Data Path

HAProxy's logging is deliberately asynchronous and avoids file writes in the traffic processing path:
- All logs sent via syslog protocol (UDP to local syslogd, or TCP to remote)
- No `fwrite()`, `fprintf()`, or similar blocking calls during request processing
- This guarantees consistent latency even when the log destination is slow

### Log Format

```haproxy
defaults
    option httplog          # Detailed HTTP log format
    option dontlognull      # Don't log health check probes
    log /dev/log local0     # Syslog destination
```

**HTTP log format includes**: timestamp, frontend, backend, server, response time (Tq/Tw/Tc/Tr/Tt), status code, bytes, termination flags, session/backend/server connection counts.

### Termination Flags

HAProxy's termination flags in logs indicate how and why a connection ended:
- `--`: Normal completion
- `CD`: Client aborted during data transfer
- `SD`: Server connection died with an error during data transfer
- `sH`: Server timeout before response headers
- `cD`: Client timeout during data transfer
- `SC`: Server (or equipment in between) explicitly refused the connection
- `PH`: Proxy blocked an invalid server response

These flags are invaluable for diagnosing connection issues.
