---
name: wrangler
description: Run and review Cloudflare Wrangler CLI commands and `wrangler.jsonc`/`wrangler.toml` config for Workers, KV, R2, D1, Vectorize, Hyperdrive, Workers AI, Containers, Queues, Workflows, Pipelines, Secrets Store, and Pages. Load before any `wrangler ...` command, or on `command not found: wrangler`, auth errors, startup-time limits, stale types, or undefined bindings. Biases towards retrieval from Cloudflare docs over pre-trained knowledge.
---

# Wrangler CLI

## Trigger

- About to run any `wrangler ...` command, or writing/reviewing `wrangler.jsonc` / `wrangler.toml`.
- Task touches Workers, KV, R2, D1, Vectorize, Hyperdrive, Workers AI, Containers, Queues, Workflows, Pipelines, Secrets Store, Pages deployment, tailing logs, or Vitest testing of Workers.
- Errors seen: `command not found: wrangler`, auth errors, startup time limit exceeded, type errors after config change, binding undefined in Worker, local storage not persisting.

## Steps

1. Your knowledge of Wrangler CLI flags, config fields, and subcommands may be outdated. **Prefer retrieval over pre-training**: fetch the **latest** information before writing or reviewing Wrangler commands and config. Do not rely on baked-in knowledge for CLI flags, config fields, or binding shapes:

| Source | How to retrieve | Use for |
|--------|----------------|---------|
| Wrangler docs | `https://developers.cloudflare.com/workers/wrangler/` | CLI commands, flags, config reference |
| Wrangler config schema | `node_modules/wrangler/config-schema.json` | Config fields, binding shapes, allowed values |
| Cloudflare docs | Search tool or `https://developers.cloudflare.com/workers/` | API reference, compatibility dates/flags |

2. Check if Wrangler is installed:

```bash
wrangler --version  # Requires v4.x+
```

If not installed:

```bash
npm install -D wrangler@latest
```

3. New project only — initialize:

```bash
# Initialize new project
npx wrangler init my-worker

# Or with a framework
npx create-cloudflare@latest my-app
```

