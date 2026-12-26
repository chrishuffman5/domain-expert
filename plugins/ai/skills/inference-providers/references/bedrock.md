# Amazon Bedrock

Read when you are calling models through `bedrock-runtime`/`bedrock-mantle`, debugging entitlement or IAM, choosing between cross-region inference and Provisioned Throughput, wiring Guardrails, or keeping traffic off the public internet.

Snapshot of AWS and Anthropic docs on 2026-08-05. Model IDs, region lists, and prices move — re-verify against the URLs at the bottom.

## Inference APIs and endpoints

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/conversation-inference.html
> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-parameters.html
> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/inference.html

Bedrock exposes four families of inference operations on `bedrock-runtime`, plus a newer `bedrock-mantle` endpoint.

| API | Shape | Use when |
|---|---|---|
| `Converse` / `ConverseStream` | One model-agnostic request/response for every model that supports "messages"; model-specific params via `additionalModelRequestFields` | Default for new conversational apps. Tool use and Guardrails are implemented here. |
| `InvokeModel` / `InvokeModelWithResponseStream` | Provider-specific JSON body per model family (Nova, Titan, Anthropic, AI21, Cohere, DeepSeek, Luma, Meta, Mistral, OpenAI, Stability, TwelveLabs, Writer Palmyra) | You need control Converse does not expose, or a feature Converse has not surfaced yet |
| `bedrock-mantle` endpoint | OpenAI-style **Responses API**, **Chat Completions API**, and an **Anthropic Messages API** served directly | Porting OpenAI- or Anthropic-shaped code with minimal edits; Mantle-only features (Responses API for GPT OSS, background inference, server-side tools) |

> 2026-12-14: AWS now serves the OpenAI **Responses API on `bedrock-runtime` too** (`https://bedrock-runtime.{region}.amazonaws.com/openai/v1`) and recommends it for new applications; use `bedrock-mantle` (`https://bedrock-mantle.{region}.api.aws/v1`, some models under `/openai/v1`) only when a model/capability needs it. On runtime the Responses API is synchronous only (`background=true` -> 400), `model` is required on every request, no server-side tools except web search on supported models, default Project only, no application inference profiles, and closed-weight OpenAI models need a system inference profile (`us.openai.gpt-5.6-sol`, `global.openai.gpt-5.6-sol`); `GET /models` is not implemented on runtime. Stored responses are kept 30 days unless `store=false`. Source: https://docs.aws.amazon.com/bedrock/latest/userguide/bedrock-mantle.html

AWS's own guidance: "write code once, use it with different models" — Converse first, InvokeModel as the escape hatch.

Two behaviors that surprise people:

- With **Mistral AI and Meta** models, Converse embeds your input into a model-specific prompt template to enable multi-turn conversation. InvokeModel does not do this transformation. Output differences between the two APIs on those families are expected.
- **PDF handling**: works through both APIs, but Converse users must enable **citations** to get visual PDF analysis (charts, images, layout). Without citations you get basic text extraction only. Use InvokeModel when you need visual analysis without forced citations.

API restrictions documented by AWS apply identically to `InvokeModel`, `InvokeModelWithResponseStream`, `Converse`, and `ConverseStream`.

## IAM: minimum policies per endpoint

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/inference.html
> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/security-iam.html

`bedrock-runtime` (Converse + Invoke):

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "ModelInvocationPermissions",
    "Effect": "Allow",
    "Action": [
      "bedrock:InvokeModel",
      "bedrock:InvokeModelWithResponseStream",
      "bedrock:GetInferenceProfile",
      "bedrock:ListInferenceProfiles",
      "bedrock:RenderPrompt",
      "bedrock:GetCustomModel",
      "bedrock:ListCustomModels",
      "bedrock:GetImportedModel",
      "bedrock:ListImportedModels",
      "bedrock:GetProvisionedModelThroughput",
      "bedrock:ListProvisionedModelThroughputs",
      "bedrock:GetGuardrail",
      "bedrock:ListGuardrails",
      "bedrock:ApplyGuardrail"
    ],
    "Resource": "*"
  }]
}
```

`bedrock-mantle` (Responses / Chat Completions / Messages):

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "MantleInferencePermissions",
    "Effect": "Allow",
    "Action": [
      "bedrock-mantle:CreateInference",
      "bedrock-mantle:GetProject",
      "bedrock-mantle:ListProjects",
      "bedrock-mantle:ListTagsForResources"
    ],
    "Resource": "*"
  }]
}
```

