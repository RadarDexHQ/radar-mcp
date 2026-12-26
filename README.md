# radar-mcp

[![Indexed on TensorBlock MCP Index](https://mcp-index.tensorblock.co/v1/servers/github-radardexhq-radar-mcp-99fa9026/badge.svg)](https://www.tensorblock.co/mcp/servers/github-radardexhq-radar-mcp-99fa9026)

Client setup and protocol reference for the Radar MCP server, the read-only tool interface of [Radar](https://radarscreener.xyz), a multi-chain DEX screener covering 62 chains.

| | |
| --- | --- |
| Endpoint | `https://radarscreener.xyz/api/mcp` |
| Discovery | `https://radarscreener.xyz/.well-known/mcp.json` |
| Transport | Streamable HTTP. Requests are JSON-RPC 2.0 sent with `POST`; responses are `application/json`. |
| Protocol versions | `2025-11-25`, `2025-06-18`, `2025-03-26`, `2024-11-05` |
| Authentication | None. No API key. |
| Rate limit | 40 tool calls per minute per IP |
| Sessions | Stateless. No `Mcp-Session-Id` is issued or required. |
| Batches | JSON-RPC arrays of 1 to 10 messages are accepted. |

The server does not open a server-side SSE stream: a `GET` that accepts only `text/event-stream` returns HTTP 405. Send an `MCP-Protocol-Version` header only with one of the versions listed above; any other value returns HTTP 400.

Methods: `initialize`, `ping`, `tools/list`, `tools/call`. Notifications are acknowledged with HTTP 202.

## Tools

All four tools carry `readOnlyHint: true`, `destructiveHint: false` and `idempotentHint: true`. Each result is returned as a JSON document serialized into `result.content[0].text`. Checks that could not be read are reported as unknown, not estimated.

### `scan_token`

Radar safety scan of one token: rug-risk score (0 low to 100 high), contract and holder checks, liquidity, market cap and a verdict.

| Parameter | Type | Required | Notes |
| --- | --- | --- | --- |
| `chain` | string | yes | One of the 62 chain ids listed below. |
| `ca` | string | yes | Token contract address, or mint address on Solana. Length 6 to 220. |

`additionalProperties: false`.

### `deployer_forensics`

Who launched a token: deployer wallet, its other launches and how they ended, and a 1-2 hop funding trail (exchange, fresh wallet or another launcher). Solana and EVM chains.

| Parameter | Type | Required | Notes |
| --- | --- | --- | --- |
| `chain` | string | yes | One of the 62 chain ids listed below. |
| `ca` | string | yes | Token contract address, or mint address on Solana. Length 6 to 220. |

`additionalProperties: false`.

### `check_same_ticker`

Every token Radar finds under one ticker across all chains, with the earliest one that still trades marked as OG.

| Parameter | Type | Required | Notes |
| --- | --- | --- | --- |
| `symbol` | string | yes | Ticker, with or without `$`. Length 1 to 32. |

`additionalProperties: false`.

### `get_feed`

Radar's filtered market feed: trending, new launches, gainers, bonding-curve or graduated tokens, for one chain or all 62.

| Parameter | Type | Required | Default | Notes |
| --- | --- | --- | --- | --- |
| `chain` | string | no | `all` | `all` or one of the 62 chain ids. |
| `tab` | string | no | `trending` | `trending`, `new`, `gainers`, `curve`, `graduated`. |
| `limit` | integer | no | `20` | 1 to 50. |

`additionalProperties: false`.

### Chain ids

```text
solana, robinhood, bsc, ethereum, base, ink, pulsechain, polygon, elysium, ton, arc, xrpl, avalanche, starknet, arbitrum, near, tron, hyperevm, sui, hyperliquid, cronos, monad, worldchain, hedera, sonic, multiversx, opbnb, optimism, linea, cardano, algorand, plasma, seiv2, berachain, mantle, stable, aptos, celo, zksync, megaeth, abstract, stacks, unichain, soneium, kava, icp, injective, katana, flowevm, beam, fantom, fuse, scroll, apechain, merlinchain, manta, conflux, metis, telos, movement, polkadot, blast
```

## Client configuration

### Cursor

`~/.cursor/mcp.json`:

```json
{
  "mcpServers": {
    "radar": {
      "url": "https://radarscreener.xyz/api/mcp"
    }
  }
}
```

### Claude Desktop

`claude_desktop_config.json`. Claude Desktop connects to local stdio servers, so the remote endpoint is bridged through `mcp-remote`:

```json
{
  "mcpServers": {
    "radar": {
      "command": "npx",
      "args": ["-y", "mcp-remote", "https://radarscreener.xyz/api/mcp"]
    }
  }
}
```

### Claude Code

```bash
claude mcp add --transport http radar https://radarscreener.xyz/api/mcp
```

## JSON-RPC over curl

List tools:

```bash
curl -s https://radarscreener.xyz/api/mcp \
  -H 'content-type: application/json' \
  -H 'accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}'
```

Scan a token:

```bash
curl -s https://radarscreener.xyz/api/mcp \
  -H 'content-type: application/json' \
  -H 'accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"scan_token","arguments":{"chain":"solana","ca":"8TiMkgvsrat9tM2esko8zVTt99LZLpefUM4SnZaziXaQ"}}}'
```

Deployer forensics:

```bash
curl -s https://radarscreener.xyz/api/mcp \
  -H 'content-type: application/json' \
  -H 'accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"deployer_forensics","arguments":{"chain":"solana","ca":"8TiMkgvsrat9tM2esko8zVTt99LZLpefUM4SnZaziXaQ"}}}'
```

Same-ticker check:

```bash
curl -s https://radarscreener.xyz/api/mcp \
  -H 'content-type: application/json' \
  -H 'accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"check_same_ticker","arguments":{"symbol":"QI"}}}'
```

Market feed:

```bash
curl -s https://radarscreener.xyz/api/mcp \
  -H 'content-type: application/json' \
  -H 'accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"get_feed","arguments":{"chain":"solana","tab":"trending","limit":5}}}'
```

[`examples/curl-examples.sh`](examples/curl-examples.sh) runs `initialize`, `tools/list` and all four tool calls, and exits non-zero if any response is not HTTP 200 or carries a JSON-RPC error.

## x402 pay-per-scan

`GET https://radarscreener.xyz/api/x402/scan?chain=<chain>&ca=<address>`

1. A request without a payment header returns HTTP 402. The body and the `payment-required` / `x-payment-required` headers (base64 JSON) carry the offer: `exact` scheme, USDC on Solana, amount `5000` base units ($0.005), the receiving address and a `maxTimeoutSeconds` of 60.
2. The client signs the USDC transfer and repeats the request with the signed payload in `payment-signature` (or `x-payment`).
3. The facilitator verifies the payload, the scan and deployer forensics are computed, and the transfer is settled. A successful response is HTTP 200 with both results and a `payment-response` header.

Radar holds no signing key for the payer and never moves funds itself. A paid call returns the full scan and deployer forensics together.

Inspect the offer:

```bash
curl -i 'https://radarscreener.xyz/api/x402/scan?chain=solana&ca=8TiMkgvsrat9tM2esko8zVTt99LZLpefUM4SnZaziXaQ'
```

Free preview, 10 short scans per day per IP, requested with `X-Radar-Preview: 1`:

```bash
curl -H 'X-Radar-Preview: 1' \
  'https://radarscreener.xyz/api/x402/scan?chain=solana&ca=8TiMkgvsrat9tM2esko8zVTt99LZLpefUM4SnZaziXaQ'
```

`GET https://radarscreener.xyz/api/x402/scan?status=1` reports whether paid settlement is open. On 25 December 2026 it reported `settlement: not-open`, so paid settlement was not yet accepting payments; the free preview and the MCP server were unaffected. The MCP server is free and does not use x402.

## Security notice

**Radar has no token, no contract address, and no on-site trading.** Any token presented as Radar is not official.

Radar's tools only read public data. They cannot trade, sign or touch a wallet. Automated checks can miss risks. Not financial advice.

## Links

- Website: [radarscreener.xyz](https://radarscreener.xyz)
- AI agents & API: [radarscreener.xyz/agents](https://radarscreener.xyz/agents)
- X: [@RadarDexHQ](https://x.com/RadarDexHQ)
- Telegram: [t.me/Radardexhq](https://t.me/Radardexhq)

## License

[MIT](LICENSE)