4. Write or verify config in `wrangler.jsonc` (prefer JSON over TOML — newer features are JSON-only). Set `compatibility_date` to a recent date (within 30 days; check https://developers.cloudflare.com/workers/configuration/compatibility-dates/). Minimal config:

```jsonc
{
  "$schema": "./node_modules/wrangler/config-schema.json",
  "name": "my-worker",
  "main": "src/index.ts",
  "compatibility_date": "2026-01-01"
}
```

Canonical binding shapes (add only the bindings you use; per-product binding examples also live in the relevant `references/commands-<product>.md` shard):

```jsonc
{
  "$schema": "./node_modules/wrangler/config-schema.json",
  "name": "my-worker",
  "main": "src/index.ts",
  "compatibility_date": "2026-01-01",
  "compatibility_flags": ["nodejs_compat"],

  // Environment variables
  "vars": {
    "ENVIRONMENT": "production"
  },

  // KV Namespace
  "kv_namespaces": [
    { "binding": "KV", "id": "<KV_NAMESPACE_ID>" }
  ],

  // R2 Bucket
  "r2_buckets": [
    { "binding": "BUCKET", "bucket_name": "my-bucket" }
  ],

  // D1 Database
  "d1_databases": [
    { "binding": "DB", "database_name": "my-db", "database_id": "<DB_ID>" }
  ],

  // Workers AI (always remote)
  "ai": { "binding": "AI" },

  // Vectorize
  "vectorize": [
    { "binding": "VECTOR_INDEX", "index_name": "my-index" }
  ],

  // Hyperdrive
  "hyperdrive": [
    { "binding": "HYPERDRIVE", "id": "<HYPERDRIVE_ID>" }
  ],

  // Durable Objects
  "durable_objects": {
    "bindings": [
      { "name": "COUNTER", "class_name": "Counter" }
    ]
  },

  // Cron triggers
  "triggers": {
    "crons": ["0 * * * *"]
  },

  // Environments
  "env": {
    "staging": {
      "name": "my-worker-staging",
      "vars": { "ENVIRONMENT": "staging" }
    }
  }
}
```

5. After every config change, regenerate TypeScript bindings:

```bash
# Generate worker-configuration.d.ts
wrangler types

# Custom output path
wrangler types ./src/env.d.ts

# Check types are up to date (CI)
wrangler types --check
```

6. Pick the exact command for the task. **Core commands** (most-used):

| Task | Command |
|------|---------|
| Start local dev server | `wrangler dev` |
| Deploy to Cloudflare | `wrangler deploy` |
| Deploy dry run | `wrangler deploy --dry-run` |
| Generate TypeScript types | `wrangler types` |
| Profile Worker startup time | `wrangler check startup` |
| View live logs | `wrangler tail` |
| Delete Worker | `wrangler delete` |
| Auth status | `wrangler whoami` |

Full per-product command reference lives in `references/commands-<area>.md`. Read the relevant shard when you need a command outside the core table:

| Area | Shard |
|------|-------|
| Local dev (`dev`, `.dev.vars`, remote bindings) | `references/commands-local-dev.md` |
| Deploy, secrets, versions/rollback | `references/commands-deploy.md` |
| KV | `references/commands-kv.md` |
| R2 | `references/commands-r2.md` |
| D1 | `references/commands-d1.md` |
| Vectorize | `references/commands-vectorize.md` |
| Hyperdrive | `references/commands-hyperdrive.md` |
| Workers AI | `references/commands-ai.md` |
| Queues | `references/commands-queues.md` |
| Containers | `references/commands-containers.md` |
| Workflows | `references/commands-workflows.md` |
| Pipelines | `references/commands-pipelines.md` |
| Secrets Store | `references/commands-secrets-store.md` |
| Pages | `references/commands-pages.md` |
| Tail / logs / observability | `references/commands-tail-logs.md` |
| Testing (Vitest) & debug | `references/commands-testing-debug.md` |

Substitute only `<PLACEHOLDER>` values and resource names. Wherever possible, use Wrangler instead of manually constructing API requests.

7. Test locally first: run `wrangler dev` with local bindings before deploying. Local dev defaults to local storage simulation; bindings hit real resources only with `remote: true`.

## Expected result

- `wrangler --version` prints v4.x or later.
- `wrangler whoami` shows an authenticated account.
- `wrangler types` writes `worker-configuration.d.ts` and `wrangler types --check` passes in CI.
- `wrangler dev` serves on http://localhost:8787 by default using local storage simulation (state under `.wrangler/state`).
- `wrangler deploy --dry-run` validates with no errors; `wrangler deploy` succeeds.
- Bindings resolve in the Worker — names match config exactly.
- `wrangler check startup` reports startup time within the limit.

## Failure table

| Symptom | Cause | Fix |
|---------|-------|-----|
| `command not found: wrangler` | Wrangler not installed | Install: `npm install -D wrangler` |
| Auth errors | Not logged in | Run `wrangler login` |
| Startup time limit exceeded | Worker script startup too slow | Run `wrangler check startup` to profile startup and generate CPU profiles |
| Type errors after config change | Generated types are stale | Run `wrangler types` |
| Local storage not persisting | Local state directory missing/wrong | Check `.wrangler/state` directory |
| Binding undefined in Worker | Binding name mismatch | Verify binding name matches config exactly |
| Workers AI billed during local dev | Workers AI always runs remotely | Expected — it incurs usage charges even in local dev |

## Don't

- **Never pass secret values as command arguments or pipe them via `echo`.** Use the interactive prompt (preferred), pipe from a file, or use `wrangler secret bulk`. Never output, log, or hardcode secret values in commands.
- Don't commit secrets to config or version control — use `.dev.vars` for local secrets, and do not commit the `secret bulk` JSON file (`secrets.json`).
- Don't hardcode container registry credentials in commands — use environment variables.
- Don't write new config in TOML — prefer `wrangler.jsonc`; newer features are JSON-only.
- Don't manually construct Cloudflare API requests when a wrangler command exists.
- Don't run a major deploy without `wrangler deploy --dry-run` first.
- Don't let `compatibility_date` go stale — keep it within 30 days on new projects; update quarterly on existing ones to get new runtime features.
- Don't rely on baked-in knowledge of flags/config fields — retrieve the latest docs/schema first (Step 1).

## Notes

Best practices:

1. **Version control `wrangler.jsonc`**: Treat as source of truth for Worker config.
2. **Use automatic provisioning**: Omit resource IDs for auto-creation on deploy.
3. **Run `wrangler types` in CI**: Add to build step to catch binding mismatches.
4. **Use environments for staging/prod**: Define `env.staging` and `env.production` in config; deploy/dev with `--env staging`.

See also: `workers-best-practices` (Worker code anti-patterns / config review), `durable-objects`, `agents-sdk`.
