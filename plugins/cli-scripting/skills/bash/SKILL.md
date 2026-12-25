---
name: bash
description: "Bash 5.x shell scripting, Unix text processing, and command-line automation: variables, parameter expansion, quoting, control flow, functions, I/O redirection, error handling (set -euo pipefail, trap), and the Unix tool ecosystem (grep, sed, awk, jq, find, sort, uniq, cut, xargs). Covers process management, networking (curl, ssh, rsync, nc), file locking (flock), parallel execution, and production script patterns. WHEN: \"Bash\", \"bash\", \"shell\", \"sh\", \".sh\", \"shell script\", \"sed\", \"awk\", \"grep\", \"jq\", \"find\", \"xargs\", \"curl\", \"ssh\", \"rsync\", \"cron\", \"pipe\", \"redirect\", \"here-doc\", \"shebang\", \"POSIX\", \"set -euo pipefail\", \"trap\"."
license: MIT
---

# Bash Technology Expert

This skill covers Bash 5.x scripting and the Unix command-line tool ecosystem. Read it for:

- Variables: quoting rules, parameter expansion, arithmetic, arrays (indexed + associative)
- Control flow: `[[ ]]` tests, case/esac, for/while/until, select menus
- Functions: local scope, return codes, output capture, namerefs (`declare -n`)
- I/O: file descriptors, redirection (`>`, `2>`, `&>`), here-docs, here-strings, process substitution (`<()`, `>()`)
- Strings: substring extraction, case conversion, regex matching (`=~`, `BASH_REMATCH`), printf formatting
- Error handling: `set -euo pipefail`, trap (EXIT, ERR, INT, TERM), die pattern, retry with backoff
- Text processing: grep (basic/extended/PCRE), sed (substitution, ranges, in-place), awk (fields, arrays, aggregation), jq (JSON)
- File tools: find (by name/size/time/permissions, -exec), sort, uniq, cut, paste, comm, diff, head, tail
- Process management: ps, jobs, signals (kill, trap), nohup, disown, timeout, wait
- Networking: curl (REST, auth, retry, timing), ssh (tunnels, config, jump hosts), scp, rsync, nc
- Script patterns: argument parsing (getopts, manual), logging with colors, file locking (flock), parallel execution (xargs -P, GNU parallel)

Current releases as of 2026-12-25: Bash 5.3 (patch 20), jq 1.8.2, curl 8.24.0, OpenSSH 10.6. Never assume them: many LTS distributions ship Bash 5.1 or 5.2, and macOS ships Bash 3.2, which has no associative arrays, `mapfile`, `${var^^}` or namerefs.

## How to Approach Tasks

1. **Classify** the request:
   - **Language/syntax** -- Load `references/language.md`
   - **Tools** -- Load `references/tools.md`
   - **Script patterns** -- Load `references/patterns.md`

2. **Apply Bash idioms** -- Use built-in features over external commands when possible. Use `[[ ]]` not `[ ]`. Quote all variables. Prefer `$(command)` over backticks. Use arrays for lists of items.

3. **Always start scripts with:**
   ```bash
   #!/usr/bin/env bash
   set -euo pipefail
   ```

4. **Recommend** -- Provide complete, tested code. Always include error handling and cleanup traps. Run `bash -n` and ShellCheck on every script before you hand it over.

## Core Expertise Overview

### Variables and Parameter Expansion

```bash
name="Alice"
echo "${name:-default}"        # use default if unset/empty
echo "${path##*/}"             # basename (remove longest prefix)
echo "${path%/*}"              # dirname (remove shortest suffix)
echo "${var/old/new}"          # replace first match
echo "${var//old/new}"         # replace all
echo "${var^^}"                # uppercase
echo "${var,,}"                # lowercase
echo "${#var}"                 # string length
echo "${var:0:5}"              # substring
```

### Arrays

```bash
arr=(alpha beta gamma)
echo "${arr[0]}"               # first element
echo "${arr[@]}"               # all elements
echo "${#arr[@]}"              # count
for item in "${arr[@]}"; do echo "$item"; done

declare -A config              # associative array
config[host]="localhost"
config[port]="5432"
```

### Error Handling

```bash
set -euo pipefail              # exit on error, unset vars, pipe failures
trap 'cleanup' EXIT            # always cleanup
trap 'echo "Error at line $LINENO"; exit 1' ERR
```

### Text Processing Pipeline

```bash
# Count errors per IP from access log
grep "ERROR" access.log |
    grep -oE '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b' |
    sort | uniq -c | sort -rn | head -10
```

