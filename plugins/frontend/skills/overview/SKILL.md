---
name: overview
description: "Cross-framework frontend expertise: rendering models (CSR/SSR/SSG/ISR/islands/RSC), reactivity systems, framework selection, and performance fundamentals that span React, Vue, Angular, Next.js, Nuxt, Svelte, Astro, Remix, Blazor, Gatsby, and htmx. Use for \"frontend framework\", \"which frontend framework\", \"SSR vs SSG\", \"hydration\", \"islands architecture\", \"component design\", \"state management\", \"reactivity\", \"bundle size\", \"code splitting\", \"Core Web Vitals\", \"frontend performance\" questions that are framework-agnostic. Do NOT use for framework-specific implementation questions (React hooks, Vue composables, Angular signals, etc.) -- use that framework's own skill instead."
license: MIT
---

# Frontend Overview

This skill covers cross-framework frontend expertise: rendering models, reactivity systems, component architecture, and frontend performance. Route to a framework-specific skill for implementation details.

## When to Use This Skill vs. a Framework Skill

**Use this skill when the question is framework-agnostic:**
- "Which frontend framework should I use for X?"
- "SSR vs SSG vs islands for my site?"
- "What is hydration and why does it cost?"
- "Signals vs virtual DOM — what's the difference?"
- "How do I think about state management architecture?"
- "What drives Core Web Vitals and bundle size?"

**Use a framework-specific skill when the question is framework-specific:**

| Technology | Skill | Related skills |
|---|---|---|
| React | `react` | `react-server-components` |
| Next.js | `nextjs` | `nextjs-app-router` |
| Vue | `vue` | — |
| Nuxt | `nuxt` | — |
| Angular | `angular` | `angular-signals` |
| Svelte / SvelteKit | `svelte` | — |
| Astro | `astro` | — |
| React Router framework mode, Remix | `remix` | — |
| Blazor | `blazor` | — |
| Gatsby | `gatsby` | — |
| htmx | `htmx` | — |
| Playwright (browser tests) | `playwright` | — |

**Directory conventions within each framework skill:**
- `references/patterns/` — how to structure and implement (composition, data fetching, forms, routing patterns)
- `assets/` — build tooling, bundler, and project configuration
- `references/` — API facts, concepts, and comparisons
- `references/versions/` — version-specific features and breaking changes

Pick the directory type matching the question; read the narrowest file that answers.

## How to Approach Tasks

1. **Classify** the request:
   - **Framework selection** — use the selection criteria below, then load candidate framework SKILL.md files
   - **Rendering-model decision** — use the rendering model table below
   - **Framework-specific implementation** — use that framework's skill, its `references/patterns/`, at the user's version
   - **Build/tooling** — use that framework's skill, its `assets/`
   - **Performance** — demand measurements first (Lighthouse, bundle analysis, profiler), then route
2. **Pin the version** from `package.json` — idioms flip between majors (React 18→19, Angular 21→22 `OnPush` default, SvelteKit 2→3 config, htmx 2→4 inheritance, Svelte 4 stores→5 runes)
3. **Recommend** with trade-offs and the conditions under which the recommendation changes

## Current Versions

As of 2026-12-25. These move monthly: confirm the patch number with `npm view <package> version` before quoting it, and read the skill's `references/versions/` for details.

| Technology | Current | Older lines | Watch for |
|---|---|---|---|
| React | 19.3.1 | 18: no new features | RSC packages below 19.0.9 / 19.1.10 / 19.2.9 / 19.3.1 have a critical flaw |
| Next.js | 16.5.3 | 15: security fixes to 2027-01-31 | Run 16.5.2+ or 15.5.31+; Proxy is not an authorization boundary |
| Vue | 3.5.48 | 2: end of life | 3.6 (Vapor Mode) is a release candidate |
| Nuxt | 4.7.1 | 3: ended 2026-07-31 | 5 is alpha |
| Angular | 22.3.4 | 21: LTS to June 2027; 20 and older ended | `OnPush` is the default; needs TypeScript 6.0 |
| Svelte / SvelteKit | 5.63.0 / 3.7.0 | SvelteKit 2: previous major | Kit 3 configures in `vite.config.ts` |
| Astro | 7.5.3 | 6: security fixes only; 5 ended | Needs Node 22.23.4+ |
| React Router | 8.5.5 | 7: supported; Remix 2 ended | Remix 3 is a separate, non-React framework |
| Blazor | .NET 11.0.1 | 10: LTS; 8 and 9 ended 2026-11-10 | |
| Gatsby | 5.16.2 | | Limited development; not for new projects |
| htmx | 4.0.2 | 2.0.11: supported, still npm `latest` | Pin the version; 4 and 2 behave differently |
| Playwright | 1.66.1 | | |

