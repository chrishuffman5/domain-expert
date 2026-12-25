#!/usr/bin/env python3
"""Read-only check of local LLM inference servers (Ollama, vLLM, llama-server).

Reports which known ports answer on loopback, which endpoints respond without
credentials, whether each port is also reachable on a non-loopback address of
this machine, what `ollama ps` says, and GPU memory from nvidia-smi.

Sends only GET requests without credentials, to this machine. Runs no
inference, loads no model and changes nothing. Python 3.13+, stdlib only.

Usage:  python check_local_inference.py [--port N ...] [--json]
Exit:   0 no warnings, 1 warnings found.
"""

import argparse
import http.client
import json
import shutil
import socket
import subprocess
import sys

DEFAULT_PORTS = {
    11434: "Ollama default",
    8000: "vLLM default",
    9931: "llama-server default",
    8080: "llama-server Docker examples",
}
PATHS = ("/v1/models", "/health", "/metrics", "/slots", "/version", "/load")
TIMEOUT = 3


def tcp_open(host, port):
    try:
        with socket.create_connection((host, port), timeout=TIMEOUT):
            return True
    except OSError:
        return False


def get_status(port, path):
    """HTTP status for an unauthenticated GET, or None if it is not plain HTTP."""
    conn = http.client.HTTPConnection("127.0.0.1", port, timeout=TIMEOUT)
    try:
        conn.request("GET", path)
        return conn.getresponse().status
    except (OSError, http.client.HTTPException):
        return None
    finally:
        conn.close()


def own_addresses():
    """Best-effort list of this machine's non-loopback addresses."""
    found = set()
    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, type=socket.SOCK_STREAM):
            found.add(info[4][0])
    except OSError:
        pass
    # connect() on UDP picks a source address without sending a packet
    # (192.0.2.1 is a reserved documentation address).
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(("192.0.2.1", 9))
            found.add(s.getsockname()[0])
    except OSError:
        pass
    return sorted(a for a in found if not a.startswith("127.") and a not in ("::1", "0.0.0.0"))


def run(cmd):
    if not shutil.which(cmd[0]):
        return None
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=20, check=False)
    except (OSError, subprocess.TimeoutExpired):
        return None
    return p.stdout.strip() if p.returncode == 0 else None


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", type=int, action="append", help="check this port instead of the defaults; repeatable")
    ap.add_argument("--json", action="store_true", help="print JSON")
    args = ap.parse_args()

    ports = args.port or list(DEFAULT_PORTS)
    addresses = own_addresses()
    servers, warnings = [], []

    for port in ports:
        on_loopback = tcp_open("127.0.0.1", port)
        reachable = [a for a in addresses if tcp_open(a, port)]
        if not on_loopback and not reachable:
            continue
        status = {p: get_status(port, p) for p in PATHS} if on_loopback else {}
        servers.append({
            "port": port,
            "hint": DEFAULT_PORTS.get(port, "user supplied"),
            "loopback": on_loopback,
            "non_loopback": reachable,
            "unauthenticated_status": status,
        })
        if reachable:
            warnings.append(f"port {port} also answers on {', '.join(reachable)}: other machines may reach it")
            if status.get("/v1/models") == 200:
                warnings.append(f"port {port} serves /v1/models without a key and is not limited to loopback")
        if status.get("/slots") == 200:
            warnings.append(f"port {port} answers /slots without a key; llama-server: add --no-slots")

    ps = run(["ollama", "ps"]) if 11434 in ports and tcp_open("127.0.0.1", 11434) else None
    if ps and any("CPU" in line for line in ps.splitlines()[1:]):
        warnings.append("ollama ps shows a model partly or fully on CPU: reduce context, parallelism or quant size")

    gpu = run(["nvidia-smi", "--query-gpu=name,memory.total,memory.used,driver_version", "--format=csv,noheader"])

    if args.json:
        print(json.dumps({"servers": servers, "ollama_ps": ps, "gpu": gpu, "warnings": warnings}, indent=2))
        return 1 if warnings else 0

    if not servers:
        print(f"No listener found on ports {', '.join(map(str, ports))}.")
    for s in servers:
        print(f"Port {s['port']} ({s['hint']})")
        print(f"  loopback: {'yes' if s['loopback'] else 'no'}; "
              f"non-loopback: {', '.join(s['non_loopback']) or 'none found'}")
        for path, code in s["unauthenticated_status"].items():
            print(f"  GET {path:<11} {code if code is not None else 'no plain-HTTP answer (TLS?)'}")
    print("\nollama ps:\n" + ps if ps else "\nollama ps: not available")
    print("\nGPU (name, total, used, driver):\n" + gpu if gpu else "\nGPU: nvidia-smi not available")
    print("\nWarnings:")
    for w in warnings or ["none"]:
        print(f"  - {w}")
    print("\nAn open port here is a hint, not proof: a firewall may still block other machines. Test from one.")
    return 1 if warnings else 0


if __name__ == "__main__":
    sys.exit(main())
