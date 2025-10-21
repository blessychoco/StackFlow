# StackFlow Finance 

A decentralized invoice financing protocol built on the Stacks blockchain, enabling businesses to unlock immediate liquidity from their outstanding invoices with Bitcoin-level security.

## Overview

StackFlow Finance revolutionizes invoice factoring by eliminating intermediaries and bringing transparency to the financing process. Sellers can tokenize their invoices, and funders can invest in these invoices at a discount, earning returns when buyers pay.

## Features

- **Instant Liquidity**: Sellers convert invoices to immediate cash
- **Transparent Terms**: All financing terms recorded on-chain
- **Low Fees**: 2.5% platform fee (adjustable)
- **Bitcoin Security**: Leverages Stacks' connection to Bitcoin
- **Trustless Execution**: Smart contracts handle all transactions
- **Multi-party Tracking**: Dashboard for sellers, buyers, and funders

## How It Works

### For Sellers (Invoice Issuers)
1. Create an invoice with buyer details, amount, and discount rate
2. Set funding and payment deadlines
3. Receive advance payment when a funder finances the invoice
4. Funder receives full payment from buyer at maturity

### For Funders (Investors)
1. Browse available invoices
2. Evaluate discount rates and payment terms
3. Fund invoices to earn returns
4. Receive full invoice amount when buyer pays

### For Buyers
1. Pay invoices through the smart contract
2. Payment automatically distributed to funder and platform

## Smart Contract Architecture

### Core Functions

#### `create-invoice`
Creates a new invoice with specified terms.
```clarity
(create-invoice 
    (buyer principal)
    (invoice-amount uint)
    (discount-rate uint)      ;; basis points (500 = 5%)
    (funding-deadline uint)    ;; block height
    (payment-deadline uint)    ;; block height
)
```

#### `fund-invoice`
Allows funders to finance an invoice by advancing the discounted amount.
```clarity
(fund-invoice (invoice-id uint))
```

#### `repay-invoice`
Buyer or seller repays the full invoice amount, distributing to funder and platform.
```clarity
(repay-invoice (invoice-id uint))
```

#### `cancel-invoice`
Seller can cancel an unfunded invoice.
```clarity
(cancel-invoice (invoice-id uint))
```

### Read-Only Functions

- `get-invoice`: Retrieve invoice details
- `get-user-invoices`: List all invoices for a user
- `get-funder-investments`: List all investments for a funder
- `calculate-advance-amount`: Calculate discounted advance amount

## Installation & Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js v16+ (for frontend integration)
- Stacks wallet (Hiro Wallet, Leather, etc.)

### Local Development

1. Clone the repository:
```bash
git clone https://github.com/blessychoco/StackFlow.git
cd stackflow-finance
```

2. Install Clarinet dependencies:
```bash
clarinet integrate
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

5. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Usage Examples

### Creating an Invoice
```clarity
(contract-call? .stackflow-finance create-invoice
    'ST1BUYER123...         ;; buyer address
    u100000000              ;; 100 STX invoice
    u500                    ;; 5% discount
    u1000                   ;; funding deadline (block height)
    u2000                   ;; payment deadline (block height)
)
```

### Funding an Invoice
```clarity
(contract-call? .stackflow-finance fund-invoice u1)
```

### Repaying an Invoice
```clarity
(contract-call? .stackflow-finance repay-invoice u1)
```

## Invoice States

- **open**: Invoice created, awaiting funding
- **funded**: Invoice financed by a funder
- **repaid**: Buyer has paid, funder received payment
- **defaulted**: Payment deadline passed without repayment
- **cancelled**: Seller cancelled before funding

## Fee Structure

- **Platform Fee**: 2.5% of invoice amount (default)
- **Discount Rate**: Set by seller (varies per invoice)
- **No Hidden Fees**: All costs transparent and on-chain

## Security Considerations

- All STX transfers use native `stx-transfer?` function
- Invoice states prevent double-funding or double-payment
- Only authorized parties can execute critical functions
- Block height used for deadline enforcement
- Platform fee capped at maximum threshold

## Roadmap

- [ ] Multi-token support (beyond STX)
- [ ] Credit scoring for sellers
- [ ] Insurance pools for default protection
- [ ] Secondary market for invoice trading
- [ ] Integration with accounting software APIs
- [ ] Mobile app for iOS/Android
- [ ] Batch invoice processing