Tooling that crosses frameworks: Vite is at 8.4, and TypeScript at 7.1. Check tool support before moving to TypeScript 7: Angular 22, `vue-tsc` and `typescript-eslint` still need TypeScript 6.

## Cross-Framework Fundamentals

### Rendering Models

| Model | How it works | Best for | Framework support |
|---|---|---|---|
| CSR (SPA) | Ship JS, render in browser | Auth-gated apps, dashboards | All |
| SSR | Render per-request on server, hydrate | Dynamic + SEO-critical | Next.js, Nuxt, Angular SSR, SvelteKit, React Router |
| SSG | Render at build time | Content that changes on deploy | Next.js, Astro, Gatsby, Nuxt |
| ISR / on-demand | Static + revalidation | Large content sets, mostly static | Next.js, Nuxt |
| Islands | Static HTML, hydrate only interactive islands | Content-heavy, low interactivity | Astro |
| RSC | Components run on server, no client JS shipped for them | Data-heavy React apps | React 19 + Next.js App Router (React Router support is unstable) |
| Hypermedia | Server returns HTML fragments over the wire | Server-rendered apps, minimal JS teams | htmx |

The decision drivers: content-to-interactivity ratio, SEO requirement, data freshness, and infrastructure (static host vs. server runtime).

### Reactivity Systems

| System | Mechanism | Frameworks |
|---|---|---|
| Virtual DOM diffing | Re-run render, diff, patch | React; Vue 3.5 for rendering |
| Signals | Fine-grained dependency tracking, targeted updates | Angular 17+, Svelte 5 runes, SolidJS-style |
| Proxy-based | Track property access on reactive objects | Vue 3, Svelte 5 `$state` objects |
| Compiler-driven | Reactivity resolved at build time | Svelte |

Practical consequence: VDOM frameworks need memoization discipline to avoid over-rendering; signal frameworks need dependency-tracking discipline (reading signals in the right scope).

### Framework Selection Criteria

Gather before recommending: content model (static/dynamic ratio), interactivity depth, SEO needs, team background (React talent pool vs. .NET shop → Blazor vs. minimal-JS preference → htmx), existing stack, and deployment target. Compare 2–3 candidates; recommend one with flip conditions. Fight hype: the boring framework the team knows usually ships faster than the exciting one it doesn't.

## Guardrails

- Never mix idioms across framework majors unless documenting a migration.
- No `dangerouslySetInnerHTML`/`v-html`/`innerHTML` guidance without an XSS warning and sanitization path.
- Accessibility is part of correct: interactive elements must be keyboard-operable and labeled.
- If unsure an API exists at a given version, read the version tree — never invent framework APIs.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, PQC for a web frontend is decided at the TLS endpoint, never in framework code: current Chrome, Edge and Firefox, and Safari 26, offer hybrid `X25519MLKEM768` by default, and the CDN/edge, reverse proxy or Node SSR server you deploy to decides whether it is accepted.

- Always locate the real TLS terminator (CDN, load balancer, ingress, or the Node process) and check PQC there; switching frameworks changes nothing. Node.js offers hybrid ML-KEM by default from 22.20+/24.9+ (bundled OpenSSL 3.5).
- Never promise PQC primitives in browser code: browser WebCrypto has no standardized ML-KEM/ML-DSA as of 2026-12; Node 24.7+ exposes them server-side only.
- Never "encrypt" secrets in the browser with RSA/ECDH before sending them; it adds quantum-breakable crypto and no protection beyond TLS. Keep secrets server-side.
- Count every origin a page talks to (static host, APIs, auth, third-party scripts) in the inventory; one classical-only API leaves request bodies open to harvest-now-decrypt-later.
- Always confirm the certificate chain your CDN, host or Node server presents contains no ECDSA P-256 CA key: from March 15, 2027 Chrome intends to stop trusting such CA keys and shows a full-page interstitial, so the whole site breaks for Chrome users. Managed CDN certificates count too; ask the provider.
- Runtime and proxy detail: the `nodejs`, `nginx` and `aspnet-core` skills; standards: the `pki` and security `overview` skills.

Sources: https://nodejs.org/en/blog/release/v22.20.0 (Node bundles OpenSSL 3.5.2); https://nodejs.org/api/webcrypto.md (fetched 2026-12-04 by an earlier agent). Browser and hosting claims are sourced in the technology skills (nextjs for Vercel, cloud-platforms for AWS/Azure/GCP) and in security `pki` for the Chrome CA P-256 change.
