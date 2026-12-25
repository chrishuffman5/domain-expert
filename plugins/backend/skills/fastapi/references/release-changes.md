# FastAPI Release Changes (0.115 to 0.168)

FastAPI has no long-term support line. Fixes arrive only in the newest release, and a minor version (the second number) can break code. Pin with `fastapi~=0.168.0`, read this file before you raise the pin, and run the test suite after it.

Checked against 0.168.4 (December 2026) with Starlette 1.11 and Pydantic 2.14.

## Minimum versions

| Requirement | Since | Detail |
|---|---|---|
| Python 3.11+ | 0.162.6 | 3.10 dropped. 3.9 went in 0.129 and 3.8 in 0.125 |
| Python 3.15 supported | 0.162.3 | Free-threaded 3.14t supported since 0.136 |
| Pydantic 2.9+ | 0.135.2 | v1 dropped in 0.126, `pydantic.v1` models in 0.128 |
| Starlette 1.x | 0.133 | Starlette 1.8+ also needs Python 3.11 |

## Breaking changes

| Version | Change | Action |
|---|---|---|
| 0.128 | `pydantic.v1` models rejected | Convert the models first, on 0.119 to 0.125 |
| 0.131 | `ORJSONResponse` and `UJSONResponse` deprecated | Declare a Pydantic return type |
| 0.132 | JSON bodies need a JSON `Content-Type` | Fix the clients, or set `strict_content_type=False` |
| 0.137 | `router.routes` is a tree, not a flat list | Do not iterate over it. Use `iter_route_contexts()` (0.137.2+) |
| 0.143 | Automatic OpenTelemetry export is opt-in | Set `FASTAPI_OTEL_AUTO_CONFIGURE=true` if you relied on it |
| 0.145 | `openapi_prefix` and unknown keyword arguments removed from `FastAPI()` | Unknown arguments now raise `TypeError` |
| 0.146 | `root_path` parameter deprecated | Use `fastapi run --root-path /api/v1` |
| 0.147 to 0.150, 0.162 | Defaults for form fields, empty values and omitted files changed | Re-test every HTML form endpoint |
| 0.151 | An explicit JSON `null` no longer selects the default | Clients must omit the field, or the type must be nullable |
| 0.155 | Extra keyword arguments removed from `Query()`, `Body()` and similar | Use `json_schema_extra` |

## Features that replace older workarounds

| Need | Built-in feature | Since |
|---|---|---|
| Commit before the response is sent | `Depends(dep, scope="function")` | 0.121 |
| Shared client, engine or model | `Depends(dep, scope="lifespan")` | 0.166 |
| Limit concurrent use of a resource | `Depends(dep, max_concurrency=5)` | 0.163 |
| Server-Sent Events | `response_class=EventSourceResponse` with `yield` | 0.135 |
| JSON Lines or binary streaming | `yield` from the handler | 0.134 |
| Limit upload size | `max_body_size` on the app, router or route | 0.164 |
| Limit form fields and files | `form_limits` | 0.165 |
| Serve a built frontend | `app.frontend("/", directory="dist")` | 0.138 |
| Traces and metrics | Native OpenTelemetry support | 0.142 |
| Fast JSON output | Pydantic return type, serialized in Rust | 0.130 |

### Request body limits

There is no limit unless you set one. The closest setting wins: route, then router, then app.

```python
app = FastAPI(max_body_size=1024 * 1024)                                  # 1 MiB default
uploads = APIRouter(prefix="/uploads", max_body_size=100 * 1024 * 1024)   # 100 MiB
```

A request over the limit gets a 413, including chunked requests with no `Content-Length`. Middleware that reads the body uses the app limit, not the route limit.

## Sources

- https://fastapi.tiangolo.com/release-notes/
- https://fastapi.tiangolo.com/deployment/versions/
- https://fastapi.tiangolo.com/advanced/lifespan/
- https://fastapi.tiangolo.com/advanced/request-body-limits/
- https://fastapi.tiangolo.com/tutorial/server-sent-events/
- https://fastapi.tiangolo.com/advanced/opentelemetry/
