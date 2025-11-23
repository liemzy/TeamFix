# TeamFix

A decentralized protocol for tracking and scoring emergency response team effectiveness on the Stacks blockchain. TeamFix provides transparent, on-chain monitoring of incident resolution times and performance metrics to calculate objective effectiveness scores for emergency response teams.

## Overview

TeamFix enables transparent accountability for emergency response teams by recording incident reports and resolutions on the blockchain. The protocol automatically calculates effectiveness scores based on resolution rates and response times, providing stakeholders with verifiable performance data.

## Features

- **Team Registration**: Contract owner can register emergency response teams with designated leaders
- **Incident Reporting**: Anyone can report incidents and assign them to registered teams
- **On-Chain Resolution Tracking**: Team leaders can mark incidents as resolved, automatically recording response times
- **Automated Effectiveness Scoring**: Dynamic scoring algorithm that weighs resolution rate (50%) and response time (50%)
- **Performance History**: Historical tracking of team performance across all incidents
- **Team Management**: Activate/deactivate teams as needed
- **Transparent Metrics**: Public read-only functions for querying team statistics and scores

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: latest

### Smart Contract Details

**Contract Name**: TeamFix

**Data Structures**:
- Teams: Store team information, performance metrics, and effectiveness scores
- Incidents: Track incident details, timestamps, and resolution status
- Team Leaders: Map team leaders to their teams for authorization
- Performance History: Historical record of response times and score impacts

**Scoring Algorithm**:
The effectiveness score (0-100) is calculated using:
- **Resolution Rate** (50% weight): Percentage of resolved incidents
- **Response Time Score** (50% weight):
  - Excellent (50 points): ≤ 100 blocks
  - Fair (30 points): 101-500 blocks
  - Poor (10 points): > 500 blocks

**Error Codes**:
- `u100`: Owner only operation
- `u101`: Team not found
- `u102`: Incident not found
- `u103`: Incident already resolved
- `u104`: Unauthorized action
- `u105`: Invalid score
- `u106`: Team already exists

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0+)
- Node.js (v18+)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TeamFix
```

2. Install dependencies:
```bash
cd TeamFix_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Deploying the Contract

```bash
clarinet deploy --manifest-path TeamFix_contract/Clarinet.toml
```

### Interacting with the Contract

#### Register a Team

Only the contract owner can register teams:

```clarity
(contract-call? .TeamFix register-team "Firestation Alpha" 'SP2ABC...)
```

Returns: `(ok u1)` - team ID

#### Report an Incident

Anyone can report an incident:

```clarity
(contract-call? .TeamFix report-incident
  u1                              ;; team-id
  u5                              ;; severity (1-10)
  "Building fire at 123 Main St") ;; description
```

Returns: `(ok u1)` - incident ID

#### Resolve an Incident

Only the team leader can resolve incidents assigned to their team:

```clarity
(contract-call? .TeamFix resolve-incident u1)
```

Returns: `(ok (some u75))` - updated effectiveness score

#### Query Team Information

```clarity
(contract-call? .TeamFix get-team-info u1)
```

Returns team data including:
- name
- leader
- total-incidents
- resolved-incidents
- total-response-time
- effectiveness-score
- active status

#### Get Team Effectiveness Score

```clarity
(contract-call? .TeamFix get-team-score u1)
```

Returns: `(ok u75)` - effectiveness score (0-100)

#### Get Average Response Time

```clarity
(contract-call? .TeamFix get-avg-response-time u1)
```

Returns: `(ok u145)` - average response time in blocks

#### Get Resolution Rate

```clarity
(contract-call? .TeamFix get-resolution-rate u1)
```

Returns: `(ok u85)` - resolution rate percentage

## Contract Functions Documentation

### Public Functions

#### `register-team`
```clarity
(define-public (register-team (name (string-ascii 50)) (leader principal)))
```
Registers a new emergency response team. Only contract owner can call.

**Parameters**:
- `name`: Team name (max 50 ASCII characters)
- `leader`: Principal address of the team leader

**Returns**: `(ok team-id)` or error

**Access**: Contract owner only

---

#### `report-incident`
```clarity
(define-public (report-incident (team-id uint) (severity uint) (description (string-ascii 200))))
```
Reports a new incident and assigns it to a team.

**Parameters**:
- `team-id`: ID of the team to handle the incident
- `severity`: Severity level (suggested 1-10)
- `description`: Incident description (max 200 ASCII characters)

**Returns**: `(ok incident-id)` or error

**Access**: Public

---

#### `resolve-incident`
```clarity
(define-public (resolve-incident (incident-id uint)))
```
Marks an incident as resolved and updates team metrics.

**Parameters**:
- `incident-id`: ID of the incident to resolve

