#!/usr/bin/env python3
"""List unhealthy Gateway API status conditions with a likely fix. Read-only.

  gateway_status.py                 all namespaces, current kubectl context
  gateway_status.py -n shop         one namespace (plus GatewayClasses)
  kubectl get gateway,httproute -A -o json | gateway_status.py --file -

Exit codes: 0 healthy, 1 findings, 2 could not read the cluster or file.
"""
import argparse
import json
import subprocess
import sys

GROUP = "gateway.networking.k8s.io"
WANT_TRUE = {"Accepted", "Programmed", "ResolvedRefs", "SupportedVersion"}
WANT_FALSE = {"Conflicted", "PartiallyInvalid", "OverlappingTLSConfig",
              "InsecureFrontendValidationMode"}
HINTS = {
    "NotAllowedByListeners": "listener allowedRoutes excludes this namespace or kind (not a ReferenceGrant issue)",
    "NoMatchingListenerHostname": "route and listener hostnames do not intersect",
    "NoMatchingParent": "parentRef sectionName or port matches no listener",
    "UnsupportedValue": "check GatewayClass status.supportedFeatures",
    "IncompatibleFilters": "split conflicting filters into separate rules",
    "RefNotPermitted": "add a ReferenceGrant in the target's namespace",
    "BackendNotFound": "check the backend name and namespace",
    "InvalidKind": "referenced kind is not supported here",
    "UnsupportedProtocol": "check the Service appProtocol or listener protocol",
    "InvalidCertificateRef": "Secret must exist and be type kubernetes.io/tls",
    "NoValidCACertificate": "CA reference is unusable or in another namespace",
    "InvalidCACertificateRef": "CA reference is unusable or in another namespace",
    "HostnameConflict": "two listeners share protocol, port and hostname",
    "ProtocolConflict": "listeners on one port use conflicting protocols",
    "ListenersNotValid": "read the per-listener findings",
    "AddressNotAssigned": "load balancer has not supplied an address",
    "AddressNotUsable": "requested address cannot be used",
    "NoResources": "infrastructure capacity",
    "NotAllowed": "Gateway spec.allowedListeners defaults to None",
    "ParentNotAccepted": "fix the parent Gateway first",
    "TargetNotFound": "policy targetRef matches nothing",
    "Pending": "no controller has processed this yet",
    "Waiting": "no controller has processed this yet",
}


def kubectl(*args):
    try:
        proc = subprocess.run(["kubectl", *args], capture_output=True, text=True, timeout=120)
    except (OSError, subprocess.TimeoutExpired) as exc:
        sys.exit(fail(f"kubectl failed: {exc}"))
    if proc.returncode:
        sys.exit(fail(proc.stderr.strip() or "kubectl failed"))
    return proc.stdout


def fail(message):
    print(message, file=sys.stderr)
    return 2


def load(args):
    if args.file:
        try:
            if args.file == "-":
                data = json.load(sys.stdin)
            else:
                with open(args.file, encoding="utf-8") as handle:
                    data = json.load(handle)
        except (OSError, ValueError) as exc:
            sys.exit(fail(f"cannot read {args.file}: {exc}"))
        return data.get("items", [data])
    names = kubectl("api-resources", f"--api-group={GROUP}", "-o", "name").split()
    names = [n for n in names if not n.startswith("referencegrants.")]
    if not names:
        sys.exit(fail(f"no {GROUP} resources found: are the CRDs installed?"))
    scope = ["-n", args.namespace] if args.namespace else ["-A"]
    return json.loads(kubectl("get", ",".join(names), *scope, "-o", "json"))["items"]


def check(conditions, generation, where):
    for cond in conditions or []:
        kind, status = cond.get("type"), cond.get("status")
        reason = cond.get("reason", "")
        seen = cond.get("observedGeneration")
        if seen is not None and generation and seen < generation:
            yield where, f"{kind} is stale (observed {seen}, current {generation}): controller is not reconciling"
        bad = (kind in WANT_TRUE and status != "True") or (kind in WANT_FALSE and status == "True")
        if bad:
            text = f"{kind}={status} {reason}".rstrip()
            if reason in HINTS:
                text += f" -> {HINTS[reason]}"
            message = " ".join(cond.get("message", "").split())
            yield where, text + (f" [{message[:160]}]" if message else "")


def ref_key(ref, namespace):
    return (ref.get("group", GROUP), ref.get("kind", "Gateway"), ref.get("namespace") or namespace,
            ref.get("name"), ref.get("sectionName"), ref.get("port"))


def inspect(obj):
    meta, spec, status = obj["metadata"], obj.get("spec", {}), obj.get("status") or {}
    namespace, generation = meta.get("namespace", ""), meta.get("generation", 0)
    name = f"{obj['kind']} {namespace + '/' if namespace else ''}{meta['name']}"

    if obj["kind"].endswith("Route"):
        parents = status.get("parents") or []
        reported = {ref_key(p["parentRef"], namespace) for p in parents}
        for ref in spec.get("parentRefs") or []:
            key = ref_key(ref, namespace)
            if key not in reported:
                section = f" sectionName={key[4]}" if key[4] else ""
                yield name, (f"no status for parent {key[1]} {key[2]}/{key[3]}{section}: "
                             "parent missing, misnamed, or no controller handles it")
        if not spec.get("parentRefs"):
            yield name, "no parentRefs: route is attached to nothing"
        for parent in parents:
            ref = parent["parentRef"]
            label = f"{name} (parent {ref['name']}{'/' + ref['sectionName'] if ref.get('sectionName') else ''})"
            yield from check(parent.get("conditions"), generation, label)
        return

    if obj["kind"].endswith("Policy"):
        ancestors = status.get("ancestors") or []
        if not ancestors:
            yield name, "no status: no controller has claimed this policy"
        for ancestor in ancestors:
            label = f"{name} (via {ancestor.get('ancestorRef', {}).get('name', '?')})"
            yield from check(ancestor.get("conditions"), generation, label)
        return

    if obj["kind"] in {"GatewayClass", "Gateway", "ListenerSet"}:
        if not status.get("conditions"):
            yield name, "no status: no controller has claimed this object"
        yield from check(status.get("conditions"), generation, name)
        for listener in status.get("listeners") or []:
            yield from check(listener.get("conditions"), generation, f"{name} listener {listener['name']}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("-n", "--namespace")
    parser.add_argument("--file", help="saved kubectl JSON, or - for stdin")
    args = parser.parse_args()
    items = [i for i in load(args) if i.get("apiVersion", "").startswith(GROUP + "/")]
    if args.file and args.namespace:
        items = [i for i in items if i["metadata"].get("namespace") in (None, args.namespace)]
    findings = [f for item in items for f in inspect(item)]
    for where, text in findings:
        print(f"{where}\n    {text}")
    print(f"\n{len(items)} objects checked, {len(findings)} findings")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
