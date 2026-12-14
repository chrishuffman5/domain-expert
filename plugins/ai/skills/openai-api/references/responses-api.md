# Responses API — core

Read when composing a `responses.create` call, deciding how to carry conversation state, or running long tasks asynchronously.

## Create endpoint and confirmed parameters

> Source: https://developers.openai.com/api/docs/api-reference/responses
> Source: https://developers.openai.com/api/docs/guides/text

`POST /v1/responses`

| Parameter | Type | Notes |
|---|---|---|
| `model` | string | e.g. `"gpt-6.2-sol"`; GPT-6 Astra and GPT-6.1 Sol require Responses for tool calling |
| `input` | string \| array | Plain string, or array of message items with `role` (`developer`, `user`, `assistant`) and `content` |
| `instructions` | string | System/developer-level instructions, e.g. `"Talk like a pirate."` |
| `reasoning` | object | e.g. `{ "effort": "low" }` — reasoning-model effort control |
| `previous_response_id` | string | Chains responses into a threaded conversation |
| `conversation` | string | Attaches the response to a persisted Conversation object id |
| `store` | boolean | Persist server-side; default true, 30-day retention |
| `stream` | boolean | SSE streaming of response events |
| `background` | boolean | Run asynchronously for long tasks |
| `tools` | array | Function tools, built-in tools (`web_search`, `file_search`, `code_interpreter`, `computer`, `image_generation`), or MCP tools |
| `tool_choice` | string \| object | `"auto"`, `"required"`, `"none"`, forced-function object, or `allowed_tools` object |
| `parallel_tool_calls` | boolean | `false` restricts to zero or one tool call per turn |
| `metadata` | object | Custom key/value pairs |

**Unverified — do not present as confirmed.** The live reference page returned only a partial/paginated schema when fetched on 2026-08-05. `temperature`, `max_output_tokens`, `text.format`, `text.verbosity`, `truncation`, `include`, and `prompt_cache_key` appear in other guide pages in this skill's corpus and are individually sourced there, but no single canonical create-parameter table was obtainable. The reference page states 32+ additional properties exist beyond what was captured. Check the live reference before asserting a parameter's name, type, or default.

## Response object (confirmed fields)

> Source: https://developers.openai.com/api/docs/api-reference/responses

| Field | Notes |
|---|---|
| `id` | Unique identifier; the value you pass to `previous_response_id` |
| `created_at` | Unix timestamp, seconds |
| `error` | `ResponseError` or null — `code` and `message` |
| `incomplete_details` | Object or null — `reason` is `"max_output_tokens"` or `"content_filter"` |
| `instructions` | string \| array \| object \| null |
| `status` | `"in_progress"`, `"completed"`, `"incomplete"`; background responses add `"queued"`, `"failed"`, `"cancelled"` |
| `output` | Typed array of output items: messages, `function_call`, `reasoning`, tool-call items |
| `output_text` | SDK convenience accessor concatenating text output |

Always branch on `status` and `incomplete_details` before reading `output_text`. A truncated or content-filtered response still returns 200 with partial output.

## Cancel endpoint

> Source: https://developers.openai.com/api/docs/api-reference/responses

`POST /v1/responses/{response_id}/cancel`

"Cancels a model response with the given ID. Only responses created with the `background` parameter set to `true` can be cancelled." Idempotent — cancelling an already-final response returns the final Response object rather than an error, so retry logic does not need a guard.

## Basic usage

> Source: https://developers.openai.com/api/docs/guides/text

```python
response = client.responses.create(
    model="gpt-6.2-sol",
    input="Write a one-sentence bedtime story about a unicorn.",
)
print(response.output_text)
```

```javascript
const response = await client.responses.create({
  model: "gpt-6.2-sol",
  input: "Write a one-sentence bedtime story about a unicorn.",
});
console.log(response.output_text);
```

## Conversation state

> Source: https://developers.openai.com/api/docs/guides/conversation-state

### `previous_response_id`

Pass the prior response's `id` and the model receives the full prior context.

**Billing:** all previous input tokens for responses in the chain are billed as input tokens on **every subsequent call**. Chaining is a convenience feature, not a cost optimization — prompt caching is what keeps a long chain affordable.

WebSocket-mode nuance: the connection-local cache holds only the most recent response for low-latency continuation. If an uncached response id cannot be resolved, start a fresh turn with `previous_response_id: null` and supply the full input context manually.

### Conversations API

```python
conversation = openai.conversations.create()

response = openai.responses.create(
    model="gpt-6.2-sol",
    input=[{"role": "user", "content": "Your question"}],
    conversation=conversation.id,
)
```

