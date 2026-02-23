# TonAPI Skill Design

## Overview

Claude Code skill for working with TonAPI — a REST API providing high-level access to the TON blockchain. Full coverage of ~116 endpoints across 19+ categories.

## Architecture

**Pattern**: Bash scripts per API category (matching Yandex Metrica skill pattern)

### Directory Structure

```
tonapi-skill/
├── .gitignore
├── README.md
├── SKILL.md
├── config/
│   ├── .env.example
│   └── README.md
├── cache/
│   └── .gitkeep
├── references/
│   └── api-reference.md
└── scripts/
    ├── common.sh
    ├── check_connection.sh
    ├── accounts.sh
    ├── blockchain.sh
    ├── jettons.sh
    ├── nft.sh
    ├── dns.sh
    ├── events.sh
    ├── traces.sh
    ├── staking.sh
    ├── rates.sh
    ├── wallet.sh
    ├── gasless.sh
    ├── multisig.sh
    ├── liteserver.sh
    ├── streaming.sh
    ├── webhooks.sh
    └── utilities.sh
```

### Network Support

- Mainnet (default): `https://tonapi.io`
- Testnet: `https://testnet.tonapi.io`
- Switching via `--testnet` flag or `TONAPI_NETWORK=testnet` in config

### Authentication

- Bearer token in Authorization header
- Token from https://tonconsole.com/
- Stored in `config/.env` as `TONAPI_TOKEN`

### Dependencies

- `curl` (required)
- `jq` (optional, graceful degradation)
- `python3` (for URL encoding)

### Key Design Decisions

1. One script per API category — 18 scripts total
2. All scripts share common.sh for HTTP helpers
3. Mainnet by default, testnet via flag
4. No heavy dependencies (no Node.js, no Python packages)
5. Full coverage of all ~116 TonAPI endpoints
6. Webhooks use separate base URL (rt.tonapi.io)
