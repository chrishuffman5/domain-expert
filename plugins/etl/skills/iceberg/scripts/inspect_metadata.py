#!/usr/bin/env python3
"""Read-only checks on Apache Iceberg metadata.json files. Standard library only.

Usage:
  python3 inspect_metadata.py FILE [FILE ...] [--max-age-days N] [--min-keep M]

Download the CURRENT metadata file of each table first (the catalog says which one
it is). Nothing is contacted or changed. Files ending in .gz, or gzip content, are accepted.

One file:   format, refs that pin files, risky properties, expiry preview.
More files: overlapping table locations, and the same table UUID with different
            histories (one table registered in two catalogs, or a stale copy).

The expiry preview applies the retention rules in the format spec. It names
snapshots, not files, and is an estimate: the engine's own run decides.

Exit codes: 0 no findings, 1 findings, 2 a file could not be read.
"""

import argparse
import gzip
import json
import sys
import time
from itertools import combinations
from pathlib import Path

DAY_MS = 86_400_000
FOREVER = float("inf")


def load(path: str) -> dict:
    raw = Path(path).read_bytes()
    if raw[:2] == b"\x1f\x8b":
        raw = gzip.decompress(raw)
    meta = json.loads(raw)
    if not isinstance(meta, dict) or "format-version" not in meta:
        raise ValueError("not an Iceberg table metadata file (no format-version)")
    return meta


def age(ms: float) -> str:
    return "forever" if ms == FOREVER else f"{ms / DAY_MS:.1f}d"


def current_id(meta: dict) -> int | None:
    sid = meta.get("current-snapshot-id")
    return None if sid in (None, -1) else sid


def refs_of(meta: dict) -> dict:
    refs = dict(meta.get("refs") or {})
    if "main" not in refs and current_id(meta) is not None:
        refs["main"] = {"snapshot-id": current_id(meta), "type": "branch"}
    return refs


def ancestry(snaps: dict, sid: int | None):
    seen = set()
    while sid in snaps and sid not in seen:
        seen.add(sid)
        yield sid
        sid = snaps[sid].get("parent-snapshot-id")


def expiry_preview(meta: dict, now: int, max_age: float, min_keep: int, max_ref_age: float):
    """Return (kept ids, dropped ref names) under the spec's retention rules."""
    snaps = {s["snapshot-id"]: s for s in meta.get("snapshots") or []}
    kept, dropped = set(), []
    for name, ref in refs_of(meta).items():
        head = ref["snapshot-id"]
        if head not in snaps:
            continue
        ref_age = ref.get("max-ref-age-ms", max_ref_age)
        if name != "main" and now - snaps[head]["timestamp-ms"] > ref_age:
            dropped.append(name)
            continue
        kept.add(head)
        if ref.get("type") != "branch":
            continue
        b_age = ref.get("max-snapshot-age-ms", max_age)
        b_keep = ref.get("min-snapshots-to-keep", min_keep)
        for n, sid in enumerate(ancestry(snaps, head)):
            if n >= b_keep and now - snaps[sid]["timestamp-ms"] > b_age:
                break
            kept.add(sid)
    # Snapshots on no surviving ref are kept only until they pass the age cutoff.
    reachable = {s for name, r in refs_of(meta).items() if name not in dropped
                 for s in ancestry(snaps, r["snapshot-id"])}
    kept |= {sid for sid, s in snaps.items()
             if sid not in reachable and now - s["timestamp-ms"] <= max_age}
    return kept, dropped


