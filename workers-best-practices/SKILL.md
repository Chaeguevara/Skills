---
name: workers-best-practices
description: Reviews and authors Cloudflare Workers code against production best practices. Load when writing new Workers, reviewing Worker code, configuring wrangler.jsonc, or checking for common Workers anti-patterns (streaming, floating promises, global state, secrets, bindings, observability). Biases towards retrieval from Cloudflare docs over pre-trained knowledge.
---

Your knowledge of Cloudflare Workers APIs, types, and configuration may be outdated. **Prefer retrieval over pre-training** for any Workers code task — writing or reviewing.

## Trigger

- Writing a new Cloudflare Worker, reviewing Worker code, or configuring `wrangler.jsonc`.
- Checking for common Workers anti-patterns: streaming, floating promises, global state, secrets, bindings, observability.
- Code contains any Failure-table row below (e.g. `await response.text()` on unbounded data, `Math.random()` for tokens, hand-written `Env`, `ctx.passThroughOnException()`, `const { waitUntil } = ctx`).
- Runtime error string: `"Illegal invocation"`.

## Steps

1. Retrieve the **latest** sources before writing or reviewing Workers code. Do not rely on baked-in knowledge for API signatures, config fields, or binding shapes:

| Source | How to retrieve | Use for |
|--------|----------------|---------|
| Workers best practices | Fetch `https://developers.cloudflare.com/workers/best-practices/workers-best-practices/` | Canonical rules, patterns, anti-patterns |
| Workers types | See `references/review.md` for retrieval steps | API signatures, handler types, binding types |
| Wrangler config schema | `node_modules/wrangler/config-schema.json` | Config fields, binding shapes, allowed values |
| Cloudflare docs | Search tool or `https://developers.cloudflare.com/workers/` | API reference, compatibility dates/flags |

2. Fetch the latest workers types. If the project's `node_modules` has an older version, **prefer the latest published version**:

```bash
# Fetch latest workers types
mkdir -p /tmp/workers-types-latest && \
  npm pack @cloudflare/workers-types --pack-destination /tmp/workers-types-latest && \
  tar -xzf /tmp/workers-types-latest/cloudflare-workers-types-*.tgz -C /tmp/workers-types-latest
# Types at /tmp/workers-types-latest/package/index.d.ts
```

3. Read the full files being reviewed — not just diffs; context matters for binding access patterns.

4. Check types: binding access, handler signatures, no `any`, no unsafe casts (procedure in `references/review.md`).

5. Check config against every row (compatibility_date, nodejs_compat, observability, secrets, binding-code consistency):

| Rule | Summary |
|------|---------|
| Compatibility date | Set `compatibility_date` to today on new projects; update periodically on existing ones |
| nodejs_compat | Enable the `nodejs_compat` flag — many libraries depend on Node.js built-ins |
| wrangler types | Run `wrangler types` to generate `Env` — never hand-write binding interfaces |
| Secrets | Use `wrangler secret put`, never hardcode secrets in config or source |
| wrangler.jsonc | Use JSONC config for non-secret settings — newer features are JSON-only |

6. Check request/response handling, architecture, and observability against every row:

| Rule | Summary |
|------|---------|
| Streaming | Stream large/unknown payloads — never `await response.text()` on unbounded data |
| waitUntil | Use `ctx.waitUntil()` for post-response work; do not destructure `ctx` |
| Bindings over REST | Use in-process bindings (KV, R2, D1, Queues) — not the Cloudflare REST API |
| Queues & Workflows | Move async/background work off the critical path |
| Service bindings | Use service bindings for Worker-to-Worker calls — not public HTTP |
| Hyperdrive | Always use Hyperdrive for external PostgreSQL/MySQL connections |
| Logs & Traces | Enable `observability` in config with `head_sampling_rate`; use structured JSON logging |

