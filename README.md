
A blockchain-based reward system that incentivizes households to adopt and maintain clean energy cooking technologies, reducing carbon emissions and improving air quality.

## Overview

This smart contract enables governments, NGOs, and energy organizations to reward households that transition from traditional biomass or fossil fuel cooking methods to clean energy alternatives such as electric stoves, biogas systems, or solar cookers.

## Core Features

### Household Registration
- Register households with unique identifiers
- Track household location and cooking technology type
- Monitor adoption date and verification status
- Maintain household reputation scores

### Clean Technology Verification
- Register approved clean cooking technologies
- Track technology specifications and emission reduction rates
- Monitor technology installation and maintenance
- Verify technology operational status through periodic checks

### Reward Distribution
- Automatically calculate rewards based on usage duration
- Distribute tokens proportional to emission reductions
- Bonus rewards for consistent long-term usage
- Penalty mechanisms for non-compliance or technology abandonment

### Impact Tracking
- Monitor total emission reductions across all participants
- Track aggregate clean cooking adoption rates
- Calculate community-level environmental impact
- Generate verifiable impact reports

### Administrator Functions
- Add or remove verified household assessors
- Update reward multipliers and emission baselines
- Pause or resume reward distributions
- Manage technology approval lists

## Technology Types Supported

- Electric induction cookers
- Biogas digesters and stoves
- Solar thermal cookers
- Improved biomass stoves with emission controls
- LPG systems with efficient burners

## Reward Mechanism

Rewards are calculated based on:
1. Technology type and emission reduction potential
2. Duration of continuous clean cooking usage
3. Verification frequency and compliance history
4. Household size and cooking energy consumption baseline

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Contract Deployment

Deploy the contract to testnet or mainnet following standard Clarinet deployment procedures.

## Usage

### Register a Household
Administrator registers households after initial technology installation verification.

### Submit Usage Reports
Households or field assessors submit periodic usage verification reports.

### Claim Rewards
Households claim accumulated rewards after verification periods.

### Query Statistics
Anyone can query aggregate statistics on adoption and impact.

## Security Considerations

- Only authorized assessors can verify household compliance
- Contract owner can pause distributions in case of security issues
- Households cannot double-claim rewards for the same period
- All emission calculations use verified baseline data

## Contributing

This project aims to support global clean energy transition goals and welcomes contributions from environmental organizations and blockchain developers.

## License

Open source - designed for public good initiatives
