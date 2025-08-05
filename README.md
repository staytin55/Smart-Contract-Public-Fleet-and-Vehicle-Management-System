# Smart Contract Public Fleet and Vehicle Management System

A comprehensive blockchain-based system for managing government vehicle fleets, built on the Stacks blockchain using Clarity smart contracts.

## System Overview

This system consists of five interconnected smart contracts that handle different aspects of public fleet management:

### 1. Vehicle Maintenance Scheduling Contract (`vehicle-maintenance.clar`)
- Tracks service schedules for police cars, fire trucks, and municipal vehicles
- Manages maintenance records and upcoming service requirements
- Monitors vehicle condition and service history

### 2. Fuel Consumption Monitoring Contract (`fuel-monitoring.clar`)
- Records fuel usage across the entire fleet
- Identifies efficiency improvement opportunities
- Tracks fuel costs and consumption patterns

### 3. Vehicle Replacement Planning Contract (`replacement-planning.clar`)
- Forecasts vehicle replacement needs based on usage and condition
- Manages replacement budgets and timelines
- Tracks vehicle depreciation and lifecycle costs

### 4. Driver Certification Tracking Contract (`driver-certification.clar`)
- Ensures government employees have valid licenses
- Tracks specialized vehicle training requirements
- Manages certification renewals and compliance

### 5. Vehicle Accident Reporting Contract (`accident-reporting.clar`)
- Documents incidents involving government vehicles
- Tracks insurance claims and settlements
- Maintains accident history and safety records

## Key Features

- **Decentralized Management**: All fleet data stored on blockchain for transparency
- **Role-Based Access**: Different permission levels for fleet managers, drivers, and administrators
- **Audit Trail**: Immutable records of all fleet activities
- **Cost Tracking**: Comprehensive monitoring of fleet-related expenses
- **Compliance Management**: Automated tracking of regulatory requirements

## Data Types

### Vehicle Information
- Vehicle ID (unique identifier)
- Vehicle type (police, fire, municipal)
- Make, model, year
- VIN number
- Current mileage
- Status (active, maintenance, retired)

### Maintenance Records
- Service type and description
- Service date and mileage
- Cost and vendor information
- Next service due date

### Fuel Records
- Fill-up date and location
- Gallons purchased and cost
- Odometer reading
- Fuel efficiency calculations

### Driver Information
- Employee ID and name
- License number and expiration
- Certifications and training records
- Vehicle assignments

### Accident Records
- Incident date and location
- Vehicles involved
- Damage assessment
- Insurance claim information

## Contract Interactions

While contracts operate independently, they share common data structures for:
- Vehicle identification and basic information
- Employee/driver identification
- Cost tracking and budgeting
- Timestamp and audit logging

## Security Features

- Multi-signature requirements for high-value transactions
- Role-based access control
- Input validation and error handling
- Emergency pause functionality for administrators

## Getting Started

1. Deploy contracts to Stacks testnet/mainnet
2. Initialize with fleet administrator principal
3. Register vehicles and drivers
4. Begin recording maintenance, fuel, and operational data

## Testing

Run the test suite with:
\`\`\`bash
npm test
\`\`\`

Tests cover all contract functions, error conditions, and integration scenarios.

## Deployment

Use Clarinet for local development and testing:
\`\`\`bash
clarinet check
clarinet test
clarinet deploy
\`\`\`

## License

MIT License - See LICENSE file for details
