---
name: go-web
description: "Expert skill for Go web development across net/http (Go 1.22+), Gin, Fiber, Chi, and Echo. Covers routing, middleware composition, context propagation, JSON binding, validation, error handling, database integration, testing, and deployment. WHEN: \"Go web\", \"Gin framework\", \"Fiber framework\", \"go-chi\", \"Echo framework\", \"net/http\", \"ServeMux\", \"gin.Context\", \"fiber.Ctx\", \"goroutine per request\", \"Go API\", \"Go REST\", \"Go middleware\", \"httptest\", \"Go handler\", \"Go router\", \"PathValue\", \"ShouldBindJSON\", \"Go graceful shutdown\", \"sqlx\", \"GORM\", \"pgx\", \"Go Docker scratch\"."
license: MIT
---

# Go Web Frameworks

This skill covers Go web development across the standard library (`net/http` with Go 1.22+ enhanced routing), Gin, Fiber, Chi, and Echo. Go's goroutine-per-request model means blocking I/O in handlers is natural -- no async/await required. The runtime multiplexes goroutines onto OS threads (M:N scheduling), handling tens of thousands of concurrent connections with modest memory (goroutine stacks start at 2 KB and grow as needed).

**Current versions (December 2026):** Go 1.27 and 1.26 are supported (Go supports the two newest releases). Gin 1.12, Echo v5 (v4 gets security fixes until 2027-12-31), Fiber v3, Chi v5. Echo v5 and Fiber v3 changed their handler signatures, so check the import path in `go.mod` before you write a handler.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for ServeMux internals, Gin router, Fiber/fasthttp differences, middleware composition, handler patterns, context propagation, graceful shutdown, HTTP/2
   - **Best practices** -- Load `references/best-practices.md` for project structure, dependency injection, testing, database patterns, error handling, deployment, performance, security
   - **Version or migration** -- Load `references/framework-versions.md` for Go 1.25 to 1.27 web changes, Echo v4 to v5, Fiber v2 to v3
   - **Framework selection** -- Use the decision guide below
   - **Troubleshooting** -- Load both reference files; cross-reference error patterns

2. **Identify framework** -- Determine from imports (`net/http`, `gin-gonic/gin`, `gofiber/fiber`, `go-chi/chi`, `labstack/echo`), handler signatures, or explicit mention. Default to net/http stdlib for new projects unless requirements suggest otherwise.

3. **Load context** -- Read the relevant reference file before answering.

4. **Analyze** -- Apply Go-specific reasoning. Consider goroutine lifecycle, context cancellation, error wrapping, interface-based design, and stdlib compatibility.

5. **Recommend** -- Provide concrete Go code examples. Always qualify framework trade-offs.

6. **Verify** -- Suggest validation: `go build`, `go test -race`, `go vet`, benchmarking with `-benchmem`.

## Core Concurrency Model

Every HTTP request runs in its own goroutine. The Go scheduler parks goroutines during I/O and runs others -- no callbacks, no futures, no colored functions.

```
net/http listener
  Accept() -> goroutine per connection
    -> goroutine per request (HTTP/2: multiplexed on one connection)
```

`context.Context` flows through the entire call chain. Use it for cancellation, deadlines, and request-scoped values. Never store context in a struct -- always pass it as the first parameter.

```go
func (h *Handler) getUser(w http.ResponseWriter, r *http.Request) {
    ctx := r.Context()
    user, err := h.repo.FindByID(ctx, r.PathValue("id"))
    if err != nil {
        if ctx.Err() != nil {
            return // client disconnected
        }
        http.Error(w, "internal error", http.StatusInternalServerError)
        return
    }
    json.NewEncoder(w).Encode(user)
}
```

## Framework Selection Guide

### When to Use What

