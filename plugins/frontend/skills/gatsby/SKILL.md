---
name: gatsby
description: "Maintenance and migration guidance for Gatsby 5. Gatsby (Netlify-owned) is in limited development -- use this skill for maintaining existing Gatsby sites and migrating them to modern alternatives (Astro for content sites, Next.js for applications). Covers the GraphQL data layer, source plugins, useStaticQuery, createPages API, Slice API, Head API, build process, and step-by-step migration paths. Do not recommend Gatsby for new projects. Use for \"Gatsby\", \"gatsby\", \"GraphQL Gatsby\", \"gatsby-source\", \"useStaticQuery\", \"Gatsby plugin\" questions."
license: MIT
---

# Gatsby Maintenance & Migration

This skill covers Gatsby 5 maintenance and migration. Gatsby is still released and supported, with limited development. For new projects this skill recommends Astro or Next.js; that is our advice, not a vendor statement.

Use this skill to:

1. **Maintain** existing Gatsby sites -- upgrade, fix build issues, work around plugin failures, optimize build times.
2. **Migrate** Gatsby sites to other frameworks -- Astro (content sites) or Next.js (applications).

## Status (as of 2026-12-25)

| Item | Value |
|---|---|
| Latest release | 5.16.2 (2026-12-22); only 5.x gets security updates |
| Node | `>=18.0.0 <26`; official support added for 22 in 5.15 and 24 in 5.16 |
| React | 18 or 19 (19 since 5.16; experimental Partial Hydration does not work with 19) |

What the vendor has said:

- 2023-08-24, Netlify: Gatsby Cloud is being folded into Netlify; this "will not impact Gatsby JS", and Netlify is "committed to the maintenance and innovation of Gatsby JS".
- 2024-11-21, a Gatsby maintainer: development is limited (security fixes, limited dependency updates, small bug fixes) with no plan to change that.

Never tell a user Gatsby is abandoned or stuck on React 18. Do check each community plugin, since many lag behind core. Node 18 and 20 are past end of life even though the `engines` range accepts them: build on 22 or 24.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Maintaining existing site** -- Load `references/architecture.md` and `references/patterns/graphql.md`
   - **Migration planning** -- Load `references/migration.md`
   - **Migrating to Astro** -- Load `references/patterns/migration-astro.md`
   - **Migrating to Next.js** -- Load `references/migration.md` (Next.js section)
   - **Plugin issues** -- Check the plugin's peer dependencies and last release, suggest replacement or custom sourceNodes
   - **Upgrading Gatsby** -- Load `references/versions/5.md`

2. **Assess migration urgency** -- Check for: broken plugins, Node.js compatibility issues, security CVEs, and needs Gatsby does not cover (it has SSG, DSG, SSR and Functions, but no ISR-style revalidation in core docs).

3. **Recommend** -- For maintenance: provide working solutions. For migration: provide step-by-step guidance with conceptual mappings.

## Core Knowledge

### GraphQL Data Layer

Gatsby sources all data into a local GraphQL store at build time. Query with page queries and `useStaticQuery`.

```jsx
// Page query (build-time, supports variables)
export const query = graphql`
  query BlogQuery {
    allMarkdownRemark(sort: { frontmatter: { date: DESC } }) {
      nodes { id frontmatter { title date slug } excerpt }
    }
  }
`;
export default function BlogPage({ data }) {
  return data.allMarkdownRemark.nodes.map(post => (
    <article key={post.id}>{post.frontmatter.title}</article>
  ));
}
```

```jsx
// useStaticQuery (no variables, any component)
const data = useStaticQuery(graphql`
  query { site { siteMetadata { title } } }
`);
```

### Key Config Files

- `gatsby-config.js` -- plugins, site metadata, feature flags
- `gatsby-node.js` -- createPages, createSchemaCustomization, onCreateNode
- `gatsby-browser.js` / `gatsby-ssr.js` -- client/SSR lifecycle hooks

### Gatsby 5 Features

- **Slice API**: isolates shared components into separate build units
- **Head API**: replaces react-helmet for `<head>` management
- **Script component**: controls third-party script loading strategy

### Migration Targets

- **Astro**: content/docs sites, minimal interactivity, reducing JS bundle size
- **Next.js**: revalidation/ISR, heavy server rendering, authentication, complex React interactivity

## Common Maintenance Issues

**1. `npm install` fails with peer conflicts after moving to React 19**
Upgrade `gatsby` and every `gatsby-*` package together. For community plugins that still declare React 18, use `--legacy-peer-deps` and test them.

**2. CMS source plugin broken**
CMS vendors change APIs. Check for a newer plugin release first; otherwise replace it with custom `sourceNodes` in `gatsby-node.js`.

**3. Slow builds**
Use the Slice API for shared components and DSG for rarely visited pages.

**4. Security advisory**
Update to at least `gatsby` 5.9.1 (dev-server file read), `gatsby-plugin-sharp` 5.8.1 (path traversal) and `gatsby-transformer-remark` 6.3.2 (code injection), then to the latest release. Run `npm audit`; the vendor warns many of its transitive findings are not exploitable in Gatsby, so triage them.

## Official Vendor Sources
Cite and fetch only these domains for Gatsby; anything else needs owner vetting.
- Vendor: Gatsby (Netlify) (build runtime: Node.js project)
- Domains: `www.gatsbyjs.com`, `github.com/gatsbyjs`, `www.netlify.com`, `nodejs.org`
- Key pages: https://www.gatsbyjs.com/docs/how-to/local-development/environment-variables/, https://www.gatsbyjs.com/docs/reference/release-notes/v5.16/, https://github.com/gatsbyjs/gatsby/discussions/39062, https://www.netlify.com/blog/gatsby-cloud-evolution/, https://nodejs.org/en/blog/release/v24.9.0

## Post-Quantum Cryptography (PQC)

As of 2026-12, nothing in Gatsby negotiates TLS for visitors: the site is static output, so PQC is the static host/CDN's job, and Gatsby documents no PQC features.

- Always check the CDN in front of `public/`; the browser decides its side, so the host is the half you control.
- Build-time source plugins fetch CMS/API content over Node's TLS; build on Node 24.9.0+ (bundles OpenSSL 3.5.3; Gatsby 5.16 officially supports Node 24) when that content is sensitive.
- For SSR/DSG pages, TLS and PQC belong to the host that runs them.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/versions/5.md` -- Gatsby 5 releases, requirements, 4 to 5 upgrade, React 19
- `references/architecture.md` -- GraphQL data layer, build process, rendering options, Slice API
- `references/encryption.md` -- `GATSBY_` env exposure, `.env` files, build-time Node TLS, PQ status, actions and sources
- `references/migration.md` -- Migration paths to Astro and Next.js

## Pattern Guides

- `references/patterns/graphql.md` -- Source plugins, queries for maintaining existing projects
- `references/patterns/migration-astro.md` -- Step-by-step Gatsby to Astro migration