**Returns**: `(ok effectiveness-score)` or error

**Access**: Team leader of assigned team only

---

#### `deactivate-team`
```clarity
(define-public (deactivate-team (team-id uint)))
```
Deactivates a team (prevents new incident assignments).

**Parameters**:
- `team-id`: ID of the team to deactivate

**Returns**: `(ok true)` or error

**Access**: Contract owner only

---

#### `reactivate-team`
```clarity
(define-public (reactivate-team (team-id uint)))
```
Reactivates a previously deactivated team.

**Parameters**:
- `team-id`: ID of the team to reactivate

**Returns**: `(ok true)` or error

**Access**: Contract owner only

---

### Read-Only Functions

#### `get-team-info`
```clarity
(define-read-only (get-team-info (team-id uint)))
```
Retrieves complete team information including all metrics.

**Returns**: Team data map or none

---

#### `get-incident-info`
```clarity
(define-read-only (get-incident-info (incident-id uint)))
```
Retrieves complete incident details.

**Returns**: Incident data map or none

---

#### `get-team-score`
```clarity
(define-read-only (get-team-score (team-id uint)))
```
Gets the current effectiveness score for a team.

**Returns**: `(ok score)` or error

---

#### `get-team-by-leader`
```clarity
(define-read-only (get-team-by-leader (leader principal)))
```
Finds the team ID associated with a leader principal.

**Returns**: `(ok (some team-id))` or `(ok none)`

---

#### `get-avg-response-time`
```clarity
(define-read-only (get-avg-response-time (team-id uint)))
```
Calculates average response time for a team in blocks.

**Returns**: `(ok avg-time)` or error

---

#### `get-resolution-rate`
```clarity
(define-read-only (get-resolution-rate (team-id uint)))
```
Calculates the percentage of resolved incidents.

**Returns**: `(ok rate)` or error (0-100)

---

#### `get-team-count`
```clarity
(define-read-only (get-team-count))
```
Gets the total number of registered teams.

**Returns**: `(ok count)`

---

#### `get-incident-count`
```clarity
(define-read-only (get-incident-count))
```
Gets the total number of reported incidents.

**Returns**: `(ok count)`

---

#### `get-contract-owner`
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner's principal.

**Returns**: `(ok principal)`

---

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
cd TeamFix_contract
clarinet console
```

2. Test contract functions interactively in the console

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Note the contract address for future interactions

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update configuration for mainnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment and test with small transactions first

### Post-Deployment

After deployment:

1. Register initial emergency response teams
2. Document team IDs and leader addresses
3. Set up monitoring for incident reports
4. Establish processes for team leaders to resolve incidents
5. Create dashboards to display team effectiveness scores

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to register teams and manage team status
- **Team Leaders**: Can only resolve incidents assigned to their team
- **Public**: Can report incidents and query all team data

### Best Practices

1. **Leader Principal Security**: Keep team leader private keys secure; they control incident resolution
2. **Contract Owner Keys**: Protect owner keys as they control team registration and activation
3. **Incident Validation**: Consider implementing off-chain validation before reporting incidents
4. **Score Manipulation**: The scoring algorithm is deterministic and cannot be manipulated once incidents are recorded
5. **Immutability**: All incident data is permanently recorded on-chain; ensure accuracy before submission

### Known Limitations

- **No Incident Editing**: Once reported, incidents cannot be modified or deleted
- **Single Leader**: Each team can only have one leader principal
- **Resolution Finality**: Once resolved, incidents cannot be reopened
- **Score Recalculation**: Scores are only updated when incidents are resolved
- **Team Name Uniqueness**: The contract does not enforce unique team names (only unique leaders)

### Audit Recommendations

Before production use, consider:

1. Professional smart contract audit
2. Formal verification of scoring algorithm
3. Stress testing with high incident volumes
4. Testing edge cases (e.g., extremely long response times)
5. Review of access control patterns

## Development

### Project Structure

```
TeamFix/
├── README.md
└── TeamFix_contract/
    ├── Clarinet.toml          # Clarinet configuration
    ├── package.json           # Node dependencies
    ├── contracts/
    │   └── TeamFix.clar       # Main smart contract
    └── tests/
        └── TeamFix.test.ts    # Test suite
```

### Running Tests

The project uses Vitest with the Clarinet SDK for testing:

```bash
# Run all tests
npm test

# Run tests with coverage and cost analysis
npm run test:report

# Watch mode (auto-run on file changes)
npm run test:watch
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

ISC

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Roadmap

Potential future enhancements:

- Multi-signature team leadership
- Weighted severity scoring
- Time-based score decay
- Team performance comparisons
- Incident categorization
- Integration with external oracles for automated incident detection
- Reputation system for incident reporters
- Batch incident operations
