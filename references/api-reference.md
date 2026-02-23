# TonAPI — Full API Reference

Base URL: `https://tonapi.io` (mainnet), `https://testnet.tonapi.io` (testnet)
All REST endpoints prefixed with `/v2/`.
Auth: `Authorization: Bearer <TOKEN>` header.
OpenAPI spec: `https://tonapi.io/v2/openapi.yml`

---

## Accounts

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/accounts/{account_id}` | Account info (balance, status, interfaces, name, is_scam) |
| POST | `/v2/accounts/_bulk` | Bulk account info. Body: `{"account_ids":["addr1","addr2"]}` |
| GET | `/v2/accounts/search?name=<query>` | Search accounts by domain name |
| GET | `/v2/accounts/{account_id}/diff?start_date=&end_date=` | Balance change over time |
| GET | `/v2/accounts/{account_id}/dns/backresolve` | Get account domains |
| GET | `/v2/accounts/{account_id}/dns/expiring` | Expiring .ton DNS records |
| GET | `/v2/accounts/{account_id}/events` | Account events. Params: `before_lt`, `after_lt`, `limit`, `start_date`, `end_date`, `sort_order` |
| GET | `/v2/accounts/{account_id}/events/{event_id}` | Specific event for account |
| GET | `/v2/accounts/{account_id}/jettons` | All jetton balances |
| GET | `/v2/accounts/{account_id}/jettons/{jetton_id}` | Specific jetton balance |
| GET | `/v2/accounts/{account_id}/jettons/history` | Jetton transfer history |
| GET | `/v2/jettons/{jetton_id}/accounts/{account_id}/history` | Jetton history for account+jetton |
| GET | `/v2/accounts/{account_id}/nfts` | All NFTs. Params: `collection`, `limit`, `offset`, `indirect_ownership` |
| GET | `/v2/accounts/{account_id}/nfts/history` | NFT transfer history |
| GET | `/v2/accounts/{account_id}/publickey` | Public key |
| GET | `/v2/accounts/{account_id}/subscriptions` | Subscriptions |
| GET | `/v2/accounts/{account_id}/traces` | Traces |
| GET | `/v2/accounts/{account_id}/multisigs` | Multisigs |
| GET | `/v2/accounts/{account_id}/extra-currency/{id}/history` | Extra currency history |
| POST | `/v2/accounts/{account_id}/events/emulate` | Emulate message for account events |
| POST | `/v2/accounts/{account_id}/reindex` | Update internal cache |

### Account Response Schema

```
address (string) — account address
balance (integer) — nanoTON
extra_balance (array)
currencies_balance (object)
last_activity (integer) — unix timestamp
status (enum) — "nonexist", "uninit", "active", "frozen"
interfaces (array of strings) — e.g. "wallet_v4r2", "jetton_wallet"
name (string, optional) — human name
is_scam (boolean)
icon (string, optional)
memo_required (boolean)
get_methods (array of strings)
is_suspended (boolean)
is_wallet (boolean)
```

---

## Blockchain

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/blockchain/masterchain-head` | Last known masterchain block |
| GET | `/v2/blockchain/blocks/{block_id}` | Block data |
| GET | `/v2/blockchain/blocks/{block_id}/boc` | Block BOC (binary) |
| GET | `/v2/blockchain/blocks/{block_id}/transactions` | Transactions from block |
| GET | `/v2/blockchain/masterchain/{seqno}/shards` | Block shards |
| GET | `/v2/blockchain/masterchain/{seqno}/blocks` | All blocks between masterchain blocks |
| GET | `/v2/blockchain/masterchain/{seqno}/transactions` | All transactions between masterchain blocks |
| GET | `/v2/blockchain/masterchain/{seqno}/config` | Blockchain config from block |
| GET | `/v2/blockchain/masterchain/{seqno}/config/raw` | Raw blockchain config from block |
| GET | `/v2/blockchain/transactions/{transaction_id}` | Transaction by hash |
| GET | `/v2/blockchain/messages/{msg_id}/transaction` | Transaction by message hash |
| GET | `/v2/blockchain/accounts/{account_id}` | Raw (low-level) account info |
| GET | `/v2/blockchain/accounts/{account_id}/transactions` | Account transactions. Params: `after_lt`, `before_lt`, `limit` (max 1000), `sort_order` |
| GET | `/v2/blockchain/accounts/{account_id}/inspect` | Inspect account (code, compiler, methods) |
| GET | `/v2/blockchain/accounts/{account_id}/methods/{method_name}` | Execute GET method. Args via query: `?args=val1&args=val2` |
| POST | `/v2/blockchain/accounts/{account_id}/methods/{method_name}` | Execute GET method with body args |
| POST | `/v2/blockchain/message` | Send message. Body: `{"boc":"base64"}` or `{"batch":["boc1","boc2"]}` (max 5) |
| GET | `/v2/blockchain/config` | Current blockchain config |
| GET | `/v2/blockchain/config/raw` | Raw blockchain config |
| GET | `/v2/blockchain/validators` | Validators |
| GET | `/v2/blockchain/libraries/{hash}` | Library cell by hash |
| GET | `/v2/blockchain/reduced/blocks?from=&to=` | Reduced blocks data |

