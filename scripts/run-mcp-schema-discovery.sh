#!/usr/bin/env bash
# Run on VPS only. Performs MCP schema discovery; output is safe to paste (no env files, no tokens).
# Usage: scp this file to VPS, then: bash run-mcp-schema-discovery.sh
set -euo pipefail

REDACT='***REDACTED***'
REPO="${1:-/root/apps/zeroclaw}"

echo "=== 1. zeroclaw --help ==="
zeroclaw --help 2>&1 || true

echo ""
echo "=== 2. zeroclaw config --help ==="
zeroclaw config --help 2>&1 || true

echo ""
echo "=== 3. zeroclaw doctor --help ==="
zeroclaw doctor --help 2>&1 || true

echo ""
echo "=== 4. zeroclaw version ==="
zeroclaw --version 2>&1 || true

# Do NOT dump config (may contain tokens). Only help/validate.
echo ""
echo "=== 5. zeroclaw config validate (exit code only; no config dump) ==="
zeroclaw config validate --config-dir /root/.zeroclaw 2>&1 || true

if [[ ! -d "$REPO" ]]; then
  echo ""
  echo "=== REPO NOT FOUND: $REPO (skip greps) ==="
  exit 0
fi

echo ""
echo "=== 6. grep MCP/mcp/Mcp in .rs ==="
grep -r -n -E 'mcp|Mcp|MCP' "$REPO" --include='*.rs' 2>/dev/null | head -200 || true

echo ""
echo "=== 7. grep servers/transport (stdio|http|sse) ==="
grep -r -n -E 'servers.*transport|transport.*stdio|transport.*http|transport.*sse' "$REPO" --include='*.rs' 2>/dev/null | head -100 || true

echo ""
echo "=== 8. grep token_env|headers|Authorization|Accept ==="
grep -r -n -E 'token_env|headers|Authorization|Accept.*event-stream' "$REPO" --include='*.rs' 2>/dev/null | head -100 || true

echo ""
echo "=== 9. grep requires non-empty command ==="
grep -r -n 'requires non-empty command\|transport.*stdio\|command.*empty' "$REPO" --include='*.rs' 2>/dev/null || true

echo ""
echo "=== 10. files containing mcp or servers ==="
grep -r -l 'mcp\|servers' "$REPO" --include='*.rs' 2>/dev/null || true

echo ""
echo "=== DONE. Review output: if any line contains a token or Bearer value, redact before sharing. ==="
