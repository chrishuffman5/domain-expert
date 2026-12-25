# Authentication Patterns

Authentication and authorization patterns for Next.js App Router (v15 and v16), as of 2026-12-25.

**Always** verify the session and permissions next to the data: in a data access layer used by Server Components, Server Actions and Route Handlers. Proxy/middleware checks are only a redirect convenience. **Never** treat them as the authorization boundary: a matcher can skip Server Function calls, the 2025 bypass GHSA-f82v-jwr5-mffw (CVE-2025-29927) skipped middleware entirely, and since December 2026 Vercel fixes Proxy bypasses as ordinary bugs.

---

## Cascading Auth Pattern

Layer the checks:

1. **Proxy/middleware** -- optional optimistic redirect (cookie only, no database)
2. **Data access layer** -- the real check, for every read and write
3. **Page** -- redirect and permission checks near the data
4. **Server Actions / Route Handlers** -- re-validate on every mutation

Layouts do not re-render on client navigation, so a layout check alone protects nothing under it.

---

## Middleware-Based Route Protection (v15)

```tsx
// middleware.ts (project root)
import { NextResponse } from "next/server";
import type { NextRequest } from "next/server";
import { verifyToken } from "@/lib/auth";

export function middleware(request: NextRequest) {
  const token = request.cookies.get("session")?.value;
  const isValid = token && verifyToken(token);

  if (!isValid && request.nextUrl.pathname.startsWith("/dashboard")) {
    return NextResponse.redirect(new URL("/login", request.url));
  }
  return NextResponse.next();
}

export const config = {
  matcher: ["/dashboard/:path*", "/api/:path*"],
};
```

**Edge Runtime (default in 15)**: no full Node.js APIs; use `jose` for JWTs. 15.5 can opt into `runtime: "nodejs"`.

---

## Proxy-Based Route Protection (v16)

```tsx
// proxy.ts (project root)
import { NextRequest, NextResponse } from "next/server";
import { jwtVerify } from "jose";

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|api/public|login|register).*)"],
};

export async function proxy(request: NextRequest) {
  const token = request.cookies.get("session")?.value;

  if (!token) {
    const loginUrl = new URL("/login", request.url);
    loginUrl.searchParams.set("from", request.nextUrl.pathname);
    return NextResponse.redirect(loginUrl);
  }

  try {
    const secret = new TextEncoder().encode(process.env.JWT_SECRET!);
    await jwtVerify(token, secret, { algorithms: ["HS256"] });

    // Do not forward identity in request headers: paths the matcher skips
    // accept the same headers from clients. Read the cookie again downstream.
    return NextResponse.next();
  } catch {
    const response = NextResponse.redirect(new URL("/login", request.url));
    response.cookies.delete("session");
    return response;
  }
}
```

**Node.js runtime**: any Node.js library works. Still keep database lookups out of Proxy, because it also runs on prefetches.

---

## Server Component Auth Check

```tsx
// app/dashboard/page.tsx
import { redirect } from "next/navigation";
import { getSession } from "@/lib/auth";

export default async function Dashboard() {
  const session = await getSession();
  if (!session) redirect("/login");
  return <DashboardContent user={session.user} />;
}
```

---

## Layout-Level Auth

Redirect early and show user context. Pages and data functions below still check for themselves:

```tsx
// app/(dashboard)/layout.tsx
import { auth } from "@/auth";
import { redirect } from "next/navigation";

export default async function DashboardLayout({ children }: { children: React.ReactNode }) {
  const session = await auth();
  if (!session) redirect("/login");
  return (
    <div>
      <nav>Welcome, {session.user.name}</nav>
      <main>{children}</main>
    </div>
  );
}
```

---

## Server Action Auth

Always validate authorization in Server Actions -- they are publicly callable POST endpoints:

