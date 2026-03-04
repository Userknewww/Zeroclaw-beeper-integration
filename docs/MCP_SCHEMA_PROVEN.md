# ZeroClaw MCP config schema (proven from discovery)

**Source:** Discovery output (`mcp-schema-discovery.out` or `docs/mcp-schema-discovery.out`) from VPS run against zeroclaw **0.1.8 (3141e9a5)** and `/root/apps/zeroclaw` source. No secrets appear in the discovery output; none are documented here.

---

## 1. Top-level section: `[mcp]`

| TOML / Config | Type | Source |
|---------------|------|--------|
| `[mcp]` | section | `config/schema.rs` — `Config` has `pub mcp: McpConfig` (line 383). |
| `enabled` | bool | `McpConfig` — "Enable MCP tool loading" (738). Used in channels/mod.rs 5458: `config.mcp.enabled && !config.mcp.servers.is_empty()`. |
| `servers` | **array** of tables | `McpConfig.servers: Vec<McpServerConfig>` (743). Alias: `mcpServers`. **Must be a sequence;** a single table key (e.g. `[mcp.servers]` with one table) yields "invalid type: map, expected a sequence". |

---

## 2. Transport enum: `McpTransport`

**Defined:** `config/schema.rs` 694–697: `pub enum McpTransport`.

| Value | Meaning | Source |
|-------|--------|--------|
| `stdio` | Spawn local process; stdin/stdout JSON-RPC. | mcp_transport.rs: StdioTransport, create_transport 888; schema validation 7379. |
| `http` | HTTP POST with JSON-RPC; streamable response. | mcp_transport.rs: HttpTransport, create_transport 889; schema 7386, 7396. |
| `sse` | SSE transport for MCP. | mcp_transport.rs: SseTransport, create_transport 890; schema 7386, 7397. |

**Default:** `McpTransport::Stdio` (mcp_transport.rs 902–903). If `transport` is missing or invalid, the first server can be treated as stdio and validation then requires a non-empty `command` → error: "mcp.servers[0] with transport=stdio requires non-empty command".

**For Beeper:** Use `transport = "http"` or `transport = "sse"` (not stdio). Both require `url`; both use `headers` from config (see below).

---

## 3. Per-server config: `McpServerConfig`

**Defined:** `config/schema.rs` 707–714+: `pub struct McpServerConfig`.

| Field | Type | Required when | Validation / notes |
|-------|------|---------------|---------------------|
| `name` | string | always | Must not be empty (7361). No duplicate names across servers (7364). |
| `transport` | string | always | One of: `stdio`, `http`, `sse`. |
| `command` | string | when `transport = "stdio"` | Must be non-empty (7380–7382): "mcp.servers[{i}] with transport=stdio requires non-empty command". |
| `url` | string | when `transport = "http"` or `"sse"` | Required (7394); must be valid URL and http/https (7403–7405). |
| `headers` | table (key-value) | optional | `HashMap<String, String>` in mcp_transport (151, 257); cloned and applied to HTTP/SSE requests (170, 281, 742). Each `(key, value)` added as request header (193, 310, 757). Used for Accept and Authorization. |
| `tool_timeout_secs` | integer | optional | If set, must be > 0 and ≤ 600 (7369–7373, MCP_MAX_TOOL_TIMEOUT_SECS). |
| `args` | array of strings | optional (stdio) | Used in mcp_client tests for stdio; not mentioned in validation. |

**Headers for Beeper:** The MCP HTTP/SSE code already sets `Accept: application/json, text/event-stream` (mcp_transport.rs 22, 197, 314, 761). Config `headers` are **added** to the request (193, 310, 757). So for Beeper you must supply at least `Authorization: Bearer <token>` in `headers`; you may repeat `Accept` in config or rely on the built-in. Beeper requires both; the built-in supplies Accept, so config must supply Authorization (token from env via refresh script; never store real token in repo).

---

## 4. Validation rules (from schema.rs)

- **name:** non-empty; unique across `mcp.servers`.
- **transport = stdio:** `command` must be non-empty.
- **transport = http | sse:** `url` required; must parse as URL and use http/https.
- **tool_timeout_secs:** if present, in (0, 600].

---

## 5. token_env

**Not present.** Grep for `token_env` in MCP-related code found no matches. This build does **not** support `token_env` for MCP. The Bearer token must be provided via the `headers` map (e.g. `Authorization = "Bearer <value>"`). The value must come from the environment and be written into config by a refresh script that does not print or log the token.

---

## 6. TOML shape for one HTTP/SSE server (structure only)

Use **one** `[mcp]` section and a **single** entry in `servers` (or multiple if you have more MCP servers). Do not duplicate with `[[mcp.servers]]` plus a separate `[mcp.servers]` table.

**Correct:** `servers` as an array of inline tables or as `[[mcp.servers]]` array-of-tables. Example structure (no token value below):

```toml
[mcp]
enabled = true
servers = [
  { name = "beeper", transport = "http", url = "http://HOST:PORT/v0/mcp", headers = { Accept = "application/json, text/event-stream", Authorization = "Bearer <from-env-via-script>" } }
]
```

Or with `[[mcp.servers]]` (one table per server):

```toml
[mcp]
enabled = true

[[mcp.servers]]
name = "beeper"
transport = "http"
url = "http://HOST:PORT/v0/mcp"
[mcp.servers.headers]
Accept = "application/json, text/event-stream"
Authorization = "Bearer <from-env-via-script>"
```

**Transport:** Use `"http"` or `"sse"` for Beeper (both require `url` and support `headers`). Do not use `"stdio"` for a remote URL.

---

## 7. References in discovery output (file:line)

- Config root: schema.rs 381–383 (`mcp: McpConfig`).
- McpConfig: schema.rs 735–743 (`enabled`, `servers`).
- McpTransport enum: schema.rs 694–697; variants Stdio/Http/Sse from mcp_transport.rs 886–890, 902–903.
- McpServerConfig: schema.rs 707–714; usage mcp_client.rs 300–310, 338–351; mcp_transport.rs 151, 170, 193, 257, 281, 310, 742, 757.
- Validation: schema.rs 7356–7405 (validate_mcp_config).
- Accept header constant: mcp_transport.rs 22 (MCP_STREAMABLE_ACCEPT); applied 197, 314, 761.

No config.toml edits are applied in this document. Use this schema to author the MCP section; keep the token out of config (refresh script only) and never paste secrets.
