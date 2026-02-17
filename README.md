# WorkerDAO

Workplace democracy infrastructure enabling on-chain contract ratification and batch vote aggregation on the Stacks blockchain.

## Overview

WorkerDAO is a decentralized governance system built with Clarity smart contracts that enables workplace democracy through on-chain proposal creation, voting, and contract ratification. The system provides a transparent, immutable framework for workers to collectively make decisions about workplace contracts and proposals.

## Features

- **Decentralized Membership Management**: Owner-controlled member addition and removal with on-chain tracking
- **Proposal System**: Create, vote on, and execute workplace proposals with embedded contract hashes
- **Democratic Voting**: Simple majority voting mechanism with one vote per member
- **Batch Vote Aggregation**: Efficient processing of multiple votes in a single transaction
- **Time-Based Voting Periods**: Automatic voting windows of approximately 1 week (1008 blocks)
- **Proposal Finalization**: Automated result calculation and execution after voting closes
- **Transparent Tracking**: Complete on-chain history of proposals, votes, and outcomes
- **Member-Only Participation**: Access control ensuring only authorized DAO members can participate

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Parameters
- **Voting Period**: 1008 blocks (approximately 1 week at 10 minutes per block)
- **Vote Weight**: Equal weight (1 vote per member)
- **Consensus Mechanism**: Simple majority (yes votes > no votes)
- **Batch Size**: Up to 50 votes per batch transaction

### Data Structures

