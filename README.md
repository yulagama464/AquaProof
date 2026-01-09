## Overview

AquaProof is a decentralized water quality monitoring and verification system built on the Stacks blockchain. This IoT-based oracle solution enables real-time water purity verification, quality assessments, and safety monitoring through connected sensors and smart contracts.

## 🌟 Features

### Core Functionality
- **IoT Device Registration**: Register water quality monitoring devices on-chain
- **Real-time Quality Readings**: Submit and store water quality measurements from IoT sensors
- **Automated Quality Assessment**: Calculate water safety scores using industry-standard thresholds
- **Safety Alerts**: Automatic alerts when water quality falls below safe levels
- **Validator Authorization**: Multi-validator system for enhanced data reliability
- **Quality History Tracking**: Complete audit trail of all water quality measurements

### Water Quality Parameters
- **pH Levels**: Monitor water acidity/alkalinity (ideal range: 6.5-8.5)
- **Total Dissolved Solids (TDS)**: Track mineral content (max 500 ppm)
- **Turbidity**: Measure water clarity (max 4 NTU)
- **Chlorine Levels**: Monitor disinfection levels (0.2-4.0 ppm optimal)
- **Temperature**: Track water temperature for context

### Quality Grading System
- **Excellent (5)**: All parameters within optimal ranges
- **Good (4)**: Minor deviations from optimal ranges
- **Fair (3)**: Some parameters outside optimal but still safe
- **Poor (2)**: Multiple parameters concerning
- **Unsafe (1)**: Critical safety thresholds exceeded

## 🏗️ Architecture

### Smart Contract Components

1. **Device Management**
   - Device registration and ownership
   - Device activation/deactivation
   - Location and type tracking

2. **Reading Storage**
   - Timestamped quality measurements
   - Automatic quality scoring
   - Safety determination

3. **Assessment System**
   - Professional quality assessments
   - Validator authorization system
   - Historical assessment tracking

4. **Alert System**
   - Automatic unsafe water detection
   - Severity-based alert classification
   - Alert resolution tracking

## 📋 Contract Interface

### Public Functions

#### Device Management
```clarity
(register-device (device-id (string-ascii 64)) (location (string-ascii 100)) (device-type (string-ascii 50)))
```
Register a new IoT water quality monitoring device.

```clarity
(deactivate-device (device-id (string-ascii 64)))
```
Deactivate a device (device owner only).

#### Water Quality Readings
```clarity
(submit-reading (device-id (string-ascii 64)) (ph-level uint) (tds-level uint) (turbidity uint) (chlorine-level uint) (temperature uint))
```
Submit water quality reading from IoT device. Returns quality score and safety status.

#### Validator System
```clarity
(authorize-validator (validator principal))
```
Authorize a validator (contract owner only).

```clarity
(create-quality-assessment (device-id (string-ascii 64)) (timestamp uint))
```
Create comprehensive quality assessment (authorized validators only).

#### Administrative
```clarity
(update-contract-owner (new-owner principal))
```
Transfer contract ownership (current owner only).

### Read-Only Functions

```clarity
(get-reading (device-id (string-ascii 64)) (timestamp uint))
```
Retrieve specific water quality reading.

```clarity
(get-device-info (device-id (string-ascii 64)))
```
Get device registration information.

```clarity
(get-device-status (device-id (string-ascii 64)))
```
Get device status and statistics.

```clarity
(get-quality-assessment (assessment-id uint))
```
Retrieve quality assessment details.

```clarity
(get-system-stats)
```
Get overall system statistics.

## 🚀 Getting Started

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet)
- Node.js (for testing)
- Stacks wallet for deployment

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd AquaProof
```

2. Install dependencies:
```bash
npm install
```

3. Run contract checks:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

### Local Development

1. Start local Clarinet environment:
```bash
clarinet integrate
```

2. Deploy contracts:
```bash
clarinet deploy --mainnet
```

## 🧪 Usage Examples

### Registering a Water Quality Device
```clarity
(contract-call? .water-quality-oracle register-device 
  "SENSOR_001" 
  "City Water Treatment Plant A" 
  "pH-TDS-Turbidity-Chlorine")
```

### Submitting Water Quality Reading
```clarity
(contract-call? .water-quality-oracle submit-reading 
  "SENSOR_001"   ;; device-id
  u75           ;; pH 7.5 (multiplied by 10)
  u250          ;; TDS 250 ppm
  u15           ;; Turbidity 1.5 NTU (multiplied by 10)
  u20           ;; Chlorine 2.0 ppm (multiplied by 10)
  u200)         ;; Temperature 20°C (multiplied by 10)
```

### Checking Water Quality
```clarity
(contract-call? .water-quality-oracle get-reading "SENSOR_001" u1000)
```

## 📊 Quality Thresholds

### pH Levels
- **Excellent**: 6.5 - 8.5
- **Good**: 6.0 - 6.5 or 8.5 - 9.0
- **Fair**: 5.5 - 6.0 or 9.0 - 9.5
- **Unsafe**: < 5.5 or > 9.5

### Total Dissolved Solids (TDS)
- **Excellent**: ≤ 150 ppm
- **Good**: 151 - 300 ppm
- **Fair**: 301 - 500 ppm
- **Unsafe**: > 500 ppm

### Turbidity
- **Excellent**: ≤ 1.0 NTU
- **Good**: 1.1 - 2.0 NTU
- **Fair**: 2.1 - 4.0 NTU
- **Unsafe**: > 4.0 NTU

### Chlorine Levels
- **Excellent**: 0.2 - 2.0 ppm
- **Good**: 0.1 - 0.2 ppm or 2.0 - 4.0 ppm
- **Poor**: < 0.1 ppm
- **Unsafe**: > 4.0 ppm

## 🔒 Security Features

- **Device Ownership**: Only device owners can deactivate their devices
- **Validator Authorization**: Quality assessments require authorized validators
- **Input Validation**: All readings validated against safe ranges
- **Automatic Alerts**: Immediate alerts for unsafe water conditions
- **Audit Trail**: Complete history of all measurements and assessments

## 📈 Monitoring & Analytics

The system provides comprehensive monitoring capabilities:

- **Real-time Quality Tracking**: Live water quality status
- **Historical Trends**: Quality evolution over time
- **Safety Alerts**: Immediate notification of unsafe conditions
- **Device Performance**: Monitor sensor reliability and calibration
- **System Statistics**: Overall network health and usage

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Support

For support and questions:
- Create an issue in the GitHub repository
- Contact the development team
- Check the documentation at [docs.aquaproof.io](https://docs.aquaproof.io)

## 🔮 Future Enhancements

- **Machine Learning Integration**: Predictive quality analysis
- **Multi-Chain Support**: Expand to other blockchains
- **Mobile App**: Consumer-facing water quality app
- **Data Visualization**: Advanced analytics dashboard
- **Regulatory Compliance**: Integration with water quality regulations

---

*AquaProof: Ensuring water purity through decentralized verification*