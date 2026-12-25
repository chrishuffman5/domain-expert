// proxy.ts: annotated Next.js 16 Proxy configuration
//
// Replaces middleware.ts in Next.js 16. Location: project root, or src/.
// Runtime: Node.js. It cannot be changed: a `runtime` export here is an error.
// Edge runtime code must stay in middleware.ts (deprecated).
//
// Proxy is NOT an authorization boundary. Use it for redirects based on a quick
// cookie check, then verify the session again next to the data (data access
// layer, Server Components, Server Actions, Route Handlers). Vercel no longer
// classifies Proxy bypasses as vulnerabilities (December 2026).
// Server Functions are POSTs to the route that uses them, so a matcher that
// excludes a path also skips the Server Function calls on that path.

import { NextRequest, NextResponse } from "next/server";
import { jwtVerify } from "jose"; // npm install jose

// ─── Matcher Config ───────────────────────────────────────────────────────────
// Same syntax as middleware.ts matcher — unchanged in v16.
// Defines which routes this proxy applies to.
// Exclusions prevent the proxy from running on static assets and internal routes.
export const config = {
  matcher: [
    // Apply to all routes except:
    //   - _next/static (static files)
    //   - _next/image (image optimization)
    //   - favicon.ico
    //   - api/public (public API endpoints)
    "/((?!_next/static|_next/image|favicon.ico|api/public).*)",
  ],
};

// ─── Main Handler ─────────────────────────────────────────────────────────────
// The function name MUST be "proxy" (not "middleware").
export async function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl;

  // ─── Public Routes — Allow Through ─────────────────────────────────────────
  // Define routes that do not require authentication.
  const publicPaths = ["/login", "/register", "/api/auth", "/api/public"];
  if (publicPaths.some((p) => pathname.startsWith(p))) {
    return NextResponse.next();
  }

  // ─── Optimistic Auth Check ─────────────────────────────────────────────────
  // Verify the signed cookie only. No database lookups: Proxy also runs on
  // prefetches.
  const token = request.cookies.get("session")?.value;

  if (!token) {
    // Redirect unauthenticated users to login with return URL
    const loginUrl = new URL("/login", request.url);
    loginUrl.searchParams.set("from", pathname);
    return NextResponse.redirect(loginUrl);
  }

  try {
    // Verify the JWT signature and expiry
    const secret = new TextEncoder().encode(process.env.JWT_SECRET!);
    const { payload } = await jwtVerify(token, secret, {
      algorithms: ["HS256"],
    });

    // ─── Role-Based Access Control ──────────────────────────────────────────
    // Check user role for protected sections
    if (pathname.startsWith("/admin") && payload.role !== "admin") {
      return NextResponse.redirect(new URL("/unauthorized", request.url));
    }

    // Do not pass identity to the app in request headers: clients can send the
    // same headers to any path the matcher skips. Read the cookie again instead.
    return NextResponse.next();

  } catch {
    // Token invalid or expired — clear the session cookie and redirect to login
    const response = NextResponse.redirect(new URL("/login", request.url));
    response.cookies.delete("session");
    return response;
  }
}

// ─── Additional Patterns ──────────────────────────────────────────────────────
//
// Geolocation-based routing (works with Vercel headers or custom GeoIP):
//   const country = request.headers.get("x-vercel-ip-country") ?? "US";
//   if (country === "DE") return NextResponse.rewrite(new URL("/de" + pathname, request.url));
//
// A/B testing with cookies:
//   const bucket = request.cookies.get("ab-bucket")?.value ?? (Math.random() > 0.5 ? "a" : "b");
//   const response = NextResponse.next();
//   response.cookies.set("ab-bucket", bucket);
//   response.headers.set("x-ab-bucket", bucket);
//   return response;
//
// Rate limiting: keep counters in a shared store, not in module memory.
// NextRequest has no `ip` property (removed in v15); read the header your
// trusted proxy sets, for example x-forwarded-for.