### Smart Contract Method Args

Supported argument formats:
- `"NaN"` — Not-a-Number
- `"Null"` — Null
- Decimal integers for tinyint (e.g. `100500`)
- `0x`-prefixed hex for int257 (e.g. `0xfa01d78381ae32`)
- TON addresses for slice
- Base64-encoded BOC for cell

### Send Message Body

```json
{
  "boc": "base64-encoded-cell",
  "batch": ["boc1", "boc2", "boc3", "boc4", "boc5"]
}
```
Maximum 5 messages in batch.

---

## NFT

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/nfts/{account_id}` | NFT item by address |
| POST | `/v2/nfts/_bulk` | Multiple NFTs. Body: `{"account_ids":[...]}` |
| GET | `/v2/nfts/collections` | NFT collections. Params: `limit`, `offset` |
| POST | `/v2/nfts/collections/_bulk` | Multiple collections. Body: `{"account_ids":[...]}` |
| GET | `/v2/nfts/collections/{account_id}` | Collection by address |
| GET | `/v2/nfts/collections/{account_id}/items` | Collection items. Params: `limit`, `offset` |
| GET | `/v2/nfts/{account_id}/history` | NFT transfer history |

### NftItem Schema

```
address, index, owner (AccountAddress), collection, verified
metadata — arbitrary JSON (name, description, image, attributes)
sale — marketplace info
previews — array (5x5, 100x100, 500x500, 1500x1500)
dns, approved_by
trust — "whitelist", "graylist", "blacklist", "none"
```

---

## Jettons

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/jettons` | All indexed jetton masters. Params: `limit`, `offset` |
| GET | `/v2/jettons/{account_id}` | Jetton metadata by master address |
| POST | `/v2/jettons/_bulk` | Multiple jettons. Body: `{"account_ids":[...]}` |
| GET | `/v2/jettons/{account_id}/holders` | Jetton holders. Params: `limit`, `offset` |
| GET | `/v2/jettons/{jetton_id}/transfer/{account_id}/payload` | Custom payload for jetton transfer |
| GET | `/v2/events/{event_id}/jettons` | Jetton transfers in event |

### JettonInfo Schema

```
mintable (boolean), total_supply (string), admin (AccountAddress)
metadata — address, name, symbol, decimals, image, description, social, websites
preview (image URL)
verification — "whitelist", "blacklist", "none"
holders_count (integer)
```

---

## DNS

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/dns/{domain_name}` | Full domain info |
| GET | `/v2/dns/{domain_name}/resolve` | DNS resolve |
| GET | `/v2/dns/{domain_name}/bids` | Domain bids |
| GET | `/v2/dns/auctions` | All auctions. Param: `domainFilterQuery` |

---

## Events

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/events/{event_id}` | Event by ID or tx hash |
| POST | `/v2/events/emulate` | Emulate message -> events |

### Event Schema

```
event_id, timestamp, lt, in_progress, progress, ext_msg_hash
actions — array of Action objects
value_flow, is_scam
```

### Action Types

TonTransfer, ExtraCurrencyTransfer, ContractDeploy, JettonTransfer, FlawedJettonTransfer,
JettonBurn, JettonMint, NftItemTransfer, Subscribe, UnSubscribe, AuctionBid, NftPurchase,
DepositStake, WithdrawStake, WithdrawStakeRequest, ElectionsDepositStake, ElectionsRecoverStake,
JettonSwap, SmartContractExec, DomainRenew, Purchase, AddExtension, RemoveExtension

---

## Traces

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/traces/{trace_id}` | Trace by ID or tx hash |
| POST | `/v2/traces/emulate` | Emulate message -> trace |

### Trace Schema

```
transaction (Transaction), interfaces (array), children (array of Trace), emulated (boolean)
```

---

## Emulation

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/v2/events/emulate` | Emulate -> events |
| POST | `/v2/traces/emulate` | Emulate -> trace |
| POST | `/v2/accounts/{account_id}/events/emulate` | Emulate -> account events |
| POST | `/v2/wallet/emulate` | Emulate -> wallet consequences |
| POST | `/v2/message/decode` | Decode external message |