def inspect(path: str, meta: dict, args, now: int) -> list[str]:
    found = []
    props = meta.get("properties") or {}
    snaps = {s["snapshot-id"]: s for s in meta.get("snapshots") or []}
    refs = refs_of(meta)
    version = meta["format-version"]
    cur = snaps.get(current_id(meta))

    print(f"\n=== {path}")
    print(f"  uuid      {meta.get('table-uuid', '?')}")
    print(f"  location  {meta.get('location', '?')}")
    print(f"  format v{version}, {len(snaps)} snapshots, {len(refs)} refs, "
          f"{len(meta.get('metadata-log') or [])} previous metadata files tracked")
    if cur:
        print(f"  current   {cur['snapshot-id']}, committed {age(now - cur['timestamp-ms'])} ago")
        summary = cur.get("summary") or {}
        for key in ("total-data-files", "total-files-size", "total-delete-files",
                    "total-position-deletes", "total-equality-deletes"):
            if key in summary:
                print(f"    {key} = {summary[key]}")
        if int(summary.get("total-equality-deletes", 0)):
            found.append("equality deletes present: compact data files; they also break v3 row lineage")

    # Refs that pin files
    for name, ref in refs.items():
        head = snaps.get(ref["snapshot-id"])
        if name != "main" and "max-ref-age-ms" not in ref and "history.expire.max-ref-age-ms" not in props:
            old = f", head {age(now - head['timestamp-ms'])} old" if head else ""
            found.append(f"{ref.get('type', 'ref')} '{name}' never expires and pins its files{old}")

    # Properties that decide whether maintenance is safe or effective
    if str(props.get("gc.enabled", "true")).lower() == "false":
        found.append("gc.enabled=false: files may be shared with another table; do not re-enable without checking")
    if str(props.get("write.metadata.delete-after-commit.enabled", "false")).lower() != "true":
        found.append("write.metadata.delete-after-commit.enabled is not true: old metadata files accumulate")
    if str(props.get("engine.hive.lock-enabled", "true")).lower() == "false":
        found.append("engine.hive.lock-enabled=false: every writer must be lock-free, or the table can be corrupted")
    if "encryption.key-id" in props and int(props.get("encryption.data-key-length", 16)) < 32:
        found.append("encrypted with keys under 256 bits: encryption.data-key-length < 32")
    modes = {op: props.get(f"write.{op}.mode", "copy-on-write") for op in ("delete", "update", "merge")}
    print("  modes     " + ", ".join(f"{k}={v}" for k, v in modes.items()))

    # Expiry preview
    max_age = (args.max_age_days * DAY_MS if args.max_age_days is not None
               else int(props.get("history.expire.max-snapshot-age-ms", 5 * DAY_MS)))
    keep = (args.min_keep if args.min_keep is not None
            else int(props.get("history.expire.min-snapshots-to-keep", 1)))
    ref_age = float(props.get("history.expire.max-ref-age-ms", FOREVER))
    kept, dropped = expiry_preview(meta, now, max_age, keep, ref_age)
    print(f"  expiry preview (max age {age(max_age)}, keep at least {keep}): "
          f"{len(snaps) - len(kept)} of {len(snaps)} snapshots would go")
    for name in dropped:
        found.append(f"expiry would drop ref '{name}', which is past its maximum age")
    reachable = {s for r in refs.values() for s in ancestry(snaps, r["snapshot-id"])}
    if stray := [s for s in snaps if s not in reachable]:
        found.append(f"{len(stray)} snapshots are on no branch or tag (rollback or staged write); minimum-keep "
                     f"settings do not protect them, so expiry removes them once past the age cutoff: {', '.join(map(str, stray[:5]))}")
    if len(snaps) > 1 and len(kept) == 1:
        found.append("expiry would leave ONE snapshot: no time travel or rollback")
    return found


def history(meta: dict) -> set:
    ids = {s["snapshot-id"] for s in meta.get("snapshots") or []}
    return ids | {e["snapshot-id"] for e in meta.get("snapshot-log") or []}


def compare(a: tuple[str, dict], b: tuple[str, dict]) -> list[str]:
    (pa, ma), (pb, mb) = a, b
    if ma.get("table-uuid") and ma.get("table-uuid") == mb.get("table-uuid"):
        ca, cb = current_id(ma), current_id(mb)
        if ca == cb:
            return [f"SAME TABLE, same current snapshot: {pa} and {pb}. If these come from two catalogs, "
                    "make one read-only or remove it before the next write"]
        a_in_b, b_in_a = ca is None or ca in history(mb), cb is None or cb in history(ma)
        if a_in_b != b_in_a:
            stale, newer = (pa, pb) if a_in_b else (pb, pa)
            return [f"SAME TABLE, {stale} is behind {newer}. Do not write or clean up through the stale one"]
        return [f"SAME TABLE, DIVERGED HISTORY: {pa} and {pb} each have commits the other lacks. "
                "Stop all writers, expiry and orphan removal now"]
    la, lb = (str(m.get("location", "")).split("://", 1)[-1].rstrip("/") + "/" for m in (ma, mb))
    if len(la) > 1 and len(lb) > 1 and (la.startswith(lb) or lb.startswith(la)):
        return [f"OVERLAPPING LOCATIONS: {pa} and {pb}. Orphan removal on one can delete the other's files"]
    return []


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("files", nargs="+", metavar="FILE")
    ap.add_argument("--max-age-days", type=float, help="preview expiry with this age (default: table property or 5)")
    ap.add_argument("--min-keep", type=int, help="preview with this minimum (default: table property or 1)")
    args = ap.parse_args()

    now, tables, failed, total = int(time.time() * 1000), [], False, 0
    for path in args.files:
        try:
            tables.append((path, load(path)))
        except (OSError, EOFError, ValueError) as exc:
            print(f"ERROR {path}: {exc}", file=sys.stderr)
            failed = True
    for path, meta in tables:
        findings = inspect(path, meta, args, now)
        total += len(findings)
        for f in findings:
            print(f"  FINDING   {f}")
    for a, b in combinations(tables, 2):
        for f in compare(a, b):
            total += 1
            print(f"\nFINDING {f}")
    return 2 if failed else int(total > 0)


if __name__ == "__main__":
    sys.exit(main())
