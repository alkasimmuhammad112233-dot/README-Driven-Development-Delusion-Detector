# README-Driven Development Delusion Detector

A Clarity smart contract system that analyzes and tracks the gap between documentation promises and actual implementation in software projects.

## Overview

The README-Driven Development Delusion Detector is a blockchain-based analytics platform that helps developers and teams understand the reality gap between their project documentation and actual code implementation. Built on the Stacks blockchain using Clarity smart contracts, this system provides transparent, immutable tracking of project metrics.

## Problem Statement

Many software projects suffer from "README-Driven Development" syndrome where:
- Documentation promises features that don't exist yet
- README files are more aspirational than factual
- "Coming Soon" badges remain indefinitely
- Tech stack claims don't match actual dependencies

This project creates an on-chain reputation system that tracks these discrepancies, helping stakeholders make informed decisions.

## Core Features

### 1. Coming Soon Badge Age Calculator
Tracks and calculates how long features have been marked as "planned," "coming soon," or "in progress" in project roadmaps and documentation.

**Key Capabilities:**
- Register feature promises with timestamps
- Track status changes over time
- Calculate "promise age" metrics
- Generate reputation scores based on delivery patterns

### 2. Aspirational Tech Stack Reality Checker
Compares technologies mentioned in project documentation against actual implementation by analyzing dependency files and codebase composition.

**Key Capabilities:**
- Record claimed technology stacks
- Track actual technology usage
- Calculate discrepancy ratios
- Provide transparency scores for projects

## Smart Contract Architecture

### Contract 1: `coming-soon-badge-age-calculator.clar`
Manages the lifecycle of feature promises and calculates accountability metrics.

**Core Functions:**
- Register new feature promises
- Update feature status
- Calculate promise age
- Generate reputation scores

### Contract 2: `aspirational-tech-stack-reality-checker.clar`
Analyzes and tracks the alignment between claimed and actual technology usage.

**Core Functions:**
- Register technology claims
- Record actual technology usage
- Calculate stack alignment ratios
- Generate transparency metrics

## Technical Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing Framework:** Vitest
- **Language:** TypeScript (for tests)

## Project Structure

```
README-Driven-Development-Delusion-Detector/
├── contracts/              # Clarity smart contracts
├── tests/                  # Contract tests
├── settings/              # Network configurations
├── Clarinet.toml          # Project configuration
├── package.json           # Node dependencies
└── README.md             # This file
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/alkasimmuhammad112233-dot/README-Driven-Development-Delusion-Detector.git
cd README-Driven-Development-Delusion-Detector
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### Registering a Feature Promise

```clarity
(contract-call? .coming-soon-badge-age-calculator 
  register-feature-promise 
  "AI-powered code generation" 
  u1709755200)
```

### Recording Technology Claims

```clarity
(contract-call? .aspirational-tech-stack-reality-checker 
  register-tech-claim 
  "React" 
  "Next.js" 
  "TypeScript")
```

## Development

### Creating New Contracts

```bash
clarinet contract new <contract-name>
```

### Running Tests

```bash
clarinet test
```

### Checking Contracts

```bash
clarinet check
```

## Use Cases

1. **Open Source Project Evaluation**
   - Assess project maturity before adoption
   - Identify over-promising projects
   - Make informed contribution decisions

2. **Investment Due Diligence**
   - Evaluate technical claims in Web3 projects
   - Track delivery consistency
   - Assess team credibility

3. **Developer Accountability**
   - Build on-chain reputation
   - Demonstrate consistent delivery
   - Establish trust with community

4. **Project Management**
   - Track feature delivery timelines
   - Identify planning vs. execution gaps
   - Improve estimation accuracy

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see LICENSE file for details

## Contact

Project maintained by: alkasimmuhammad112233-dot

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

---

**Note:** This project is designed to promote transparency and accountability in software development, not to shame projects. The goal is constructive improvement of the development culture.
