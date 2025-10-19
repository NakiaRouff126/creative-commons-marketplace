# Creative Commons Marketplace

A decentralized platform for creators to share, remix, and monetize creative works under Creative Commons licenses. The platform features collaborative creation tools, attribution tracking, and fair compensation mechanisms built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Creative Commons Marketplace empowers creators by providing a transparent, blockchain-based ecosystem where creative works can be shared, remixed, and monetized while maintaining proper attribution and license compliance. The platform ensures that creators receive fair compensation for their contributions and that derivative works properly attribute original creators.

## Key Features

### 🎨 Creative Work Registry
- **Immutable Attribution**: All creative works are registered with permanent attribution records
- **License Tracking**: Comprehensive tracking of Creative Commons licenses and their requirements
- **Derivative Work Management**: Automatic tracking of remixes and derivative works
- **Creator Royalty Distribution**: Fair distribution of royalties to original creators

### 🤝 Collaboration Rewards
- **Multi-Creator Projects**: Support for collaborative creative projects with multiple contributors
- **Contribution Tracking**: Detailed recording of individual contributions to collaborative works
- **Fair Revenue Sharing**: Automated distribution of rewards based on contribution levels and agreements
- **Rights Negotiation**: Built-in mechanisms for negotiating rights and revenue shares

## Smart Contracts

### Creative Registry Contract
The core contract that manages the registration and tracking of creative works:

- **Work Registration**: Register new creative works with metadata and licensing information
- **Attribution Management**: Maintain immutable records of creators and contributors
- **License Compliance**: Ensure derivative works comply with original license requirements
- **Royalty Calculation**: Calculate and distribute royalties to creators based on usage and derivatives

### Collaboration Rewards Contract
Handles the fair distribution of rewards among collaborating creators:

- **Project Management**: Create and manage collaborative creative projects
- **Contribution Recording**: Track individual contributions to collaborative works
- **Revenue Distribution**: Automatically distribute earnings based on predefined agreements
- **Rights Management**: Handle complex rights negotiations and agreements

## Technical Architecture

### Blockchain Infrastructure
- **Platform**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Token Standard**: SIP-010 compatible tokens for royalty payments

### Core Components
1. **Creative Work Registry**: Central repository for all creative works and their metadata
2. **Attribution Engine**: Tracks and maintains creator attribution chains
3. **License Validator**: Ensures compliance with Creative Commons license terms
4. **Reward Distributor**: Calculates and distributes fair compensation to creators
5. **Collaboration Manager**: Handles multi-creator projects and contribution tracking

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) for smart contract development
- [Node.js](https://nodejs.org/) for running tests and scripts
- [Stacks Wallet](https://www.hiro.so/wallet) for interacting with the contracts

### Installation
```bash
# Clone the repository
git clone https://github.com/NakiaRouff126/creative-commons-marketplace.git

# Navigate to project directory
cd creative-commons-marketplace

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Testing
```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test tests/creative-registry_test.ts
clarinet test tests/collaboration-rewards_test.ts
```

## Usage Examples

### Registering a Creative Work
```clarity
;; Register a new creative work
(contract-call? .creative-registry register-work
  "My Amazing Photo"
  "https://ipfs.io/ipfs/QmHash"
  "CC-BY-SA-4.0"
  "A beautiful landscape photograph"
)
```

### Creating a Collaborative Project
```clarity
;; Create a new collaboration project
(contract-call? .collaboration-rewards create-project
  "Community Mural Project"
  (list 'SP1AUTHOR1 'SP2AUTHOR2 'SP3AUTHOR3)
  (list u40 u35 u25) ;; Revenue share percentages
)
```

## Creative Commons License Support

The platform supports all major Creative Commons licenses:
- **CC0**: Public Domain Dedication
- **CC BY**: Attribution
- **CC BY-SA**: Attribution-ShareAlike
- **CC BY-NC**: Attribution-NonCommercial
- **CC BY-NC-SA**: Attribution-NonCommercial-ShareAlike
- **CC BY-ND**: Attribution-NoDerivatives
- **CC BY-NC-ND**: Attribution-NonCommercial-NoDerivatives

## Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details on how to get involved.

### Development Process
1. Fork the repository
2. Create a feature branch
3. Implement your changes
4. Add comprehensive tests
5. Submit a pull request

## Roadmap

- **Phase 1**: Core contract deployment and basic functionality
- **Phase 2**: Web interface for creators and collectors
- **Phase 3**: Advanced collaboration tools and analytics
- **Phase 4**: Integration with major Creative Commons platforms
- **Phase 5**: Mobile application and API ecosystem

## Security

Smart contract security is our top priority. All contracts undergo rigorous testing and security audits before deployment. Please report any security vulnerabilities to security@creative-commons-marketplace.com.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Community

- **Website**: https://creative-commons-marketplace.com
- **Discord**: https://discord.gg/ccmarketplace
- **Twitter**: @CCMarketplace
- **Blog**: https://blog.creative-commons-marketplace.com

## Acknowledgments

- Creative Commons for their pioneering work in open licensing
- Stacks Foundation for blockchain infrastructure
- The open-source community for continuous inspiration and support

---

*Built with ❤️ for creators, by creators*