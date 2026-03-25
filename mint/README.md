# StackMint

**StackMint** is a Bitcoin-secured NFT minting dapp built on the Stacks blockchain.
It lets users mint unique NFTs anchored to Bitcoin's security, using STX as the
payment currency — no bridges, no wrapped tokens.

---

## Features

-  SIP-009 compliant NFT standard
-  Single and batch minting (up to 5 per transaction)
-  Per-wallet mint limit enforcement
-  Configurable mint price in STX
-  On-chain treasury collection
-  Admin controls: pause, base URI update, per-token URI override
-  Frontend utility read functions for easy dapp integration

---

## Contract Overview

| Property        | Value               |
|-----------------|---------------------|
| Token Name      | StackMint           |
| Standard        | SIP-009             |
| Max Supply      | 1,000 NFTs          |
| Mint Price      | 5 STX               |
| Max Per Wallet  | 5 NFTs              |
| Language        | Clarity             |
| Network         | Stacks (Bitcoin L2) |

---

## Project Structure
```
stackmint/
├── contracts/
│   └── stackmint.clar       # Main NFT smart contract
├── tests/
│   └── stackmint_test.ts    # Clarinet test suite
├── settings/
│   └── Devnet.toml          # Clarinet devnet config
├── Clarinet.toml            # Project config
└── README.md
```

---

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) — Clarity dev environment
- [Node.js](https://nodejs.org/) v18+
- [Hiro Wallet](https://wallet.hiro.so/) — for testnet/mainnet interaction

### Installation
```bash
# Install Clarinet (macOS/Linux)
brew install clarinet


# Check contract syntax
clarinet check
```

### Run Tests
```bash
clarinet test
```

### Launch Local Devnet
```bash
clarinet devnet start
```

---

## Public Functions

| Function | Description |
|---|---|
| `mint(recipient)` | Mints a single NFT |
| `batch-mint(amount, recipient)` | Mints up to 5 NFTs at once |
| `transfer(token-id, sender, recipient)` | Transfers an NFT |
| `set-paused(paused)` | Owner — pause/unpause minting |
| `set-base-uri(new-uri)` | Owner — update base metadata URI |
| `set-token-uri(token-id, uri)` | Owner — override a specific token URI |
| `set-treasury(new-treasury)` | Owner — update treasury address |

## Read-Only Functions

| Function | Description |
|---|---|
| `get-last-token-id` | Last minted token ID |
| `get-total-minted` | Total NFTs minted |
| `get-remaining-supply` | NFTs still available |
| `get-owner(token-id)` | Owner of a token |
| `get-token-uri(token-id)` | Metadata URI for a token |
| `get-mint-price` | Current price in microSTX |
| `get-wallet-minted(wallet)` | How many a wallet has minted |
| `can-wallet-mint(wallet)` | Eligibility check |
| `get-is-paused` | Whether contract is paused |

---

## Error Codes

| Code | Constant | Description |
|---|---|---|
| u100 | ERR-NOT-OWNER | Caller is not the contract owner |
| u101 | ERR-TOKEN-NOT-FOUND | Token ID does not exist |
| u102 | ERR-NOT-TOKEN-OWNER | Caller doesn't own the token |
| u103 | ERR-MINT-LIMIT-REACHED | Supply or wallet cap hit |
| u104 | ERR-INSUFFICIENT-FUNDS | Not enough STX |
| u105 | ERR-ALREADY-MINTED | Token already minted |
| u106 | ERR-CONTRACT-PAUSED | Contract is paused |
| u107 | ERR-INVALID-RECIPIENT | Sender and recipient are the same |

---

## Deployment
```bash
# Testnet
clarinet deployments apply --testnet

# Mainnet
clarinet deployments apply --mainnet
```

---

## Metadata Format
```json
{
  "name": "StackMint #1",
  "description": "A StackMint NFT secured by Bitcoin.",
  "image": "ipfs://QmYourImageCID/1.png",
  "attributes": [
    { "trait_type": "Background", "value": "Midnight Blue" },
    { "trait_type": "Rarity", "value": "Rare" }
  ]
}
```

---

## Roadmap

- [ ] SIP-009 contract with mint + transfer
- [ ] Batch minting
- [ ] Per-wallet limits
- [ ] Frontend dapp with Hiro Wallet connect
- [ ] Allowlist minting phase
- [ ] Reveal mechanism
- [ ] Royalty support
- [ ] Mainnet launch