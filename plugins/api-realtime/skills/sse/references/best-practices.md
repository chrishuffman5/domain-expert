# SSE Best Practices

## Server Implementations

### Node.js — Express

```javascript
app.get('/events', (req, res) => {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('X-Accel-Buffering', 'no'); // only read by Nginx
  res.flushHeaders();

  let counter = 0;
  const interval = setInterval(() => {
    counter++;
    res.write(`id: ${counter}\ndata: ${JSON.stringify({ time: Date.now() })}\n\n`);
  }, 1000);

  const keepalive = setInterval(() => res.write(': keepalive\n\n'), 15000);

  req.on('close', () => {
    clearInterval(interval);
    clearInterval(keepalive);
    res.end();
  });
});
```

Key: `res.flushHeaders()` sends headers immediately. `req.on('close')` detects client disconnect.

### Node.js — Fastify

Use the official `@fastify/sse` plugin. It handles headers, heartbeats (30 s default) and `Last-Event-ID`:

```javascript
await fastify.register(require('@fastify/sse'));

fastify.get('/events', { sse: 'only' }, async (request, reply) => {
  await reply.sse.send({ id: '1', event: 'update', data: { ts: Date.now() } });
});
```

Writing to `reply.raw` by hand also works, but bypasses Fastify's response hooks.

### Python — FastAPI (built in since 0.135.0)

```python
from collections.abc import AsyncIterable
from fastapi import FastAPI
from fastapi.sse import EventSourceResponse, ServerSentEvent

app = FastAPI()

@app.get("/events", response_class=EventSourceResponse)
async def events() -> AsyncIterable[ServerSentEvent]:
    counter = 0
    while True:
        counter += 1
        yield ServerSentEvent(data={"count": counter}, event="update", id=str(counter))
        await asyncio.sleep(1)
```

`data` is always JSON-encoded; use `raw_data` for preformatted text or a `[DONE]` sentinel. Yield plain Pydantic models when only the `data` field is needed. On older FastAPI versions or plain Starlette, return `EventSourceResponse(generator())` from `sse_starlette` (ping every 15 s by default).

### Go — net/http

```go
func sseHandler(w http.ResponseWriter, r *http.Request) {
    flusher, ok := w.(http.Flusher)
    if !ok { http.Error(w, "Streaming unsupported", 500); return }

    w.Header().Set("Content-Type", "text/event-stream")
    w.Header().Set("Cache-Control", "no-cache")
    w.Header().Set("X-Accel-Buffering", "no")

    counter := 0
    ticker := time.NewTicker(time.Second)
    defer ticker.Stop()

    for {
        select {
        case <-r.Context().Done(): return
        case <-ticker.C:
            counter++
            fmt.Fprintf(w, "id: %d\ndata: %s\n\n", counter, time.Now().Format(time.RFC3339))
            flusher.Flush()
        }
    }
}
```

`http.Flusher` is essential (or `http.NewResponseController(w).Flush()`, Go 1.20+, which also works through wrapped writers and can extend the write deadline). Without `Flush()`, Go buffers output. `r.Context().Done()` detects client disconnect.

### .NET 10+ (Native SSE)

```csharp
app.MapGet("/events", (CancellationToken ct) =>
{
    return TypedResults.ServerSentEvents(GetEvents(ct));

    static async IAsyncEnumerable<SseItem<CounterEvent>> GetEvents(
        [EnumeratorCancellation] CancellationToken ct)
    {
        var counter = 0;
        while (!ct.IsCancellationRequested)
        {
            counter++;
            yield return new SseItem<CounterEvent>(new(counter), eventType: "update")
            {
                EventId = counter.ToString()
            };
            await Task.Delay(1000, ct);
        }
    }
});

record CounterEvent(int Count);
```

- The `SseItem<T>` overload takes no `eventType` argument, because each item carries its own. To use one event name for the whole stream, pass a plain `IAsyncEnumerable<T>` with `eventType: "update"`.
- Always return the stream through `TypedResults.ServerSentEvents`. Returning `IAsyncEnumerable<SseItem<T>>` directly compiles, but is serialized as JSON.
- .NET 11 describes these endpoints in generated OpenAPI 3.2 documents with `itemSchema`.

### .NET Pre-10 (Manual)

```csharp
app.MapGet("/events", async (HttpResponse response, CancellationToken ct) =>
{
    response.Headers["Content-Type"] = "text/event-stream";
    response.Headers["Cache-Control"] = "no-cache";
    int counter = 0;
    while (!ct.IsCancellationRequested)
    {
        await response.WriteAsync($"id: {++counter}\ndata: {{\"ts\":\"{DateTime.UtcNow}\"}}\n\n", ct);
        await response.Body.FlushAsync(ct);
        await Task.Delay(1000, ct);
    }
});
```

### Rust — Axum

```rust
use axum::response::sse::{Event, KeepAlive, Sse};
use futures_util::stream::{self, Stream};
use std::{convert::Infallible, time::Duration};
use tokio_stream::StreamExt as _;

async fn sse_handler() -> Sse<impl Stream<Item = Result<Event, Infallible>>> {
    let stream = stream::repeat_with(|| Event::default().data("tick"))
        .map(Ok)
        .throttle(Duration::from_secs(1));

    Sse::new(stream).keep_alive(KeepAlive::default())
}
```