| Framework | Choose When | Trade-offs |
|---|---|---|
| **net/http (1.22+)** | Minimal deps, library code, stdlib compatibility, Go 1.22+ method+wildcard routing covers your needs | No built-in binding/validation; manual JSON handling |
| **Gin** | Highest adoption, fast prototyping, need binding+validation out of the box, team knows Express/Flask | Custom `gin.Context` (not pure `http.Handler`) |
| **Fiber** | Extreme throughput needed, team from Node.js/Express, acceptable to trade stdlib compat for perf | Built on fasthttp; v3 adapts `net/http` handlers at a cost; ctx data recycled after handler |
| **Chi** | Want stdlib `http.Handler` compat with better ergonomics, rich middleware library | Smaller ecosystem than Gin |
| **Echo** | Alternative to Gin, strong WebSocket/SSE, prefer Echo's API style | Similar trade-offs to Gin |

### stdlib Compatibility Matrix

| Framework | Uses `http.Handler` | Works with `httptest` | Works with `net/http` middleware |
|---|---|---|---|
| net/http | Yes | Yes | Yes |
| Gin | Wraps it | Yes | Via adapter |
| Fiber v3 | Accepts them through an adapter | Requests only, with `app.Test()` | Through the `adaptor` middleware |
| Chi | Yes | Yes | Yes |
| Echo | Wraps it | Yes | Via adapter |

**Key insight**: If you need to share middleware with the broader Go ecosystem or use `httptest` directly, prefer net/http, Chi, or Gin. Fiber runs on fasthttp, so adapted `net/http` handlers lose the performance that is the reason to choose it.

## Handler Patterns

### net/http (Go 1.22+)

```go
mux := http.NewServeMux()
mux.HandleFunc("GET /users/{id}", getUser)      // method + wildcard
mux.HandleFunc("GET /files/{path...}", serveFile) // rest-of-path wildcard

func getUser(w http.ResponseWriter, r *http.Request) {
    id := r.PathValue("id") // Go 1.22+
}
```

### Gin

```go
r := gin.Default() // includes Logger + Recovery
r.GET("/users/:id", func(c *gin.Context) {
    id := c.Param("id")
    c.JSON(200, gin.H{"id": id})
})
```

### Echo v5

```go
e := echo.New()
e.GET("/users/:id", func(c *echo.Context) error { // v4: echo.Context, an interface
    id, err := echo.PathParam[int](c, "id")          // a bad value returns 400
    if err != nil {
        return err
    }
    return c.JSON(http.StatusOK, map[string]int{"id": id})
})
```

### Fiber v3

```go
app := fiber.New()
app.Get("/users/:id", func(c fiber.Ctx) error { // v2: *fiber.Ctx
    id := c.Params("id")
    return c.JSON(fiber.Map{"id": id})
})
// WARNING: c.Body() and c.Params() data is recycled after handler returns.
// Copy any data before spawning goroutines.
```

## Middleware Composition

The canonical Go middleware signature is `func(http.Handler) http.Handler`. This composes without framework dependency and works with net/http, Chi, and (via adapters) Gin.

```go
func Logger(next http.Handler) http.Handler {
    return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
        start := time.Now()
        next.ServeHTTP(w, r)
        slog.Info("request", "method", r.Method, "path", r.URL.Path,
            "duration", time.Since(start))
    })
}

// Stack applies middlewares in order (first = outermost)
func Stack(mws ...func(http.Handler) http.Handler) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        for i := len(mws) - 1; i >= 0; i-- {
            next = mws[i](next)
        }
        return next
    }
}
```

Gin and Fiber use framework-specific middleware signatures (`gin.HandlerFunc`, `func(fiber.Ctx) error` in v3) with `c.Next()` for chain continuation and `c.Abort()` / early return to short-circuit.

## Error Handling

Go uses explicit error returns -- no exceptions. Map domain errors to HTTP status codes at the handler boundary.

