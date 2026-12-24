#!/usr/bin/env python3
"""Report which identity, project and overrides gcloud and ADC will use on this machine.

Read-only. Runs only `gcloud version`, `gcloud config list` and `gcloud auth list`, and reads
local files. Never prints tokens, keys or the values of credential variables.

Usage: python3 gcloud_context_audit.py [--json]
Exit codes: 0 no warnings, 1 warnings found, 2 gcloud missing or not usable.
"""

import argparse
import json
import os
import shutil
import stat
import subprocess
import sys
from pathlib import Path

# Variables that change identity or target. Values of the secret ones are never shown.
OVERRIDES = {
    "CLOUDSDK_AUTH_ACCESS_TOKEN": True,
    "CLOUDSDK_AUTH_ACCESS_TOKEN_FILE": False,
    "CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE": False,
    "CLOUDSDK_AUTH_IMPERSONATE_SERVICE_ACCOUNT": False,
    "CLOUDSDK_CORE_ACCOUNT": False,
    "CLOUDSDK_CORE_PROJECT": False,
    "CLOUDSDK_ACTIVE_CONFIG_NAME": False,
    "CLOUDSDK_CONFIG": False,
    "GOOGLE_APPLICATION_CREDENTIALS": False,
}


def run_gcloud(exe, *args):
    """Return parsed JSON from a local gcloud command, or raise RuntimeError."""
    proc = subprocess.run(
        [exe, *args, "--format=json", "--quiet"],
        capture_output=True, text=True, timeout=60, check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"gcloud {' '.join(args)} exited {proc.returncode}")
    return json.loads(proc.stdout or "null")


def config_dir():
    if os.environ.get("CLOUDSDK_CONFIG"):
        return Path(os.environ["CLOUDSDK_CONFIG"])
    if os.name == "nt":
        return Path(os.environ.get("APPDATA", "")) / "gcloud"
    return Path.home() / ".config" / "gcloud"


def describe_credential_file(path):
    """Non-secret facts about a Google credential JSON file."""
    info = {"path": str(path), "exists": path.is_file()}
    if not info["exists"]:
        return info
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        info["error"] = "unreadable or not JSON"
        return info
    if not isinstance(data, dict):
        info["error"] = "unexpected JSON structure"
        return info
    info["type"] = data.get("type")
    info["quota_project"] = data.get("quota_project_id")
    # client_email is an identifier, not a secret
    if data.get("client_email"):
        info["principal"] = data["client_email"]
    if data.get("service_account_impersonation_url"):
        info["impersonates"] = data["service_account_impersonation_url"].rsplit("/", 1)[-1].split(":")[0]
    return info


def loose_permissions(path):
    """True when group or others have any access (POSIX only)."""
    if os.name == "nt" or not path.exists():
        return False
    return bool(stat.S_IMODE(path.stat().st_mode) & 0o077)


def audit(exe):
    cfg = run_gcloud(exe, "config", "list") or {}
    accounts = run_gcloud(exe, "auth", "list") or []
    version = (run_gcloud(exe, "version") or {}).get("Google Cloud SDK")
    env = {
        name: "<set, hidden>" if secret else os.environ[name]
        for name, secret in OVERRIDES.items() if os.environ.get(name)
    }
    core, auth = cfg.get("core", {}), cfg.get("auth", {})
    directory = config_dir()
    gac = os.environ.get("GOOGLE_APPLICATION_CREDENTIALS")
    adc_path = Path(gac) if gac else directory / "application_default_credentials.json"
    adc = describe_credential_file(adc_path)
    adc["selected_by"] = "GOOGLE_APPLICATION_CREDENTIALS" if gac else "ADC login file"

    report = {
        "gcloud_version": version,
        "config_dir": str(directory),
        "cli": {
            "active_account": next((a.get("account") for a in accounts if a.get("status") == "ACTIVE"), None),
            "stored_accounts": len(accounts),
            "project": core.get("project"),
            "impersonating": auth.get("impersonate_service_account"),
            "quota_project": cfg.get("billing", {}).get("quota_project"),
        },
        "adc": adc,
        "environment_overrides": env,
        "gke_gcloud_auth_plugin": bool(shutil.which("gke-gcloud-auth-plugin")),
    }

    warn = []
    if report["cli"]["impersonating"]:
        warn.append(f"every gcloud command impersonates {report['cli']['impersonating']}")
    for name in ("CLOUDSDK_AUTH_ACCESS_TOKEN", "CLOUDSDK_AUTH_ACCESS_TOKEN_FILE",
                 "CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE"):
        if name in env:
            warn.append(f"{name} outranks the active account shown by `gcloud auth list`")
    if not report["cli"]["project"]:
        warn.append("no default project: pass --project on every command")
    if gac and not adc["exists"]:
        warn.append("GOOGLE_APPLICATION_CREDENTIALS points to a missing file")
    if adc.get("error"):
        warn.append(f"ADC file is {adc['error']}")
    if adc.get("type") == "service_account":
        warn.append("ADC uses a service account key file: prefer federation or impersonation")
    if adc.get("type") == "authorized_user" and not adc.get("quota_project"):
        warn.append("user ADC has no quota project: gcloud auth application-default set-quota-project")
    if adc.get("quota_project") and core.get("project") and adc["quota_project"] != core["project"]:
        warn.append(f"ADC quota project {adc['quota_project']} differs from core/project {core['project']}")
    if cfg.get("proxy", {}).get("password") and not os.environ.get("CLOUDSDK_PROXY_PASSWORD"):
        warn.append("proxy/password is stored in the config file: use CLOUDSDK_PROXY_PASSWORD")
    for path in (directory / "credentials.db", directory / "access_tokens.db", adc_path):
        if loose_permissions(path):
            warn.append(f"{path} is accessible to group or others: chmod 600")
    report["warnings"] = warn
    return report


def print_text(report):
    cli, adc = report["cli"], report["adc"]
    print(f"gcloud          {report['gcloud_version']}  (config: {report['config_dir']})")
    print(f"CLI account     {cli['active_account'] or 'none'}  ({cli['stored_accounts']} stored)")
    print(f"CLI project     {cli['project'] or 'unset'}")
    print(f"Impersonating   {cli['impersonating'] or 'no'}")
    if adc["exists"]:
        who = adc.get("impersonates") or adc.get("principal") or "principal not recorded in file"
        print(f"ADC             {adc.get('type') or 'unknown type'}: {who}  (via {adc['selected_by']})")
        print(f"ADC quota       {adc.get('quota_project') or 'unset'}")
    else:
        why = "missing file" if adc["selected_by"].startswith("GOOGLE") else "libraries fall back to the metadata server"
        print(f"ADC             no file ({adc['selected_by']}): {why}")
    print(f"GKE auth plugin {'found' if report['gke_gcloud_auth_plugin'] else 'not on PATH'}")
    for name, value in report["environment_overrides"].items():
        print(f"env             {name}={value}")
    for line in report["warnings"]:
        print(f"WARN            {line}")
    if not report["warnings"]:
        print("OK              no warnings")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--json", action="store_true", help="machine-readable output")
    args = parser.parse_args()
    exe = shutil.which("gcloud")
    if not exe:
        print("gcloud not found on PATH", file=sys.stderr)
        return 2
    try:
        report = audit(exe)
    except (RuntimeError, OSError, ValueError, subprocess.TimeoutExpired) as exc:
        print(f"audit failed: {exc}", file=sys.stderr)
        return 2
    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print_text(report)
    return 1 if report["warnings"] else 0


if __name__ == "__main__":
    sys.exit(main())
