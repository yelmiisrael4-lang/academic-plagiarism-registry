
## Overview

This smart contract provides an immutable registry where academic authors can register their original work with cryptographic proof of creation time. Each submission is timestamped on the blockchain, creating an irrefutable record of when content was first registered.

## Core Features

### Work Registration
- Submit original academic content with SHA-256 hash
- Automatic blockchain timestamping
- Permanent authorship record
- Support for multiple authors per work

### Verification System
- Query work registration details by hash
- Check authorship claims
- Retrieve submission timestamps
- Validate content originality

### Author Management
- Track all submissions per author
- Maintain submission history
- Count total works per author
- Public author profiles

### Anti-Plagiarism Tools
- Pre-submission checks for existing work
- Hash-based duplicate detection
- Authorship dispute resolution data
- Historical submission tracking

## Technical Details

**Data Storage:**
- Works indexed by content hash (SHA-256)
- Author profiles with submission counts
- Blockchain height for temporal proof
- Metadata including titles and abstracts

**Privacy:**
- Only content hashes stored on-chain
- Original documents remain off-chain
- Authors control submission visibility
- Optional metadata disclosure

## Use Cases

1. **Academic Researchers**: Register papers, theses, and research notes before publication
2. **Students**: Timestamp assignments and coursework to prove submission dates
3. **Institutions**: Verify student work originality
4. **Publishers**: Check manuscript originality before acceptance
5. **Legal Disputes**: Provide blockchain evidence for authorship claims

## How It Works

1. Author generates SHA-256 hash of their original work
2. Hash is submitted to the contract with metadata (title, abstract, keywords)
3. Contract records hash, author, timestamp, and block height
4. Work is permanently registered and searchable
5. Future submissions are checked against existing hashes
6. Anyone can verify when content was first registered

## Security Features

- Immutable registration records
- Cryptographic hash verification
- Blockchain-based timestamps
- Public audit trail
- No central authority required

## Benefits

- **Proof of Priority**: Establish who created content first
- **Dispute Resolution**: Clear evidence for authorship claims
- **Academic Integrity**: Discourage plagiarism through transparency
- **Institutional Trust**: Verifiable submission records
- **Global Access**: Available to researchers worldwide

## Contract Functions

### Public Functions
- `register-work`: Submit original work with metadata
- `add-co-author`: Add collaborators to existing work
- `verify-work`: Check if content hash exists in registry
- `get-work-details`: Retrieve full registration information
- `get-author-works`: List all works by specific author
- `get-author-count`: Get total submissions per author
- `check-authorship`: Verify if address is listed as author

### Read-Only Functions
- `is-work-registered`: Boolean check for hash existence
- `get-registration-time`: Retrieve submission timestamp
- `get-primary-author`: Get original submitter address
- `count-authors`: Number of authors on specific work

## Installation

```bash
clarinet new academic-plagiarism-registry
cd academic-plagiarism-registry
clarinet check
```

## Testing

```bash
clarinet test
```

## Deployment

```bash
clarinet deploy
```

## License

MIT License - Free for academic and commercial use
