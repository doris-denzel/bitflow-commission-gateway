# BitFlow Commission Gateway

A trustless payment routing protocol that enables instant multi-party token distributions with automated commission splits on Bitcoin Layer 2.

## Overview

BitFlow Commission Gateway revolutionizes how value flows through the Stacks ecosystem by providing a secure, transparent mechanism for routing SIP-010 token payments to multiple recipients in atomic transactions. This protocol eliminates the friction of manual payment splitting by automatically calculating and distributing commission fees to a designated treasury wallet while simultaneously settling worker payments.

Built on Bitcoin's security foundation through Stacks, every transaction is verifiable, immutable, and executed with mathematical precision.

## Key Features

- **Atomic Multi-Party Settlements** - Zero counterparty risk with guaranteed execution
- **Basis Point Precision** - Commission calculations accurate to 0.01%
- **Token Whitelist Integration** - Only approved SIP-010 tokens can be processed
- **Immutable Audit Trails** - Complete payment history anchored to Bitcoin
- **Governance Controls** - Dynamic commission rate and treasury adjustments
- **Event Emission** - Real-time transaction logging for off-chain indexing

## Use Cases

- **DAO Treasury Management** - Automated fee collection and distribution
- **Marketplace Platforms** - Instant seller payments with platform commission splits
- **Freelance Platforms** - Worker payments with service fee deductions
- **Affiliate Programs** - Multi-level commission routing
- **Payment Processors** - Generic payment splitting infrastructure

## Architecture

### System Overview

```
┌─────────────┐
│   Sender    │
│  (Payer)    │
└──────┬──────┘
       │ 1. route-payment()
       │    (total amount)
       ▼
┌─────────────────────────────────┐
│  BitFlow Commission Gateway     │
│  ┌───────────────────────────┐  │
│  │ Commission Calculator     │  │
│  │ (Basis Points: 0.01%)    │  │
│  └───────────────────────────┘  │
│  ┌───────────────────────────┐  │
│  │ Token Whitelist Validator │  │
│  └───────────────────────────┘  │
│  ┌───────────────────────────┐  │
│  │ Payment Route Registry    │  │
│  └───────────────────────────┘  │
└───────┬─────────────┬───────────┘
        │             │
        │ 2. Transfer │ 3. Transfer
        │   (net)     │  (commission)
        ▼             ▼
   ┌─────────┐   ┌──────────┐
   │Recipient│   │ Treasury │
   └─────────┘   └──────────┘
```

### Contract Architecture

#### Core Contract: `bitflow-commission-gateway.clar`

**State Variables:**

- `treasury-wallet` - Principal receiving commission fees
- `commission-rate` - Rate in basis points (1 bp = 0.01%)

**Data Structures:**

```clarity
payment-routes: Map<route-id, {
  sender: principal,
  recipient: principal,
  amount: uint,
  token-contract: principal,
  memo: optional(buff 34),
  block-height: uint
}>
```

**Public Functions:**

| Function | Access | Description |
|----------|--------|-------------|
| `route-payment` | Anyone | Route payment with automatic commission split |
| `set-treasury-wallet` | Treasury Only | Update treasury wallet address |
| `update-commission-rate` | Treasury Only | Modify commission rate (basis points) |

**Read-Only Functions:**

| Function | Returns | Description |
|----------|---------|-------------|
| `get-treasury-wallet` | `principal` | Current treasury address |
| `get-commission-rate` | `uint` | Current rate in basis points |
| `get-payment-route` | `route-data` | Historical payment details by ID |

#### Supporting Contract: `ZADAO-token-whitelist-v2.clar`

Manages approved SIP-010 tokens that can be processed through the gateway.

**Public Functions:**

- `add-token` - Whitelist a token (owner only)
- `remove-token` - Delist a token (owner only)
- `is-token-enabled` - Check token approval status

### Data Flow

#### Payment Routing Sequence

```
1. Sender initiates route-payment()
   ├── Parameters: route-id, recipient, amount, token, memo
   └── Validation checks begin

2. Input Validation
   ├── route-id length = 36 characters
   ├── amount > 0
   ├── recipient ≠ sender
   └── token whitelisted?

3. Commission Calculation
   └── commission = (amount × commission-rate) / 10000

4. Token Transfers (Atomic)
   ├── Transfer amount → recipient
   └── Transfer commission → treasury

5. Record Keeping
   ├── Store payment-route data
   └── Emit EVENT_PAYMENT_ROUTED

6. Return success confirmation
```

#### Commission Calculation Formula

```
Commission Amount = (Payment Amount × Commission Rate) / 10000

Example:
- Payment: 1,000 tokens
- Rate: 30 basis points (0.3%)
- Commission: (1,000 × 30) / 10000 = 3 tokens
- Recipient receives: 1,000 tokens
- Treasury receives: 3 tokens
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u401 | `ERR_NOT_AUTHORIZED` | Caller lacks required permissions |
| u402 | `ERR_INVALID_ID` | Route ID invalid or already exists |
| u403 | `ERR_INVALID_AMOUNT` | Payment amount must be positive |
| u404 | `ERR_CANNOT_SEND_TO_SELF` | Sender and recipient cannot match |
| u405 | `ERR_WRONG_TOKEN` | Token not whitelisted |

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0+
- Node.js v18+
- npm or yarn

### Installation

```bash
# Clone the repository
git clone https://github.com/doris-denzel/bitflow-commission-gateway.git
cd bitflow-commission-gateway

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run unit tests
npm test

