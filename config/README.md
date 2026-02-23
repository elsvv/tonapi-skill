# TonAPI Token Setup

## Getting a Token

1. Go to [TonConsole](https://tonconsole.com/)
2. Sign in or create an account
3. Navigate to **TonAPI** section
4. Create a new project or select existing
5. Copy your API key

## Configuration

Copy the example config and paste your token:

```bash
cp config/.env.example config/.env
```

Edit `config/.env`:
```
TONAPI_TOKEN=AGZVOXZ3SLHOAA4TRVL4DWQ5DUZK25MSEIGXAFHZ43TMPGXQ6NZZXEWROYSJHCONGSFITLI
```

## Network

By default, all requests go to **mainnet** (`https://tonapi.io`).

To use **testnet**, either:
- Set `TONAPI_NETWORK=testnet` in `config/.env`
- Pass `--testnet` flag to any script

## Rate Limits

- **Without API key**: 1 request per 4 seconds (0.25 RPS)
- **With API key**: depends on your plan (see [pricing](https://tonconsole.com/tonapi/pricing))
- Testnet and mainnet share the same rate limits

## Verify

```bash
bash scripts/check_connection.sh
```
