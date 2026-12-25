#!/usr/bin/env python3
"""Read-only audit of a Playwright project for flake smells and leak risks.

Usage: python3 audit_playwright_project.py [project-dir]

Reports file:line findings. It never runs tests, changes files, or prints the
contents of auth state files. Matching is line-based, so treat findings as
review leads, not proof. Exit codes: 0 none, 1 findings, 2 bad usage.
Requires Python 3.13+; git is optional (used for ignore checks).
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

SKIP_DIRS = {"node_modules", ".git", "dist", "build", ".venv", "venv",
             "playwright-report", "blob-report", "bin", "obj"}
CODE = {".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs", ".mts", ".cts"}
RETRYING = (r"\.(?:not\.)?(?:toBe(?:Attached|Checked|Disabled|Editable|Empty|Enabled|Focused"
            r"|Hidden|InViewport|Visible|OK)|toContain(?:Text|Class)|toHave[A-Z]\w+"
            r"|toMatchAriaSnapshot|toPass)\(")

RULES = [
    ("flake", r"\bwaitForTimeout\(", "fixed sleep; use a web-first assertion or expect.poll"),
    ("flake", r"expect\(\s*await\s+[^;]*\.(?:isVisible|isHidden|isEnabled|isDisabled|isChecked"
              r"|isEditable|textContent|innerText|inputValue|getAttribute|count)\(",
     "non-retrying check; use await expect(locator).toBe.../toHave..."),
    ("flake", r"^\s*expect(?:\.soft)?\((?!\s*await).*" + RETRYING,
     "possible missing await on an auto-retrying matcher"),
    ("flake", r"\bforce:\s*true", "skips actionability checks; may hide a real UI bug"),
    ("flake", r"\.toPass\(\s*\)", "toPass has no default time limit; pass { timeout }"),
    ("ci", r"\b(?:test|it|describe)\.only\(", "focused test; set forbidOnly in CI"),
    ("ci", r"\btrace:\s*['\"]on['\"]", "traces every test; prefer 'on-first-retry'"),
    ("security", r"\bignoreHTTPSErrors:\s*true", "TLS certificate errors ignored"),
    ("security", r"--no-sandbox|\bchromiumSandbox:\s*false", "browser sandbox disabled"),
    ("security", r"\bhttpCredentials:\s*\{(?![^}]*\borigin\b)[^}]*\}",
     "no origin: credentials go to any server that returns 401"),
    ("upgrade", r"@playwright/experimental-ct-", "frozen component-testing package"),
]
RULES = [(kind, re.compile(rx), msg) for kind, rx, msg in RULES]
IMAGE = re.compile(r"mcr\.microsoft\.com/playwright(?:/\w+)?:v?(\d+\.\d+\.\d+)")


def walk(root):
    for base, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in files:
            path = Path(base, name)
            if not path.is_symlink():
                yield path


def read(path, limit=2_000_000):
    try:
        if path.stat().st_size > limit:
            return None
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return None


def is_auth_state(text):
    try:
        data = json.loads(text)
    except (ValueError, RecursionError):
        return False
    return (isinstance(data, dict) and isinstance(data.get("cookies"), list)
            and isinstance(data.get("origins"), list))


def git_ignored(root, path):
    """True/False, or None when git cannot answer."""
    try:
        code = subprocess.run(["git", "-C", str(root), "check-ignore", "-q", "--", str(path)],
                              capture_output=True, timeout=10).returncode
    except (OSError, subprocess.TimeoutExpired):
        return None
    return {0: True, 1: False}.get(code)


def installed_version(root):
    for pkg in ("@playwright/test", "playwright"):
        text = read(root / "node_modules" / pkg / "package.json")
        if text:
            try:
                return json.loads(text).get("version")
            except (ValueError, AttributeError):
                pass
    return None


def main(argv):
    if len(argv) > 1 or argv[:1] in (["-h"], ["--help"]):
        print(__doc__)
        return 0 if len(argv) == 1 else 2
    root = Path(argv[0] if argv else ".").resolve()
    if not root.is_dir():
        print(f"not a directory: {root}", file=sys.stderr)
        return 2

    findings = []
    version = installed_version(root)
    for path in walk(root):
        rel = path.relative_to(root)
        if path.suffix in CODE:
            for number, line in enumerate((read(path) or "").splitlines(), 1):
                if line.lstrip().startswith(("//", "*", "/*")):
                    continue
                findings += [(kind, f"{rel}:{number}", msg)
                             for kind, rx, msg in RULES if rx.search(line)]
        elif path.suffix == ".json":
            text = read(path)
            if text and is_auth_state(text):
                ignored = git_ignored(root, path)
                if ignored is not True:
                    why = "not git-ignored" if ignored is False else "git ignore status unknown"
                    findings.append(("security", str(rel), f"saved auth state, {why}"))
        elif path.suffix in {".yml", ".yaml"} or "Dockerfile" in path.name:
            for number, line in enumerate((read(path) or "").splitlines(), 1):
                m = IMAGE.search(line)
                if m and version and m.group(1) != version:
                    findings.append(("ci", f"{rel}:{number}",
                                     f"image {m.group(1)} != installed Playwright {version}"))

    print(f"Playwright installed: {version or 'not found in node_modules'}")
    for kind, where, msg in sorted(findings):
        print(f"[{kind}] {where}  {msg}")
    print(f"{len(findings)} finding(s)")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
