---
name: durable-objects
description: Create and review Cloudflare Durable Objects. Use when building stateful coordination (chat rooms, multiplayer games, booking systems), implementing RPC methods, SQLite storage, alarms, WebSockets, or reviewing DO code for best practices. Covers Workers integration, wrangler config, and testing with Vitest. Biases towards retrieval from Cloudflare docs over pre-trained knowledge.
---

# Durable Objects

Build stateful, coordinated applications on Cloudflare's edge using Durable Objects.

## Trigger

- Creating new Durable Object classes for stateful coordination
- Implementing RPC methods, alarms, or WebSocket handlers
- Reviewing existing DO code for best practices
- Configuring wrangler.jsonc/toml for DO bindings and migrations
- Writing tests with `@cloudflare/vitest-pool-workers`
- Designing sharding strategies and parent-child relationships

Use Durable Objects only when the need matches a row here:

| Need | Example |
|------|---------|
| Coordination | Chat rooms, multiplayer games, collaborative docs |
| Strong consistency | Inventory, booking systems, turn-based games |
| Per-entity storage | Multi-tenant SaaS, per-user data |
| Persistent connections | WebSockets, real-time notifications |
| Scheduled work per entity | Subscription renewals, game timeouts |

## Steps

1. Fetch the relevant doc page before implementing — your knowledge of Durable Objects APIs and configuration may be outdated. **Prefer retrieval over pre-training** for any Durable Objects task.

| Resource | URL |
|----------|-----|
| Docs | https://developers.cloudflare.com/durable-objects/ |
| API Reference | https://developers.cloudflare.com/durable-objects/api/ |
| Best Practices | https://developers.cloudflare.com/durable-objects/best-practices/ |
| Examples | https://developers.cloudflare.com/durable-objects/examples/ |

2. Model around coordination atoms: one DO per chat room/game/user, not one global DO.
3. Configure wrangler with SQLite storage (`new_sqlite_classes` in migrations):

```jsonc
// wrangler.jsonc
{
  "durable_objects": {
    "bindings": [{ "name": "MY_DO", "class_name": "MyDurableObject" }]
  },
  "migrations": [{ "tag": "v1", "new_sqlite_classes": ["MyDurableObject"] }]
}
```

4. Write the DO class. Initialize schema in the constructor with `blockConcurrencyWhile()` — for schema setup only. Expose RPC methods, not a `fetch()` handler (requires compatibility date >= 2024-04-03):

```typescript
import { DurableObject } from "cloudflare:workers";

export interface Env {
  MY_DO: DurableObjectNamespace<MyDurableObject>;
}

export class MyDurableObject extends DurableObject<Env> {
  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    ctx.blockConcurrencyWhile(async () => {
      this.ctx.storage.sql.exec(`
        CREATE TABLE IF NOT EXISTS items (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          data TEXT NOT NULL
        )
      `);
    });
  }

  async addItem(data: string): Promise<number> {
    const result = this.ctx.storage.sql.exec<{ id: number }>(
      "INSERT INTO items (data) VALUES (?) RETURNING id",
      data
    );
    return result.one().id;
  }
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const stub = env.MY_DO.getByName("my-instance");
    const id = await stub.addItem("hello");
    return Response.json({ id });
  },
};
```

5. Create stubs with `getByName()` for deterministic routing — same input = same DO instance:

```typescript
// Deterministic - preferred for most cases
const stub = env.MY_DO.getByName("room-123");

// From existing ID string
const id = env.MY_DO.idFromString(storedIdString);
const stub = env.MY_DO.get(id);

// New unique ID - store mapping externally
const id = env.MY_DO.newUniqueId();
const stub = env.MY_DO.get(id);
```

6. Use storage — persist first, cache second (always write to storage before updating in-memory state):

```typescript
// SQL (synchronous, recommended)
this.ctx.storage.sql.exec("INSERT INTO t (c) VALUES (?)", value);
const rows = this.ctx.storage.sql.exec<Row>("SELECT * FROM t").toArray();

// KV (async)
await this.ctx.storage.put("key", value);
const val = await this.ctx.storage.get<Type>("key");
```

7. Alarms — one alarm per DO; `setAlarm()` replaces any existing alarm:

```typescript
// Schedule (replaces existing)
await this.ctx.storage.setAlarm(Date.now() + 60_000);

// Handler
async alarm(): Promise<void> {
  // Process scheduled work
  // Optionally reschedule: await this.ctx.storage.setAlarm(...)
}

// Cancel
await this.ctx.storage.deleteAlarm();
```

8. Test with `@cloudflare/vitest-pool-workers`:

```typescript
import { env } from "cloudflare:test";
import { describe, it, expect } from "vitest";

describe("MyDO", () => {
  it("should work", async () => {
    const stub = env.MY_DO.getByName("test");
    const result = await stub.addItem("test");
    expect(result).toBe(1);
  });
});
```

## Expected result

- Wrangler config has both the DO binding and a `new_sqlite_classes` migration entry.
- RPC calls via `getByName()` stubs return expected values; Vitest test above passes (`result` === 1).
- State survives DO eviction because every write hit storage before memory.

## Failure table

| Symptom | Cause | Fix |
|---------|-------|-----|
| Bottleneck under load | Single global DO handling all requests | Model around coordination atoms — one DO per chat room/game/user |
| Throughput collapses | `blockConcurrencyWhile()` used on every request | Use it for constructor schema setup only |
| State lost on eviction/crash | Critical state stored only in memory | Persist first, cache second — write to storage before in-memory state |
| Partial writes / broken atomicity | `await` between related storage writes | Remove the `await` between related writes (SQL `exec` is synchronous) |
| DO stalls on slow network | `blockConcurrencyWhile()` held across `fetch()` or external I/O | Never hold it across external I/O |
| Earlier alarm never fires | `setAlarm()` replaces any existing alarm — one alarm per DO | Reschedule inside `alarm()` handler |
| Requests hit different instances | Non-deterministic stub creation | Use `getByName()` — same input = same DO instance |

## Don't

- Don't use DOs for stateless request handling (use plain Workers), maximum global distribution needs, or high fan-out independent requests.
- Don't use a `fetch()` handler on the DO when RPC methods work (compatibility date >= 2024-04-03).
- Don't skip `new_sqlite_classes` — use SQLite storage.
- Don't trust pre-trained API knowledge; fetch the doc page first.

## Notes

- Detailed references:
  - `./references/rules.md` - Core rules, storage, concurrency, RPC, alarms
  - `./references/testing.md` - Vitest setup, unit/integration tests, alarm testing
  - `./references/workers.md` - Workers handlers, types, wrangler config, observability
- Search terms for the references: `blockConcurrencyWhile`, `idFromName`, `getByName`, `setAlarm`, `sql.exec`
