#!/usr/bin/env bash
# Purpose:        Next.js build audit - rendering strategy, version and config sanity
# Applies to:     Next.js 15/16 (App Router or Pages; run in the project directory)
# Read-only:      yes (build writes .next/ but no source changes)
# Inputs:         run from the project directory
# Interpretation: Check the render marker per route (○ static, ● SSG, ◐ partial prerender, ƒ dynamic) against what
#                 you expect; a stray cookies()/headers() call makes a route dynamic. Next 15 also prints First Load JS;
#                 Next 16 does not (use `next build --analyze` on 16.5+). Next 15+ does not cache fetch by default.
#                 Next 16 wants proxy.ts, not middleware.ts. Supported floor on 2026-12-25: 16.5.2 or 15.5.31.
# Next step:      Convert accidentally-dynamic routes back to static; move heavy client JS to Server Components

set -euo pipefail

echo "== Next.js version"
node -e "const v=n=>{try{return require(require.resolve(n+'/package.json',{paths:[process.cwd()]})).version}catch{return '?'}}; console.log('next', v('next'), '| react', v('react'))"

echo
echo "== Production build (per-route render types; sizes on 15)"
log=$(mktemp)
trap 'rm -f "$log"' EXIT
if ! npm run build >"$log" 2>&1; then tail -40 "$log"; exit 1; fi
grep -E 'Route|First Load|○|●|◐|ƒ|Size|─|⚠' "$log" | head -60

echo
echo "== middleware/proxy file check (v16 uses proxy.ts)"
found=0
for f in middleware.{ts,js} proxy.{ts,js} src/middleware.{ts,js} src/proxy.{ts,js}; do
  if [ -f "$f" ]; then echo "$f"; found=1; fi
done
if [ "$found" -eq 0 ]; then echo "no middleware/proxy file"; fi
