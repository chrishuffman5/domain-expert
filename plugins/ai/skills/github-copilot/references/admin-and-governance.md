# Plans, administration, and governance

Read when answering "can my plan do X," when configuring org/enterprise policy, when auditing Copilot activity, or when setting up Copilot Spaces.

## Plans and pricing

> Source: https://docs.github.com/en/copilot/get-started/plans

| Plan | Price | Audience | Notable inclusions |
|---|---|---|---|
| Copilot Free | free | Individuals without org/enterprise access | Limited features and models, **auto model selection only** |
| Copilot Student | free (verified) | Verified students | Unlimited completions, an AI credit allowance, limited chat/agent usage, auto selection only |
| Copilot Pro | $10/mo | Individuals (free for some users) | Unlimited inline suggestions, a selection of models, cloud agent, **1,500 AI credits/mo** (1,000 base + 500 flex) |
| Copilot Pro+ | $39/mo | Individuals | **7,000 credits** (3,900 + 3,100), premium models |
| Copilot Max | $100/mo | Individuals | **20,000 credits** (10,000 + 10,000), priority access to premium models |
| Copilot Business | $19/seat/mo | Orgs on GitHub Free/Team, and enterprises | **1,900 credits/user/mo**, pooled; premium models, centralized management, policy controls |
| Copilot Enterprise | $39/seat/mo | GitHub Enterprise Cloud | **3,900 credits/user/mo**, pooled; priority access, enterprise capabilities |
| Copilot access | $0 seat with GitHub Enterprise Cloud licence; $10/user/mo Standalone | Enterprise users | No included allowance; metered usage billed separately |

Credits: 1 AI credit = $0.01; usage beyond allowances is billed per credit; inline suggestions are unlimited and use no credits (Free: 2,000 completions/month). Spend controls and budgets (e.g. a $0 "Bundled AI credits" budget with stop-at-limit) cap overage.

Prices checked 2026-12-26: https://docs.github.com/en/copilot/get-started/plans

Feature gating that matters most often:

- **Cloud agent / Copilot in the cloud**: the plans table includes agent work from Student upward, not Free, while a note on the same page says Copilot in the cloud is on all plans. Confirm in the product for Free.
- **Code review**: Free is limited to "Review selection" in VS Code; full code review starts at Student.
- **Model selection**: Free and Student get auto selection only; Pro through Enterprise get manual selection.
- **Premium models**: availability per plan is a per-model table on the plans page (e.g. Sonnet 5.6 is on Pro/Pro+/Max; Opus 5.6 is not on Pro).
- **Management**: Business and Enterprise provide centralized administration and policy controls. Enterprise can assign Copilot Enterprise or Business to specific organizations or teams.

Signups: the April 2026 pause on new Copilot Business signups no longer appears on the plans page; GitHub reopened Business and Enterprise signups for card/PayPal customers from 2026-09-01 (gradually over a few weeks), with each new seat requiring upfront payment before access, and existing card/PayPal customers moving to upfront per-seat charging from 2026-10-01; prices and prorating unchanged (changelog 2026-08-28, 2026-09-03). From 2026-08-31 a user with seats in several orgs gets model access only from the org paying for their usage. Aug-28 changelog also announced a single "Copilot in the cloud" policy replacing separate cloud-agent and Chat policies (no earlier than 2026-09-28) and a Copilot code review default effort of Balanced.

Per-model cost is published as per-token prices (input, cached input, cache write, output per 1M tokens, with long-context tiers) at https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing; cite that page rather than estimating.

## Enterprise policy controls

> Source: https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-enterprise/manage-enterprise-policies

Location: enterprise settings → **AI controls**, with sidebar sections **Agents**, **Copilot**, and **MCP** — three policy categories: Agents policies, Copilot policies, MCP policies.

UI patterns: dropdown menus selecting an enforcement option, toggle switches, and click-through to per-policy detail pages.

Confirmed named policies and defaults:

- **"Suggestions matching public code"** — set to **Blocked** by default for Copilot Business users; adjustable in the Privacy section of the Copilot policy page.
- **"MCP servers in Copilot"** — controls only where MCP support is generally available **within Copilot itself**. It does **not** govern access permissions for GitHub's own MCP server used inside third-party applications such as Cursor or Claude; that is governed separately.
- Enterprise owners can opt into user feedback collection by enabling "Copilot in GitHub.com."

**Unverified gap**: a full enumeration of every enterprise/org policy name with its default enforcement value was not available on the fetched pages. Only the policies above are confirmed — do not present an invented policy list as authoritative.

## Organization policy controls

> Source: https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-organization/manage-policies

Two management areas:

- **Policies** — privacy and feature availability.
- **Models** — access to advanced/paid models beyond the default set.

Confirmed named policies:

