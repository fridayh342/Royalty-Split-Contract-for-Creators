# 💰 Royalty Split Contract for Creators

## 🎯 Overview

A Clarity smart contract that automatically splits royalty payments between multiple collaborators based on predefined percentages. Perfect for musicians, artists, content creators, and any collaborative projects requiring fair revenue distribution.

## ✨ Features

- 🤝 **Multi-Collaborator Support**: Add unlimited collaborators with custom percentage splits
- 🔄 **Automatic Distribution**: Payments are instantly split based on predefined ratios  
- 💸 **Instant Withdrawals**: Collaborators can withdraw their earnings anytime
- 🛡️ **Owner Controls**: Project owner can manage collaborators and percentages
- 📊 **Transparent Tracking**: Track total royalties collected and individual earnings
- 🚨 **Emergency Controls**: Owner emergency withdrawal functionality
- 🔐 **Ownership Transfer**: Ability to transfer contract ownership

## 🚀 Quick Start

### Deploy the Contract
```bash
clarinet deploy --devnet
```

### Initialize Your Project
```clarity
(contract-call? .Royalty-Split-Contract-for-Creators initialize-project u"My Awesome Project")
```

### Add Collaborators
```clarity
;; Add collaborator with 40% split
(contract-call? .Royalty-Split-Contract-for-Creators add-collaborator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u40)

;; Add another collaborator with 30% split  
(contract-call? .Royalty-Split-Contract-for-Creators add-collaborator 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE u30)
```

### Receive Royalty Payments
```clarity
;; Deposit royalties (amount in microSTX)
(contract-call? .Royalty-Split-Contract-for-Creators deposit-royalty u1000000)

;; Or use direct payment processing
(contract-call? .Royalty-Split-Contract-for-Creators process-royalty-split 
    (list 
        {recipient: 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7, percentage: u40}
        {recipient: 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE, percentage: u30}
    )
)
```

## 📖 Usage Guide

### 👨‍💼 Owner Functions

**Initialize Project**
```clarity
(initialize-project "Project Name")
```

**Manage Collaborators**
```clarity
;; Add new collaborator
(add-collaborator principal percentage)

;; Update existing collaborator percentage
(update-collaborator-percentage principal new-percentage)

;; Remove collaborator
(remove-collaborator principal)
```

**Emergency Controls**
```clarity
;; Emergency withdraw all funds
(emergency-withdraw)

;; Transfer ownership
(transfer-ownership new-owner-principal)
```

### 💰 Payment Functions

**Deposit Royalties**
```clarity
;; Simple deposit with auto-distribution
(deposit-royalty amount-in-microstx)

;; Process with specific recipient list
(process-royalty-split recipients-list)
```

### 🏦 Withdrawal Functions

**Individual Withdrawals**
```clarity
;; Withdraw pending earnings
(withdraw-earnings)
```

### 🔍 Read-Only Functions

**Get Contract Information**
```clarity
(get-contract-info)
(get-collaborator principal)
(get-pending-withdrawal principal)
(get-contract-balance)
(calculate-share amount percentage)
```

## 🛠️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) for testing

### Setup
```bash
git clone <repository-url>
cd Royalty-Split-Contract-for-Creators
clarinet check
```

### Testing
```bash
clarinet test
```

### Local Development
```bash
clarinet console
```

## 📋 Contract Specifications

- **Max Collaborators**: 10 per transaction
- **Percentage Range**: 1-100%
- **Total Percentage**: Must not exceed 100%
- **Currency**: STX (Stacks)
- **Minimum Amount**: 1 microSTX

## ⚠️ Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u1 | ERR_UNAUTHORIZED | Caller not authorized |
| u2 | ERR_INVALID_PERCENTAGE | Invalid percentage (0 or >100) |
| u3 | ERR_COLLABORATOR_EXISTS | Collaborator already exists |
| u4 | ERR_COLLABORATOR_NOT_FOUND | Collaborator doesn't exist |
| u5 | ERR_INSUFFICIENT_BALANCE | Insufficient contract balance |
| u6 | ERR_ZERO_AMOUNT | Amount cannot be zero |
| u7 | ERR_TOTAL_EXCEEDS_100 | Total percentage exceeds 100% |
| u8 | ERR_NO_COLLABORATORS | No collaborators configured |

## 🔒 Security Features

- ✅ Owner-only administrative functions
- ✅ Percentage validation (1-100%)
- ✅ Total percentage cap (≤100%)
- ✅ Zero-amount protection
- ✅ Emergency withdrawal mechanism
- ✅ Ownership transfer capability

## 🎵 Use Cases

- **Music Production**: Split streaming royalties between artists, producers, writers
- **Content Creation**: Distribute ad revenue between video creators and editors  
- **Art Collaborations**: Share sales proceeds between multiple artists
- **Software Projects**: Split revenue between developers and designers
- **Podcast Networks**: Distribute sponsorship income between hosts and producers

## 📄 License

MIT License - feel free to use in your projects!

## 🤝 Contributing

Contributions welcome! Please read our contributing guidelines and submit pull requests.

---

*Built with ❤️ using Clarity and Stacks blockchain*