Conversations store messages, tool calls, tool outputs, and other items as a durable cross-session, cross-device object.

### Retention

| Object | Retention |
|---|---|
| Response with `store: true` (default) | 30 days |
| Response with `store: false` | not persisted |
| Conversation, and any response attached to one | **no 30-day TTL — persists indefinitely** |

That asymmetry is the main reason to choose Conversations over id-chaining for anything a user returns to across sessions. It is also a data-governance consideration: attaching a response to a conversation opts it out of automatic expiry.

### Context window accounting

The context window is "the total tokens that can be used for both input and output tokens (and for some models, reasoning tokens)" — a single ceiling shared by input, output, and reasoning. Reasoning tokens are not visible in your prompt but consume the same budget. Use the tokenizer tool to estimate consumption and avoid truncation.

## Background mode

> Source: https://developers.openai.com/api/docs/guides/background

Set `"background": true` to run long tasks without client timeout concerns: OpenAI "kicks off these tasks asynchronously, and developers can poll response objects to check status over time."

```python
resp = client.responses.create(model="gpt-6.2-sol", input="...", background=True)
# poll roughly every 2s while status is "queued" or "in_progress"
result = client.responses.retrieve(resp.id)
```

Terminal states end polling: completed, failed, incomplete, canceled (the page does not list the exact status strings; `queued` and `in_progress` are the non-terminal ones). A `response.completed` webhook can replace polling.

**Completion windows (public beta on GPT-6.3 Astra, GPT-6.2 Astra, GPT-6.2 Sol, GPT-6.1 Terra, GPT-6 Luna):** `soonest` (default, no discount), `2h` (30% below Standard), `8h` (40% below Standard). Discounted windows need `service_tier` Standard (`default`), do not stream (omit `stream` or set false), share the Batch/Background queued-token rate limit, and cannot reuse or share prompt-cache entries with Standard requests.

### Streaming a background response

Set both `background: true` and `stream: true` to receive events immediately while execution continues asynchronously. Record each event's `sequence_number`; after a dropped connection, resume with the `starting_after` parameter set to the last-seen sequence number. Without that cursor a dropped connection means re-running the whole task.

### Zero Data Retention

Background mode temporarily stores response data even with `store: false` or ZDR (encrypted at rest). The 2026-08 corpus said ~10 minutes and forced `store=false`; the 2026-12-14 page does not state a duration (unverified). Design ZDR background flows to consume results immediately.

## SDK setup

> Source: https://developers.openai.com/api/docs/libraries

Python:

```bash
pip install openai
export OPENAI_API_KEY="your_api_key_here"
```

```python
from openai import OpenAI
client = OpenAI()
```

Node:

```bash
npm install openai
export OPENAI_API_KEY="your_api_key_here"
```

```javascript
import OpenAI from "openai";
const client = new OpenAI();
```

Both clients read `OPENAI_API_KEY` from the environment automatically.

Other official SDKs (libraries page, 2026-12-14): .NET `OpenAI`, Java `com.openai:openai-java` (v5, separate migration guide from v4), Go `github.com/openai/openai-go/v3`, Ruby `openai` gem (Ruby 3.3.0+). Per the changelog, Go SDK 4.0 / Java SDK 5.0 / Ruby SDK 1.0 removed retired APIs (December/November 2026); version numbers beyond that are unverified.

## State and context additions

> Source: https://developers.openai.com/api/docs/guides/conversation-state

Server-side compaction uses `context_management` with `compact_threshold` on `/responses`; `/responses/compact` is the standalone endpoint. For stateless reasoning-model requests preserve every `output` item (including reasoning items and assistant `phase` values); models that persist reasoning accept `reasoning.context: "all_turns"`. Responses also has a WebSocket mode (incremental inputs via `previous_response_id`, `stream_id` lanes). A persistent-reasoning beta (up to 24 hours per turn, 2026-12-11) and `video_read` video understanding tool exist per the changelog; neither has a fetched guide.

## Sources

- https://developers.openai.com/api/docs/api-reference/responses
- https://developers.openai.com/api/docs/guides/text
- https://developers.openai.com/api/docs/guides/conversation-state
- https://developers.openai.com/api/docs/guides/background
- https://developers.openai.com/api/docs/libraries

Fetched: 2026-08-05
Re-verified 2026-12-14: https://developers.openai.com/api/docs/guides/background, https://developers.openai.com/api/docs/guides/conversation-state, https://developers.openai.com/api/docs/libraries, https://developers.openai.com/api/docs/changelog