Managed-policy mapping: `AmazonBedrockFullAccess` covers `bedrock-runtime`; `AmazonBedrockMantleInferenceAccess` covers `bedrock-mantle`. **They are not interchangeable** — a role with only the former gets denied on mantle.

Bedrock uses standard AWS IAM throughout: identity-based policies, resource-based policies, permissions boundaries, SCPs, RCPs, and session policies, evaluated by normal IAM logic. Programmatic access is SigV4-signed; AWS and Anthropic SDKs sign for you. Prefer IAM roles and IAM Identity Center federation over long-lived user credentials.

Invoke-only access to a single Provisioned Throughput model, with no ability to view or manage the throughput itself:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": ["bedrock:InvokeModel", "bedrock:InvokeModelWithResponseStream"],
    "Resource": "arn:aws:bedrock:us-east-1:{{account-id}}:provisioned-model/{{my-provisioned-model}}"
  }]
}
```

Console Playground access additionally needs read actions (`ListFoundationModels`, `ListInferenceProfiles`, `GetFoundationModel`), `sagemaker:ListHubContents` on `arn:aws:sagemaker:*:aws:hub/SageMakerPublicHub`, invoke scoped to both `foundation-model/*` and `inference-profile/*` ARNs, and a Marketplace subscribe grant conditioned on `aws:CalledViaLast: bedrock.amazonaws.com`.

## Model access and entitlement

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html

As of 2026-08-05 there is **no manual "request access" click-through** for most models — access is enabled by default given correct Marketplace permissions.

Mechanics that cause real incidents:

- **Auto-subscription**: the first invocation of a third-party model in an account starts the AWS Marketplace subscription in the background. It can take **up to 15 minutes**, during which calls transiently succeed or fail with `AccessDeniedException`. Wait it out before rewriting IAM.
- **Prerequisites**: the calling role needs `aws-marketplace:Subscribe`, `aws-marketplace:Unsubscribe`, `aws-marketplace:ViewSubscriptions`; the account needs a valid Marketplace payment method.
- **Anthropic models earlier than Claude Opus 4.7 require a one-time first-time-use (FTU) use-case form** (AWS: "starting with Claude Opus 4.7, Anthropic models don't require the FTU form"; still required for e.g. Sonnet 4.6, Opus 4.6, Haiku 4.5, Claude 3.x) per account, or per AWS Organization management account (opt-in Regions need it again) — company name, website, intended users, industry, use-case description — before first invocation. It does **not** apply to Anthropic models reached via `bedrock-mantle`.
- **EULA by invocation**: first use of a third-party model implicitly accepts that provider's EULA. Organizations that must review EULAs first should block via SCP/IAM, review, then unblock.
- Models from **Amazon, DeepSeek, Mistral AI, Meta, Qwen, and OpenAI are not sold through AWS Marketplace** and have no product IDs, so you cannot scope `aws-marketplace:Subscribe` conditions to them. Use `bedrock:*` deny policies on the model ARN instead.

Programmatic entitlement management (AWS CLI ≥ 2.27.42):

1. `ListFoundationModelAgreementOffers`
2. `PutUseCaseForModelAccess` (Anthropic only, one-time)
3. `CreateFoundationModelAgreement` with the offer token
4. `GetFoundationModelAvailability` — confirm `agreementAvailability: AVAILABLE`, `authorizationStatus: AUTHORIZED`, `entitlementAvailability: AVAILABLE`, `regionAvailability: AVAILABLE`

`DeleteFoundationModelAgreement` removes access, but **invoking the model again silently recreates it**. It is not a control.

**GovCloud (US)**: third-party model access must be enabled separately in *both* the linked commercial account (invoke in `us-east-1`/`us-west-2`) **and** the GovCloud account itself (console, `us-gov-west-1`, manual). Amazon's own models only need enabling in GovCloud.

### Actually blocking a model

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html
> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/security_iam_id-based-policy-examples.html

Denying `aws-marketplace:Subscribe` does **not** block first invocation, because Bedrock auto-subscribes in the background. Deny the invoke actions on the foundation-model ARN at the SCP or IAM level:

```json
{
  "Version": "2012-10-17",
  "Statement": {
    "Sid": "DenyInference",
    "Effect": "Deny",
    "Action": [
      "bedrock:InvokeModel",
      "bedrock:InvokeModelWithResponseStream",
      "bedrock:CreateModelInvocationJob"
    ],
    "Resource": "arn:aws:bedrock:*::foundation-model/{{model-id}}"
  }
}
```

Use `*` for the model ID to deny inference on all foundation models. **Denying `InvokeModel` automatically blocks `Converse` and `StartAsyncInvoke` too.** To stop an identity using a model it already has access to, in any region, deny `bedrock:*` on that model's ARN.

## Cross-region inference profiles

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/cross-region-inference.html
> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-support.html

An **inference profile** pairs a foundation model with the set of Regions requests may be routed to. Two flavors:

| | Geographic cross-Region inference | Global cross-Region inference |
|---|---|---|
| Data residency | Within a geography (US/EU/APAC) | Any supported commercial AWS Region worldwide |
| Cost | Standard pricing | ~10% cheaper |
| SCP requirement | Allow all destination Regions in the profile | Allow `"aws:RequestedRegion": "unspecified"` |
| Choose for | Data-residency/compliance obligations | Cost optimization |

Facts that change designs:

- **No routing fee.** Price is based on the **source** Region you call from.
- CRIS can route into Regions your account never opted into; manual Region enablement is not required. Prompts/outputs may be transiently stored in those destination Regions for abuse detection.
- All inter-Region traffic stays on the AWS network, encrypted in transit, never the public internet.
- CloudTrail logs cross-Region requests in the **source** Region. Read `additionalEventData.inferenceRegion` to see where a request actually ran.
- **Inference profiles do not support Provisioned Throughput.** CRIS and PT are mutually exclusive purchase paths.
- SCPs and IAM jointly gate routing. If **any** destination Region in the profile is blocked, the whole request fails — partial allowance is not partial success.

### Profile IDs and routing

- System-defined profile ID = **geography prefix + base model ID**, e.g. `us.anthropic.claude-3-haiku-20240307-v1:0`. Observed prefixes: `us`, `eu`, `jp`, `apac`, `global`.
- **Routing differs by source Region for the same profile ID.** `us.anthropic.claude-3-haiku-20240307-v1:0` called from US East (Ohio) can route to `us-east-1`, `us-east-2`, or `us-west-2`; called from US West (Oregon) it can only reach `us-east-1` and `us-west-2`.
- Global profiles' destination list grows over time as AWS adds Regions. Geography-scoped profiles' destination lists are fixed — AWS mints new profile IDs rather than changing existing ones.
- Inspect a profile with `GetInferenceProfile`; the `models` field lists model ARNs from which destination Regions can be read.
- **Application inference profiles** (user-created, for cost tracking and tagging) can be created from most non-embedding models in: ap-northeast-1, ap-northeast-2, ap-south-1, ap-southeast-1, ap-southeast-2, ca-central-1, eu-central-1, eu-west-1, eu-west-2, eu-west-3, sa-east-1, us-east-1, us-east-2, us-gov-east-1, us-west-2.
- Exact profile IDs, source/destination Regions, and Geo scope are documented **per-model on each model's detail page**, not in one master list.

## Provisioned Throughput

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/prov-throughput.html

PT reserves a guaranteed throughput level for a model at a **fixed hourly cost, billed regardless of usage until deleted**.

- **Required for any customized (fine-tuned) model** — custom models cannot be invoked on-demand at all.
- Sized in **Model Units (MUs)**; each MU guarantees a fixed input tokens/minute and output tokens/minute for a specific model. Exact throughput-per-MU and price-per-MU are **not published** — AWS says contact your account manager.
- Commitment tiers, longer = cheaper hourly: **no commitment** (delete anytime), **1 month** (locked), **6 months** (locked, most discounted).
- Custom models use the **same per-MU pricing as their base model**.
- Workflow: size MUs and term → purchase PT for a base or custom model → invoke against it → modify or delete.

## Pricing structure

> Source: https://aws.amazon.com/bedrock/pricing/

Shape, not current numbers — the per-model figures on AWS's page at fetch time were legacy-model examples and are unsafe to quote:

- **On-demand** per-million-token, varying by provider and model.
- **Batch inference** on selected models at roughly **50% below on-demand**.
- **Provisioned Throughput** hourly, commitment-tiered (AWS's illustrative example: a Cohere Command model at $49.50/hr no-commitment vs $39.60/hr with a 1-month commitment).
- **Knowledge Bases**: ~$5.00/GB-month index storage; ~$1.00 per 1,000 retrieval API calls.
- **Guardrails**: ~$0.15 per 1,000 text units for content filters.
- **Bedrock-integrated web search**: ~$12.00 per 1,000 queries.

Prices checked 2026-12-25 (web search fee last read 2026-08-05): https://aws.amazon.com/bedrock/pricing/

Confirm every figure at the pricing page before it reaches a budget.

## Guardrails

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/guardrails.html

Configurable safeguards on inputs and/or outputs (reasoning-content blocks excluded), **independent of which foundation model is used**:

- **Content filters** — Hate, Insults, Sexual, Violence, Misconduct, Prompt Attack, with per-category strength. **Standard tier** additionally catches harmful content embedded in code (comments, identifiers, string literals); Classic tier does not.
- **Denied topics** — block defined topics in queries or responses; Standard tier extends into code elements.
- **Word filters** — exact-match blocking (profanity presets, competitor names).
- **Sensitive information filters** — probabilistic PII detection/blocking or masking, plus custom regex.
- **Contextual grounding checks** — flag responses ungrounded in the provided source or irrelevant to the query. The RAG hallucination control.
- **Automated Reasoning checks** — validate responses against defined logical rules; surface hallucinations, suggest corrections, highlight unstated assumptions.

Two usage modes: attach a guardrail (ID + version) to a Converse/InvokeModel call, or call **`ApplyGuardrail`** standalone to evaluate content without invoking any model — useful for pre-screening and for testing guardrail changes without inference cost.

For RAG and chat, tag input sections to **selectively evaluate only the end-user's turn**, excluding system instructions, retrieved context, and history. This is **SDK-only** — not available in the console or Playground — and it is the fix for guardrails firing on your own retrieved documents.

Guardrails have a **working draft** you iterate on, then **version**; use the versioned guardrail in production.

## VPC and PrivateLink

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/usingVPC.html

Use an **interface VPC endpoint via AWS PrivateLink** to keep Bedrock traffic off the public internet. VPC Flow Logs monitor traffic on job containers.

Features with explicit VPC-scoped support: model customization jobs (optional VPC protection), batch inference jobs, and Knowledge Bases (via an interface endpoint into the underlying Amazon OpenSearch Serverless collection).

Setup pattern: use or create a VPC → keep default DNS settings on the endpoint route table so standard S3 URLs (`http://s3-<region>.amazonaws.com/<bucket>`) still resolve → create the Bedrock interface endpoint → restrict S3 data access through the VPC where applicable.

Deeper VPC design, PrivateLink topology, and org-wide networking belong to the `cloud-platforms` plugin.

## Claude on Bedrock

> Source: https://platform.claude.com/docs/en/build-with-claude/claude-in-amazon-bedrock (bedrock-mantle)
> Source: https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy (bedrock-runtime)

Anthropic documents **three** ways Claude reaches AWS (re-verified 2026-12-25; the older single page `claude-on-amazon-bedrock` was split):

1. **Claude in Amazon Bedrock (`bedrock-mantle`)** - native Messages API at `https://bedrock-mantle.{region}.api.aws/anthropic/v1/messages`, SSE streaming, AWS-managed infrastructure with zero Anthropic operator access. Model IDs are `anthropic.<model>` with **no ARN version suffix** (e.g. `anthropic.claude-opus-5-5`); the example request uses `anthropic-version: 2026-10-21`. Use this for 5.x models **except Fable 5.2, Mythos 5.2, Opus 5.6 and Sonnet 5.6**.
2. **Claude on Amazon Bedrock (`bedrock-runtime`)** - `InvokeModel`/`Converse` with AWS event-stream encoding, inference-profile IDs (`global.`/`us.`/`eu.`/`jp.`/`au.` + base ID). The **only** endpoint for Fable 5.2, Mythos 5.2, Opus 5.6 and Sonnet 5.6.
3. **Claude Platform on AWS** - Anthropic-operated, billed via AWS Marketplace in Claude Consumption Units, typically same-day features.

### bedrock-mantle (Claude in Amazon Bedrock)

- **Auth (three paths):** Bedrock service role (recommended; admin grants `iam:PassRole`), IAM assumed roles (12-hour max session; permission `bedrock-mantle:CreateInference` on model ARNs), or bearer tokens (Bedrock API keys; least preferred; short-term up to 12 h or long-term). A bearer token needs `bedrock-mantle:CallWithBearerToken` + `bedrock-mantle:CreateInference`; send via `AWS_BEARER_TOKEN_BEDROCK`, `x-api-key`, or `Authorization: Bearer`. Block long-term tokens with a Deny on `bedrock-mantle:CallWithBearerToken` (condition key `bedrock-mantle:bearerTokenType` = `LONG_TERM`) and, for the other endpoint, `bedrock:CallWithBearerToken` / `bedrock:bearerTokenType`.
- **SDK:** `AnthropicBedrockMantle` (Python `pip install -U "anthropic[bedrock]"`; TypeScript `AnthropicBedrockMantle` from `@anthropic-ai/bedrock-sdk`; Go `bedrock.NewMantleClient`; Java `BedrockMantleBackend`). The plain client with `base_url=https://bedrock-mantle.{region}.api.aws/anthropic` works for bearer tokens only. The `ant` CLI does not sign mantle requests.
- **Model IDs:**

| Model | ID | Access |
|---|---|---|
| Claude Fable 5.1 | `anthropic.claude-fable-5-1` | Open |
| Claude Mythos 5.1 (limited availability) | `anthropic.claude-mythos-5-1` | Verification required |
| Claude Fable 5 | `anthropic.claude-fable-5` | Open |
| Claude Mythos 5 (limited availability) | `anthropic.claude-mythos-5` | Verification required |
| Claude Opus 5.5 | `anthropic.claude-opus-5-5` | Check console model access |
| Claude Opus 5 | `anthropic.claude-opus-5` | Check console model access |
| Claude Opus 4.8 / 4.7 | `anthropic.claude-opus-4-8` / `anthropic.claude-opus-4-7` | Open |
| Claude Sonnet 5.5 | `anthropic.claude-sonnet-5-5` | Check console model access |
| Claude Sonnet 5 | `anthropic.claude-sonnet-5` | Open |
| Claude Haiku 5.5 | `anthropic.claude-haiku-5-5` | Check console model access |
| Claude Haiku 4.5 | `anthropic.claude-haiku-4-5` | Open |

- **Endpoints:** global (no premium; available for all models above) and regional (**10% premium**); inference profiles US/EU/JP/AU span multiple regions in a geography; regions marked "In-region only" support direct single-region routing. 27 regions listed (e.g. `us-east-1`, `us-east-2`, `us-west-2`, `eu-west-1`, `ap-northeast-1`).
- **Quota:** default 2M input TPM; request up to 5M input TPM and 500k output TPM without extra Anthropic approval; AWS enforces RPM (contact AWS Support).
- **Supported:** Messages API, prompt caching, thinking, tool use (Bash, browser use, computer use, memory, text editor), citations, structured outputs, and **Claude Managed Agents** (own client/setup; available in 14 listed regions). **Not supported:** URL sources / Files API; server-side tools (code execution, web search, web fetch, advisor); Agent Skills, MCP connector, programmatic tool calling; Message Batches / Models / Admin / Compliance / Usage-Cost endpoints; server-side `fallbacks` (use client-side fallback).
- Logs go to CloudWatch and CloudTrail; Anthropic recommends >=30-day rolling retention.

### bedrock-runtime (InvokeModel / Converse)

Newer Claude models are offered **only via inference profiles**. Calling a base model ID fails with an HTTP 400 such as `Invocation of model ID anthropic.claude-opus-5 with on-demand throughput isn't supported. Retry your request with the ID or ARN of an inference profile that contains this model.` Profile ID = prefix + base ID (`global.anthropic.claude-opus-5-6`), or the ARN `arn:aws:bedrock:{region}:{account-id}:inference-profile/{inference-profile-id}`. Prefixes are `global`, `us`, `eu`, `jp`, `au` (the page's column is `au`, not `apac`).

| Model | Base ID | global | us | eu | jp | au |
|---|---|---|---|---|---|---|
| Fable 5.2 | `anthropic.claude-fable-5-2` | Yes | Yes | No | No | No |
| Mythos 5.2 (limited) | `anthropic.claude-mythos-5-2` | Yes | Yes | No | No | No |
| Fable 5.1 | `anthropic.claude-fable-5-1` | Yes | Yes | No | No | No |
| Mythos 5.1 (limited) | `anthropic.claude-mythos-5-1` | Yes | Yes | No | No | No |
| Fable 5 | `anthropic.claude-fable-5` | Yes | Yes | No | No | No |
| Opus 5.6 | `anthropic.claude-opus-5-6` | Yes | Yes | No | No | No |
| Opus 5.5 | `anthropic.claude-opus-5-5` | Yes | Yes | Yes | Yes | Yes |
| Opus 5 | `anthropic.claude-opus-5` | Yes | Yes | Yes | No | Yes |
| Opus 4.8 | `anthropic.claude-opus-4-8` | Yes | Yes | Yes | Yes | Yes |
| Opus 4.7 | `anthropic.claude-opus-4-7` | Yes | Yes | Yes | Yes | Yes |
| Opus 4.6 | `anthropic.claude-opus-4-6-v1` | Yes | Yes | Yes | No | Yes |
| Opus 4.5 (deprecated) | `anthropic.claude-opus-4-5-20251101-v1:0` | Yes | Yes | Yes | No | No |
| Opus 4.1 (deprecated) | `anthropic.claude-opus-4-1-20250805-v1:0` | No | Yes | No | No | No |
| Sonnet 5.6 | `anthropic.claude-sonnet-5-6` | Yes | Yes | No | No | No |
| Sonnet 5.5 | `anthropic.claude-sonnet-5-5` | Yes | Yes | Yes | Yes | Yes |
| Sonnet 5 | `anthropic.claude-sonnet-5` | Yes | Yes | Yes | No | Yes |
| Sonnet 4.6 | `anthropic.claude-sonnet-4-6` | Yes | Yes | Yes | Yes | Yes |
| Sonnet 4.5 (deprecated) | `anthropic.claude-sonnet-4-5-20250929-v1:0` | Yes | Yes | Yes | Yes | Yes |
| Haiku 5.5 | `anthropic.claude-haiku-5-5` | Yes | Yes | Yes | Yes | Yes |
| Haiku 4.5 | `anthropic.claude-haiku-4-5-20251001-v1:0` | Yes | Yes | Yes | Yes | Yes |

Claude Sonnet 4, Sonnet 3.7, Opus 4, and Haiku 3.5 no longer appear in Anthropic's current table (earlier snapshot listed them as deprecated/retired); AWS sets its own lifecycle dates - check https://docs.aws.amazon.com/bedrock/latest/userguide/model-lifecycle.html (not re-fetched).

**API version warning:** the latest Anthropic SDKs send API version `2026-10-21` by default, including through Bedrock; **models numbered 4.6 or lower do not support it on Bedrock** and requests can return 400. For them pin the older SDK major (`pip install -U "anthropic[bedrock]<2"`, `npm install @anthropic-ai/bedrock-sdk@0`, `dotnet add package Anthropic.Bedrock --version 0.14.1`, Go `github.com/anthropics/anthropic-sdk-go/bedrock`, Java `2.+`, PHP `<1.0`, Ruby `~> 1.0`). With raw boto3 `InvokeModel` you set `anthropic_version` (`bedrock-2023-05-31` in the Anthropic example) in the body yourself.

Enumerate live: `aws bedrock list-foundation-models --region=us-west-2 --by-provider anthropic --query "modelSummaries[*].modelId"` and `aws bedrock list-inference-profiles --region us-west-2`. Anthropic's page lists AWS CLI >= 2.13.23 and `boto3 >= 1.28.59`.

```python
from anthropic import AnthropicBedrock   # for 4.6-and-lower models pin anthropic<2
client = AnthropicBedrock(aws_region="us-west-2")  # pass the region explicitly
message = client.messages.create(
    model="global.anthropic.claude-opus-4-6-v1", max_tokens=256,
    messages=[{"role": "user", "content": "Hello, world"}],
)
```

Bearer tokens work on `bedrock-runtime` too (`AWS_BEARER_TOKEN_BEDROCK` or `api_key=`); cURL against `InvokeModel` otherwise needs SigV4 signing. The `ant` CLI reaches bedrock-runtime when `ANTHROPIC_BEDROCK_REGION` is set (or `--bedrock-region`); leave `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN`, profiles, and WIF variables unset or they take precedence.

**Global vs regional:** `global.` = dynamic routing, **no premium**, recommended; regional prefixes carry a **10% premium** on Claude 4.5 and later (outside AWS GovCloud) - switching is a prefix swap.

**Not supported on bedrock-runtime**: URL sources / Files API; server-side tools (code execution, web search, web fetch, advisor); Agent Skills, MCP connector, programmatic tool calling; Message Batches / Models / Admin / Compliance / Usage-Cost endpoints; **Claude Managed Agents** (use mantle); server-side `fallbacks`; **automatic prompt caching** (top-level `cache_control` - use explicit breakpoints). **Supported:** Messages API, prompt caching, token counting on select models via Bedrock `CountTokens`, thinking, tool use, citations, structured outputs, PDF support via Converse and InvokeModel, `computer_toolset_20260801` / `browser_toolset_20260801` on select models via InvokeModel (no beta header), mid-conversation system messages via InvokeModel on select models (not Sonnet 5).

**Data retention:** Claude Opus 5.6 runs only in a data-retention mode that retains prompts and responses (e.g. `aws_review`) unless AWS or Anthropic has confirmed the account for zero data retention. The setting applies account-wide per region; a project can have its own. In GovCloud it is available only with zero data retention to eligible customers.

**Context window:** on bedrock-runtime, Claude 4.6 and later have 1M tokens; Opus 4.5, Opus 4.1, Sonnet 4.5, and Haiku 4.5 have 200k. **Request payload caps at 20 MB** regardless of token limit.

**Activity logging:** Bedrock invocation logging can capture prompts and completions; Anthropic recommends a 30-day rolling log. Enabling it does not give AWS or Anthropic access to your content.

## OpenAI models on Bedrock

> Source: https://developers.openai.com/api/docs/guides/amazon-bedrock.md, https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-openai-gpt-6-3-astra.html, https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-openai-gpt-6-2-sol.html (fetched 2026-12-25)

- IDs are `openai.<model>` (e.g. `openai.gpt-6.3-astra`, `openai.gpt-6.2-sol`). On bedrock-mantle call them at `https://bedrock-mantle.{region}.api.aws/openai/v1` (Responses, Chat Completions); 6.3 Astra and 6.2 Sol are in-Region in `us-east-1` only. On bedrock-runtime use `us.` or `global.` inference profiles (Responses, Chat Completions, Converse, Invoke).
- Auth: Bedrock API key in `AWS_BEARER_TOKEN_BEDROCK`, or SigV4 from the AWS credential chain. The OpenAI Python SDK takes `from openai.providers import bedrock` and `OpenAI(provider=bedrock(...))`; .NET supports API keys only.
- Both endpoints: structured outputs, function calling, streaming, reasoning effort, persisted reasoning (supported models), prompt caching, custom tools, client-side tool search, computer use. Mantle only: hosted web search, background mode.
- Not available: async tool calling, WebSocket, mid-turn steering, pro mode, programmatic tool calling, multi-agent, hosted file search, shell, image generation, remote MCP.

## Sources

- https://docs.aws.amazon.com/bedrock/latest/userguide/conversation-inference.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/model-parameters.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/inference.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/bedrock-mantle.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/security-iam.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/security_iam_id-based-policy-examples.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/models-supported.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/cross-region-inference.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/inference-profiles-support.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/prov-throughput.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/guardrails.html
- https://docs.aws.amazon.com/bedrock/latest/userguide/usingVPC.html
- https://aws.amazon.com/bedrock/pricing/
- https://platform.claude.com/docs/en/build-with-claude/claude-on-amazon-bedrock-legacy
- https://platform.claude.com/docs/en/build-with-claude/claude-in-amazon-bedrock

Fetched: 2026-08-05
Re-verified 2026-12-25: https://platform.claude.com/docs/en/build-with-claude/claude-in-amazon-bedrock, .../claude-on-amazon-bedrock-legacy (by targeted search), and the OpenAI-on-Bedrock sources above. 2026-12-14: https://docs.aws.amazon.com/bedrock/latest/userguide/model-access.html, .../bedrock-mantle.html, .../cross-region-inference.html. Other AWS userguide sections date from 2026-08-05.
