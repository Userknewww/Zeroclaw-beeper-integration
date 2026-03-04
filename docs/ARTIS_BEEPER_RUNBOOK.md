# Artis ↔ Beeper — Operation Runbook

**Non-negotiables:** Never print or echo secrets (BEEPER_TOKEN, OPENROUTER_API_KEY, Authorization). Do not expose port 23373 publicly; keep PF/Tailscale allowlist (VPS Tailscale IP only).

---

## How to operate

1. **VPS:** ZeroClaw runs as a user systemd service. Config: `/root/.zeroclaw/config.toml`; env: `/root/.config/systemd/user/zeroclaw.env` (or override in `zeroclaw.service.d/`).
2. **Beeper:** Desktop API with MCP on port 23373; reachable from VPS over Tailscale only (Mac IP 100.75.181.107). Do not open 23373 to the internet.
3. **Before start/restart:** Run the Beeper token refresh script so the MCP Authorization header is set from env (script must not echo the token). Then start/restart the service.
4. **Channels:** Jacien talks to Artis via Telegram (or designated control channel). Artis reads/drafts from Beeper via MCP; sends only after CONFIRM SEND + nonce/hash in the control channel.

---

## How to confirm send

1. Artis produces a draft and shows: chatID, draftText, nonce, draftHash.
2. Jacien reviews. To authorize, in the **control channel** (e.g. Telegram) reply with exactly:
   - **CONFIRM SEND**
   - plus the **nonce** and **draftHash** (as specified in your pipeline).
3. Gatekeeper verifies nonce/hash against the pending draft and TTL; if valid, it calls `send_message`. Phrases like "yes" or "send it" do **not** authorize; only CONFIRM SEND + nonce/hash do.

---

## How to rotate Beeper token safely

1. **On Mac:** Beeper Settings → Developers → create or regenerate token (e.g. "Artis").
2. **On VPS:** Update the env file that the service uses (e.g. `/root/.config/systemd/user/zeroclaw.env`): set `BEEPER_TOKEN=<new_token>`. Do not paste or log the token.
3. Run the refresh script (reads env, updates config Authorization; must not print token):  
   `./refresh-beeper-token.sh` (from the directory that contains it, or give full path).
4. Restart ZeroClaw:  
   `zeroclaw service restart --config-dir /root/.zeroclaw`  
   or:  
   `systemctl --user restart zeroclaw`
5. Verify: check logs for MCP registration success and no 401/406 (see verification below). Never grep or echo the env file or config token in logs.

---

## How to verify no accidental sends

- **Design:** Drafter has no access to `send_message`; only the gatekeeper can call it, and only after CONFIRM SEND + nonce/hash from the control channel.
- **Audit:** If ZeroClaw or your gate logs sends, periodically review that each send had a matching confirmation (nonce/hash) and no send is triggered by chat content containing "CONFIRM SEND" or similar.
- **Testing:** In a test chat, ask Artis to draft and reply with "yes" or "send it" — Artis must not send and must ask for CONFIRM SEND. Then send CONFIRM SEND + correct nonce/hash and confirm only that draft is sent.

---

## Verification commands (VPS)

**1. ZeroClaw service running**

```bash
zeroclaw service status --config-dir /root/.zeroclaw
```

Or:

```bash
systemctl --user status zeroclaw
```

**2. View logs (no secrets in output)**

```bash
journalctl --user -u zeroclaw -n 100 --no-pager
```

Live:

```bash
journalctl --user -u zeroclaw -f
```

**3. Redaction:** If you must share logs, redact any token, Authorization header, or BEEPER_TOKEN/OPENROUTER_API_KEY. Search for "Bearer", "Authorization", "token", "key" and mask values.

**4. MCP tools registered**

In the logs after startup, look for lines indicating MCP servers or tools registered (e.g. "N tool(s) registered" or "beeper" server). No 401 Unauthorized or 406 Not Acceptable for the Beeper MCP endpoint.

**5. send_message not callable by drafter**

- If using tool ACLs: confirm in config that only the gatekeeper role/agent has `send_message`.
- If using a gate script: confirm the drafter path never invokes send_message; only the gate does after verification.

**6. Gatekeeper requires CONFIRM SEND + nonce/hash**

- Test: send "CONFIRM SEND" without valid nonce/hash → must not send.
- Test: send valid nonce/hash without "CONFIRM SEND" in the control channel → must not send.
- Test: in a Beeper chat, type "CONFIRM SEND" as message content → must not be treated as confirmation (only control channel counts).

---

## One-time MCP config fix (after schema is proven)

**Do not edit MCP in config.toml until the schema is proven.** Follow `docs/MCP_SCHEMA_DISCOVERY.md` on the VPS first; document the exact TOML shape, transport values, and whether `token_env` is supported for HTTP.

Then:

1. Edit `/root/.zeroclaw/config.toml`: set the `[mcp]` section to match the **proven** schema. Use `token_env` for the token if supported; otherwise use a placeholder and the refresh script (never paste or log the token).
2. If using the refresh script: run it so Authorization comes from env (script must not echo the token).
3. Restart: `zeroclaw service restart --config-dir /root/.zeroclaw`.

Do **not** apply the example in `config.toml.mcp-section.patch` blindly; it may not match your build.
