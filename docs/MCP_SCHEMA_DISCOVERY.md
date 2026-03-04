# MCP schema discovery (run on VPS)

**Purpose:** Prove the exact MCP config schema supported by `/usr/local/bin/zeroclaw` on this VPS **before** changing `config.toml`. Do not apply any MCP config edits until this discovery is done and the schema is documented.

**Rules:** Never paste env file contents, Authorization headers, or any line containing the real token. Redact secrets in all output.

---

## 1. Binary help and config-related subcommands

Run on VPS (as the user that runs zeroclaw, usually root):

```bash
zeroclaw --help
```

```bash
zeroclaw config --help
```

If `config` has subcommands (e.g. `show`, `validate`, `print-default`, `doctor`), run:

```bash
zeroclaw config show --help
zeroclaw config validate --help
zeroclaw doctor --help
```

Capture the full output. If any command prints config (e.g. `zeroclaw config show`), **redact** any `BEEPER_TOKEN`, `Authorization`, `Bearer`, or API keys before pasting.

---

## 2. Source grep for MCP config struct

On the VPS, the source is at `/root/apps/zeroclaw`. Run:

```bash
grep -r -n -E 'mcp|Mcp|MCP' /root/apps/zeroclaw --include='*.rs' | head -200
```

```bash
grep -r -n -E 'servers.*transport|transport.*stdio|transport.*http|transport.*sse' /root/apps/zeroclaw --include='*.rs' | head -100
```

```bash
grep -r -n -E 'token_env|headers|Authorization|Accept.*event-stream' /root/apps/zeroclaw --include='*.rs' | head -100
```

**Redact:** If any result line contains a literal token or secret, do not paste that line; summarize (e.g. "line 42 in foo.rs: Authorization header construction").

---

## 3. Locate the config struct that contains MCP

```bash
grep -r -l 'mcp\|servers' /root/apps/zeroclaw --include='*.rs'
```

Then, for each file found, search for the struct/enum that defines the MCP section, e.g.:

```bash
grep -n -A 30 'struct.*Mcp\|pub mcp\|mcp:' /root/apps/zeroclaw/path/to/file.rs
```

(Replace `path/to/file.rs` with the actual path from step 3.)

Capture:
- The **exact** struct name(s) for the MCP config.
- The **exact** field names (e.g. `servers`, `transport`, `url`, `command`, `args`, `headers`, `token_env`, `env`).
- Whether `servers` is a sequence (array) or a map, and the type of each element (e.g. struct with `name`, `transport`, `url`, …).
- All supported `transport` values (e.g. `stdio`, `http`, `sse`).
- Whether HTTP/SSE transport supports `headers` and/or `token_env` (env var name that supplies the Bearer token).

---

## 4. Check for “requires non-empty command” and transport selection

```bash
grep -r -n 'requires non-empty command\|transport.*stdio\|command.*empty' /root/apps/zeroclaw --include='*.rs'
```

This confirms where the error `mcp.servers[0] with transport=stdio requires non-empty command` comes from and under what condition (e.g. when `transport` is missing or equals `stdio`).

---

## 5. What to record and share (redacted)

After running the above, record:

1. **Exact TOML shape** for one MCP server: table key names and types (string, array, inline table, etc.).
2. **Transport:** Valid values for `transport`; which value selects HTTP/SSE (not stdio).
3. **Headers:** How to set `Accept: application/json, text/event-stream` and `Authorization: Bearer <token>` (e.g. `headers = { Accept = "...", Authorization = "Bearer ..." }` or `token_env`).
4. **token_env:** Whether this build supports `token_env` for HTTP MCP; if yes, the exact key name and behavior (e.g. value is env var name; runtime substitutes `Bearer $VAR` into the request).

Do **not** paste:
- Contents of `zeroclaw.env` or any file containing `BEEPER_TOKEN`/`OPENROUTER_API_KEY`.
- Any line or diff that contains the real token or an Authorization header value.

---

## After discovery

Once the schema is documented from the VPS:

- If **token_env** is supported for HTTP MCP: the recommended config uses `token_env = "BEEPER_TOKEN"` and no token in config.
- If **token_env** is not supported: the recommended fallback is the existing refresh script that reads the token from the env file and updates the config file (script must not print the token). Config then uses a placeholder in the `Authorization` header that the script replaces.

Any proposed `config.toml` MCP section must match the **proven** schema and must include:
- `Accept: application/json, text/event-stream`
- `Authorization: Bearer <token>` (from token_env or from refresh script)
- HTTP transport (not stdio) so Beeper MCP does not return 406.
