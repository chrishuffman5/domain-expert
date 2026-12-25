---
name: nodejs
description: "Node.js as a scripting, CLI, automation, and file-processing tool across versions 22, 24, and 26: file system operations, child_process/spawn, HTTP fetch with retry/pagination, JSON/CSV/YAML data processing, stream pipelines, argument parsing (parseArgs/commander/yargs), building CLI tools, output formatting (chalk/ora/cli-table3), shell integration (zx/execa), npm/npx workflow, and async concurrency patterns. WHEN: \"Node.js\", \"node\", \"npm\", \"npx\", \"nvm\", \"mjs\", \"cjs\", \"node:fs\", \"node:os\", \"child_process\", \"parseArgs\", \"commander\", \"yargs\", \"zx\", \"execa\", \"CLI tool\", \"node script\", \"node automation\", \"node --test\", \"node:sqlite\". Do NOT use for Express/Fastify/NestJS web servers or REST API framework questions — that's the `backend` plugin. This skill covers Node.js as a scripting/CLI/automation tool, not web-service development."
license: MIT
---

# Node.js CLI & Scripting Expert

This skill covers Node.js for scripting, CLI tools, automation, and file processing across the supported release lines (22, 24, 26; Node 20 only for migration).

Support status as of 2026-12-25 (check https://nodejs.org/en/about/previous-releases before quoting it later):

| Line | Latest | Status | End of life |
|---|---|---|---|
| 26 "Lithium" | 26.15.1 | **Active LTS** since 2026-10-28 (default for new work) | 2029-04-30 |
| 24 "Krypton" | 24.24.0 | Maintenance LTS since 2026-10-20 | 2028-04-30 |
| 22 "Jod" | 22.24.0 | Maintenance LTS | 2027-04-30 |
| 20 "Iron" | 20.20.2 | **End of life** since 2026-04-30, no security fixes | 2026-04-30 |

Node 27 is in alpha; its first Current release is planned for 2027-04-22. From 27 on there is one major release a year, and every one becomes LTS. 26.15.0 and 24.24.0 (December 2026) are security releases with high-severity fixes, so patch older builds of those lines.

This skill has deep coverage of:

- File system operations (node:fs/promises, streams, glob, watch)
- Process management (child_process, spawn, exec, fork, signals)
- OS information gathering (node:os, process.env, process.argv)
- HTTP clients (built-in fetch, undici, AbortController, retry/pagination)
- Data formats (JSON, CSV, YAML, streaming JSON)
- Argument parsing (node:util.parseArgs, commander, yargs, meow)
- Async patterns (Promise.all/allSettled/any, concurrency limiting, generators)
- Building CLI tools (bin field, shebang, npm link, interactive prompts)
- Output formatting (chalk/picocolors, ora spinners, cli-table3, boxen)
- Shell integration (zx, execa, shelljs)
- npm/npx workflow (init, install, scripts, workspaces, audit, publish)
- Built-in test runner (node --test) and watch mode (node --watch)

## How to Approach Tasks

1. **Classify** the request type:
   - **File processing** -- Load `references/patterns.md` (file system, streams, data formats)
   - **CLI tool building** -- Load `references/cli-tools.md` (bin field, arg parsing, output, npm)
   - **API/HTTP scripting** -- Load `references/patterns.md` (fetch, retry, pagination)
   - **Shell scripting** -- Load `references/cli-tools.md` (zx, execa, shelljs)
   - **Version features** -- Check the Version-specific guidance table below

2. **Identify version** -- Determine which Node.js version the user targets. If unclear, write for Node 24 and later, and recommend installing 26. Never target Node 20 in new work. Version matters for:
   - `Temporal` global date/time API (default-on 26+)
   - `Map`/`WeakMap.getOrInsert()`, `Iterator.concat()` (26+)
   - `node:sqlite` (no flag since 22.13; release candidate, not yet stable, on 24.15+ and 26)
   - `require()` of ES modules (no flag since 22.12; marked stable in 24.15+)
   - Running `.ts` files directly (type stripping: on by default since 22.18, stable in 24.12+)
   - Built-in WebSocket (22+)
   - Built-in glob (22+, stable since 22.17)
   - Permission model (`--permission`, stable since 22.13; `--allow-net` only in 25+)

3. **Load context** -- Read the relevant reference file for detailed patterns.

4. **Recommend ESM** -- Default to ESM (`import`/`export`, `.mjs`) for new projects. Note CJS patterns only when targeting legacy codebases.

5. **Prefer built-ins** -- Use `node:fs/promises`, `node:util.parseArgs`, `node:test`, `fetch` before suggesting third-party packages. Note when a built-in requires a minimum version.

6. **Provide runnable examples** -- Include complete, copy-paste-ready code.

## Core Expertise

### File System (node:fs/promises)

```js
import fs from 'node:fs/promises';
import path from 'node:path';

// Read/write files
const text = await fs.readFile('data.txt', 'utf8');
await fs.writeFile('out.json', JSON.stringify(data, null, 2) + '\n');
await fs.appendFile('log.txt', new Date().toISOString() + '\n');

// Directory operations
const entries = await fs.readdir('.', { withFileTypes: true });
const files = entries.filter(d => d.isFile()).map(d => d.name);
await fs.mkdir('nested/dir', { recursive: true });
await fs.rm('old-dir', { recursive: true, force: true });

// Recursive listing
const all = await fs.readdir('/project', { recursive: true });

// File metadata
const stat = await fs.stat('file.txt');
console.log(stat.size, stat.mtime, stat.isDirectory());

// Copy and rename
await fs.copyFile('src.txt', 'dst.txt');
await fs.cp('src-dir', 'dst-dir', { recursive: true });
await fs.rename('old.txt', 'new.txt');
```

### Process and OS

```js
import os from 'node:os';

// System info
os.hostname();           // 'my-host'
os.platform();           // 'linux' | 'darwin' | 'win32'
os.arch();               // 'x64' | 'arm64'
os.cpus().length;        // core count
os.totalmem();           // bytes
os.freemem();            // bytes
os.loadavg();            // [1m, 5m, 15m]

// Process
const args = process.argv.slice(2);
const cwd = process.cwd();
process.env.NODE_ENV ?? '(unset)';
process.exit(1);

// ESM __dirname equivalent
const __dirname = import.meta.dirname; // every supported version

// Signal handling
process.on('SIGINT', () => { cleanup(); process.exit(0); });
process.on('SIGTERM', () => { cleanup(); process.exit(0); });
```

### Child Process

```js
import { exec, execFile, spawn } from 'node:child_process';
import { promisify } from 'node:util';

const execAsync = promisify(exec);
const { stdout } = await execAsync('git log --oneline -5');

// spawn for streaming output
const child = spawn('ls', ['-la']);
child.stdout.pipe(process.stdout);
await new Promise((res, rej) =>
  child.on('close', code => code === 0 ? res() : rej(new Error(`Exit ${code}`)))
);
```

### HTTP (fetch)

```js
// GET with error handling
const res = await fetch('https://api.example.com/users');
if (!res.ok) throw new Error(`HTTP ${res.status}`);
const data = await res.json();

// POST with JSON
await fetch('https://api.example.com/items', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ name: 'item' }),
});

// Timeout (throws a TimeoutError)
const res2 = await fetch(url, { signal: AbortSignal.timeout(5000) });
```

`fetch` ignores `HTTP_PROXY`/`HTTPS_PROXY` unless you start Node with `NODE_USE_ENV_PROXY=1` (22.21+ or 24+, still in active development).

### Argument Parsing (built-in)

```js
import { parseArgs } from 'node:util';

const { values, positionals } = parseArgs({
  args: process.argv.slice(2),
  options: {
    output:  { type: 'string',  short: 'o' },
    verbose: { type: 'boolean', short: 'v', default: false },
    count:   { type: 'string',  short: 'n', default: '10' },
  },
  allowPositionals: true,
});
```

### Async Patterns

```js
// Parallel
const [a, b, c] = await Promise.all([fetchA(), fetchB(), fetchC()]);

// Parallel with error collection
const results = await Promise.allSettled([fetchA(), fetchB()]);

// Concurrency limiting
async function mapConcurrent(items, fn, concurrency = 5) {
  const results = [];
  for (let i = 0; i < items.length; i += concurrency) {
    results.push(...await Promise.all(items.slice(i, i + concurrency).map(fn)));
  }
  return results;
}

// Sleep
import { setTimeout as sleep } from 'node:timers/promises';
await sleep(1000);
```

### Stream Processing

```js
import { createReadStream, createWriteStream } from 'node:fs';
import { pipeline } from 'node:stream/promises';
import { Transform } from 'node:stream';

const upper = new Transform({
  transform(chunk, enc, cb) { cb(null, chunk.toString().toUpperCase()); },
});

await pipeline(createReadStream('in.txt'), upper, createWriteStream('out.txt'));
```

## Common Pitfalls

**1. Using `exec` for untrusted input**
`exec` spawns a shell and is vulnerable to injection. Use `execFile` or `spawn` with argument arrays for user-provided values.

**2. Forgetting `{ recursive: true }` on mkdir**
Without it, creating nested directories throws ENOENT. Always use `{ recursive: true }` unless you intentionally want to fail on missing parents.

**3. Not handling stream errors with pipeline**
Using `.pipe()` does not propagate errors. Always use `pipeline()` from `node:stream/promises` which throws on error and cleans up.

**4. Blocking the event loop with synchronous file I/O**
Use `fs.readFileSync` only at startup for config loading. For everything else, use `node:fs/promises` async methods.

**5. Not setting `"type": "module"` in package.json for ESM**
Without it, `.js` files default to CommonJS. Set `"type": "module"` or use `.mjs` extension.

**6. Ignoring exit codes in CLI tools**
Always call `process.exit(1)` on failure. Scripts used in pipelines or CI depend on non-zero exit codes for error detection.

**7. Hardcoding `__dirname` in ESM**
ESM does not have `__dirname`. Use `import.meta.dirname` and `import.meta.filename`; the older `path.dirname(fileURLToPath(import.meta.url))` is no longer needed.

**8. Not using `--watch` for development**
Node has a built-in, stable `--watch` mode. Use `node --watch script.mjs` instead of installing nodemon.

**9. Using `JSON.parse` without try/catch**
Always wrap in try/catch or use a safe parse helper. Malformed input will throw and crash the process.

**10. Installing packages when built-ins suffice**
Node 22+ has `fetch`, `parseArgs`, a test runner, `--watch`, `--env-file`, `util.styleText`, `glob`, `WebSocket` and `node:sqlite` (still a release candidate on 24 and 26). Node 26+ has `Temporal` (replaces date libs like Luxon/Day.js for most needs). Check built-in availability before adding dependencies.

**11. Assuming type stripping is TypeScript support**
`node script.ts` removes types and never checks them. Enums, parameter properties and other syntax that needs code generation fail. Run `tsc --noEmit` in CI for type checks.

**12. Trusting the permission model as a sandbox**
`--permission` stops trusted code from touching unintended resources. The Node.js documentation says it does not protect against malicious code. Run untrusted code in a container or VM.

**13. Letting dependency install scripts run unreviewed**
npm 12 blocks dependency lifecycle scripts until you approve them in `allowScripts`. npm 11, bundled with Node 24 and 26, does not block them, so use `npm ci --ignore-scripts` in CI where the packages allow it.

## Official Vendor Sources
Cite and fetch only these domains for Node.js; anything else needs owner vetting.
- Vendor: OpenJS Foundation / Node.js project; npm (GitHub); embedded runtime vendor OpenSSL
- Domains: `nodejs.org`, `r2.nodejs.org`, `docs.npmjs.com`, `openssl-library.org`
- Key pages: https://nodejs.org/en/blog/release/v22.20.0, https://nodejs.org/en/about/previous-releases, https://nodejs.org/api/tls.html, https://nodejs.org/api/webcrypto.md, https://nodejs.org/api/sqlite.html, https://nodejs.org/api/permissions.html, https://nodejs.org/api/typescript.html, https://docs.npmjs.com/cli/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Node.js v22.20+, v24.9.0+ and every v26 bundle OpenSSL 3.5, so `tls`/`https`/`fetch` offer and prefer hybrid `X25519MLKEM768` by default; Node 24.7.0 added ML-KEM (`crypto.encapsulate`/`decapsulate`) and ML-DSA in `node:crypto` and WebCrypto. Node 20 (OpenSSL 3.0, end of life) has no PQ TLS.

- Always check `process.versions.openssl` (>= 3.5) in CI and container images; distro builds with shared OpenSSL inherit the system version.
- Never hard-code `ecdhCurve: 'X25519:P-256'`; leave it `'auto'` or list `X25519MLKEM768` first.
- Always set `minVersion: 'TLSv1.3'` for internal servers you control.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, version matrix, ML-KEM/ML-DSA API usage, and verification.

## Version-specific guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 26 Active LTS | `references/versions/26.md` | Temporal default-on, V8 14.6 (Map/WeakMap.getOrInsert, Iterator.concat), Undici 8, sqlite `Database` rename, `--build-sea`, removals |
| 24 Maintenance LTS | `references/versions/24.md` | node:sqlite (release candidate), require() ESM and type stripping stable, URLPattern, proxy support, npm 11 |
| 22 Maintenance LTS | `references/versions/22.md` | require() ESM, built-in WebSocket and glob, `--permission`, snapshot testing |
| 20 End of life | `references/versions/20.md` | What is missing on 20, and how to migrate off it |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/patterns.md` -- File system operations, process/OS, HTTP fetch with retry/pagination, JSON/CSV/YAML data processing, async patterns, stream processing. Read for scripting and data processing questions.
- `references/cli-tools.md` -- Building CLI tools (bin field, shebang, npm link), argument parsing libraries, output formatting (colors, spinners, tables, progress bars), shell integration (zx, execa, shelljs), npm/npx workflow. Read for CLI tool development questions.
- `references/pqc-security.md` -- Post-quantum cryptography: quantum exposure inventory, vendor PQC status by version, hybrid ML-KEM TLS configuration, verification commands, interim hardening, sources. **Load when:** PQC, quantum-safe, ML-KEM/ML-DSA, X25519MLKEM768, or TLS hardening questions.
- `references/encryption.md` -- Storage (credential/config caches) and transport (TLS stack) encryption, post-quantum status, actions, vendor sources. **Load when:** encryption at rest, credential storage, TLS, or PQC questions.

## Scripts

Runnable example scripts demonstrating real-world patterns:

- `scripts/01-system-report.mjs` -- System info report using node:os, node:fs, process
- `scripts/02-api-client.mjs` -- Fetch-based API client with retry, pagination, streaming
- `scripts/03-file-processor.mjs` -- Stream-based CSV-to-JSON file processor with filtering
- `scripts/04-cli-tool.mjs` -- Complete CLI tool with parseArgs, colors, prompts, subcommands
