# TimeVault - Temporal Asset Storage System

A Clarity smart contract for secure time-locked asset distribution across multiple timelines. TimeVault enables chrononauts to create temporal vaults, distribute assets to beneficiaries across different time eras, and manage time-travel operations with watcher oversight.

## Overview

TimeVault provides a decentralized system for managing temporal asset storage and distribution. Chrononauts can establish vaults monitored by watchers, allocate asset shares to beneficiaries across different time periods, and track temporal jump activity. The protocol enforces share limits, validates time eras, and ensures secure timeline sealing.

## Features

- **Temporal Vault Creation**: Chrononauts can initialize vaults under watcher supervision
- **Cross-Timeline Asset Distribution**: Distribute asset shares to beneficiaries across different time eras
- **Temporal Jump Logging**: Track chrononaut time-travel activity and stasis periods
- **Timeline Sealing**: Watchers can permanently lock timelines to prevent further modifications
- **Validation System**: Enforces share limits and time era standards

## Time Eras

The protocol supports five distinct temporal classifications:

1. **ANCIENT** - Pre-medieval civilizations
2. **MEDIEVAL** - Middle ages period
3. **INDUSTRIAL** - Industrial revolution era
4. **MODERN** - Contemporary timeline
5. **FUTURE** - Post-modern timelines

## Constants

- **MAX_SHARE_AMOUNT**: 100 shares maximum per vault
- **MIN_SHARE_AMOUNT**: 1 share minimum
- **MIN_STASIS_DURATION**: 2,592,000 blocks (default stasis period)

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u600 | ERR-NOT-CHRONONAUT | Caller is not authorized as chrononaut |
| u601 | ERR-VAULT-EXISTS | Vault already exists for this chrononaut |
| u602 | ERR-VAULT-NOT-FOUND | Vault not found for specified chrononaut |
| u603 | ERR-INVALID-BENEFICIARY | Invalid beneficiary assignment |
| u604 | ERR-TIMELINE-LOCKED | Operation not allowed on sealed timeline |
| u605 | ERR-INVALID-WATCHER | Invalid watcher assignment |
| u606 | ERR-INVALID-ERA | Time era not recognized |
| u607 | ERR-INVALID-SHARE | Share allocation exceeds maximum limit |

## Public Functions

### initialize-vault

```clarity
(initialize-vault (watcher principal))
```

Creates a new temporal vault for the transaction sender (chrononaut) under the supervision of a designated watcher.

**Parameters:**
- `watcher`: Principal address of the supervising watcher

**Requirements:**
- Watcher cannot be the same as chrononaut
- Chrononaut must not already have a vault

**Returns:** `(response bool uint)`

---

### distribute-assets

```clarity
(distribute-assets (beneficiary principal) (amount uint) (era (string-ascii 10)) (note (optional (string-utf8 256))))
```

Distributes asset shares to a beneficiary in a specific time era with an optional temporal note.

**Parameters:**
- `beneficiary`: Principal address of the asset recipient
- `amount`: Number of shares to distribute (1-100)
- `era`: Time era classification (must be one of the valid TIME-ERAS)
- `note`: Optional temporal message (max 256 UTF-8 characters)

**Requirements:**
- Beneficiary cannot be the chrononaut
- Timeline must not be sealed
- Valid time era required
- Total share allocation cannot exceed MAX_SHARE_AMOUNT

**Returns:** `(response bool uint)`

**Note:** If an invalid share amount is provided, it will be sanitized to MIN_SHARE_AMOUNT (1).

---

### temporal-jump

```clarity
(temporal-jump (stasis (optional uint)))
```

Records a temporal jump entry for the chrononaut with jump time and stasis duration.

**Parameters:**
- `stasis`: Optional stasis duration in blocks (defaults to min-stasis-duration if not provided)

**Returns:** `(response bool uint)`

---

### seal-timeline

```clarity
(seal-timeline (chrononaut principal))
```

Permanently seals a chrononaut's timeline, preventing further asset distributions. Can only be called by the designated watcher.

**Parameters:**
- `chrononaut`: Principal address of the chrononaut whose timeline will be sealed

**Requirements:**
- Caller must be the assigned watcher
- Timeline must not already be sealed

**Returns:** `(response bool uint)`

**Effects:**
- Sets `locked` to true
- Sets `active` to false
- Updates last-sync timestamp
- Prevents all future asset distributions

---

## Read-Only Functions

### get-vault

```clarity
(get-vault (chrononaut principal))
```

Retrieves temporal vault information for a specific chrononaut.

**Returns:** `(optional { active: bool, watcher: principal, last-sync: uint, locked: bool, total-shares: uint })`

---

### get-distribution

```clarity
(get-distribution (chrononaut principal) (beneficiary principal))
```

Retrieves asset distribution details for a specific beneficiary under a chrononaut.

**Returns:** `(optional { share-amount: uint, time-era: (string-ascii 10), temporal-note: (optional (string-utf8 256)) })`

---

### is-vault-operational

```clarity
(is-vault-operational (chrononaut principal))
```