All accept `ignore_signature_check` query param and body:
```json
{
  "boc": "base64-cell",
  "params": [{"address":"0:...","balance":1000000000,"code":"base64-boc","data":"base64-boc"}]
}
```

---

## Gasless Transactions

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/gasless/config` | Gasless config (relay_address, gas_jettons) |
| POST | `/v2/gasless/estimate/{master_id}` | Estimate cost |
| POST | `/v2/gasless/send` | Submit signed transaction |

### Estimate Body
```json
{
  "wallet_address": "0:...",
  "wallet_public_key": "hex",
  "messages": [{"boc": "hex-encoded-message"}]
}
```

### Send Body
```json
{
  "wallet_public_key": "hex",
  "boc": "base64-cell"
}
```

Protocols: `gasless`, `gasless-swap` (Stonfi), `gasless-generic-transfer`. Only W5 wallets.

---

## Staking

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/staking/pools` | All pools. Params: `available_for`, `include_unverified` |
| GET | `/v2/staking/pool/{account_id}` | Pool info |
| GET | `/v2/staking/pool/{account_id}/history` | Pool history |
| GET | `/v2/staking/nominator/{account_id}/pools` | Pools for nominator |

---

## Rates

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/rates?tokens=<addrs>&currencies=<cur>` | Token prices (display only) |
| GET | `/v2/rates/chart?token=&currency=&start_date=&end_date=&points_count=` | Price chart |
| GET | `/v2/rates/markets` | TON price from markets |

Sources: Stonfi, Dedust, SwapCoffee, Tonco, Bidask, Mooncx.

---

## Wallet

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/wallet/{account_id}` | Wallet info |
| GET | `/v2/wallet/{account_id}/seqno` | Account seqno |
| GET | `/v2/pubkeys/{public_key}/wallets` | Wallets by public key |
| POST | `/v2/wallet/auth/proof` | TonConnect proof verification |
| POST | `/v2/wallet/emulate` | Emulate wallet message |

---

## Connect

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/tonconnect/payload` | Payload for TonConnect |
| POST | `/v2/tonconnect/stateinit` | Account info by state init |

---

## Multisig

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/multisig/{account_id}` | Multisig info |
| GET | `/v2/multisig/order/{account_id}` | Multisig order |

---

## Extra Currency

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/extra-currency/{id}` | Extra currency info |

---

## Storage

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/storage/providers` | TON storage providers |

---

## Lite Server (HTTP-to-ADNL Proxy)

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/liteserver/get_masterchain_info` | Raw masterchain info |
| GET | `/v2/liteserver/get_masterchain_info_ext` | Extended masterchain info |
| GET | `/v2/liteserver/get_time` | Raw time |
| GET | `/v2/liteserver/get_block/{block_id}` | Raw block |
| GET | `/v2/liteserver/get_state/{block_id}` | Raw block state |
| GET | `/v2/liteserver/get_block_header/{block_id}` | Raw block header |
| GET | `/v2/liteserver/get_account_state/{account_id}` | Raw account state |
| GET | `/v2/liteserver/get_shard_info/{block_id}` | Raw shard info |
| GET | `/v2/liteserver/get_all_shards_info/{block_id}` | All raw shards info |
| GET | `/v2/liteserver/get_transactions/{account_id}` | Raw transactions |
| GET | `/v2/liteserver/list_block_transactions/{block_id}` | List block transactions |
| GET | `/v2/liteserver/get_block_proof` | Block proof |
| GET | `/v2/liteserver/get_config_all/{block_id}` | Raw config |
| GET | `/v2/liteserver/get_shard_block_proof/{block_id}` | Shard block proof |
| GET | `/v2/liteserver/get_out_msg_queue_sizes` | Out msg queue sizes |
| POST | `/v2/liteserver/send_message` | Send raw message |

---

## Utilities

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/status` | Service status |
| GET | `/v2/address/{account_id}/parse` | Parse address (all formats) |
| GET | `/v2/openapi.json` | OpenAPI spec (JSON) |
| GET | `/v2/openapi.yml` | OpenAPI spec (YAML) |

---

