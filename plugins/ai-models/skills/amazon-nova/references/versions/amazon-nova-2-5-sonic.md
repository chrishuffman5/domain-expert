# Amazon Nova 2.5 Sonic (`amazon.nova-2-5-sonic`)

**Canonical ID:** `amazon.nova-2-5-sonic`  
**Status:** active  
**Release:** 2026-10-05 (Bedrock model card launch date)  
**License:** Proprietary hosted service

## Capability and limits

- speech and text input and output
- real-time bidirectional streaming
- tool use, including asynchronous tool calling
- seven languages (AWS product page)
- Context: 256K tokens; max output 64K
- Pricing: Not on the model card; see Amazon Bedrock pricing
- Availability: Amazon Bedrock InvokeModelWithBidirectionalStream, in-Region only: us-east-1, us-west-2, eu-north-1, ap-northeast-1

The card supports neither Converse nor Invoke, and lists Guardrails, Knowledge Bases, Agents and Flows as unsupported. It states no legacy or replacement date for Nova 2 Sonic.

> Source: https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-nova-2-5-sonic.html ; https://aws.amazon.com/nova/models/

## Selection guidance

Start new voice projects here; keep Nova 2 Sonic only for pinned deployments or if you need a capability or profile that 2.5 lacks.

**Strengths recorded:** vendor states better reasoning, instruction following and tool calling than Nova 2 Sonic, with lower latency; EOL no sooner than 2027-10-05 with at least 6 months legacy period.

**Limitations recorded:** no Geo or Global inference profile; context 256K, smaller than the 1M on the Nova 2 Sonic card; default quota 20 concurrent sessions per account per Region.

## Adoption

unknown (No model-level usage or download figure on the pages fetched; 2026-12-17).

## Sources

- https://docs.aws.amazon.com/bedrock/latest/userguide/model-card-amazon-nova-2-5-sonic.html
- https://aws.amazon.com/nova/models/

Fetched: 2026-12-25
The model card was a stored copy retrieved 2026-12-17; the product page one retrieved 2026-12-16.
