# Blue Carbon Tracking System

## Overview

This PR introduces a comprehensive smart contract system for tracking mangrove restoration efforts, carbon sequestration, and coastal protection benefits on the Stacks blockchain.

## Contracts Implemented

### 1. restoration-registry.clar (232 lines)
Manages mangrove restoration site registration and monitoring:
- Site registration with geographic coordinates and metadata
- Species planting records with quantity and density tracking
- Survival rate monitoring and temporal updates
- Multi-stakeholder authorization for site management
- Health score tracking through monitoring records

**Key Features:**
- Coordinate validation for latitude/longitude
- Site manager authorization system
- Species-level survival rate calculations
- Active/inactive site status management

### 2. carbon-oracle.clar (293 lines)
Handles environmental data feeds with verification:
- Authorized oracle management with reputation scoring
- Biomass measurement submissions (above-ground and below-ground)
- Soil carbon sampling data integration
- Multi-verifier validation workflows
- Data freshness and quality assurance

**Key Features:**
- Oracle authorization and reputation tracking
- Biomass and soil carbon data validation
- Verification record management
- Data validity period enforcement
- Oracle statistics and performance tracking

### 3. coastal-defense-metrics.clar (306 lines)
Quantifies ecosystem services from mangrove coastal protection:
- Wave attenuation measurement and calculation
- Erosion prevention quantification
- Storm surge event recording
- Infrastructure protection value assessment
- Baseline establishment for monitoring

**Key Features:**
- Automated attenuation percentage calculations
- Sediment retention tracking
- Protected infrastructure valuation
- Storm event effectiveness measurement
- Authorized monitor system

### 4. carbon-credit-minting.clar (303 lines)
Generates verified blue carbon credits from sequestration data:
- Sequestration claim submission workflow
- Multi-verifier validation process
- Credit minting based on verified data
- Credit transfer and trading functionality
- Credit retirement for offset claims
- Balance tracking per owner

**Key Features:**
- Claim verification workflow
- Credit lifecycle management (minting, transfer, retirement)
- Total minted and retired credit tracking
- Active credit calculation
- Credit metadata URI support

### 5. community-stewardship.clar (366 lines)
Rewards local communities for conservation activities:
- Community group registration and management
- Member enrollment and tracking
- Stewardship task creation and assignment
- Monitoring and protection activity recording
- Reputation-based bonus rewards
- Reward pool management

**Key Features:**
- Community-based task management
- Activity verification and reward calculation
- Reputation scoring system
- Automated bonus calculations
- Task lifecycle (open, in-progress, completed)

## Technical Implementation

### Architecture Decisions
- **No Cross-Contract Calls**: All contracts are self-contained to ensure simplicity and reduce complexity
- **Role-Based Access Control**: Each contract implements appropriate authorization checks
- **Data Integrity**: Comprehensive validation on all inputs
- **Transparency**: All data stored on-chain for public verification

### Data Structures
- **Maps**: Efficient key-value storage for entities (sites, credits, activities)
- **Data Variables**: Track global counters and configuration
- **Optional Types**: Handle nullable fields (e.g., assigned members, completion dates)

### Error Handling
- Unique error codes per contract (100s, 200s, 300s, 400s, 500s)
- Descriptive error constants for debugging
- Input validation before state changes

## Environmental Impact

This system enables:
- **Transparent Carbon Accounting**: Verifiable blue carbon sequestration tracking
- **Ecosystem Service Valuation**: Quantified coastal protection benefits
- **Community Empowerment**: Direct rewards for conservation efforts
- **Carbon Credit Generation**: Tradeable verified carbon offsets
- **Scientific Data Integration**: Oracle-based environmental measurements

## Testing & Validation

All contracts have been validated with `clarinet check`:
- ✅ 5 contracts checked successfully
- ✅ No syntax errors
- ✅ All functions properly typed
- ✅ Line endings normalized to LF

## Use Cases

1. **Conservation Organizations**: Register restoration sites and track progress
2. **Scientific Institutions**: Submit verified environmental measurements
3. **Carbon Credit Buyers**: Purchase verified blue carbon offsets
4. **Local Communities**: Earn rewards for stewardship activities
5. **Researchers**: Access transparent restoration and carbon data
6. **Coastal Managers**: Monitor wave attenuation and erosion prevention

## Future Enhancements

Potential extensions (outside scope of this PR):
- Cross-contract integration for unified workflows
- Token-based reward system for communities
- NFT certificates for carbon credits
- Advanced analytics and reporting functions
- Integration with external carbon registries

## Code Quality

- **Total Lines**: 1,500+ lines of production Clarity code
- **Documentation**: Comprehensive inline comments
- **Naming**: Clear, descriptive function and variable names
- **Structure**: Organized with constants, data structures, private helpers, public functions, and read-only functions

## Deployment Notes

Each contract operates independently and can be deployed separately. Recommended deployment order:
1. restoration-registry (foundational site tracking)
2. carbon-oracle (data feeds)
3. coastal-defense-metrics (ecosystem services)
4. carbon-credit-minting (credit generation)
5. community-stewardship (rewards)

---

**Contributing to global mangrove restoration, one block at a time** 🌊🌳
