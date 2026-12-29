# Memini

Memini is a shared memory service for AI agents (REST `/v1`, MCP `/mcp`, web UI) running in `ai`. It stores memories in SQLite on the `memini` PVC, backed up hourly by Kopiur. Postgres is not used because memini requires the VectorChord extension, which the Crunchy Postgres images do not include.

The admin UI is exposed internally at [memini.franta.us](https://memini.franta.us) and signs in with the API key. The API and MCP endpoints stay cluster-internal at `memini.ai.svc.cluster.local:8080`; agents running in the cluster connect to the Service directly.

## Before reconciliation

In Akeyless, create `/memini` with these fields. The `memini-secret` ExternalSecret copies them into the `memini-secret` Secret; without them the pod will not start.

- `MEMINI_API_KEY`: bearer token for `/v1` and `/mcp`. Generate one with `openssl rand -hex 32` and give the same value to every client.
- `OPENROUTER_API_KEY`: used for embeddings (`openai/text-embedding-3-small`, 1536 dimensions). Without it memini still runs, but recall is keyword-only.

## Hermes integration

Hermes uses memini through the native memory provider plugin (`eleboucher/memini-hermes`), not MCP. Activating it does not remove the built-in `MEMORY.md`/`USER.md` memory; if the plugin or server is unavailable, Hermes falls back to built-in memory.

1. Add an initContainer to the Hermes HelmRelease that installs the plugin into `/opt/data/plugins/memini` (pin a release tag, not `main`).
2. Set `memory.provider: memini` in the Hermes config.
3. Set these environment variables on the `app` container:

   - `MEMINI_BASE_URL: http://memini.ai.svc.cluster.local:8080`
   - `MEMINI_NAMESPACE: hermes`
   - `MEMINI_API_KEY`: from the `memini-secret` Secret

The plugin recalls memories before each turn, captures each exchange, mirrors `MEMORY.md`/`USER.md` edits, and adds the `memory_*` tools. See the upstream `integrations/hermes/README.md` for all settings.

## Settings tuned for Hermes

The HelmRelease sets a few options beyond the chart defaults, because the Hermes plugin captures every conversation turn automatically:

- `MEMINI_WRITE_DEDUP_ACTION: coalesce` with `MEMINI_WRITE_DEDUP_SCORE: 0.90`: a new write that is nearly identical to an existing memory reinforces it instead of storing a duplicate.
- `MEMINI_SHORT_TERM_CAP: 300`: limits working and episodic memories per namespace so captured turns cannot grow forever.
- `MEMINI_REEMBED_ON_MODEL_CHANGE: true`: if the embedding model changes later, memini re-embeds at startup instead of refusing to start. Changing vector dimensions is still a separate migration.
- `MEMINI_RECALL_EMBED_TIMEOUT: 5s`: keeps recall inside the 8-second prefetch window Hermes allows.