# Run tests with coverage
npm run test:report

# Watch mode for development
npm run test:watch

# Open Clarinet console
clarinet console
```

### Testing

The project uses Vitest with the Clarinet SDK for comprehensive testing:

```typescript
// Example test structure
import { Cl } from "@stacks/transactions";
import { describe, expect, it } from "vitest";

describe("route-payment", () => {
  it("splits payment with correct commission", async () => {
    // Test implementation
  });
});
```

### Deployment

#### Testnet Deployment

1. Configure your deployer account in `settings/Testnet.toml`:

```toml
[accounts.deployer]
mnemonic = "your testnet mnemonic here"
```

2. Deploy contracts:

```bash
clarinet deployments apply --testnet
```

#### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration
2. Thoroughly test on testnet first
3. Deploy to mainnet:

```bash
clarinet deployments apply --mainnet
```

## Usage Examples

### Basic Payment Routing

```clarity
;; Route a payment with 0.3% commission
(contract-call? .bitflow-commission-gateway route-payment
  "550e8400-e29b-41d4-a716-446655440000"  ;; UUID route-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
  u1000000  ;; 1,000 tokens (6 decimals)
  .token-contract  ;; SIP-010 token
  (some 0x48656c6c6f)  ;; "Hello" memo
)
```

### Administrative Operations

```clarity
;; Update commission rate to 0.5% (50 basis points)
(contract-call? .bitflow-commission-gateway update-commission-rate u50)

;; Transfer treasury ownership
(contract-call? .bitflow-commission-gateway set-treasury-wallet
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)

;; Add token to whitelist
(contract-call? .ZADAO-token-whitelist-v2 add-token .new-token)
```

### Query Functions

```clarity
;; Get current treasury wallet
(contract-call? .bitflow-commission-gateway get-treasury-wallet)

;; Check commission rate
(contract-call? .bitflow-commission-gateway get-commission-rate)

;; Retrieve payment route details
(contract-call? .bitflow-commission-gateway get-payment-route
  "550e8400-e29b-41d4-a716-446655440000"
)
```

## Security Considerations

### Audit Trail

Every payment is permanently recorded on-chain with:

- Sender and recipient addresses
- Token contract and amount
- Block height timestamp
- Optional transaction memo

### Access Control

- Only the treasury wallet can modify commission rates
- Only the treasury wallet can update its own address
- Token whitelist requires owner authorization

### Input Validation

- Route IDs must be exactly 36 characters (UUID format)
- Payment amounts must be positive
- Self-payments are prohibited
- Only whitelisted tokens are accepted

### Atomic Execution

All transfers execute atomically - if any step fails, the entire transaction reverts, ensuring:

- No partial payments
- No stuck funds
- Guaranteed commission collection

## Integration Guide

### For Platforms

1. **Setup**: Deploy or reference the gateway contract
2. **Configure**: Set your platform wallet as treasury
3. **Whitelist**: Ensure supported tokens are whitelisted
4. **Integrate**: Call `route-payment` for user transactions
5. **Monitor**: Track events for payment reconciliation

### For Token Projects

To enable your token for gateway processing:

```clarity
;; Token must implement SIP-010 trait
(impl-trait .sip-010-trait-ft-standard.sip-010-trait)

;; Request whitelisting from gateway administrator
;; Token will be added via add-token() function
```

## Project Structure

```
bitflow-commission-gateway/
├── contracts/
│   ├── bitflow-commission-gateway.clar    # Main gateway contract
│   └── ZADAO-token-whitelist-v2.clar      # Token whitelist contract
├── tests/
│   └── bitflow-commission-gateway.test.ts # Unit test suite
├── settings/
│   ├── Devnet.toml                        # Local development config
│   ├── Testnet.toml                       # Testnet deployment config
│   └── Mainnet.toml                       # Mainnet deployment config
├── Clarinet.toml                          # Project configuration
├── package.json                           # Node.js dependencies
└── vitest.config.js                       # Test configuration
```

## Contributing

We welcome contributions! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for new functionality
4. Ensure all tests pass (`npm test`)
5. Commit with clear messages (`git commit -m 'Add amazing feature'`)
6. Push to your branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

### Code Standards

- Follow Clarity best practices
- Include comprehensive test coverage
- Document public functions with clear comments
- Use descriptive variable names
- Validate all inputs

## License

ISC License - See LICENSE file for details

## Support

- **Issues**: [GitHub Issues](https://github.com/doris-denzel/bitflow-commission-gateway/issues)
- **Discussions**: [GitHub Discussions](https://github.com/doris-denzel/bitflow-commission-gateway/discussions)
- **Documentation**: [Stacks Documentation](https://docs.stacks.co/)

## Acknowledgments

- Built on [Stacks](https://www.stacks.co/) blockchain
- Uses [Clarinet](https://github.com/hirosystems/clarinet) development tools
- Implements [SIP-010](https://github.com/stacksgov/sips/blob/main/sips/sip-010/sip-010-fungible-token-standard.md) fungible token standard