- **"MCP servers in Copilot"** — use where MCP server support is GA.
- **Third-party coding agents** — enabling Anthropic Claude and OpenAI Codex as alternative coding agents. (Operating those tools themselves is the `codex` and `claude-code` siblings' territory; this policy is only the GitHub-side switch.)
- **"Copilot in GitHub.com"** — feedback collection and preview features.

Configuration: click a policy's dropdown and select an enforcement option; multiple enforcement levels exist per policy (not enumerated on the fetched page).

**Precedence**: "If your enterprise owner has selected a specific policy… you cannot override that setting at the organization level." Enterprise beats organization — check the enterprise setting before debugging an org-level one.

## Organization access management

> Source: https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-organization/manage-access

Organization owners grant and revoke Copilot access for members, with dedicated flows for granting to some or all members and for revoking. An **approval-request workflow** lets owners approve or deny member requests for Copilot access. The page also references network routing controls for subscription-based access management without further detail.

## Audit logs

> Source: https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-enterprise/review-audit-logs

Two categories of logged events:

1. **Copilot plan changes** — "Changes to your Copilot plan, such as changes to settings and policies or a user losing or receiving a license."
2. **Agent activity** — records of Copilot agents operating on GitHub's website.

**Hard limitation**: the audit log does **not** capture client-session data such as local prompts. Organizations needing that must build custom solutions — for example webhooks forwarding CLI events to an internal logging service. Never tell a compliance owner that GitHub's audit log covers IDE or CLI prompt content.

Access: enterprise settings on GitHub.com → gear icon → **Audit log**.

Search and filter:

| Query | Returns |
|---|---|
| `action:copilot` | All Copilot-related events |
| `action:copilot.cfb_seat_assignment_created` | License assignment events |
| `actor:Copilot` | Agent activity records |

**Retention: 180 days.** For longer history and automated anomaly detection, GitHub recommends streaming to a SIEM platform — SIEM design and detection content belong to the security plugin.

## Administration page index

> Source: https://docs.github.com/en/copilot/how-tos/administer-copilot
> Source: https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-organization

Top level under `/en/copilot/how-tos/administer-copilot/`:

- `manage-for-organization` — subscribe, manage, and control Copilot policies at org level
- `manage-for-enterprise` — licensing, access control, policies/guardrails, usage monitoring
- `manage-mcp-usage` — control availability of MCP servers for developers company-wide
- `download-activity-report` — license-usage reporting for org/enterprise
- `view-usage-and-adoption` — Copilot usage metrics dashboard
- `view-code-generation` — code-generation dashboard
- `view-impact-dashboard` — Copilot impact dashboard

Organization subpages under `manage-for-organization/`:

- `manage-plan`, `manage-access`, `manage-policies`
- `add-copilot-cloud-agent` — cloud agent setup for the org
- `configure-runner-for-coding-agent` — runner type configuration (detail in `cloud-agent.md`)
- `prepare-for-custom-agents` — org readiness for custom agents
- `manage-default-models`, `enable-custom-models` — model availability and custom models
- `review-activity`

## Copilot Spaces

> Source: https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/copilot-spaces/create-copilot-spaces

Containers that "centralize relevant content that grounds Copilot's responses" for a specific task.

Creation: `github.com/copilot/spaces` → **Create space** → descriptive name → personal or organization ownership → confirm → optional description. Name and description are editable later via the edit icon.

Context types:

- **Instructions** — free-form text defining Copilot's focus, expertise, task types, and boundaries.
- **Sources** — files, folders, repositories (smart-searched); URLs to GitHub PRs and issues; uploaded documents (images, text, spreadsheets); pasted text such as notes or transcripts.

Attaching a repository uses smart search across it (good for large-scale queries); attaching individual files loads them fully (best when specific documents must always be prioritized). A space attached to a repository automatically tracks the latest code on the **main branch**. Files can be added from GitHub's code view via the **Add to space** icon.

## Content exclusion

> Source: https://docs.github.com/en/copilot/how-tos/configure-content-exclusion/exclude-content-from-copilot

Available on Copilot Business and Enterprise. Repository admins, org owners, and enterprise owners configure it: repository **Settings → Copilot → Content exclusion** (repo-level only for org-owned repositories, not personal repos), paths as `- "/path"` YAML lines, fnmatch patterns, case-insensitive, `#` comments, inherited org/enterprise exclusions shown read-only. Content exclusions are also honored in cloud sandboxes and (GA 2026-09-02) the Copilot app and CLI. Full supported-client list lives on the 'Content exclusion for GitHub Copilot' concept page (not fetched).

## Sources

- https://docs.github.com/en/copilot/get-started/plans
- https://docs.github.com/en/copilot/how-tos/administer-copilot
- https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-organization
- https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-organization/manage-policies
- https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-organization/manage-access
- https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-enterprise/manage-enterprise-policies
- https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-enterprise/review-audit-logs
- https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/copilot-spaces/create-copilot-spaces
- https://docs.github.com/en/copilot/how-tos/configure-content-exclusion/exclude-content-from-copilot
- https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing
- https://github.blog/changelog/2026-09-03-reopening-copilot-business-and-enterprise-signups/
- https://github.blog/changelog/2026-08-28-upcoming-changes-to-github-copilot-policies-and-billing/
- https://github.blog/changelog/2026-08-31-copilot-model-access-update-for-github-team-plans/

Fetched: 2026-08-05
Re-verified 2026-12-14: https://docs.github.com/en/copilot/get-started/plans, .../manage-for-enterprise/review-audit-logs (180 days, action:copilot, actor:Copilot, no client-session data: confirmed), .../manage-for-enterprise/manage-enterprise-policies (AI controls path and MCP-policy note: confirmed); org policies, access-request, Spaces pages not re-fetched
Re-verified 2026-12-25 (docs source): plans page, model table, audit-log retention.
