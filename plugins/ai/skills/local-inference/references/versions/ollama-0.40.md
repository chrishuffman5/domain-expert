# Ollama 0.40.x Changes

Newest final release tag seen: 0.40.26 (2026-12-25). Windows and macOS apps update themselves, so a behaviour change can arrive without action on your part.

## Changes that alter results
> Source: https://github.com/ollama/ollama/releases

| Version | Change | What to do |
|---|---|---|
| 0.40.14 | OpenAI-compatible endpoints stop forcing `temperature` and `top_p` to 1.0; the model's defaults apply | Send sampling values explicitly if output changed |
| 0.40.16 | `/v1/responses` no longer truncates silently by default | Handle over-length input, or send `truncation: "auto"` |
| 0.40.17 | Tool schemas keep JSON Schema keywords Ollama does not model; disabling thinking maps to the lowest reasoning level | Re-test tool calls; do not assume thinking is fully off |
| 0.40.18 | Jetpack 5 support removed | Upgrade Jetson devices or stay on an older version |

> Source: https://github.com/ollama/ollama/releases/tag/v0.40.25

- 0.40.25 moves to llama.cpp b13494. In the MLX runner, control-token text in input is now treated as plain text.

> Source: https://github.com/ollama/ollama/compare/v0.40.25...v0.40.26

- 0.40.26 (commit history) moves llama.cpp to b13665, adds a native agent runtime, buffers streamed Responses API text and reasoning by item, accepts blank tool-call arguments, and rejects MLX CUDA startup without a visible GPU.

## Sources

- https://github.com/ollama/ollama/releases
- https://github.com/ollama/ollama/releases/tag/v0.40.25

Fetched: 2026-12-24
