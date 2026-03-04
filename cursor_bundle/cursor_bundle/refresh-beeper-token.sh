#!/usr/bin/env bash
set -euo pipefail
python3 - <<'PY'
import re, pathlib

env_path = pathlib.Path("/root/.config/systemd/user/zeroclaw.env")
cfg_path = pathlib.Path("/root/.zeroclaw/config.toml")

env = env_path.read_text()
m = re.search(r'(?m)^\s*BEEPER_TOKEN\s*=\s*(.+?)\s*$', env)
if not m:
    raise SystemExit("ERROR: BEEPER_TOKEN not found in zeroclaw.env")

token = m.group(1).strip().strip('"').strip("'")
if not token:
    raise SystemExit("ERROR: BEEPER_TOKEN empty")

s = cfg_path.read_text()
mcp = re.search(r'(?ms)^\[mcp\]\n.*?(?=^\[|\Z)', s)
if not mcp:
    raise SystemExit("ERROR: missing [mcp] section")

block = s[mcp.start():mcp.end()]

def repl(match):
    return match.group(1) + token + match.group(2)

block2, n = re.subn(r'(?i)(Authorization\s*=\s*"Bearer\s+)[^"]*(")', repl, block)
if n == 0:
    raise SystemExit('ERROR: could not find Authorization = "Bearer ..." inside [mcp] block')

s2 = s[:mcp.start()] + block2 + s[mcp.end():]
cfg_path.write_text(s2)
print("OK: refreshed Beeper MCP Authorization header")
PY
