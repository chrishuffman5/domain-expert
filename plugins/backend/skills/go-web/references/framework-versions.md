# Go Web -- Versions and Migrations

Checked in December 2026. Go supports the two newest releases, so 1.27 and 1.26 get fixes, and 1.25 stops when 1.27 is released.

## Current versions

| Module | Current | Minimum Go (`go.mod`) | Previous major |
|---|---|---|---|
| Go toolchain | 1.27.5, 1.26.12 | n/a | n/a |
| `github.com/gin-gonic/gin` | 1.12.0 | 1.25 | n/a |
| `github.com/labstack/echo/v5` | 5.5.0 | 1.25 | v4.16.6: bug fixes to 2026-12-31, security fixes to 2027-12-31 |
| `github.com/gofiber/fiber/v3` | 3.8.0 | 1.26 | v2.52.16 |
| `github.com/go-chi/chi/v5` | 5.5.0 | 1.24 | n/a |

The major version is part of the import path. `go get -u` never moves a project from `echo/v4` to `echo/v5`.

## Web-related changes by Go release

| Go | Change | Effect |
|---|---|---|
| 1.24 | `Server.Protocols` with unencrypted HTTP/2 | Replaces `golang.org/x/net/http2/h2c` |
| 1.25 | `http.CrossOriginProtection` | CSRF defense in the stdlib |
| 1.25 | `GOMAXPROCS` respects the cgroup CPU limit | Remove `automaxprocs` |
| 1.25 | `testing/synctest` stable | Test timeouts with a fake clock |
| 1.26 | `errors.AsType[T]` | Type-safe replacement for `errors.As` |
| 1.26 | `ServeMux` slash redirects use 307, not 301 | Update tests that assert 301 |
| 1.26 | `httputil.ReverseProxy.Director` deprecated | Move to `Rewrite`; a client can strip headers that `Director` adds |
| 1.26 | Green Tea garbage collector is the default | Measure GC settings again |
| 1.27 | `encoding/json/v2` and `encoding/json/jsontext` are available without an experiment flag | Opt in per package; the stricter defaults change which input is accepted |
| 1.27 | HTTP/2 server honors client priorities (RFC 9218) | `Server.DisableClientPriority` turns it off |

## Echo v4 to v5

| Area | v4 | v5 |
|---|---|---|
| Handler | `func(c echo.Context) error` | `func(c *echo.Context) error` |
| Error handler | `func(err error, c echo.Context)` | `func(c *echo.Context, err error)` |
| Default error handler | `e.DefaultHTTPErrorHandler` | `echo.DefaultHTTPErrorHandler(exposeError)` returns the handler |
| Logger | `echo.Logger` interface | `*slog.Logger` |
| `c.Response()` | `*echo.Response` | `http.ResponseWriter`; use `echo.UnwrapResponse` for status and size |
| `NewHTTPError` | Variadic, any type | `NewHTTPError(code int, message string)` |
| Request log middleware | `middleware.Logger()` | `middleware.RequestLogger()` |
| Typed parameters | `echo.PathParam[T](c, ...)` (late v4) | The same, with `*echo.Context`; `FormParam*` is now `FormValue*` |

**Trap in custom error handlers.** `echo.ErrNotFound` and similar values are no longer `*echo.HTTPError`. A type assertion copied from v4 misses them and turns every 404 into a 500. Use the helper:

```go
e.HTTPErrorHandler = func(c *echo.Context, err error) {
    code := echo.StatusCode(err) // 0 if err carries no status
    if code == 0 {
        code = http.StatusInternalServerError
    }
    _ = c.JSON(code, map[string]string{"error": http.StatusText(code)})
}
```

Echo 5.4.7 and 4.16.6 (November 2026) fixed proxy and static-file problems where a request path could skip the guard on a route. Do not run older versions of either line with those features.

## Fiber v2 to v3

```bash
go install github.com/gofiber/cli/fiber@latest
fiber migrate --to v3
```

| Area | v2 | v3 |
|---|---|---|
| Handler | `func(c *fiber.Ctx) error` | `func(c fiber.Ctx) error` (interface) |
| Body parsing | `c.BodyParser(&v)` | `c.Bind().Body(&v)` |
| Static files | `app.Static("/", "./public")` | `app.Get("/*", static.New("./public"))` |
| Prefork | `fiber.Config{Prefork: true}` | `fiber.ListenConfig{EnablePrefork: true}` |
| Test timeout | `app.Test(req, 1000)` | `app.Test(req, fiber.TestConfig{Timeout: time.Second})` |
| Context | `c.UserContext()` | `fiber.Ctx` implements `context.Context` |
| stdlib handlers | `adaptor` middleware only | Route methods accept `http.Handler` directly |

## Sources

- https://go.dev/doc/go1.25
- https://go.dev/doc/go1.26
- https://go.dev/doc/go1.27
- https://go.dev/doc/devel/release
- https://echo.labstack.com/
- https://pkg.go.dev/github.com/labstack/echo/v5
- https://pkg.go.dev/github.com/gofiber/fiber/v3
