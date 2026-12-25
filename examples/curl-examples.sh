#!/usr/bin/env bash
# Read-only JSON-RPC 2.0 calls against the Radar MCP server.
# Usage: ./examples/curl-examples.sh
set -euo pipefail

URL="https://radarscreener.xyz/api/mcp"
QI="8TiMkgvsrat9tM2esko8zVTt99LZLpefUM4SnZaziXaQ"
fail=0

call() {
  local label="$1" payload="$2" body code
  body="$(mktemp)"
  code="$(curl -sS -o "$body" -w '%{http_code}' -X POST "$URL" \
    -H 'content-type: application/json' \
    -H 'accept: application/json, text/event-stream' \
    -d "$payload")"
  if [ "$code" != "200" ]; then
    echo "FAIL  $label  HTTP $code"
    fail=1
  elif grep -q '"error"' "$body" && ! grep -q '"result"' "$body"; then
    echo "FAIL  $label  JSON-RPC error"
    fail=1
  elif grep -q '"isError":true' "$body"; then
    echo "FAIL  $label  tool returned isError"
    fail=1
  else
    echo "OK    $label  HTTP $code  $(wc -c < "$body") bytes"
  fi
  rm -f "$body"
}

echo "GET discovery document"
code="$(curl -sS -o /dev/null -w '%{http_code}' https://radarscreener.xyz/.well-known/mcp.json)"
if [ "$code" = "200" ]; then echo "OK    well-known  HTTP $code"; else echo "FAIL  well-known  HTTP $code"; fail=1; fi

call "initialize" '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"radar-mcp-examples","version":"1.0.0"}}}'
call "tools/list" '{"jsonrpc":"2.0","id":2,"method":"tools/list"}'
call "scan_token" "{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"tools/call\",\"params\":{\"name\":\"scan_token\",\"arguments\":{\"chain\":\"solana\",\"ca\":\"$QI\"}}}"
call "deployer_forensics" "{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"tools/call\",\"params\":{\"name\":\"deployer_forensics\",\"arguments\":{\"chain\":\"solana\",\"ca\":\"$QI\"}}}"
call "check_same_ticker" '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"check_same_ticker","arguments":{"symbol":"QI"}}}'
call "get_feed" '{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"get_feed","arguments":{"chain":"solana","tab":"trending","limit":5}}}'

exit "$fail"
