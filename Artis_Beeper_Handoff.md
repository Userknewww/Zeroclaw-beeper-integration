# Current State — Artis + Beeper Integration Handoff
*Last updated: 2026-03-04*

---

## What Has Been Built

Jacien has a fully deployed AI agent named Artis running 24/7 on a Hostinger VPS (root@srv1303862). Artis runs on ZeroClaw, a Rust-based agent runtime.

**Core infrastructure:**

- ZeroClaw installed at /usr/local/bin/zeroclaw, built from source at /root/apps/zeroclaw
- All config lives at /root/.zeroclaw/config.toml
- Identity files at /root/.zeroclaw/workspace/SOUL.md and /root/.zeroclaw/workspace/CONTEXT.md
- Artis workspace for reading and writing files: /root/Zshare
- Service runs as systemd user service: /root/.config/systemd/user/zeroclaw.service
- Provider: OpenRouter, model: anthropic/claude-sonnet-4.6
- OPENROUTER_API_KEY stored permanently in /root/.bashrc and /root/.profile
- Telegram channel fully confirmed working at @Im_his_BOT (Telegram user ID 7406325634 in allowed_users)
- Web search enabled via DuckDuckGo, web fetch enabled, allowed_roots includes /root/Zshare

---

## Beeper Integration — Current Status: CONNECTED, GUARDRAILS ACTIVE

### What Was Done This Session

**1. Beeper Desktop API confirmed running**
Beeper Settings → Developers shows green dot: "Running with MCP on port 23373". Start on launch is enabled. Token named Artis was created with Sensitive actions ON and Never expires.

**2. Remote Access enabled**
Remote Access toggle was turned on in Beeper Settings → Developers → Beeper Desktop API → Advanced settings. This binds the API to all network interfaces including the Tailscale IP, not just localhost.

**3. VPS → Mac connection confirmed over Tailscale**
Mac Tailscale IP: 100.75.181.107. The following curl from the VPS returned all 8 connected Beeper accounts successfully:

```
curl http://100.75.181.107:23373/v1/accounts -H "Authorization: Bearer ARTIS_TOKEN"
```

**4. Beeper environment variables stored on VPS**
Added permanently to /root/.bashrc:

```
BEEPER_API_URL=http://100.75.181.107:23373
BEEPER_TOKEN=242d32a9-9454-4116-9020-98eb56fb3e16
```

Also injected into the systemd service via drop-in file at:
/root/.config/systemd/user/zeroclaw.service.d/beeper.conf

**5. SOUL.md updated with Beeper access context**
Artis knows all 8 connected account IDs, their networks, and the API endpoints. The following accounts are accessible:

- hungryserv — Beeper Matrix
- facebookgo — Facebook/Messenger
- local-gvoice_ba_alUburhxyt8_KO_8Jzn7nGkLwvQ — Google Voice +1 445-544-5550
- local-gvoice_ba_xgW04EF6pfWKE1ThecYTKSrGNns — Google Voice +1 215-305-7003
- local-instagram_ba_gsVQNc_tUa7lqaQvzBTFgE4Nqms — Instagram
- local-signal_ba_muR_K8uBAseM5WJw458qtFNPelo — Signal
- local-telegram_ba_kexb5wp62yJyalPPt_n5FDdTHwA — Telegram
- whatsapp — WhatsApp

**6. Send lockdown protocol added to SOUL.md**
Jacien made the decision to enforce strict send guardrails due to reputational risk across all 8 networks. The following rules are now written into SOUL.md and active:

- Artis can read, search, summarize, and draft without permission
- Artis CANNOT send, reply, or forward without receiving the exact phrase: CONFIRM SEND
- The following phrases do NOT authorize a send: "yes", "send it", "go ahead", "do it", "approved", "ok", "looks good", or any variation
- If Jacien uses any of those phrases, Artis must respond: "Reply with CONFIRM SEND to authorize this message." and wait
- Before every send after receiving CONFIRM SEND, Artis must state the network, recipient, and exact message text before executing

---

## What Still Needs to Happen

**Next step: End-to-end test**

Send a message from Beeper to Artis and confirm he responds. Then test the send lockdown by telling Artis to draft and send a message using an unauthorized phrase — confirm he holds and asks for CONFIRM SEND.

**After that: Chat ID mapping**

Pull the list of chat IDs from the /v1/chats endpoint so Artis knows how to reference specific contacts and threads when Jacien asks him to look something up. This is done by running:

```
curl http://100.75.181.107:23373/v1/chats -H "Authorization: Bearer ARTIS_TOKEN"
```

**After that: Contact triage workflow**

Artis was assigned to draft a contact triage workflow (rules for handling unknown numbers vs known clients vs personal contacts) and save it to /root/Zshare as contact_triage_workflow.txt. Confirm this file exists and review it.

---

## Critical Rules for Working with Jacien

- Jacien has ADHD — front-load the most important information, never bury the lead
- All terminal commands must be in code blocks and copy-paste ready — no manual typing
- Never put notes or explanations inside code blocks — only the exact command
- All multi-step procedures must follow strict runbook format: numbered steps, each fully self-contained
- Never run zeroclaw onboard without --channels-only flag — it resets config.toml and loses all custom settings
- The Artis Bearer token must never be pasted in chat — refer to it as ARTIS_TOKEN and tell Jacien to substitute it
- Always confirm which machine (Mac = jacien account, VPS = root) before giving terminal commands

---

## Key File Paths

| Item | Path |
|---|---|
| ZeroClaw binary | /usr/local/bin/zeroclaw |
| Config | /root/.zeroclaw/config.toml |
| SOUL.md | /root/.zeroclaw/workspace/SOUL.md |
| CONTEXT.md | /root/.zeroclaw/workspace/CONTEXT.md |
| Zshare | /root/Zshare |
| Service file | /root/.config/systemd/user/zeroclaw.service |
| Beeper env drop-in | /root/.config/systemd/user/zeroclaw.service.d/beeper.conf |

## Key Commands

| Action | Command |
|---|---|
| Check service status | zeroclaw service status --config-dir /root/.zeroclaw |
| Restart service | zeroclaw service restart --config-dir /root/.zeroclaw |
| Live logs | journalctl --user -u zeroclaw -f |
| Test Artis CLI | zeroclaw agent -m "your message" --config-dir /root/.zeroclaw |
| Test Beeper API from VPS | curl http://100.75.181.107:23373/v1/accounts -H "Authorization: Bearer ARTIS_TOKEN" |
| List Beeper chats | curl http://100.75.181.107:23373/v1/chats -H "Authorization: Bearer ARTIS_TOKEN" |
