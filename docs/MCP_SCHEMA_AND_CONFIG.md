# Task 2 & 3 — ZeroClaw MCP Schema and Beeper MCP Config

## ⚠️ Do not guess the schema — prove it first

**The exact MCP config schema for the binary on your VPS is not proven.** The notes below were inferred from past TOML parse errors and runtime errors only. They are **not** sufficient to safely edit `config.toml`.

**Before making any MCP config changes:**

1. Run the steps in **`MCP_SCHEMA_DISCOVERY.md`** on the VPS.
2. Document the **exact** struct/keys from the ZeroClaw source and binary (help, doctor, validate if available).
3. Only then write a `config.toml` MCP section that matches that schema.

**Do not apply** the example TOML in `config.toml.mcp-section.patch` until the schema is proven for your installed build.

---

## What we know from past errors (for context only)

- **Sequence required:** A config that used `[mcp.servers]` as a single table (e.g. `beeper = { ... }`) produced: *invalid type: map, expected a sequence*. So at least in some builds, `servers` must be an array (sequence), not a map.
- **stdio vs HTTP:** The error *mcp.servers[0] with transport=stdio requires non-empty command* indicates that when the runtime treats the server as stdio, it requires a non-empty `command`. So we need the **correct** transport value for HTTP/SSE (e.g. `http` or `sse`) so it does **not** default to stdio.
- **Beeper requirements:** The Beeper MCP endpoint returns 406 unless the client sends:
  - `Accept: application/json, text/event-stream`
  - `Authorization: Bearer <token>`
  So whatever schema we use must allow setting those headers (or equivalent, e.g. `token_env`).

These facts do **not** tell us the exact field names, the exact transport enum values, or whether `token_env` exists for HTTP. That must come from schema discovery.

---

## After schema is proven

- **If `token_env` is supported for HTTP MCP:** Use it so the token stays in the environment only (e.g. `BEEPER_TOKEN`); do not put the token in config or in chat output.
- **If `token_env` is not supported:** Use the existing refresh script that reads the token from the env file and updates the config (script must never print the token). Config can use a placeholder in the `Authorization` header that the script replaces.

Any final config must:

- Use **HTTP transport** (not stdio) so Beeper is contacted over HTTP.
- Send **Accept: application/json, text/event-stream** and **Authorization: Bearer &lt;token&gt;** (from env or refresh script; never paste the token).
- Keep port 23373 and PF/Tailscale hardening unchanged; do not expose 23373 publicly.