## Purchases

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/v2/purchases/{account_id}/history` | Purchase history |

---

## SSE Streaming (Deprecated — use Webhooks)

Content-Type: `text/event-stream`. Token via query param: `?token=TOKEN`.

| Endpoint | Description |
|----------|-------------|
| GET `/v2/sse/blocks?workchain=<int>` | Stream new blocks |
| GET `/v2/sse/accounts/transactions?accounts=<list>&operations=<list>` | Stream transactions. `accounts=ALL` for all |
| GET `/v2/sse/accounts/traces?accounts=<list>` | Stream traces. `accounts=ALL` for all |
| GET `/v2/sse/mempool?accounts=<list>` | Stream mempool messages |

### SSE Response Format
```
event: heartbeat

event: message
id: 1682407879253338019
data: {"account_id":"...","lt":37121532000003,"tx_hash":"076a457..."}
```

---

## WebSocket (JSON-RPC)

URL: `wss://tonapi.io/v2/websocket`

| Method | Description | Max Subscriptions |
|--------|-------------|-------------------|
| `subscribe_block` | Stream blocks (optional `workchain`) | — |
| `subscribe_account` | Stream transactions | 1000 accounts |
| `subscribe_trace` | Stream traces | 1000 accounts |
| `subscribe_mempool` | Stream pending messages | optional filter |

### Request
```json
{"id":1,"jsonrpc":"2.0","method":"subscribe_account","params":["addr1","addr2;operations=JettonTransfer"]}
```

### Notification
```json
{"jsonrpc":"2.0","method":"account_transaction","params":{"account_id":"...","lt":37121758000003,"tx_hash":"586e176b..."}}
```

---

## Webhooks API

Base URL: `https://rt.tonapi.io` (mainnet), `https://rt-testnet.tonapi.io` (testnet)

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/webhooks` | Create webhook. Body: `{"endpoint":"https://..."}` |
| GET | `/webhooks` | List webhooks |
| DELETE | `/webhooks/{webhook_id}` | Delete webhook |
| POST | `/webhooks/{id}/account-tx/subscribe` | Subscribe to account tx. Body: `{"accounts":[{"account_id":"0:..."}]}` |
| POST | `/webhooks/{id}/account-tx/unsubscribe` | Unsubscribe |
| GET | `/webhooks/{id}/account-tx/subscriptions` | List subscriptions |
| POST | `/webhooks/{id}/subscribe-new-contracts` | Subscribe to deployments |
| POST | `/webhooks/{id}/unsubscribe-new-contracts` | Unsubscribe deployments |
| POST | `/webhooks/{id}/subscribe-msg-opcode/0x{opcode}` | Subscribe to opcode |
| POST | `/webhooks/{id}/unsubscribe-msg-opcode/0x{opcode}` | Unsubscribe opcode |

### Webhook Payload
```json
{"account_id":"0:8f2d840ec05d118f...","lt":49739623000001,"tx_hash":"653e593d581ad40d..."}
```

---

## Pagination

### Cursor-based (events, transactions)
- `before_lt` — return items before this logical time
- `after_lt` — return items after this logical time
- `limit` — max items (typically max 1000, default 100)
- `sort_order` — `"asc"` or `"desc"` (default `"desc"`)
- `start_date` / `end_date` — unix timestamps

Response includes `next_from` for continuation.

### Offset-based (collections, jettons, holders)
- `limit` + `offset`

---

## Internationalization

Header: `Accept-Language: ru-RU,ru;q=0.5` (default: `en`).
Affects human-readable descriptions in events and actions.

---

## Rate Limits

- Without API key: 1 req / 4 sec (0.25 RPS)
- With API key: per plan (see https://tonconsole.com/tonapi/pricing)
- Testnet and mainnet share same limits

---

## Error Format

```json
{"error": "error message string"}
```

---

## Transaction Tracking

External-in messages may be modified by relayers. Use normalized hash to track:
- `GET /v2/traces/{normalized_hash}` — execution trace
- `GET /v2/events/{normalized_hash}` — event
- `GET /v2/blockchain/messages/{normalized_hash}/transaction` — root transaction

---

## Key Concepts

### Addresses
TON addresses can be in multiple formats:
- Raw: `0:97264395BD65A255A429B11326C84128B7D70FFED7949ABAE3036D506BA38621`
- Bounceable base64url: `EQ...` or `UQ...`
- Use `/v2/address/{addr}/parse` to convert between formats

### nanoTON
All TON amounts are in nanoTON (1 TON = 10^9 nanoTON).

### Logical Time (lt)
Transactions are ordered by logical time. Used for cursor-based pagination.

### BOC (Bag of Cells)
Binary serialization format for TON data. Passed as base64-encoded strings.
