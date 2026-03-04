# Task 4 — 3-Step Pipeline and Hard Send Gate

**Goal:** Reader/Indexer and Drafter can read and draft only. Only the Gatekeeper can call `send_message`, and only after explicit CONFIRM SEND + nonce/hash from Jacien in the control channel.

---

## Pipeline

### 1) Reader/Indexer (LLM allowed)

- **Allowed tools:** read-only Beeper MCP tools only: `search_chats`, `get_chat`, `list_messages`, `search_messages`, `get_accounts` (and any other read-only tools; do not expose `send_message` to this role).
- **Output:** Structured summaries, intent extraction, chat/message context. No sending.

### 2) Drafter (LLM allowed)

- **Allowed tools:** same read-only tools as above. Must **never** have permission to call `send_message`.
- **Output:** Draft object only, e.g.:
  - `chatID`
  - `draftText`
  - `draftHash` = hash(draftText + chatID + nonce)
  - `nonce` = random or time-based; must be included in the hash.
- The string "CONFIRM SEND" appearing **inside** chat content (e.g. quoted in a message) must **not** trigger a send. Confirmations are accepted only from Jacien’s explicit action in the **control channel** (e.g. Telegram or the designated approval channel).

### 3) Gatekeeper (tool-only, approval-gated)

- **Only** component allowed to call Beeper `send_message`.
- **Requires** from Jacien:
  - Exact phrase: **CONFIRM SEND**
  - Plus the **nonce** and **draftHash** for the pending draft.
- **Verification:** Gatekeeper checks nonce/hash match the current pending draft, chatID matches, and draft has not expired (TTL).
- Only then does it call Beeper `send_message`.

**Default:** DRAFT ONLY. Sending is a separate, deliberate step that Jacien triggers.

---

## Implementation options

### A) If ZeroClaw supports per-agent/subagent/team tool ACLs

- Configure so only the gatekeeper agent/role can access `send_message`.
- Reader and Drafter agents get only read-only Beeper tools.

### B) If ZeroClaw does not enforce per-agent tool ACLs

- **Runtime gate:** Wrap or override the `send_message` call:
  - A local gate script or sidecar receives every send request.
  - It rejects unless:
    - Request includes the confirmation token (CONFIRM SEND + nonce + draftHash), and
    - Nonce/hash match the current pending draft and draft has not expired.
  - Only then does the gate call Beeper’s `send_message` (e.g. via MCP or HTTP).
- Drafter output is stored in a small pending-draft store (file or DB) with TTL; Gatekeeper reads from it and clears after send or expiry.

### C) Control channel

- Jacien sends CONFIRM SEND + nonce + draftHash in the **designated channel** (e.g. Telegram). The gatekeeper listens only there and ignores "CONFIRM SEND" (or similar) in other contexts (e.g. inside Beeper chat content) to prevent injection/replay.

---

## Security

- No model-authorized sends; no "yes"/"send it" as trigger. Only CONFIRM SEND + matching nonce/hash in the control channel.
- Prompt-only rules are not sufficient; enforce at tool/runtime level so the drafter cannot invoke send_message directly.