7. Check code patterns and security against every row (streaming, floating promises, global state, serialization boundaries, crypto usage, secret handling, timing-safe comparisons, error handling):

| Rule | Summary |
|------|---------|
| No global request state | Never store request-scoped data in module-level variables |
| Floating promises | Every Promise must be `await`ed, `return`ed, `void`ed, or passed to `ctx.waitUntil()` |
| Web Crypto | Use `crypto.randomUUID()` / `crypto.getRandomValues()` — never `Math.random()` for security |
| No passThroughOnException | Use explicit try/catch with structured error responses |

8. Validate with tools: run `npx tsc --noEmit`; lint for `no-floating-promises`.

9. For each finding, cite the rule's correct pattern from `references/rules.md`.

## Expected result

- Every finding cites evidence: line numbers, tool output, or docs links.
- `npx tsc --noEmit` passes; lint shows no `no-floating-promises` violations.
- No Failure-table row matches the final code.
- Config has `compatibility_date`, `nodejs_compat`, `observability` with `head_sampling_rate`; secrets set via `wrangler secret put`; `Env` generated by `wrangler types`.

## Failure table

| Symptom (anti-pattern) | Cause / why it matters | Fix |
|------------------------|------------------------|-----|
| `await response.text()` on unbounded data | Memory exhaustion — 128 MB limit | Stream the payload |
| Hardcoded secrets in source or config | Credential leak via version control | `wrangler secret put` |
| `Math.random()` for tokens/IDs | Predictable, not cryptographically secure | `crypto.randomUUID()` / `crypto.getRandomValues()` |
| Bare `fetch()` without `await` or `waitUntil` | Floating promise — dropped result, swallowed error | `await`, `return`, `void`, or `ctx.waitUntil()` |
| Module-level mutable variables for request state | Cross-request data leaks, stale state, I/O errors | Keep request-scoped data inside the handler |
| Cloudflare REST API from inside a Worker | Unnecessary network hop, auth overhead, added latency | Use in-process bindings |
| `ctx.passThroughOnException()` as error handling | Hides bugs, makes debugging impossible | Explicit try/catch with structured error responses |
| Hand-written `Env` interface | Drifts from actual wrangler config bindings | Generate with `wrangler types` |
| Direct string comparison for secret values | Timing side-channel | `crypto.subtle.timingSafeEqual` |
| Destructuring `ctx` (`const { waitUntil } = ctx`) | Loses `this` binding — throws "Illegal invocation" at runtime | Call `ctx.waitUntil()` directly |
| `any` on `Env` or handler params | Defeats type safety for all binding access | Use generated types |
| `as unknown as T` double-cast | Hides real type incompatibilities | Fix the design |
| `implements` on platform base classes (instead of `extends`) | Legacy — loses `this.ctx`, `this.env`. Applies to DurableObject, WorkerEntrypoint, Workflow | Use `extends` |
| `env.X` inside platform base class | Wrong access path in classes extending DurableObject, WorkerEntrypoint, etc. | Use `this.env.X` |

## Don't

- Don't flag without retrieving — **be certain**: if unsure about an API, config field, or pattern, fetch the docs first.
- Don't report findings without evidence (line numbers, tool output, or docs links).
- Don't review only the diff — read full files.
- Don't hand-write the `Env` interface.
- Don't prefer completeness over correctness — a concise example that works beats a comprehensive one with errors.
- Don't ship sloppy example code — **focus on what developers will copy**: Workers code in examples and docs gets pasted into production.

## Notes

- Reference documentation: `references/rules.md` — all best practice rules with code examples and anti-patterns; `references/review.md` — type validation, config validation, binding access patterns, review process.
- Scope routing (this skill covers Workers-specific best practices and code review only): **Durable Objects** → load the `durable-objects` skill; **Workflows** → see [Rules of Workflows](https://developers.cloudflare.com/workflows/build/rules-of-workflows/); **Wrangler CLI commands** → load the `wrangler` skill.
