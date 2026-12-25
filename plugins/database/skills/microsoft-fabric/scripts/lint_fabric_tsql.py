#!/usr/bin/env python3
"""Flag T-SQL that Fabric Data Warehouse does not support.

Usage:  python3 lint_fabric_tsql.py PATH [PATH ...]

PATH is a .sql file or a directory searched recursively for *.sql. Read-only:
it opens files and prints findings, and never connects to a server.

Heuristic, not a parser. Dynamic SQL inside string literals is not checked, and
recursive CTEs are not detected. A clean result does not prove compatibility.
Rules follow the vendor's T-SQL surface, data type, constraint, temp table and
transaction pages as of 2026-12-24.

Exit codes: 0 no findings, 1 findings, 2 usage or read error.
Requires Python 3.13+. Standard library only.
"""

import re
import sys
from pathlib import Path

TYPE_FIX = {
    "money": "decimal(19,4)",
    "smallmoney": "decimal(10,4)",
    "datetime": "datetime2(6)",
    "smalldatetime": "datetime2",
    "nchar": "char",
    "nvarchar": "varchar",
    "text": "varchar",
    "ntext": "varchar",
    "tinyint": "smallint",
    "json": "varchar",
    "datetimeoffset": None,
    "image": None,
    "geography": None,
    "geometry": None,
    "xml": None,
    "vector": None,
}

RULES = [
    (r"\bCREATE\s+(?:OR\s+ALTER\s+)?TRIGGER\b", "triggers are not supported"),
    (r"\bCREATE\s+SYNONYM\b", "synonyms are not supported"),
    (r"\bCREATE\s+MATERIALIZED\s+VIEW\b", "materialized views are not supported"),
    (r"\bCREATE\s+USER\b", "CREATE USER is not supported; GRANT creates the user"),
    (r"\bSET\s+TRANSACTION\s+ISOLATION\s+LEVEL\b", "ignored; snapshot is the only isolation level"),
    (r"\bSET\s+ROWCOUNT\b", "SET ROWCOUNT is not supported"),
    (r"\bFOR\s+XML\b", "FOR XML is not supported"),
    (r"\bFOR\s+JSON\b", "FOR JSON works only as the last operator; check placement"),
    (r"\bPREDICT\s*\(", "PREDICT is not supported"),
    (r"\bSAVE\s+TRAN(?:SACTION)?\b", "savepoints are not supported"),
    (r"\bBEGIN\s+DISTRIBUTED\s+TRAN(?:SACTION)?\b", "distributed transactions are not supported"),
    (r"\bBEGIN\s+TRAN(?:SACTION)?[ \t]+(?!(?:SELECT|INSERT|UPDATE|DELETE|MERGE|TRUNCATE|CREATE|ALTER|DROP|EXEC|EXECUTE|SET|DECLARE|IF|WITH|COPY)\b)[\w@\[]",
     "named transactions are not supported"),
    (r"\bBEGIN\s+TRAN(?:SACTION)?\b[^;\n]*\bWITH\s+MARK\b", "marked transactions are not supported"),
    (r"(?<![#\w])##\w+", "global temp tables are not supported"),
]

NAME = r"(?:\[[^\]]+\]|\"[^\"]+\"|[#\w]+)"
QNAME = rf"{NAME}(?:\s*\.\s*{NAME})*"


def mask(sql):
    """Blank comments and string literals, keeping length and newlines."""
    out, i, n = list(sql), 0, len(sql)

    def blank(a, b):
        for k in range(a, min(b, n)):
            if out[k] != "\n":
                out[k] = " "

    while i < n:
        two = sql[i:i + 2]
        if two == "--":
            end = sql.find("\n", i)
            end = n if end < 0 else end
            blank(i, end)
        elif two == "/*":  # T-SQL block comments nest
            depth, end = 1, i + 2
            while end < n and depth:
                if sql[end:end + 2] == "/*":
                    depth, end = depth + 1, end + 2
                elif sql[end:end + 2] == "*/":
                    depth, end = depth - 1, end + 2
                else:
                    end += 1
            blank(i, end)
        elif sql[i] == "'":
            end = i + 1
            while end < n:
                if sql[end] == "'":
                    if sql[end:end + 2] == "''":
                        end += 2
                        continue
                    break
                end += 1
            end += 1
            blank(i, end)
        elif sql[i] == "[":
            end = sql.find("]", i)
            end = n if end < 0 else end + 1
        else:
            end = i + 1
        i = end
    return "".join(out)


def close_paren(sql, start):
    """Index of the parenthesis that closes sql[start], or len(sql)."""
    depth = 0
    for i in range(start, len(sql)):
        if sql[i] == "(":
            depth += 1
        elif sql[i] == ")":
            depth -= 1
            if depth == 0:
                return i
    return len(sql)


def split_top(sql, start, end):
    """Yield (offset, text) for the comma-separated parts at depth 0."""
    depth, begin = 0, start
    for i in range(start, end):
        if sql[i] == "(":
            depth += 1
        elif sql[i] == ")":
            depth -= 1
        elif sql[i] == "," and depth == 0:
            yield begin, sql[begin:i]
            begin = i + 1
    yield begin, sql[begin:end]


