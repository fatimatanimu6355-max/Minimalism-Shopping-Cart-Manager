## Summary

This PR introduces two fully functional Clarity smart contracts that form the core of the Minimalism-Shopping-Cart-Manager system. These contracts provide blockchain-based tracking for the paradoxical minimalist lifestyle journey.

## Changes

### New Contracts

#### 1. declutter-to-purchase-transpiler.clar (254 lines)

A smart contract that bridges the gap between decluttering intentions and organizational product purchases.

**Features:**
- User profile management with budget tracking
- Declutter item registration and categorization
- Purchase recording with budget enforcement
- Category-based product recommendations
- Spending summary and analytics

**Key Functions:**
- `initialize-user-profile` - Set up user account with budget
- `register-declutter-item` - Log items intended for decluttering
- `record-purchase` - Track organizational product purchases
- `update-budget` - Modify spending limits
- `get-spending-summary` - View budget vs actual spending

#### 2. aspirational-aesthetic-profiler.clar (350 lines)

A contract that maps aesthetic aspirations to financial reality through transparent monthly tracking.

**Features:**
- Aesthetic profile creation with style preferences
- Inspiration source logging (Pinterest, Instagram, etc.)
- Monthly purchase tracking with budget comparison
- Financial confession generation
- Aesthetic trend analytics

**Key Functions:**
- `create-aesthetic-profile` - Initialize user aesthetic preferences
- `log-inspiration-source` - Record inspirational content sources
- `record-monthly-purchase` - Track purchases toward aesthetic goals
- `generate-confession` - Create monthly financial transparency entries
- `get-aspiration-gap` - Calculate budget vs spending differences

## Technical Details

### Data Structures

**declutter-to-purchase-transpiler:**
- User profiles with decluttering statistics
- Item tracking with categorization
- Purchase records with related items
- Category-based recommendations

**aspirational-aesthetic-profiler:**
- Aesthetic profiles with style tracking
- Inspiration source cataloging
- Monthly purchase aggregation
- Confession records with guilt metrics
- Aesthetic trend tracking

### Contract Validation

All contracts pass `clarinet check` with valid Clarity syntax. The implementation uses:
- Proper error handling with custom error codes
- Data validation and authorization checks
- Read-only functions for safe data access
- Public functions with state modifications
- Efficient data maps for scalability

### Security Features

- Principal-based ownership verification
- Budget limit enforcement
- Authorization checks on sensitive operations
- Input validation for all user data
- Separate read-only and public function domains

## Testing

Contracts include:
- TypeScript test scaffolding
- Comprehensive syntax validation via `clarinet check`
- Ready for unit test implementation

## Lines of Code

- **declutter-to-purchase-transpiler.clar**: 254 lines
- **aspirational-aesthetic-profiler.clar**: 350 lines
- **Total**: 604 lines of Clarity smart contract code

## Impact

These contracts enable:
- Transparent tracking of minimalist lifestyle spending patterns
- Budget management for organizational purchases
- Aspiration-to-reality gap analysis
- Community-driven financial honesty through confessions
- Data-driven insights into consumer behavior

## Documentation

All functions include inline comments explaining purpose and behavior. The README.md provides comprehensive project documentation including architecture, use cases, and interaction patterns.
