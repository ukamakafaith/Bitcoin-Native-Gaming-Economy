# Bitcoin-Native Gaming Economy Smart Contract

A comprehensive Clarity smart contract that implements a complete gaming economy on the Bitcoin blockchain via Stacks, featuring player progression, in-game assets, marketplace functionality, and reward systems.

## Overview

This contract enables developers to build Bitcoin-native games with a fully on-chain economy including NFT-style assets, token rewards, player leveling, achievements, and a decentralized marketplace.

## Features

### 1. Player Management System
- **Player Registration**: New players start with 100 tokens
- **XP & Leveling**: Earn experience points (1000 XP = 1 level)
- **Stats Tracking**: Monitor games played, tokens earned, and progression
- **Game Completion Rewards**: Earn XP and tokens for completing games

### 2. In-Game Asset System (NFTs)
- **Asset Minting**: Create unique game assets with custom attributes
  - Asset Type: Weapon, Armor, Consumable, etc.
  - Rarity: Common, Rare, Epic, Legendary
  - Power Level: Numeric stat for gameplay
- **Asset Transfers**: Send assets to other players
- **Minting Cost**: 50 tokens per asset

### 3. Decentralized Marketplace
- **List Assets**: Sell your game assets at custom prices
- **Buy Assets**: Purchase assets from other players
- **Platform Fee**: 2.5% fee on all sales (adjustable by admin)
- **Cancel Listings**: Remove assets from sale anytime
- **Treasury System**: Fees accumulate in contract treasury

### 4. Reward Systems

#### Achievement System
- Claim achievement rewards with unique IDs
- One-time claims per achievement per player
- Custom reward amounts

#### Daily Rewards
- Claim rewards every ~24 hours (144 blocks)
- Level-based rewards: Base 10 + (Level × 2) tokens
- Higher level = better daily rewards

## Contract Functions

### Player Functions

**`register-player`**
```clarity
(contract-call? .gaming-economy register-player)
```
Register as a new player. Receive 100 starting tokens.

**`complete-game`**
```clarity
(contract-call? .gaming-economy complete-game u100 u50)
```
Record game completion with XP and token rewards.
- Args: `xp-earned` (uint), `tokens-earned` (uint)

**`get-player-stats`**
```clarity
(contract-call? .gaming-economy get-player-stats 'SP...)
```
Retrieve player statistics (read-only).

### Asset Functions

**`mint-asset`**
```clarity
(contract-call? .gaming-economy mint-asset "sword" "legendary" u150)
```
Create a new game asset. Costs 50 tokens.
- Args: `asset-type` (string), `rarity` (string), `power` (uint)

**`transfer-asset`**
```clarity
(contract-call? .gaming-economy transfer-asset u1 'SP...)
```
Transfer asset ownership to another player.
- Args: `asset-id` (uint), `recipient` (principal)

**`get-asset-details`**
```clarity
(contract-call? .gaming-economy get-asset-details u1)
```
View asset information (read-only).

### Marketplace Functions

**`list-asset-for-sale`**
```clarity
(contract-call? .gaming-economy list-asset-for-sale u1 u200)
```
List an asset for sale.
- Args: `asset-id` (uint), `price` (uint)

**`buy-asset`**
```clarity
(contract-call? .gaming-economy buy-asset u1)
```
Purchase a listed asset.
- Args: `listing-id` (uint)

**`cancel-listing`**
```clarity
(contract-call? .gaming-economy cancel-listing u1)
```
Remove your asset from the marketplace.
- Args: `listing-id` (uint)

### Reward Functions

**`claim-achievement`**
```clarity
(contract-call? .gaming-economy claim-achievement u1 u100)
```
Claim achievement rewards (game logic determines eligibility).
- Args: `achievement-id` (uint), `reward` (uint)

**`claim-daily-reward`**
```clarity
(contract-call? .gaming-economy claim-daily-reward)
```
Claim daily login rewards (24-hour cooldown).

### Admin Functions

**`set-platform-fee`**
```clarity
(contract-call? .gaming-economy set-platform-fee u300)
```
Adjust marketplace fee (max 10%). Owner only.
- Args: `new-fee` (uint in basis points, e.g., 300 = 3%)

**`withdraw-treasury`**
```clarity
(contract-call? .gaming-economy withdraw-treasury u1000 'SP...)
```
Withdraw accumulated fees. Owner only.
- Args: `amount` (uint), `recipient` (principal)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-unauthorized | Unauthorized action |
| u103 | err-insufficient-balance | Not enough tokens |
| u104 | err-invalid-amount | Invalid amount specified |
| u105 | err-already-exists | Resource already exists |
| u106 | err-not-for-sale | Asset not listed for sale |
| u107 | err-invalid-price | Invalid price (must be > 0) |
| u108 | err-cooldown-active | Daily reward cooldown active |

## Economics

- **Starting Tokens**: 100 per new player
- **Asset Minting Cost**: 50 tokens
- **Platform Fee**: 2.5% (250 basis points)
- **Daily Reward Formula**: 10 + (Level × 2) tokens
- **XP per Level**: 1000 XP
- **Daily Cooldown**: ~144 blocks (~24 hours)

## Integration Example

```clarity
;; 1. Register player
(contract-call? .gaming-economy register-player)

;; 2. Complete games to earn rewards
(contract-call? .gaming-economy complete-game u500 u75)

;; 3. Mint game assets
(contract-call? .gaming-economy mint-asset "legendary-sword" "legendary" u200)

;; 4. List asset for sale
(contract-call? .gaming-economy list-asset-for-sale u1 u500)

;; 5. Claim daily rewards
(contract-call? .gaming-economy claim-daily-reward)
```

## Security Features

✅ Owner-only admin functions  
✅ Authorization checks on all asset operations  
✅ Balance validation before transactions  
✅ Cooldown system prevents reward abuse  
✅ One-time achievement claims  
✅ Active listing validation  

## Development

**Requirements:**
- Clarity CLI
- Stacks blockchain node (testnet/mainnet)

**Testing:**
```bash
clarinet test
```

**Deployment:**
```bash
clarinet deploy --testnet
```

## Use Cases

- RPG games with tradeable equipment
- Card collection games with marketplace
- Achievement-based progression systems
- Play-to-earn gaming models
- Tournament systems with prize pools
- NFT-based game asset economies
