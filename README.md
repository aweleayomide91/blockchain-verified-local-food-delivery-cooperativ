# Blockchain-Verified Local Food Delivery Cooperative

A decentralized food delivery platform that empowers local communities through blockchain-verified cooperative ownership and smart contract-based operations.

## Overview

This project creates a transparent, community-owned food delivery system where local restaurants, delivery partners, and customers can participate as cooperative members. All transactions, delivery shares, and route optimizations are managed through smart contracts, ensuring fairness and transparency.

## Architecture

### Smart Contracts

#### 1. Delivery Shares Contract (`delivery-shares.clar`)
- **Purpose**: Manages cooperative ownership and profit distribution
- **Key Features**:
  - Mint and transfer delivery shares to cooperative members
  - Track earnings and distribute profits based on share ownership
  - Manage member voting rights and governance
  - Handle share buyback and redemption processes

#### 2. Route Optimizer Contract (`route-optimizer.clar`)
- **Purpose**: Optimizes delivery routes and manages delivery assignments
- **Key Features**:
  - Calculate optimal delivery routes using on-chain algorithms
  - Assign deliveries to drivers based on location and availability
  - Track delivery performance metrics
  - Manage delivery pricing and fee distribution

## Key Features

- **Cooperative Ownership**: Members own shares in the delivery cooperative
- **Transparent Profit Sharing**: All earnings distributed fairly based on participation
- **Decentralized Route Optimization**: Smart contract-based delivery routing
- **Community Governance**: Token-based voting on platform decisions
- **Local Restaurant Integration**: Direct partnerships with local food providers
- **Performance Tracking**: On-chain metrics for delivery quality and efficiency

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- [Node.js](https://nodejs.org/) for testing framework
- Stacks wallet for interaction with contracts

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/aweleayomide91/blockchain-verified-local-food-delivery-cooperativ.git
   cd blockchain-verified-local-food-delivery-cooperativ
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Run contract checks:
   ```bash
   clarinet check
   ```

4. Run tests:
   ```bash
   clarinet test
   ```

### Development Workflow

1. **Contract Development**: Write Clarity smart contracts in `contracts/`
2. **Testing**: Add comprehensive tests in `tests/`
3. **Integration**: Use `clarinet integrate` for local testing
4. **Deployment**: Deploy to testnet first, then mainnet

## Usage

### For Restaurants
1. Register as a cooperative member
2. Mint delivery shares based on participation level
3. List food items and manage orders
4. Receive fair profit distribution

### For Delivery Partners
1. Join the cooperative by purchasing shares
2. Accept delivery assignments from the route optimizer
3. Complete deliveries and earn cooperative profits
4. Participate in governance decisions

### For Customers
1. Browse local restaurant offerings
2. Place orders through the cooperative platform
3. Track deliveries in real-time
4. Optionally become a cooperative member

## Contract Functions

### Delivery Shares Contract
```clarity
;; Key functions
(define-public (mint-shares (recipient principal) (amount uint)))
(define-public (transfer-shares (amount uint) (recipient principal)))
(define-read-only (get-share-balance (owner principal)))
(define-public (distribute-profits (amount uint)))
```

### Route Optimizer Contract
```clarity
;; Key functions
(define-public (register-driver (driver principal) (location {x: int, y: int})))
(define-public (request-delivery (restaurant principal) (customer principal) (location {x: int, y: int})))
(define-read-only (calculate-optimal-route (deliveries (list 10 {x: int, y: int}))))
(define-public (complete-delivery (delivery-id uint)))
```

## Testing

Run the test suite:
```bash
clarinet test
```

Run specific test files:
```bash
clarinet test tests/delivery-shares_test.ts
clarinet test tests/route-optimizer_test.ts
```

## Deployment

### Testnet Deployment
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Community

- Join our Discord: [Community Server](#)
- Follow updates on Twitter: [@FoodCooperative](#)
- Read our blog: [Medium Publication](#)

## Roadmap

- **Phase 1**: Core smart contracts and basic functionality
- **Phase 2**: Mobile app integration and user interface
- **Phase 3**: Multi-city expansion and advanced analytics
- **Phase 4**: Integration with major POS systems

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Stacks blockchain for the foundation
- Local restaurant partners for their support
- Open-source community contributions
- Cooperative movement principles and values

---

**Building a fairer food delivery ecosystem, one block at a time.**
