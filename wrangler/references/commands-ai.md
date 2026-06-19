# Wrangler — Workers AI

```bash
# List available models
wrangler ai models

# List finetunes
wrangler ai finetune list
```

Config binding:

```jsonc
{
  "ai": { "binding": "AI" }
}
```

**Note**: Workers AI always runs remotely and incurs usage charges even in local dev.