#### Proposals
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  contract-hash: (buff 32),
  yes-votes: uint,
  no-votes: uint,
  start-block: uint,
  end-block: uint,
  executed: bool,
  passed: bool
}
```

#### Votes
```clarity
{
  vote: bool,
  weight: uint
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WorkerDAO
```

2. Navigate to the contract directory:
```bash
cd WorkerDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

## Usage Examples

### Adding Members

Only the contract owner can add members to the DAO:

```clarity
(contract-call? .WorkerDAO add-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Creating a Proposal

Members can create proposals with a title, description, and contract hash:

```clarity
(contract-call? .WorkerDAO create-proposal
  "New Remote Work Policy"
  "Proposal to implement flexible remote work arrangements for all team members"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Voting on a Proposal

Members cast their votes during the active voting period:

```clarity
;; Vote YES on proposal #1
(contract-call? .WorkerDAO vote u1 true)

;; Vote NO on proposal #1
(contract-call? .WorkerDAO vote u1 false)
```

### Batch Voting

Submit multiple votes efficiently:

```clarity
(contract-call? .WorkerDAO batch-vote
  u1
  (list 'ST1... 'ST2... 'ST3...)
  (list true true false))
```

### Finalizing a Proposal

After the voting period ends, any member can finalize:

```clarity
(contract-call? .WorkerDAO finalize-proposal u1)
```

### Executing a Passed Proposal

Execute a proposal that has been finalized and passed:

```clarity
(contract-call? .WorkerDAO execute-proposal u1)
```

### Reading Proposal Data

Query proposal information:

```clarity
;; Get full proposal details
(contract-call? .WorkerDAO get-proposal u1)

;; Get proposal status
(contract-call? .WorkerDAO get-proposal-status u1)

;; Check vote for specific member
(contract-call? .WorkerDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total proposal count
(contract-call? .WorkerDAO get-proposal-count)

;; Get member count
(contract-call? .WorkerDAO get-member-count)

;; Check if address is a member
(contract-call? .WorkerDAO check-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `add-member (new-member principal)`
Adds a new member to the DAO. Only callable by contract owner.

**Parameters:**
- `new-member`: Principal address of the new member

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-already-member` (u107): Address is already a member

#### `remove-member (member principal)`
Removes a member from the DAO. Only callable by contract owner.

**Parameters:**
- `member`: Principal address of the member to remove

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-not-a-member` (u106): Address is not a member

#### `create-proposal (title description contract-hash)`
Creates a new proposal for voting.

**Parameters:**
- `title`: Proposal title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `contract-hash`: 32-byte hash of the contract being ratified

**Returns:** `(ok proposal-id)` on success

**Errors:**
- `err-not-a-member` (u106): Caller is not a member
- `err-invalid-proposal` (u105): Title is empty

#### `vote (proposal-id vote-choice)`
Cast a vote on an active proposal.

**Parameters:**
- `proposal-id`: ID of the proposal
- `vote-choice`: true for YES, false for NO

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-a-member` (u106): Caller is not a member
- `err-proposal-not-found` (u102): Proposal does not exist
- `err-voting-closed` (u104): Voting period has ended or not started
- `err-already-voted` (u103): Member has already voted

#### `batch-vote (proposal-id voters votes-list)`
Submit multiple votes in a single transaction.

**Parameters:**
- `proposal-id`: ID of the proposal
- `voters`: List of up to 50 voter principals
- `votes-list`: List of up to 50 corresponding vote choices

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-a-member` (u106): Caller is not a member
- `err-proposal-not-found` (u102): Proposal does not exist
- `err-voting-closed` (u104): Voting period has ended

#### `finalize-proposal (proposal-id)`
Finalize a proposal after voting period ends.

**Parameters:**
- `proposal-id`: ID of the proposal to finalize

**Returns:** `(ok passed)` where passed is true/false

**Errors:**
- `err-not-a-member` (u106): Caller is not a member
- `err-proposal-not-found` (u102): Proposal does not exist or already executed
- `err-voting-closed` (u104): Voting period has not ended yet

#### `execute-proposal (proposal-id)`
Execute a finalized and passed proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-a-member` (u106): Caller is not a member
- `err-proposal-not-found` (u102): Proposal does not exist
- `err-voting-closed` (u104): Proposal not finalized
- `err-proposal-not-passed` (u108): Proposal did not pass

### Read-Only Functions

#### `get-proposal (proposal-id)`
Retrieve complete proposal data.

**Returns:** `(ok (some proposal-data))` or `(ok none)`

#### `get-vote (proposal-id voter)`
Get vote details for a specific voter on a proposal.

**Returns:** `(ok (some vote-data))` or `(ok none)`

#### `check-member (account)`
Check if an address is a DAO member.

**Returns:** `(ok true)` or `(ok false)`

#### `get-proposal-count ()`
Get total number of proposals created.

**Returns:** `(ok uint)`

#### `get-member-count ()`
Get total number of DAO members.

**Returns:** `(ok uint)`

#### `get-proposal-status (proposal-id)`
Get current status of a proposal.

**Returns:**
```clarity
(ok {
  is-active: bool,
  yes-votes: uint,
  no-votes: uint,
  executed: bool,
  passed: bool
})
```

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `WorkerDAO_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
cd WorkerDAO_contract
clarinet integrate
```

3. Verify deployment:
```bash
clarinet console
```

### Mainnet Deployment

1. Configure mainnet settings in `WorkerDAO_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy the contract:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on the Stacks Explorer

### Post-Deployment Steps

1. Add initial DAO members using `add-member`
2. Test proposal creation and voting
3. Document the deployed contract address
4. Set up monitoring for contract events

## Development

### Running Tests

```bash
cd WorkerDAO_contract
clarinet test
```

### Local Console

```bash
clarinet console
```

### Check Contract

```bash
clarinet check
```

## Security Notes

### Access Control
- **Owner Privileges**: The contract owner has exclusive rights to add/remove members. Ensure the owner key is stored securely using hardware wallets or multi-signature solutions.
- **Member Verification**: All voting and proposal functions require valid DAO membership.

### Voting Integrity
- **Double-Voting Prevention**: The contract prevents members from voting multiple times on the same proposal.
- **Immutable Votes**: Once cast, votes cannot be changed or retracted.
- **Time-Locked Execution**: Proposals cannot be finalized until the voting period expires.

### Known Limitations
- **Batch Vote Implementation**: The current batch-vote function is simplified and requires full implementation for production use.
- **No Vote Delegation**: Members cannot delegate their voting power to other members.
- **Fixed Voting Period**: All proposals have the same voting duration (1008 blocks).
- **Simple Majority**: Uses basic majority voting without quorum requirements.

### Best Practices
1. **Proposal Creation**: Include comprehensive descriptions and verify contract hashes before submission.
2. **Voting Period**: Allow sufficient time for all members to participate (default ~1 week).
3. **Member Management**: Regularly audit the member list and remove inactive participants.
4. **Proposal Execution**: Verify proposal passage before attempting execution.
5. **Contract Hashes**: Use cryptographic hashes to ensure contract integrity and prevent tampering.

### Audit Status
This contract has not undergone a formal security audit. Use at your own risk and consider professional auditing before mainnet deployment with significant value.

## License

This project is licensed under the MIT License.

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes with clear commit messages
4. Add tests for new functionality
5. Ensure all tests pass with `clarinet test`
6. Submit a pull request

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Version History

- **v1.0.0**: Initial release with core DAO functionality
  - Member management
  - Proposal creation and voting
  - Batch vote aggregation support
  - Proposal finalization and execution
