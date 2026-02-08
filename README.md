# Streaming Service Subscription Justification Engine

## Overview

The Streaming Service Subscription Justification Engine is a blockchain-based system built on the Stacks network using Clarity smart contracts. This innovative platform helps users track, analyze, and justify their streaming service subscriptions by monitoring viewing habits and calculating the true cost-to-value ratio of their entertainment spending.

## Problem Statement

In the modern streaming era, users often subscribe to multiple streaming platforms simultaneously, paying monthly fees while barely using some services. This project addresses:

- **Subscription Guilt**: Paying for multiple platforms you forgot you had
- **Low Utilization**: Hours spent browsing content vs. actually watching
- **Budget Waste**: Monthly fees not justified by viewing time
- **Viewing Patterns**: Tracking whether subscriptions align with actual usage

## System Architecture

This system consists of two main smart contracts:

### 1. Content Browsing to Watching Ratio Contract
Tracks and analyzes the ratio between time spent browsing for content versus time actually viewing content. This contract helps users understand if they're spending more time looking for something to watch than actually watching.

**Key Features:**
- Record browsing sessions with timestamps
- Log viewing sessions with duration
- Calculate efficiency ratios
- Generate viewing statistics per user
- Track monthly patterns

### 2. Simultaneous Subscription Guilt Calculator Contract
Quantifies the financial impact of maintaining multiple streaming subscriptions simultaneously, especially those that are underutilized or forgotten.

**Key Features:**
- Register multiple subscriptions per user
- Track monthly subscription costs
- Monitor subscription usage frequency
- Calculate guilt scores based on utilization
- Provide subscription recommendations
- Generate financial impact reports

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest
- **Version Control**: Git

## Smart Contract Features

### Security
- Principal-based authentication
- Read-only functions for data queries
- Protected state modifications
- Input validation

### Data Management
- Efficient storage using maps
- Structured data types
- Comprehensive error handling
- Clear event tracking

### User Privacy
- User-controlled data
- On-chain transparency
- Immutable audit trails

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Streaming-Service-Subscription-Justification-Engine

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
npm test
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Recording Browsing Activity
Users can record time spent browsing through streaming catalogs to find content to watch.

### Logging Viewing Sessions
Track actual viewing time for movies, series, or other content.

### Managing Subscriptions
Register streaming service subscriptions with monthly costs and track usage patterns.

### Analyzing Guilt Scores
Calculate how much guilt you should feel about unused subscriptions based on cost vs. usage.

## Contract Functions

### Content Browsing to Watching Ratio
- `record-browsing-session`: Log time spent browsing
- `record-viewing-session`: Log time spent watching
- `get-user-ratio`: Calculate efficiency ratio
- `get-browsing-stats`: View browsing statistics
- `get-viewing-stats`: View watching statistics

### Simultaneous Subscription Guilt Calculator
- `register-subscription`: Add a new subscription
- `record-usage`: Log subscription usage
- `calculate-guilt-score`: Compute guilt metric
- `get-subscription-details`: View subscription info
- `get-total-monthly-cost`: Calculate total spending
- `remove-subscription`: Cancel a subscription

## Use Cases

1. **Personal Finance Management**: Track entertainment spending efficiency
2. **Subscription Optimization**: Identify underutilized services
3. **Viewing Habit Analysis**: Understand content consumption patterns
4. **Budget Planning**: Make informed decisions about which services to keep
5. **Behavioral Insights**: Recognize browsing vs. watching patterns

## Benefits

- **Transparency**: All data recorded on-chain
- **Accountability**: Clear metrics for subscription value
- **Cost Savings**: Identify subscriptions to cancel
- **Time Awareness**: Understand viewing efficiency
- **Data Ownership**: Users control their own data

## Development Roadmap

- [x] Initial contract architecture
- [x] Core tracking functionality
- [x] Guilt score calculations
- [ ] Enhanced analytics
- [ ] Multi-platform integration
- [ ] Mobile app interface
- [ ] Social features
- [ ] Recommendation engine

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the power of Bitcoin's security for transparent subscription tracking.

---

**Disclaimer**: This is a demonstration project for educational purposes. Users should review all smart contracts before interacting with them on mainnet.