### JSON Processing with jq

```bash
# Extract, filter, transform
curl -s "$API_URL" | jq '[.[] | select(.status == "active") | {name, id}]'
```

## Common Pitfalls

**1. Unquoted variables**
`$var` undergoes word splitting and glob expansion. Always use `"$var"`, especially in `if` conditions and `for` loops.

**2. Using `[ ]` instead of `[[ ]]`**
`[[ ]]` is a Bash built-in with better syntax (supports `&&`, `||`, `=~`). `[ ]` is POSIX but requires careful quoting.

**3. Losing variables in pipe subshells**
`echo | while read line; do count=$((count+1)); done` -- `count` is lost because `while` runs in a subshell. Use `while ... done < <(command)` instead.

**4. Not using `set -euo pipefail`**
Without it, errors are silently ignored. The script continues after failed commands.

**5. Using `echo` for formatted output**
`echo -e` behavior varies across systems. Use `printf` for portable formatted output.

**6. Parsing `ls` output**
`ls` output is not machine-parseable (spaces in filenames, locale-dependent formatting). Use `find` or glob patterns instead.

**7. Not handling filenames with spaces/newlines**
Always use `find -print0 | xargs -0` for safe filename handling.

**8. Using `((count++))` with `set -e`**
An arithmetic command returns 1 when its result is 0, so `count=0; ((count++))` ends the script. Use `count=$((count + 1))`.

**9. Trusting `set -e` everywhere**
It is off inside `if`, `while`, `&&`, `||` and `!` conditions, and `$(...)` does not inherit it unless you run `shopt -s inherit_errexit` (4.4+). Check critical commands explicitly.

**10. Declaring and assigning together**
`local out=$(cmd)` hides the exit status of `cmd`. Write `local out; out=$(cmd)`.

**11. Using `\b` in awk**
In awk `\b` is a backspace, so `/\bERROR\b/` matches nothing. Use `(^|[^A-Za-z_])ERROR([^A-Za-z_]|$)`.

**12. Missing `|| true` after optional commands with `set -e`**
With `set -e`, any command that fails exits the script. Use `command || true` for commands allowed to fail.

## Official Vendor Sources
Cite and fetch only these domains for Bash; anything else needs owner vetting.
- Vendor: GNU Project (Bash); embedded-tool vendors OpenSSL, OpenSSH, curl, jq
- Domains: `www.gnu.org/software/bash`, `openssl-library.org`, `www.openssh.com`, `curl.se`, `jqlang.org`
- Key pages: https://www.gnu.org/software/bash/manual/, https://openssl-library.org/news/openssl-3.5-notes, https://www.openssh.com/releasenotes.html, https://jqlang.org/manual/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Bash itself has no cryptography; scripts inherit PQC from the tools they call: OpenSSL 3.5+ (`openssl`, and `curl`/`wget` built on it) offers hybrid `X25519MLKEM768`, and OpenSSH 10.0+ uses `mlkem768x25519-sha256` as its default key exchange.

- Always verify instead of assuming: `openssl version`, `openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null | grep -i group`, `ssh -Q kex | grep -i mlkem`, `ssh -v host 2>&1 | grep 'kex: algorithm'`, `curl -V` (shows the TLS library).
- Never pin classical-only `KexAlgorithms` in `ssh_config` or classical-only `--curves` in curl in scripts; it removes the hybrid.
- Always use `openssl enc` only with AES-256 and `-pbkdf2`; prefer `age` or GPG with modern keys for files kept for years.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep knowledge:

- `references/language.md` -- Variables, parameter expansion, quoting, control flow, functions, I/O redirection, strings, error handling. Includes what Bash 5.0 to 5.3 added. Read for syntax questions.
- `references/tools.md` -- grep, sed, awk, jq, find, sort, uniq, cut, process management, networking (curl, ssh, rsync). Read for tool usage questions.
- `references/patterns.md` -- Script template, argument parsing (getopts + manual), logging with colors, file locking (flock), parallel execution. Read for script structure questions.
- `references/encryption.md` -- Storage (credential/config caches) and transport (TLS stack) encryption, post-quantum status, actions, vendor sources. **Load when:** encryption at rest, credential storage, TLS, or PQC questions.

## Example Scripts

- `scripts/01-system-report.sh` -- System health report with color output
- `scripts/02-log-analyzer.sh` -- Log parsing with grep/awk/sed
- `scripts/03-backup-rotate.sh` -- Backup with rotation and retention
- `scripts/04-api-client.sh` -- curl-based REST API client
