---
name: sandbox-sdk
description: Build sandboxed applications for secure code execution. Load when building AI code execution, code interpreters, CI/CD systems, interactive dev environments, or executing untrusted code. Covers Sandbox SDK lifecycle, commands, files, code interpreter, and preview URLs. Biases towards retrieval from Cloudflare docs over pre-trained knowledge.
---

# Cloudflare Sandbox SDK

Build secure, isolated code execution environments on Cloudflare Workers.

## Trigger

- Building AI code execution, code interpreters, CI/CD systems, interactive dev environments
- Executing untrusted or LLM-generated code
- Sandbox lifecycle, commands, files, code interpreter, preview URLs / port exposure

## Steps

1. FIRST verify installation:

```bash
npm install @cloudflare/sandbox
docker info  # Must succeed - Docker required for local dev
```

2. Fetch the relevant doc page or example before implementing — your knowledge of the Sandbox SDK may be outdated. **Prefer retrieval over pre-training** for any Sandbox SDK task.

| Resource | URL |
|----------|-----|
| Docs | https://developers.cloudflare.com/sandbox/ |
| API Reference | https://developers.cloudflare.com/sandbox/api/ |
| Examples | https://github.com/cloudflare/sandbox-sdk/tree/main/examples |
| Get Started | https://developers.cloudflare.com/sandbox/get-started/ |

3. Write **wrangler.jsonc** exactly as below (do not modify structure):

```jsonc
{
  "containers": [{
    "class_name": "Sandbox",
    "image": "./Dockerfile",
    "instance_type": "lite",
    "max_instances": 1
  }],
  "durable_objects": {
    "bindings": [{ "class_name": "Sandbox", "name": "Sandbox" }]
  },
  "migrations": [{ "new_sqlite_classes": ["Sandbox"], "tag": "v1" }]
}
```

4. In the Worker entry, re-export the Sandbox class (required — Worker won't deploy without it):

```typescript
import { getSandbox } from '@cloudflare/sandbox';
export { Sandbox } from '@cloudflare/sandbox';  // Required export
```

5. Pick the execution method by this table:

| Need | Use | Why |
|------|-----|-----|
| Shell commands, scripts | `exec()` | Direct control, streaming |
| LLM-generated code | `runCode()` | Rich outputs, state persistence |
| Build/test pipelines | `exec()` | Exit codes, stderr capture |
| Data analysis | `runCode()` | Charts, tables, pandas |

6. Execute commands:

```typescript
const sandbox = getSandbox(env.Sandbox, 'user-123');
const result = await sandbox.exec('python --version');
// result: { stdout, stderr, exitCode, success }
```

7. Code interpreter (recommended for AI) — use `runCode()` for LLM-generated code with rich outputs. Languages: `python`, `javascript`, `typescript`. State persists within context; create explicit contexts for production:

```typescript
const ctx = await sandbox.createCodeContext({ language: 'python' });

await sandbox.runCode('import pandas as pd; data = [1,2,3]', { context: ctx });
const result = await sandbox.runCode('sum(data)', { context: ctx });
// result.results[0].text = "6"
```

8. File operations:

```typescript
await sandbox.mkdir('/workspace/project', { recursive: true });
await sandbox.writeFile('/workspace/project/main.py', code);
const file = await sandbox.readFile('/workspace/project/main.py');
const files = await sandbox.listFiles('/workspace/project');
```

9. Extra dependencies: extend the Dockerfile. Base image (`docker.io/cloudflare/sandbox:0.7.0`) includes Python 3.11, Node.js 20, and common tools. Keep images lean — affects cold start time:

```dockerfile
FROM docker.io/cloudflare/sandbox:0.7.0

# Python packages
RUN pip install requests beautifulsoup4

# Node packages (global)
RUN npm install -g typescript

# System packages
RUN apt-get update && apt-get install -y ffmpeg && rm -rf /var/lib/apt/lists/*

EXPOSE 8080  # Required for local dev port exposure
```

10. Expose HTTP services running in sandboxes (preview URLs):

```typescript
const { url } = await sandbox.exposePort(8080);
// Returns preview URL for the service
```

11. Clean up temporary sandboxes with `await sandbox.destroy()`.

## Expected result

- `docker info` succeeds; Worker deploys with the `export { Sandbox }` line present.
- `exec()` returns `{ stdout, stderr, exitCode, success }`; the two-call `runCode()` example yields `result.results[0].text = "6"`.
- `exposePort(8080)` returns a preview URL.

## Failure table

| Symptom | Cause | Fix |
|---------|-------|-----|
| Local dev fails to start container | Docker not running — Docker required for local dev | Make `docker info` succeed first |
| Worker won't deploy | Missing `export { Sandbox }` re-export | Add `export { Sandbox } from '@cloudflare/sandbox';` to Worker entry |
| Preview URLs broken in production | `.workers.dev` does not support preview URL subdomains | Use a custom domain with wildcard DNS (`*.yourdomain.com`). See https://developers.cloudflare.com/sandbox/guides/expose-services/ |
| Users see each other's sandboxes | Hardcoded sandbox ID in multi-user app | Use user/session identifiers as `sandboxId` |
| Resources linger after use | `destroy()` never called for temporary sandboxes | Call `destroy()` to immediately free resources |
| Slow cold starts | Bloated Docker image | Keep images lean |
| Port not reachable in local dev | Missing `EXPOSE 8080` in Dockerfile | Add `EXPOSE 8080` (required for local dev port exposure) |

## Don't

- **Don't use internal clients** (`CommandClient`, `FileClient`) - use `sandbox.*` methods
- **Don't skip the Sandbox export** - Worker won't deploy without `export { Sandbox }`
- **Don't hardcode sandbox IDs for multi-user** - use user/session identifiers
- **Don't forget cleanup** - call `destroy()` for temporary sandboxes
- Don't modify the wrangler.jsonc structure in Step 3.
- Don't rely on baked-in SDK knowledge — fetch docs/examples first.

## Notes

- Lifecycle: `getSandbox()` returns immediately — container starts lazily on first operation. Containers sleep after 10 minutes of inactivity (configurable via `sleepAfter`). Same `sandboxId` always returns same sandbox instance. `destroy()` immediately frees resources.
- Quick method map: get sandbox `getSandbox(env.Sandbox, 'user-123')`; run command `await sandbox.exec('python script.py')`; run code `await sandbox.runCode(code, { language: 'python' })`; write file `await sandbox.writeFile('/workspace/app.py', content)`; read file `await sandbox.readFile('/workspace/app.py')`; create dir `await sandbox.mkdir('/workspace/src', { recursive: true })`; list files `await sandbox.listFiles('/workspace')`; expose port `await sandbox.exposePort(8080)`; destroy `await sandbox.destroy()`.
- OpenAI Agents SDK integration: helpers at `@cloudflare/sandbox/openai` — `import { Shell, Editor } from '@cloudflare/sandbox/openai';`. See `examples/openai-agents` for the complete integration pattern.
- Detailed references:
  - **[references/api-quick-ref.md](references/api-quick-ref.md)** - Full API with options and return types
  - **[references/examples.md](references/examples.md)** - Example index with use cases
