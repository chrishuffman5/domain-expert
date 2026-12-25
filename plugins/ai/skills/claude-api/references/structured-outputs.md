# Structured Outputs and Strict Tool Use

Read when the response must be machine-parseable, or when tool inputs must validate against a schema.

## Two complementary features

> Source: https://platform.claude.com/docs/en/build-with-claude/structured-outputs

1. **JSON outputs** — `output_config.format` constrains the entire response to a JSON Schema.
2. **Strict tool use** — `"strict": true` on a tool definition guarantees the call's `input` validates against `input_schema`.

Use the first when you want data back; use the second when you want a reliable call into your own code. They compose.

Supported models (as of 2026-12-25): `claude-opus-5-6`, `claude-sonnet-5-6`, `claude-fable-5-2`, `claude-mythos-5-2`, `claude-fable-5-1`, `claude-mythos-5-1`, `claude-fable-5`, `claude-mythos-5`, `claude-mythos-preview`, `claude-opus-5-5`, `claude-opus-5`, `claude-sonnet-5-5`, `claude-sonnet-5`, `claude-haiku-5-5`, `claude-haiku-4-5-20251001`, `claude-opus-4-8`, `claude-opus-4-7`, `claude-opus-4-6`, `claude-sonnet-4-6`, `claude-opus-4-5-20251101` (Sonnet 4.5 is no longer listed; it is retired). On models that reject forced `tool_choice` (Opus 5.5/5.6, Sonnet 5.5/5.6, Fable/Mythos 5.1/5.2) structured outputs and strict tool use are the replacement. Available on the Claude API, Claude Platform on AWS, Amazon Bedrock, Google Cloud, and Microsoft Foundry — notably broader platform coverage than the server tools.

## JSON output

> Source: https://platform.claude.com/docs/en/build-with-claude/structured-outputs

```json
{
  "output_config": {
    "format": {
      "type": "json_schema",
      "schema": {
        "type": "object",
        "properties": {
          "name": {"type": "string"},
          "email": {"type": "string"},
          "demo_requested": {"type": "boolean"}
        },
        "required": ["name", "email", "demo_requested"],
        "additionalProperties": false
      }
    }
  }
}
```

Claude returns valid JSON matching the schema directly in the text content block — no wrapper object, no retry loop for schema violations. Delete any "respond only with JSON" prompt scaffolding and post-hoc repair code once this is enabled.

## JSON Schema support matrix

> Source: https://platform.claude.com/docs/en/build-with-claude/structured-outputs

**Supported**: `object`, `array`, `string`, `integer`, `number`, `boolean`, `null`; `enum` and `const` (scalar values only); `anyOf`; `allOf`; `$ref` / `$defs` / `definitions`; `default`; `required`; `additionalProperties: false`; string `format` values `date-time`, `time`, `date`, `duration`, `email`, `hostname`, `uri`, `ipv4`, `ipv6`, `uuid`; simple `pattern` regexes (no backreferences, lookarounds or `\b`); array `minItems` (only 0 or 1).

**Not supported** (400): recursive schemas; `oneOf`; `not`; numeric constraints (`minimum`, `maximum`, `multipleOf`); other array constraints; `additionalProperties` other than `false`; external `$ref`; complex types inside `enum`. `minLength`/`maxLength` are accepted but **not enforced**.

On Opus 5.6 and Sonnet 5.6, most keywords outside JSON Schema (such as OpenAPI's `nullable`) also return 400; use `"type": ["string", "null"]`. Earlier models can differ: https://platform.claude.com/docs/en/build-with-claude/structured-outputs/earlier-models.

Limits: at most 256 `strict` tools per request on the 5.6 models (20 on Opus 5.5 and Sonnet 5.5), plus internal complexity limits and a 180-second compilation timeout.

A response on a model later than Claude 5.5 can stop with `stop_reason: "schema_enforcement_failed"`: discard it and run none of its tool calls (Amazon Bedrock returns an error instead).

Design to the supported subset and enforce the rest in your code. A schema using `minimum` or `maxLength` is not a working guardrail here — validate those server-side after parsing.

## Strict tool use

> Source: https://platform.claude.com/docs/en/build-with-claude/structured-outputs

```json
{
  "tools": [{
    "name": "search_flights",
    "strict": true,
    "input_schema": {
      "type": "object",
      "properties": {"destination": {"type": "string"}, "date": {"type": "string", "format": "date"}},
      "required": ["destination", "date"],
      "additionalProperties": false
    }
  }]
}
```

The same schema subset applies. Strict mode composes with `defer_loading` (tool search) without recompilation, because the grammar is built from the full toolset.

## SDK helpers

> Source: https://platform.claude.com/docs/en/build-with-claude/structured-outputs

| Language | Helper |
|---|---|
| Python / TypeScript | `client.messages.parse()` with Pydantic models or Zod schemas (`zodOutputFormat()`) |
| Java | `outputConfig(Class<T>)` |
| Ruby | `Anthropic::BaseModel` + `output_config: {format: Model}` |
| PHP | Classes implementing `StructuredOutputModel` |
| C# | Generic `Create<T>()` |
| Go | Raw JSON schema via `OutputConfigParam` |

The compiled schema is cached for up to **24 hours** since last use. Keep schemas stable rather than generating them per request.

## Sources

- https://platform.claude.com/docs/en/build-with-claude/structured-outputs
- https://platform.claude.com/docs/en/agents-and-tools/tool-use/tool-search-tool

Fetched: 2026-08-05
Re-verified 2026-12-25: https://platform.claude.com/docs/en/build-with-claude/structured-outputs.md, https://platform.claude.com/docs/en/build-with-claude/structured-outputs/schema-rules.md
