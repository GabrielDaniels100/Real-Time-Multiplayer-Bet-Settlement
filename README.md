# 🎮 Real-Time Multiplayer Bet Settlement

[![Stacks](https://img.shields.io/badge/Stacks-Blockchain-purple.svg)](https://stacks.co/)
[![Clarinet](https://img.shields.io/badge/Clarinet-Smart%20Contract-blue.svg)](https://github.com/hirosystems/clarinet)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## 🚀 Overview

Real-Time Multiplayer Bet Settlement is a trustless smart contract system built on the Stacks blockchain that enables secure and transparent wagering on multiplayer game outcomes. The contract leverages Bitcoin's security through Stacks' unique consensus mechanism, providing finality and integrity for esports betting.

## ✨ Key Features

- 🎯 **Trustless Betting**: No intermediaries required for bet placement and settlement
- ⚡ **Real-Time Operations**: Fast game creation and bet placement
- 🔒 **Secure Settlement**: Bitcoin-anchored finality ensures bet integrity  
- 🏆 **Multi-Game Support**: Flexible game types and betting structures
- 📊 **Player Statistics**: Track performance and betting history
- 🛡️ **Oracle Integration**: Authorized nodes for reliable game outcome reporting
- 💰 **Automatic Payouts**: Smart contract handles winner payouts automatically
- 🔄 **Emergency Refunds**: Built-in safety mechanism for expired games

## 🏗️ Architecture

### Contract Components

| Component | Description |
|-----------|-------------|
| **Game Management** | Create, track, and manage multiplayer games |
| **Bet Placement** | Secure STX wagering with validation |
| **Settlement Engine** | Automated payout calculation and distribution |
| **Oracle System** | Trusted nodes for outcome verification |
| **Player Stats** | Comprehensive betting analytics |

## 🛠️ Installation & Setup

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0+
- [Node.js](https://nodejs.org/) v16+
- [Stacks CLI](https://docs.stacks.co/stacks-cli)

### Quick Start

```bash
# Clone the repository
git clone https://github.com/your-username/Real-Time-Multiplayer-Bet-Settlement.git
cd Real-Time-Multiplayer-Bet-Settlement

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy to devnet
clarinet deploy --devnet
```

## 📝 Usage Guide

### 🎮 Creating a Game

```clarity
;; Create a new multiplayer game
(contract-call? .Real-Time-Bet-Settlement create-game
    "Fortnite-Battle-Royale"  ;; game-type
    u1440                     ;; duration (blocks)
    u1000000                  ;; min-bet (1 STX)
    u10                       ;; max-players
    "Epic Games Tournament"   ;; metadata
)
```

### 💰 Placing Bets

```clarity
;; Place a bet on game outcome
(contract-call? .Real-Time-Bet-Settlement place-bet
    u1                        ;; game-id
    u1                        ;; prediction (winner ID)
    u5000000                  ;; amount (5 STX)
)
```

### 🏁 Settling Games

```clarity
;; Settle game with winning outcome (Oracle/Creator only)
(contract-call? .Real-Time-Bet-Settlement settle-game
    u1                        ;; game-id
    u1                        ;; winning-outcome
)
```

### 🎉 Claiming Winnings

```clarity
;; Claim winnings after game settlement
(contract-call? .Real-Time-Bet-Settlement claim-winnings
    u1                        ;; game-id
)
```

## 📊 Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `MIN-BET-AMOUNT` | 1,000,000 μSTX | Minimum bet (1 STX) |
| `MAX-BET-AMOUNT` | 100,000,000,000 μSTX | Maximum bet (100,000 STX) |
| `HOUSE-EDGE` | 3% | Platform fee |
| `SETTLEMENT-DELAY` | 144 blocks | ~24 hours delay |
| `GAME-EXPIRY` | 1,008 blocks | ~1 week expiry |

## 🔧 API Reference

### Public Functions

#### 🎯 Game Management
- `create-game` - Create new multiplayer game
- `settle-game` - Set winning outcome (Oracle/Creator)
- `emergency-refund` - Refund expired games

#### 💸 Betting Operations  
- `place-bet` - Place wager on game outcome
- `claim-winnings` - Collect winnings after settlement

#### 👑 Admin Functions
- `initialize-contract` - Initialize contract (Owner only)
- `add-oracle` - Add trusted oracle node (Owner only)
- `remove-oracle` - Remove oracle node (Owner only)
- `withdraw-house-balance` - Withdraw fees (Owner only)

### Read-Only Functions

#### 📈 Data Queries
- `get-game` - Retrieve game information
- `get-bet` - Get specific bet details
- `get-player-stats` - Player performance metrics
- `get-game-participants` - List of game players
- `get-contract-stats` - Overall contract statistics

#### 🔍 Utility Functions
- `is-oracle` - Check oracle authorization
- `get-current-block` - Current burn block height
- `can-settle-game` - Settlement eligibility check

## 🧪 Testing

Run the comprehensive test suite:

```bash
# Run all tests
npm test

# Run specific test file
npx vitest tests/Real-Time-Bet-Settlement.test.ts

# Coverage report
npm run test:coverage
```

### Test Coverage
- ✅ Game creation and validation
- ✅ Bet placement and restrictions
- ✅ Settlement mechanisms
- ✅ Payout calculations
- ✅ Oracle management
- ✅ Emergency scenarios
- ✅ Access control

## 🛡️ Security Features

- **Access Control**: Owner-only administrative functions
- **Input Validation**: Comprehensive parameter checking
- **Reentrancy Protection**: Safe external calls
- **Overflow Prevention**: Arithmetic safety checks
- **Time Locks**: Settlement delays for dispute resolution
- **Emergency Mechanisms**: Refund capabilities for edge cases

## 📄 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| `u100` | `ERR-NOT-AUTHORIZED` | Insufficient permissions |
| `u101` | `ERR-INVALID-GAME` | Invalid game parameters |
| `u102` | `ERR-INVALID-BET` | Invalid bet amount/parameters |
| `u103` | `ERR-GAME-ENDED` | Game no longer active |
| `u104` | `ERR-INSUFFICIENT-STAKE` | Below minimum bet |
| `u105` | `ERR-BET-NOT-FOUND` | Bet does not exist |
| `u106` | `ERR-GAME-NOT-ENDED` | Game still active |
| `u107` | `ERR-ALREADY-SETTLED` | Already processed |
| `u108` | `ERR-INVALID-OUTCOME` | Invalid winning outcome |
| `u109` | `ERR-GAME-EXPIRED` | Game expired |
| `u110` | `ERR-TOO-EARLY-SETTLEMENT` | Settlement delay not met |

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📞 Support & Community

- 💬 [Discord](https://discord.gg/stacks) - Join the Stacks community
- 🐦 [Twitter](https://twitter.com/stacks) - Follow for updates
- 📧 [Email](mailto:support@example.com) - Direct support
- 📖 [Documentation](https://docs.stacks.co/) - Stacks developer docs

## 🔗 Useful Links

- [Stacks Blockchain](https://stacks.co/)
- [Clarity Language](https://clarity-lang.org/)
- [Clarinet Documentation](https://docs.hiro.so/stacks/clarinet)
- [Stacks.js](https://stacks-js-docs.netlify.app/)

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Stacks Foundation for the amazing blockchain infrastructure
- Hiro Systems for Clarinet development tools  
- The open-source community for inspiration and feedback

---

**Built with ❤️ for the future of trustless gaming**
