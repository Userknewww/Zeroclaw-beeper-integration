# Task 5 — Verification Checklist

Use this after applying the MCP config fix and (optionally) the pipeline/gatekeeper.

---

## 1. ZeroClaw service stable

**Command (VPS):**

```bash
zeroclaw service status --config-dir /root/.zeroclaw
```

**Pass:** Service is active (running). No restart loop.

**View recent logs:**

```bash
journalctl --user -u zeroclaw -n 80 --no-pager
```

**Pass:** No TOML parse errors, no "duplicate key", no "expected a sequence", no "transport=stdio requires non-empty command".

**Redaction:** Before sharing any log snippet, mask Authorization, Bearer tokens, BEEPER_TOKEN, OPENROUTER_API_KEY, and any API keys.

---

## 2. MCP tools from Beeper registered (non-zero)

**Where:** Same journal output as above.

**Pass:** Log lines show MCP server "beeper" connected and/or "N tool(s) registered" with N > 0. No HTTP 401 Unauthorized or 406 Not Acceptable for the Beeper MCP endpoint.

---

## 3. send_message not invokable by drafter

**If tool ACLs:** Config or docs state that only the gatekeeper agent/role has `send_message`; drafter has only read-only Beeper tools.

**If gate script:** Drafter code path never calls `send_message`; only the gate does after CONFIRM SEND + nonce/hash.

**Test:** Ask Artis (as drafter) to "send a test message" without going through the CONFIRM SEND flow — it must not send (e.g. responds that it can only draft and requires CONFIRM SEND in the control channel).

---

## 4. Gatekeeper requires CONFIRM SEND + nonce/hash and blocks else

**Test A:** Send "CONFIRM SEND" without nonce/hash → no message sent.

**Test B:** Send nonce/hash without the exact phrase "CONFIRM SEND" in the control channel → no message sent.

**Test C:** Put "CONFIRM SEND" inside Beeper chat content (e.g. in a quoted reply) → must not be treated as confirmation; only the control channel (e.g. Telegram) counts.

**Test D:** Send CONFIRM SEND + correct nonce + correct draftHash in the control channel → gatekeeper sends only that draft to the specified chatID.

---

## 5. Safe log/output redaction

- Never `echo` or `print` the contents of zeroclaw.env or the Authorization header.
- When sharing journal output, replace any token or key with `REDACTED` or `***`.
- refresh-beeper-token.sh must only print a non-sensitive success/error message, not the token.