```go
// Sentinel errors for behavior
var (
    ErrNotFound  = errors.New("not found")
    ErrConflict  = errors.New("conflict")
    ErrForbidden = errors.New("forbidden")
)

// Wrap errors with context
func (r *repo) FindByID(ctx context.Context, id string) (*User, error) {
    var u User
    err := r.db.QueryRowContext(ctx, `SELECT id, name FROM users WHERE id = $1`, id).Scan(&u.ID, &u.Name)
    if errors.Is(err, sql.ErrNoRows) {
        return nil, fmt.Errorf("user %s: %w", id, ErrNotFound)
    }
    if err != nil {
        return nil, fmt.Errorf("find user %s: %w", id, err)
    }
    return &u, nil
}

// Handler maps errors to HTTP
func (h *Handler) get(w http.ResponseWriter, r *http.Request) {
    user, err := h.repo.FindByID(r.Context(), r.PathValue("id"))
    if err != nil {
        switch {
        case errors.Is(err, ErrNotFound):
            http.Error(w, "not found", http.StatusNotFound)
        default:
            h.log.Error("get user", "err", err)
            http.Error(w, "internal error", http.StatusInternalServerError)
        }
        return
    }
    json.NewEncoder(w).Encode(user)
}
```

## Database Integration

| Library | Type | Key Feature | Best For |
|---|---|---|---|
| `database/sql` | Stdlib interface | Connection pooling, driver agnostic | All projects (foundation layer) |
| `sqlx` | Stdlib extension | Struct scanning, named queries | Most APIs (lightweight, flexible) |
| `GORM` | Full ORM | Migrations, associations, hooks, scopes | Rapid development, complex models |
| `pgx` | Native Postgres | LISTEN/NOTIFY, COPY, batch, high perf | Postgres-specific features |

```go
// Connection pool tuning (database/sql or sqlx)
db.SetMaxOpenConns(25)
db.SetMaxIdleConns(10)
db.SetConnMaxLifetime(5 * time.Minute)
db.SetConnMaxIdleTime(1 * time.Minute)
```

## Testing

Use `net/http/httptest` for stdlib-compatible frameworks. Fiber requires `app.Test()`.

```go
func TestGetUser(t *testing.T) {
    h := NewUserHandler(&mockRepo{}, slog.Default())
    req := httptest.NewRequest("GET", "/123", nil)
    rec := httptest.NewRecorder()

    h.Routes().ServeHTTP(rec, req)

    assert.Equal(t, http.StatusOK, rec.Code)
}
```

Table-driven tests and interface-based mocking are idiomatic Go. No mocking framework required -- define interfaces, implement test doubles.

## Deployment

Go compiles to a single static binary (with `CGO_ENABLED=0`). This is the primary deployment artifact.

```dockerfile
FROM golang:1.27-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-s -w" -o server ./cmd/server

FROM scratch
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /app/server /server
EXPOSE 8080
ENTRYPOINT ["/server"]
```

Result: ~5-15 MB image with zero OS dependencies.

## Dependency Injection

Go uses constructor injection -- no DI framework needed. Define dependencies as interfaces, inject via constructors, wire in `main()`.

```go
type UserHandler struct {
    repo  UserRepository  // interface
    email EmailService    // interface
    log   *slog.Logger
}

func NewUserHandler(repo UserRepository, email EmailService, log *slog.Logger) *UserHandler {
    return &UserHandler{repo: repo, email: email, log: log}
}
```

Keep the wiring in `main()` even when it gets long. `google/wire` is no longer maintained, so do not add it to new projects.

## Key Libraries

| Category | Library | Purpose |
|---|---|---|
| Logging | `log/slog` (stdlib) | Structured logging (Go 1.21+) |
| Validation | `go-playground/validator` | Struct tag validation (used by Gin) |
| HTTP client | `net/http` (stdlib) | HTTP client with connection pooling |
| WebSocket | `github.com/coder/websocket` | Stdlib-compatible WebSocket (formerly `nhooyr.io/websocket`) |
| CSRF | `http.CrossOriginProtection` (stdlib) | Rejects cross-origin state-changing requests (Go 1.25+) |
| UUID | `google/uuid` | UUID generation |
| Config | `spf13/viper`, `koanf` | Configuration management |
| Migration | `golang-migrate/migrate` | Database migrations |
| Testing | `stretchr/testify` | Assertions and mocking |

## Common Pitfalls

