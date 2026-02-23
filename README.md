# TonAPI Skill for AI Coding Agents

A plug-and-play skill that gives AI coding agents full access to the TON blockchain via [TonAPI](https://tonapi.io). Built for the Claude Code skill format, compatible with any agent system that can run shell commands.

- [TonAPI Documentation](https://docs.tonconsole.com)
- [TON Console Dashboard](https://tonconsole.com/dashboard) — manage API keys and account

## Features

- Full coverage of ~116 TonAPI endpoints across 19+ categories
- Accounts, blockchain, jettons, NFTs, DNS, events, traces, staking, rates
- Gasless transactions, multisig, webhooks, SSE streaming
- Lite Server proxy, emulation, TonConnect
- Mainnet and testnet support
- Pure bash — only requires `curl` (and optionally `jq` for pretty output)

## Installation

Install via Claude Code:
```bash
claude skill install elsvv/tonapi-skill
```

Or with npx:
```bash
npx skills add elsvv/tonapi-skill
```

Then configure your API key:
1. Get a token at [tonconsole.com](https://tonconsole.com/dashboard)
2. Copy config template:
   ```bash
   cp config/.env.example config/.env
   # Edit config/.env with your token
   ```
3. Verify:
   ```bash
   bash scripts/check_connection.sh
   ```

## Usage

All scripts follow the pattern:
```bash
bash scripts/<category>.sh --action <action> [--param value] [--testnet]
```

### Examples

```bash
# Account balance and info
bash scripts/accounts.sh --action get --account UQDNzlh0XSZdb5_Qrlx5QjyZHVAO74v5oMeVVrtF_5Vt1rIt

# TON price in USD
bash scripts/rates.sh --action get --tokens ton --currencies usd

# Jetton holders
bash scripts/jettons.sh --action holders --jetton EQCxE6mUtQJKFnGfaROTKOt1lZbDiiX1kCixRv7Nw2Id_sDs

# DNS resolve
bash scripts/dns.sh --action resolve --domain wallet.ton

# Stream transactions (SSE)
bash scripts/streaming.sh --action transactions --accounts ALL
```

## Network

- **Mainnet** (default): `https://tonapi.io`
- **Testnet**: pass `--testnet` flag or set `TONAPI_NETWORK=testnet` in config

## Dependencies

- `curl` (required)
- `jq` (optional — pretty JSON output)

## Structure

```
├── SKILL.md              # Skill definition for Claude Code
├── config/
│   ├── .env.example      # Token template
│   └── README.md         # Setup instructions
├── references/
│   └── api-reference.md  # Full API reference (~116 endpoints)
└── scripts/
    ├── common.sh         # Shared HTTP helpers
    ├── check_connection.sh
    ├── accounts.sh       # Accounts (19 endpoints)
    ├── blockchain.sh     # Blockchain (20 endpoints)
    ├── jettons.sh        # Jettons (6 endpoints)
    ├── nft.sh            # NFT (7 endpoints)
    ├── dns.sh            # DNS (4 endpoints)
    ├── events.sh         # Events (5 endpoints)
    ├── traces.sh         # Traces (2 endpoints)
    ├── staking.sh        # Staking (4 endpoints)
    ├── rates.sh          # Rates (3 endpoints)
    ├── wallet.sh         # Wallet (5 endpoints)
    ├── gasless.sh        # Gasless (3 endpoints)
    ├── multisig.sh       # Multisig (2 endpoints)
    ├── liteserver.sh     # Lite Server (16 endpoints)
    ├── streaming.sh      # SSE Streaming (4 endpoints)
    ├── webhooks.sh       # Webhooks (10 endpoints)
    └── utilities.sh      # Utilities (4 endpoints)
```
