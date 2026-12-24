#!/usr/bin/env bash
# Purpose:        Per-bucket R2 audit - public exposure, minimum TLS, bucket locks and delete rules in one table
# Applies to:     Cloudflare R2 through the Cloudflare CLI (cf 1.4.0 or later) and jq
# Read-only:      yes (only `cf r2 buckets ... list` and `... get`)
# Inputs:         A logged-in cf, or CLOUDFLARE_API_TOKEN + CLOUDFLARE_ACCOUNT_ID with R2 read access (Admin Read only)
#                 R2_JURISDICTION=eu|us|fedramp audits that jurisdiction; run once per jurisdiction you use
#                 Bucket names as arguments, or none for every bucket
# Cost and load:  4 REST calls per bucket. The R2 REST API allows 1,200 requests per 5 minutes per account,
#                 so pass names (or pause between batches) on accounts with more than about 250 buckets.
# Interpretation: R2.DEV on = public, with no WAF, cache rules or Access, even if the custom domain is protected.
#                 MIN-TLS is the weakest enabled custom domain; the zone's own minimum does not apply to R2.
#                 LOCKS 0 = nothing stops a delete or overwrite, and R2 has no versioning to recover from.
#                 A count above 0 is not full protection: a rule may cover one prefix or have a past date.
#                 DELETE-RULES counts enabled lifecycle rules that delete objects; ALL! = one has no prefix.
#                 '?' = the call failed or the reply had an unexpected shape. Never read '?' as safe.
# Tested:         against a stub and with cf --dry-run, not against a live account; replies are parsed defensively
# Next step:      cf r2 buckets lifecycle get <bucket> and cf r2 buckets locks get <bucket> for flagged buckets;
#                 fixes are in references/security-access.md and references/operations-migration.md

set -euo pipefail

for tool in cf jq; do
    command -v "$tool" >/dev/null || { echo "missing: $tool" >&2; exit 1; }
done

jur=(--cf-r2-jurisdiction "${R2_JURISDICTION:-default}")

list_buckets() {
    local last="" page names next
    while :; do
        if [[ -n "$last" ]]; then
            page=$(cf r2 buckets list "${jur[@]}" --per-page 100 --start-after "$last" </dev/null) || return 1
        else
            page=$(cf r2 buckets list "${jur[@]}" --per-page 100 </dev/null) || return 1
        fi
        names=$(jq -r '(if type == "object" then .buckets else . end) | .[].name' <<<"$page") || return 1
        [[ -z "$names" ]] && break
        printf '%s\n' "$names"
        next=$(tail -n 1 <<<"$names")
        [[ "$next" == "$last" ]] && break
        last=$next
    done
}

# probe '<jq filter>' <cf arguments...>: prints the filter result, or '?' on any failure
probe() {
    local filter=$1 out
    shift
    if out=$(cf r2 buckets "$@" "${jur[@]}" 2>/dev/null </dev/null) &&
        out=$(jq -er "$filter" <<<"$out" 2>/dev/null) && [[ -n "$out" ]]; then
        printf '%s' "$out"
    else
        printf '?'
    fi
}

if (($#)); then
    buckets=$(printf '%s\n' "$@")
else
    buckets=$(list_buckets) || { echo "could not list buckets: check login, token and account" >&2; exit 1; }
fi
[[ -n "$buckets" ]] || { echo "no buckets in jurisdiction '${R2_JURISDICTION:-default}'" >&2; exit 0; }

printf '%-40s %-7s %-8s %-8s %-6s %-13s %s\n' BUCKET R2.DEV DOMAINS MIN-TLS LOCKS DELETE-RULES FLAGS
while IFS= read -r bucket; do
    dev=$(probe 'if .enabled == true then "on" elif .enabled == false then "off" else "?" end' \
        domains managed get "$bucket")
    custom=$(probe '(if type == "object" then .domains else . end)
        | if type != "array" then error("shape") else . end
        | map(select(.enabled == true))
        | "\(length) \(if length == 0 then "-" else (map(.minTLS // "1.0") | min) end)"' \
        domains custom list --bucket-name "$bucket")
    if [[ "$custom" == "?" ]]; then domains="?" tls="?"; else domains=${custom% *} tls=${custom#* }; fi
    locks=$(probe 'if type == "object" and (.rules | type) == "array"
        then ([.rules[] | select(.enabled)] | length) else error("shape") end' locks get "$bucket")
    deletes=$(probe 'if type == "object" and (.rules | type) == "array"
        then ([.rules[] | select(.enabled and .deleteObjectsTransition)]
            | "\(length)\(if any(.[]; (.conditions.prefix // "") == "") then ",ALL!" else "" end)")
        else error("shape") end' lifecycle get "$bucket")

    flags=""
    [[ "$dev" == "on" ]] && flags+="public-r2.dev "
    [[ "$tls" == "1.0" || "$tls" == "1.1" ]] && flags+="weak-tls "
    [[ "$locks" == "0" ]] && flags+="no-lock "
    [[ "$deletes" == *ALL!* ]] && flags+="deletes-whole-bucket "
    [[ "$dev$domains$locks$deletes" == *\?* ]] && flags+="incomplete "
    printf '%-40s %-7s %-8s %-8s %-6s %-13s %s\n' \
        "$bucket" "$dev" "$domains" "$tls" "$locks" "$deletes" "$flags"
done <<<"$buckets"