1. **Forgetting timeouts on `http.Server`** -- Always set `ReadTimeout`, `WriteTimeout`, `IdleTimeout` in production. Unbounded timeouts allow slowloris attacks.
2. **Capturing Fiber ctx data after handler returns** -- The Fiber context is recycled. Copy `c.Body()` and `c.Params()` before starting goroutines, or use `fiber.CopyCtx` in v3.
3. **Not checking `ctx.Err()` before writing response** -- If the client disconnected, writing to `ResponseWriter` is wasted work.
4. **Injecting scoped state into long-lived goroutines** -- Database connections from a request context must not outlive the request.
5. **Using `gorilla/mux` for new projects** -- It was archived in 2022, then revived by new maintainers, but the last release (v1.8.1) is from 2023. The stdlib mux covers most of it. Use net/http 1.22+ or Chi.

## Official Vendor Sources
Cite and fetch only these domains for Go web frameworks; anything else needs owner vetting.
- Vendor: Go project (runtime and net/http); Gin and Echo projects on their official sites
- Domains: `go.dev`, `pkg.go.dev`, `gin-gonic.com`, `echo.labstack.com`
- Key pages: https://go.dev/doc/godebug, https://pkg.go.dev/crypto/tls, https://go.dev/doc/go1.26, https://go.dev/doc/go1.27

## Post-Quantum Cryptography (PQC)

As of 2026-12, every framework here (net/http, Gin, Chi, Echo, Fiber) uses Go's `crypto/tls`, which since Go 1.24 negotiates hybrid `X25519MLKEM768` by default when `tls.Config.CurvePreferences` is nil; Go 1.24 adds `crypto/mlkem` and Go 1.27 adds `crypto/mldsa`. Public ML-DSA TLS certificates are not available.

- Always build with Go 1.24+; PQ TLS comes from the toolchain, so rebuilding is the upgrade.
- Never hard-code `CurvePreferences: []tls.CurveID{tls.X25519, tls.CurveP256}`; it silently drops the hybrid group. Leave it nil, or include `tls.X25519MLKEM768` (list order is ignored).
- Never set `GODEBUG=tlsmlkem=0` globally to work around one broken peer.
- Keep JWT (`golang-jwt`) signing keys asymmetric, short-lived and rotated; ML-DSA JOSE (RFC 9964) library support is unconfirmed.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; `references/pqc-security.md` for the exposure inventory, Go version matrix, ML-KEM API usage, and how to log the negotiated group.

## Reference Files

Load these for deep knowledge on specific topics:

- `references/architecture.md` -- ServeMux internals (Go 1.22+ method+wildcard routing), Gin router (httprouter radix tree), Fiber/fasthttp differences, middleware composition pattern, handler patterns (struct-based, closure-based), context.Context propagation, graceful shutdown, HTTP/2. **Load when:** architecture questions, routing issues, middleware ordering, framework internals.
- `references/best-practices.md` -- Project structure (cmd/internal/pkg), dependency injection (constructor, wire), testing (httptest, table-driven, testcontainers), database patterns (connection pooling, transactions, sqlx/GORM), error handling (custom types, sentinel errors), deployment (static binary, scratch Docker, systemd), performance (pprof, benchmarking), security, common libraries. **Load when:** "how should I structure", testing strategy, deployment setup, performance tuning.
- `references/framework-versions.md` -- Supported Go releases and web-related changes in Go 1.25 to 1.27, Echo v5 and Fiber v3 breaking changes, minimum Go version per framework. **Load when:** upgrading Go, Echo or Fiber, or when sample code does not compile against the installed major version.
- `references/pqc-security.md` -- Post-quantum cryptography: quantum exposure inventory, vendor PQC status by version, hybrid ML-KEM TLS configuration, verification commands, interim hardening, sources. **Load when:** PQC, quantum-safe, ML-KEM/ML-DSA, X25519MLKEM768, or TLS hardening questions.
- `references/encryption.md` -- Storage and transport encryption baseline (framework secrets/credentials, sessions/cookies, password hashing, server and client TLS), post-quantum status, actions, vendor sources. **Load when:** encryption at rest, TLS/HTTPS setup, secrets handling, or security baseline questions.