Checks if a temporal vault is currently operational (active but not locked).

**Returns:** `bool`

---

## Data Structures

### Temporal Vaults Map

Stores vault information indexed by chrononaut principal:

```clarity
{
    active: bool,           // Whether vault is active
    watcher: principal,     // Supervising watcher
    last-sync: uint,        // Block height of last synchronization
    locked: bool,           // Whether timeline is sealed
    total-shares: uint      // Total shares distributed
}
```

### Asset Distributions Map

Stores asset distributions indexed by chrononaut and beneficiary principals:

```clarity
{
    share-amount: uint,                        // Number of shares
    time-era: (string-ascii 10),              // Assigned time era
    temporal-note: (optional (string-utf8 256)) // Optional temporal message
}
```

### Chrononaut Activity Map

Stores temporal jump information indexed by chrononaut principal:

```clarity
{
    last-jump: uint,        // Block height of last temporal jump
    stasis-period: uint     // Duration of stasis in blocks
}
```

## Usage Example

```clarity
;; 1. Chrononaut initializes a temporal vault with a watcher
(contract-call? .timevault initialize-vault 'ST1WATCHER...)

;; 2. Chrononaut distributes assets to beneficiaries across time eras
(contract-call? .timevault distribute-assets 
    'ST1BENEFICIARY1... 
    u15 
    "ANCIENT" 
    (some u"Preserve knowledge for ancient civilizations"))

(contract-call? .timevault distribute-assets 
    'ST1BENEFICIARY2... 
    u30 
    "FUTURE" 
    (some u"Investment in post-singularity economy"))

(contract-call? .timevault distribute-assets 
    'ST1BENEFICIARY3... 
    u20 
    "MODERN" 
    (some u"Contemporary timeline allocation"))

;; 3. Chrononaut records temporal jump activity
(contract-call? .timevault temporal-jump (some u5000000))

;; 4. Query vault status
(contract-call? .timevault get-vault 'ST1CHRONONAUT...)

;; 5. Check specific distribution
(contract-call? .timevault get-distribution 'ST1CHRONONAUT... 'ST1BENEFICIARY1...)

;; 6. Watcher seals the timeline (irreversible)
(contract-call? .timevault seal-timeline 'ST1CHRONONAUT...)

;; 7. Verify vault is no longer operational
(contract-call? .timevault is-vault-operational 'ST1CHRONONAUT...)
```

## Workflow

### 1. Vault Initialization Phase
- Chrononaut creates temporal vault
- Designates trusted watcher for oversight
- Vault becomes active and operational

### 2. Asset Distribution Phase
- Chrononaut distributes shares to multiple beneficiaries
- Each distribution assigned to specific time era
- Optional temporal notes provide context
- Total shares tracked and validated

### 3. Temporal Activity Tracking
- Chrononauts log temporal jumps
- Stasis periods recorded
- Activity history maintained

### 4. Timeline Sealing Phase
- Watcher permanently locks timeline
- No further distributions possible
- Vault becomes inactive
- Final state preserved

## Security Considerations

1. **Watcher Authorization**: Only the designated watcher can seal a timeline
2. **Share Limits**: Total share allocation is capped at 100 per vault
3. **Self-Distribution Prevention**: Chrononauts cannot distribute assets to themselves
4. **Timeline Finality**: Once sealed, timelines cannot be reactivated or modified
5. **Input Sanitization**: Invalid share amounts are automatically corrected to minimum value
6. **Era Validation**: Only predefined time eras are accepted to maintain consistency

## Use Cases

### Estate Planning Across Timelines
Distribute inheritance across different temporal periods for descendants in various eras.

### Temporal Investment Strategies
Allocate resources across multiple timelines to diversify temporal risk.

### Knowledge Preservation
Ensure critical information reaches beneficiaries in specific historical periods.

### Cross-Era Resource Management
Coordinate asset distribution between interconnected temporal zones.

## Comparison with Traditional Contracts

| Feature | TimeVault | Traditional Vault |
|---------|-----------|-------------------|
| Temporal Assignment | ✅ Multi-era support | ❌ Single timeline only |
| Watcher Oversight | ✅ Designated monitors | ❌ No oversight role |
| Timeline Sealing | ✅ Permanent locking | ❌ Standard locks only |
| Jump Tracking | ✅ Temporal activity logs | ❌ No time-travel support |
| Era Validation | ✅ Predefined periods | ❌ No temporal context |

## Development Notes

- Built using Clarity smart contract language
- Block height serves as temporal coordinate system
- All share amounts are validated and sanitized
- Time eras are restricted to predefined list for consistency
- Timeline sealing is irreversible by design

## Advanced Features

### Share Reallocation
Chrononauts can modify existing distributions before timeline sealing by calling `distribute-assets` again with the same beneficiary. The contract automatically:
- Calculates the difference in shares
- Updates total allocation
- Maintains share limit compliance

### Stasis Period Management
Temporal jumps can specify custom stasis durations, allowing flexible time-travel scheduling while maintaining default minimums for safety.
