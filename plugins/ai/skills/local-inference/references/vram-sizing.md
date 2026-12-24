# VRAM Sizing

No vendor page gives a total-VRAM formula. Everything marked **(estimate)** is arithmetic on vendor data. Use it to rule options out, then measure.

## Weights
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/README.md

`GB = parameters in billions x bits per weight / 8` **(estimate)**. Divide by 1.074 for GiB.

Measured by llama.cpp on one 8B model:

| Type | Bits per weight | Size (GiB) |
|---|---|---|
| IQ3_M | 3.76 | 3.52 |
| Q3_K_M | 4.00 | 3.74 |
| IQ4_XS | 4.46 | 4.17 |
| Q4_K_M | 4.89 | 4.58 |
| Q5_K_M | 5.70 | 5.33 |
| Q6_K | 6.56 | 6.14 |
| Q8_0 | 8.50 | 7.95 |
| F16 | 16.0 | 14.96 |

Published sizes to check against: Llama 3.1 at Q4_K_M is 4.9 GB (8B), 43.1 GB (70B) and 249.1 GB (405B). Always prefer the real file size when you have it.

## Quality cost of a quant
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/quantize.cpp

Perplexity increase on Llama-3-8B: Q2_K +3.52, Q3_K_M +0.657, Q4_0 +0.469, Q4_K_S +0.269, Q4_K_M +0.175, Q5_K_M +0.057, Q6_K +0.022, Q8_0 +0.003.

- Treat Q4_K_M as the floor: loss grows sharply below it **(judgment from these figures)**.
- Going from Q6_K to Q8_0 buys little here. Spend that memory on context instead **(estimate)**.
- These numbers are for one model. Test your own task.

## KV cache
> Source: https://github.com/ollama/ollama/blob/main/docs/faq.mdx

- Cost scales with `context x parallel requests`.
- `q8_0` uses about half the memory of `f16`, and `q4_0` about a quarter.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md

- One vLLM error example needs 24.0 GiB of KV cache for a single 131072-token request. That is 192 KiB per token for that model **(estimate)**: about 6 GiB at 32k and 12 GiB at 64k.
- Cost per token varies widely between models. Use the example for scale, not as a constant.

### Measure the real cost per token

Method **(estimate)**: load the same model at two context sizes and compare GPU memory while it stays 100% on the GPU.

```powershell
function Get-VramAtContext([string]$Model, [int]$Context) {
    $body = @{ model = $Model; prompt = 'hi'; stream = $false
               options = @{ num_ctx = $Context; num_predict = 1 } } | ConvertTo-Json -Depth 5
    $null = Invoke-RestMethod -Method Post -Uri 'http://localhost:11434/api/generate' `
        -ContentType 'application/json' -Body $body
    ollama ps | Out-Host                       # stop if this is not 100% GPU
    # first GPU only; value is MiB
    [int](nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | Select-Object -First 1)
}
$small = Get-VramAtContext 'llama3.2' 8192
$large = Get-VramAtContext 'llama3.2' 16384
'{0:N0} KiB per token' -f (($large - $small) * 1024 / 8192)
```

Keep `OLLAMA_NUM_PARALLEL=1` while measuring, and close other GPU applications.

## A 24 GB GPU, worked through
> Source: https://www.nvidia.com/en-us/geforce/laptops/compare/

The RTX 5090 Laptop GPU is the only RTX 40 or 50 laptop part listed with 24 GB. The RTX 4090 Laptop GPU has 16 GB.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

llama.cpp's `--fit` keeps 1024 MiB free per device by default, which leaves about 23 GiB. A desktop session, browser or game uses more of it.

Scenarios using the 192 KiB per token example **(estimate)**:

| Model and quant | Weights | Context and KV type | KV | Total | Verdict on 23 GiB |
|---|---|---|---|---|---|
| 8B Q8_0 | 7.9 | 64k f16 | 12 | 19.9 | Fits |
| 14B Q4_K_M | 8.0 | 64k f16 | 12 | 20.0 | Fits |
| 14B Q8_0 | 13.9 | 32k f16 | 6 | 19.9 | Fits |
| 24B Q4_K_M | 13.7 | 32k f16 | 6 | 19.7 | Fits |
| 24B Q4_K_M | 13.7 | 64k q8_0 | 6 | 19.7 | Fits |
| 32B Q4_K_M | 18.2 | 32k f16 | 6 | 24.2 | Spills to CPU |
| 32B Q4_K_M | 18.2 | 32k q8_0 | 3 | 21.2 | Tight |
| 70B Q4_K_M | 39.8 | any | - | over 39 | Does not fit |

Compute buffers are not included, so treat anything above about 21 GiB as doubtful.

> Source: https://github.com/ollama/ollama/blob/main/server/routes.go

Ollama picks its default context from total VRAM across GPUs, less `OLLAMA_GPU_OVERHEAD` per GPU: 32768 from 23 GiB and 262144 from 47 GiB. A 24 GB card therefore starts at 32k even for a 32B model. A large enough `OLLAMA_GPU_OVERHEAD` can also push that card down to the 4k tier **(estimate)**.

## When it does not fit

In order of least damage **(estimate)**:

1. Cut parallel requests to 1.
2. Cut context to what the task uses.
3. Quantize the KV cache to `q8_0`.
4. Drop one quant level, not below Q4_K_M.
5. Use a smaller model.
6. For MoE models in llama.cpp, move experts to the CPU with `-ncmoe N`.
7. Accept partial CPU offload, for latency-tolerant work only.

## Confirm
> Source: https://github.com/ollama/ollama/blob/main/docs/context-length.mdx

- Ollama: `ollama ps` must show `100% GPU` and the expected `CONTEXT`.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md

- vLLM: read `GPU KV cache size: N tokens, Maximum concurrency for M tokens per request: Kx` in the startup log.

## Sources

- https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/quantize.cpp
- https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
- https://github.com/ollama/ollama/blob/main/docs/faq.mdx
- https://github.com/ollama/ollama/blob/main/docs/context-length.mdx
- https://github.com/ollama/ollama/blob/main/server/routes.go
- https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md
- https://www.nvidia.com/en-us/geforce/laptops/compare/

Fetched: 2026-12-24