`throttle` comes from `tokio_stream::StreamExt`, not from `futures_util`.

## LLM Streaming Patterns

### OpenAI Responses API

Sends typed, named events:

```
event: response.output_text.delta
data: {"type":"response.output_text.delta","delta":"Hello"}

event: response.completed
data: {"type":"response.completed","response":{}}

```

Append `delta` from `response.output_text.delta`. Always check for `response.completed`, `response.incomplete` or `response.failed`, because a dropped stream can end without an error.

### Chat Completions Format

Used by OpenAI Chat Completions and many compatible servers:

```
data: {"choices":[{"delta":{"content":"Hello"}}]}

data: [DONE]

```

Client accumulates `delta.content`. With `stream_options.include_usage`, the last chunk has an empty `choices` array, so never index `choices[0]` without a check.

### Anthropic Messages API

Event order: `message_start`; then `content_block_start`, `content_block_delta` (repeated) and `content_block_stop` for each content block; then `message_delta` and `message_stop`. `ping` and `error` events can appear in between.

```
event: content_block_delta
data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Hello"}}

event: message_stop
data: {"type":"message_stop"}

```

An `error` event (for example `overloaded_error`) can arrive after HTTP 200. Ignore unknown event types, because new ones may be added.

### Streaming Client over fetch (Chat Completions Format)

```javascript
const response = await fetch('/api/chat', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ messages: [...] })
});

const reader = response.body.getReader();
const decoder = new TextDecoder();
let buffer = '';

while (true) {
  const { done, value } = await reader.read();
  if (done) break;
  buffer += decoder.decode(value, { stream: true });
  const lines = buffer.split('\n');
  buffer = lines.pop(); // keep incomplete line
  for (const line of lines) {
    if (line.startsWith('data: ')) {
      const data = line.slice(6);
      if (data === '[DONE]') return;
      const json = JSON.parse(data);
      const token = json.choices[0]?.delta?.content;
      if (token) appendToken(token);
    }
  }
}
```

## Keepalive

Send comment every 15-30 seconds to prevent proxy idle timeout:
```
: keepalive

```

Most load balancers/proxies have 60-120 second idle timeouts. Without keepalive, connections silently die.

## Proxy Configuration

### Nginx

```nginx
location /events {
    proxy_pass http://backend;
    proxy_http_version 1.1;
    proxy_set_header Connection "";
    proxy_buffering off;           # Critical for SSE
    proxy_cache off;
    proxy_read_timeout 86400s;     # 24h
}
```

Use one of the two: `proxy_buffering off` in the location, or an `X-Accel-Buffering: no` **response** header from the application. Setting that header with `proxy_set_header` does nothing, because it would go to the backend as a request header.

### Apache

```apache
SetEnv proxy-sendchunked 1
ProxyPass /events http://backend/events
```

### AWS CloudFront

CloudFront can proxy SSE with proper configuration:
- The origin response timeout also limits the gap between packets: 30 seconds by default, up to 120 seconds. Send keepalive comments more often than that
- Set `Cache-Control: no-cache` to prevent edge caching

### Cloudflare

The proxy read timeout is 125 seconds (HTTP 524), configurable only on Enterprise zones, so send keepalive comments well below that. Set `Cache-Control: no-cache`. Cloudflare Workers can also stream SSE responses.

## HTTP/2

HTTP/2 multiplexes all SSE streams over a single TCP connection, eliminating the 6-connection browser limit. Enable HTTP/2 on your server and reverse proxy for SSE-heavy applications.

## Authentication

### Cookies (Preferred)

```javascript
const es = new EventSource('/events', { withCredentials: true });
```

### Query String Token

```javascript
// Step 1: Exchange long-lived token for short-lived SSE token
const { sseToken } = await fetch('/api/sse-token', {
  headers: { Authorization: `Bearer ${jwt}` }
}).then(r => r.json());

// Step 2: Connect with short-lived token
const es = new EventSource(`/events?token=${sseToken}`);
```

### fetch() with Authorization Header

Loses EventSource auto-reconnect. Must implement reconnection manually:
```javascript
async function connectSSE() {
  const response = await fetch('/events', {
    headers: { 'Authorization': `Bearer ${token}` }
  });
  // Parse stream manually...
}
```

## Performance

### Connection Count

Each SSE connection holds a server socket. Monitor:
- Active connection count per server
- File descriptor usage (`ulimit -n`)
- Memory per connection (typically small, ~10-50KB)

### Event Rate

High event rates (>100/s) can overwhelm browsers. Batch events or throttle:
```javascript
// Server: batch 100ms worth of events
let buffer = [];
setInterval(() => {
  if (buffer.length) {
    res.write(`data: ${JSON.stringify(buffer)}\n\n`);
    buffer = [];
  }
}, 100);
```

### Compression

Enable response-level compression on the server. The compressor must flush after every event, or it buffers the stream. When events arrive late or in bursts, exclude `text/event-stream` from compression first.