COLUMN = re.compile(rf"\s*({NAME})\s+(?:\[?sys\]?\s*\.\s*)?\[?(\w+)\]?\s*(?:\(\s*(\w+)[^)]*\))?", re.S)
INLINE_KEY = re.compile(r"\b(PRIMARY\s+KEY|UNIQUE|FOREIGN\s+KEY|REFERENCES)\b", re.I)
TABLE_CLAUSE = re.compile(r"\s*(CONSTRAINT|PRIMARY|UNIQUE|FOREIGN|CHECK|INDEX)\b", re.I)


def check_column(offset, text):
    if INLINE_KEY.search(text):
        yield offset, "inline key; add it with ALTER TABLE ... NOT ENFORCED"
    if re.search(r"\bDEFAULT\b", text, re.I):
        yield offset, "default constraints are not supported"
    if TABLE_CLAUSE.match(text):
        return
    m = COLUMN.match(text)
    if not m:
        return
    col, dtype, arg = m[1], m[2].lower(), m[3]
    if dtype in TYPE_FIX:
        fix = TYPE_FIX[dtype]
        hint = f"use {fix}" if fix else "choose a replacement"
        yield offset + m.start(1), f"column {col}: {dtype} cannot be persisted; {hint}"
    elif dtype in ("datetime2", "time"):
        if arg is None:
            yield offset + m.start(1), f"column {col}: state {dtype} precision explicitly (6 or lower)"
        elif arg.isdigit() and int(arg) > 6:
            yield offset + m.start(1), f"column {col}: {dtype}({arg}) exceeds the maximum precision of 6"


def check_tables(sql):
    for m in re.finditer(rf"\bCREATE\s+TABLE\s+({QNAME})\s*\(", sql, re.I):
        if m[1].startswith(("#", "[#")):
            continue  # type and key rules here are for persisted tables
        start = m.end() - 1
        end = close_paren(sql, start)
        for offset, text in split_top(sql, start + 1, end):
            offset += len(text) - len(text.lstrip())
            yield from check_column(offset, text.lstrip())

    for m in re.finditer(rf"\bALTER\s+TABLE\s+{QNAME}\s+(?:WITH\s+(?:NO)?CHECK\s+)?ADD\s+", sql, re.I):
        stop = re.search(r";|^\s*GO\s*$|\b(?:ALTER|CREATE|INSERT|SELECT|UPDATE|MERGE|DROP|EXEC)\b", sql[m.end():], re.I | re.M)
        end = m.end() + stop.start() if stop else len(sql)
        body = sql[m.end():end]
        if INLINE_KEY.search(body):
            if not re.search(r"\bNOT\s+ENFORCED\b", body, re.I):
                yield m.start(), "keys must be declared NOT ENFORCED"
            elif re.search(r"\b(PRIMARY\s+KEY|UNIQUE)\b", body, re.I) and not re.search(r"\bNONCLUSTERED\b", body, re.I):
                yield m.start(), "PRIMARY KEY and UNIQUE must be NONCLUSTERED"
        elif re.search(r"\bDEFAULT\b", body, re.I):
            yield m.start(), "default constraints are not supported"
        else:
            for offset, text in split_top(sql, m.end(), end):
                offset += len(text) - len(text.lstrip())
                yield from check_column(offset, text.lstrip())

    for m in re.finditer(r"\bCLUSTER\s+BY\s*\(", sql, re.I):
        end = close_paren(sql, m.end() - 1)
        if len(list(split_top(sql, m.end(), end))) > 4:
            yield m.start(), "CLUSTER BY accepts at most 4 columns"

    for m in re.finditer(rf"\bCREATE\s+STATISTICS\s+{NAME}\s+ON\s+{QNAME}\s*\(", sql, re.I):
        end = close_paren(sql, m.end() - 1)
        if len(list(split_top(sql, m.end(), end))) > 1:
            yield m.start(), "manual statistics must be single-column"


def lint(sql):
    clean = mask(sql)
    found = set(check_tables(clean))
    for pattern, message in RULES:
        found.update((m.start(), message) for m in re.finditer(pattern, clean, re.I))
    return sorted((clean.count("\n", 0, pos) + 1, message) for pos, message in found)


def read(path):
    data = path.read_bytes()
    if data.startswith((b"\xff\xfe", b"\xfe\xff")):
        return data.decode("utf-16")  # SSMS "Unicode" scripts
    return data.decode("utf-8-sig", errors="replace")


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0 if argv else 2
    files = []
    for arg in argv:
        path = Path(arg)
        if path.is_dir():
            files += sorted(p for p in path.rglob("*") if p.is_file() and p.suffix.lower() == ".sql")
        elif path.is_file():
            files.append(path)
        else:
            print(f"not found: {arg}", file=sys.stderr)
            return 2
    if not files:
        print("no .sql files found", file=sys.stderr)
        return 2
    total = 0
    for path in files:
        try:
            sql = read(path)
        except (OSError, UnicodeError) as exc:
            print(f"cannot read {path}: {exc}", file=sys.stderr)
            return 2
        for line, message in lint(sql):
            print(f"{path}:{line}: {message}")
            total += 1
    print(f"{total} finding(s) in {len(files)} file(s)")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
