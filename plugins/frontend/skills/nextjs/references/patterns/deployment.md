# Deployment Patterns

Deployment strategies for Next.js applications: Vercel, self-hosting, Docker, and custom platforms (as of 2026-12-25).

---

## Vercel (Zero-Config)

Vercel is the reference deployment platform for Next.js. No `next.config.ts` changes needed.

### Features

- **Automatic ISR** with shared cache across deployments
- **Proxy (16) on Node.js, middleware (15) on Edge by default**
- **Image Optimization CDN** -- `next/image` works out of the box
- **Web Vitals analytics** -- Core Web Vitals dashboard
- **Preview deployments** per pull request
- **`NEXT_PUBLIC_*` env vars** automatically available at build time

### Deployment

```bash
# Install Vercel CLI
npm install -g vercel

# Deploy (auto-detects Next.js)
vercel

# Production deployment
vercel --prod
```

Or connect a Git repository for automatic deployments on push.

### Environment Variables

Set via Vercel dashboard or CLI:

```bash
vercel env add DATABASE_URL production
vercel env add NEXT_PUBLIC_API_URL production preview development
```

- `NEXT_PUBLIC_*` -- available in both server and client code
- All others -- server-side only

---

## Self-Hosting with standalone Output

### Configuration

```ts
// next.config.ts
output: "standalone"
```

Produces `/.next/standalone/` -- a minimal Node.js server with only required dependencies. You must copy `public/` and `.next/static/` alongside it.

### Deployment Steps

```bash
# Build
npm run build

# Copy static assets
cp -r public .next/standalone/public
cp -r .next/static .next/standalone/.next/static

# Run
cd .next/standalone
node server.js
```

The server listens on port 3000 by default. Configure with `PORT` and `HOSTNAME` environment variables.

---

## Docker

### Production Dockerfile

```dockerfile
# Stage 1: Dependencies
FROM node:24-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci

# Stage 2: Build
FROM node:24-alpine AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# Set build-time env vars
# ARG DATABASE_URL
# ENV DATABASE_URL=$DATABASE_URL
RUN npm run build

# Stage 3: Production
FROM node:24-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
# Disable Next.js telemetry
ENV NEXT_TELEMETRY_DISABLED=1

RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# Copy standalone output
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

USER nextjs

EXPOSE 3000
ENV PORT=3000
ENV HOSTNAME="0.0.0.0"

CMD ["node", "server.js"]
```

### Docker Compose

```yaml
services:
  nextjs:
    build: .
    ports:
      - "3000:3000"
    environment:
      - DATABASE_URL=postgresql://user:pass@db:5432/mydb
      - JWT_SECRET=your-secret-here
    depends_on:
      - db
  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_DB: mydb
      POSTGRES_USER: user
      POSTGRES_PASSWORD: pass
    volumes:
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

---

## ISR on Self-Hosted

### Default Behavior

ISR works out of the box with file-system caching, revalidated by `revalidate` or `cacheLife`.

Two separate hooks: `cacheHandler` (singular) replaces the ISR, route and fetch cache; `cacheHandlers` (plural, 16) configures the `use cache` directives.

### ISR expireTime (v15+)

```ts
// next.config.ts
expireTime: 3600, // `expire` used in Cache-Control for ISR pages (default: 1 year)
```

### Custom Cache Handler

Replace the default file-system cache with Redis, S3, or another backend for multi-instance deployments:

```ts
// next.config.ts
cacheHandler: require.resolve("./cache-handler.js"),
cacheMaxMemorySize: 0, // Disable in-memory caching
```

```js
// cache-handler.js (Redis example; adapt and test)
const { createClient } = require("redis");

const client = createClient({ url: process.env.REDIS_URL });
const ready = client.connect();

module.exports = class CacheHandler {
  async get(key) {
    await ready;
    const data = await client.get(key);
    return data ? JSON.parse(data) : null;
  }

  async set(key, data, ctx) {
    await ready;
    // App Router entries hold Buffers and Maps: serialize them properly.
    await client.set(key, JSON.stringify({ value: data, lastModified: Date.now(), tags: ctx.tags }));
  }

  async revalidateTag(tags) {
    // `tags` is a string or an array. Record or delete every key carrying them.
  }

  resetRequestCache() {}
};
```

Read the self-hosting and `incrementalCacheHandlerPath` docs for the current interface before writing one.

### Multi-Instance Considerations

- File-system cache is local to each instance -- use a shared cache handler
- Set one `NEXT_SERVER_ACTIONS_ENCRYPTION_KEY` at build time and a `deploymentId` for version skew protection
- Session storage should be external (Redis, database) for horizontal scaling
- Image optimization cache is per-instance by default -- consider a CDN

---

## Deployment Adapters (stable since 16.2)

The Adapter API lets a platform modify the config and process the build output.

```ts
// next.config.ts
adapterPath: require.resolve("./my-adapter.js"),   // or set NEXT_ADAPTER_PATH
```

```js
// my-adapter.js
module.exports = {
  name: "my-platform",
  async modifyConfig(config, { phase }) { return config; },
  async onBuildComplete({ outputs, routing, buildId }) { /* package outputs */ },
};
```

Support on 2026-12-25 (from the Next.js deploying guide):
- **Verified adapters** (run the Next.js compatibility suite): Vercel, Bun
- **Own integrations, not verified**: Cloudflare, Netlify (both working on verified adapters), AWS Amplify, Deno Deploy, Firebase App Hosting, Appwrite

OpenNext packages: `@opennextjs/cloudflare` 1.21 and `@opennextjs/aws` 4.3 require Next.js `>=15.5.31 <16` or `>=16.5.2`.

Sources (fetched 2026-12-25): https://nextjs.org/docs/app/getting-started/deploying, https://nextjs.org/docs/app/api-reference/adapters, npm registry peer ranges.

---

## Deployment Comparison

| Feature | Vercel | Self-Hosted | Docker |
|---|---|---|---|
| ISR | Automatic, shared cache | File-system or custom handler | Custom handler recommended |
| Image optimization | CDN, zero-config | sharp (auto-detected) | Install sharp for Linux |
| Proxy | Managed | Runs in `next start` | Runs in `server.js` |
| Preview deploys | Per PR, automatic | Manual setup | Manual setup |
| Environment vars | Dashboard + CLI | `.env` files | Docker env / secrets |
| Scaling | Automatic | Manual (PM2, k8s, etc.) | Container orchestration |
| Cost | Usage-based | Infrastructure cost | Infrastructure cost |
| Custom domains | Dashboard | DNS + reverse proxy | DNS + reverse proxy |

### When to Choose Each

- **Vercel**: Fastest path to production, best DX, automatic scaling. Ideal for most projects.
- **Self-hosted**: Full control, compliance requirements, existing infrastructure, cost optimization at scale.
- **Docker**: Consistent environments, Kubernetes deployment, CI/CD pipelines, multi-service architectures.