```tsx
"use server";
import { cookies } from "next/headers";
import { revalidatePath } from "next/cache";
import { verifySession } from "@/lib/auth";

export async function deletePost(id: string) {
  const session = await verifySession(await cookies());
  if (!session) throw new Error("Unauthorized");

  // Role check
  const post = await db.posts.findUnique({ where: { id } });
  if (post.authorId !== session.user.id && session.user.role !== "admin") {
    throw new Error("Forbidden");
  }

  await db.posts.delete({ where: { id } });
  revalidatePath("/posts");
}
```

---

## Server Action Login/Logout

```tsx
"use server";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { createSession, destroySession } from "@/lib/auth";

export async function login(formData: FormData) {
  const credentials = {
    email: formData.get("email") as string,
    password: formData.get("password") as string,
  };

  const session = await createSession(credentials);
  if (!session) throw new Error("Invalid credentials");

  const cookieStore = await cookies();
  cookieStore.set("session", session.token, {
    httpOnly: true,
    secure: true,
    sameSite: "lax",
    maxAge: 60 * 60 * 24 * 7, // 1 week
  });

  redirect("/dashboard");
}

export async function logout() {
  const cookieStore = await cookies();
  cookieStore.delete("session");
  redirect("/login");
}
```

---

## Auth Libraries

| Library | State on 2026-12-25 | Use when |
|---|---|---|
| Better Auth (`better-auth` 1.7) | Auth.js joined it; the Auth.js README recommends it for new projects | New projects |
| Auth.js v5 (`next-auth@beta`, 5.0.0-beta.32) | Still beta on npm | Existing v5 apps; stateless sessions without a database |
| NextAuth.js v4 (`next-auth` 4.24) | `latest` tag, supports Next 12.2 to 16 | Existing v4 apps |

The Next.js authentication guide lists more providers. The examples below are for Auth.js v5.

### Route Handler

```tsx
// app/api/auth/[...nextauth]/route.ts
import { handlers } from "@/auth";
export const { GET, POST } = handlers;
```

### Auth Configuration

```tsx
// auth.ts (project root)
import NextAuth from "next-auth";
import GitHub from "next-auth/providers/github";
import Google from "next-auth/providers/google";
import Credentials from "next-auth/providers/credentials";

export const { handlers, auth, signIn, signOut } = NextAuth({
  providers: [
    GitHub,
    Google,
    Credentials({
      credentials: {
        email: { label: "Email" },
        password: { label: "Password", type: "password" },
      },
      async authorize(credentials) {
        const user = await validateCredentials(credentials);
        return user ?? null;
      },
    }),
  ],
  callbacks: {
    // Only consulted when `auth` is exported as proxy/middleware
    authorized({ auth }) {
      return !!auth?.user;
    },
  },
});
```

### Using in Layout

```tsx
// app/(dashboard)/layout.tsx
import { auth } from "@/auth";
import { redirect } from "next/navigation";

export default async function DashboardLayout({ children }) {
  const session = await auth();
  if (!session) redirect("/login");
  return <>{children}</>;
}
```

### Using in Server Actions

```tsx
"use server";
import { auth } from "@/auth";

export async function createPost(formData: FormData) {
  const session = await auth();
  if (!session?.user) throw new Error("Unauthorized");

  await db.posts.create({
    data: {
      title: formData.get("title") as string,
      authorId: session.user.id,
    },
  });
}
```

---

## Session Pattern Summary

| Pattern | Where | When |
|---|---|---|
| Middleware/Proxy | `middleware.ts` / `proxy.ts` | Optimistic redirects only |
| Layout auth | `layout.tsx` | Subtree protection, user context |
| Page auth | `page.tsx` | Resource-specific permission checks |
| Server Action auth | `"use server"` functions | Every mutation -- never skip |
| Auth library | Better Auth or Auth.js | OAuth, session management |

Sources (fetched 2026-12-25): https://nextjs.org/docs/app/guides/authentication, https://nextjs.org/docs/app/guides/data-security, https://nextjs.org/blog/december-2026-security-release, https://github.com/nextauthjs/next-auth
