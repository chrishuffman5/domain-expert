#!/usr/bin/env python3
"""Inventory ingress-nginx Ingresses for a Gateway API migration. Read-only.

Classifies annotations by migration effort and reports hosts that one Ingress
puts into regex mode for every path. Prints annotation names, never values.

  audit_ingress_nginx.py                      all namespaces, class "nginx"
  audit_ingress_nginx.py -n shop --ingress-class internal-nginx
  kubectl get ingress -A -o json | audit_ingress_nginx.py --file -

A regex host is found only if every Ingress for it is in scope, so prefer
all namespaces. Exit codes: 0 nothing found, 1 findings, 2 read error.
"""
import argparse
import json
import subprocess
import sys
from collections import defaultdict

PREFIX = "nginx.ingress.kubernetes.io/"
CONVERTS = {
    "canary", "canary-by-header", "canary-by-header-value", "canary-weight", "canary-weight-total",
    "app-root", "permanent-redirect", "permanent-redirect-code", "temporal-redirect",
    "temporal-redirect-code", "ssl-redirect", "upstream-vhost", "connection-proxy-header",
    "x-forwarded-prefix", "from-to-www-redirect", "ssl-passthrough",
}
REVIEW = {
    "rewrite-target": "capture groups do not convert; forces regex on the host",
    "use-regex": "case-insensitive prefix match for the whole host",
    "proxy-connect-timeout": "TCP-level; Gateway timeouts cover the request",
    "proxy-send-timeout": "TCP-level; Gateway timeouts cover the request",
    "proxy-read-timeout": "TCP-level; Gateway timeouts cover the request",
    "proxy-body-size": "needs an implementation policy",
    "client-body-buffer-size": "needs an implementation policy",
    "backend-protocol": "GRPCRoute and/or BackendTLSPolicy; FCGI unsupported",
    "whitelist-source-range": "SECURITY: confirm a rule was generated",
    "denylist-source-range": "SECURITY: confirm a rule was generated",
    "enable-cors": "defaults are origin * with credentials; tighten",
    "proxy-ssl-verify": "converts only with secret, name and server-name set",
    "proxy-ssl-secret": "converts only with verify, name and server-name set",
    "proxy-ssl-name": "converts only with verify, secret and server-name set",
    "proxy-ssl-server-name": "converts only with verify, secret and name set",
}
SECURITY = ("auth-", "modsecurity", "enable-modsecurity", "limit-", "satisfy")


def fail(message):
    print(message, file=sys.stderr)
    return 2


def load(args):
    try:
        if args.file == "-":
            data = json.load(sys.stdin)
        elif args.file:
            with open(args.file, encoding="utf-8") as handle:
                data = json.load(handle)
        else:
            scope = ["-n", args.namespace] if args.namespace else ["-A"]
            proc = subprocess.run(["kubectl", "get", "ingresses.networking.k8s.io", *scope, "-o", "json"],
                                  capture_output=True, text=True, timeout=120)
            if proc.returncode:
                sys.exit(fail(proc.stderr.strip() or "kubectl failed"))
            data = json.loads(proc.stdout)
    except (OSError, ValueError, subprocess.TimeoutExpired) as exc:
        sys.exit(fail(f"cannot read Ingresses: {exc}"))
    return [i for i in data.get("items", [data]) if i.get("kind") == "Ingress"]


def classify(name):
    if name in CONVERTS:
        return None
    if name in REVIEW:
        return "review", REVIEW[name]
    if name.startswith("cors-"):
        return "review", "CORS filter"
    if name.startswith(SECURITY):
        return "MANUAL", "SECURITY: no conversion; do not cut over without an equivalent"
    return "MANUAL", "no conversion listed"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("-n", "--namespace")
    parser.add_argument("--ingress-class", default="nginx")
    parser.add_argument("--file", help="saved kubectl JSON, or - for stdin")
    args = parser.parse_args()

    findings = checked = 0
    unclassed = []
    regex_by = defaultdict(list)
    paths = defaultdict(list)
    for item in load(args):
        meta, spec = item["metadata"], item.get("spec", {})
        notes = meta.get("annotations") or {}
        label = f"{meta.get('namespace', 'default')}/{meta['name']}"
        if args.namespace and meta.get("namespace") != args.namespace:
            continue
        cls = spec.get("ingressClassName") or notes.get("kubernetes.io/ingress.class")
        if cls is None:
            unclassed.append(label)
        elif cls != args.ingress_class:
            continue
        checked += 1
        nginx = {k.removeprefix(PREFIX): v for k, v in notes.items() if k.startswith(PREFIX)}
        lines = []
        for name in sorted(nginx):
            if result := classify(name):
                lines.append(f"    {result[0]:<7} {name}: {result[1]}")
        if spec.get("defaultBackend"):
            lines.append("    review  spec.defaultBackend: add an explicit / rule")
        if spec.get("tls") and nginx.get("ssl-redirect") != "false":
            lines.append("    review  spec.tls: add the HTTP to HTTPS redirect route")
        if lines:
            print(label, *lines, sep="\n")
            findings += len(lines)
        regex = nginx.get("use-regex") == "true" or "rewrite-target" in nginx
        for rule in spec.get("rules") or []:
            host = rule.get("host", "*")
            if regex and label not in regex_by[host]:
                regex_by[host].append(label)
            for path in (rule.get("http") or {}).get("paths") or []:
                paths[host].append((path.get("path", "/"), path.get("pathType", ""), label))

    for host in sorted(paths):
        causes = regex_by.get(host)
        if causes:
            print(f"\nhost {host}: every path is a case-insensitive prefix regex (set by {', '.join(causes)})")
            for path, kind, label in paths[host]:
                print(f"    {kind} {path}  ({label})")
            findings += 1
            continue
        for path, kind, label in paths[host]:
            if kind in {"Exact", "Prefix"} and path != "/" and path.endswith("/"):
                print(f"\nhost {host}: {path[:-1]} may rely on an implicit 301 to {path}  ({label})")
                findings += 1
    if unclassed:
        print(f"\nno class set, included in case ingress-nginx serves them: {', '.join(unclassed)}")
    print(f"\n{checked} Ingresses checked, {findings} findings")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
