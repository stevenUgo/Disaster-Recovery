# Disaster Recovery Support Smart Contract

## Overview

The **Disaster Recovery Support Contract** is a secure blockchain-based fund management system designed to ensure **transparent, efficient, and accountable emergency relief operations**.
It provides mechanisms for **declaring disasters**, **allocating emergency budgets**, **processing damage claims**, and **disbursing recovery funds**.
This contract enables verified responders and coordinators to manage recovery processes transparently while preventing misuse or duplication of claims.

---

## Key Features

* **Disaster Declaration & Budget Allocation:**
  Authorized responders can declare emergencies and allocate funds for relief operations.

* **Resilient Claim Management:**
  Affected parties can file damage recovery claims, which undergo verification and approval before funds are disbursed.

* **Transparent Fund Tracking:**
  All emergency allocations, disbursements, and claims are recorded on-chain for transparency and auditability.

* **Role-Based Access Control:**
  Only verified and authorized responders, coordinators, and the recovery director can perform specific administrative or operational functions.

* **Status Transitions:**
  Disasters transition through multiple lifecycle stages — *declared*, *active*, *recovery*, and *closed* — ensuring structured emergency management.

---

## Constants and Roles

* **RESPONDER_TYPES:**

  * `emergency-agency` → `u1`
  * `relief-coordinator` → `u2`
  * `assessor` → `u3`

* **EMERGENCY_STATUS:**

  * `declared` → `u1`
  * `active` → `u2`
  * `recovery` → `u3`
  * `closed` → `u4`

* **CLAIM_STATUS:**

  * `pending` → `u1`
  * `verified` → `u2`
  * `approved` → `u3`
  * `rejected` → `u4`

* **MAX_EMERGENCY_FUND:** `2,000,000,000 STX`

* **ZERO_ADDRESS:** Default null address for validation checks.

* **Recovery Director:**
  The principal authorized to verify and authorize emergency responders, approve recovery claims, and transfer directorship.

---

## Core Functionalities

### 1. **Responder Management**

* **`register-emergency-responder(responder-type, name)`**
  Registers a new emergency responder, pending verification and authorization by the director.

* **`verify-emergency-responder(responder)`**
  The director verifies an existing responder’s identity.

* **`authorize-emergency-responder(responder)`**
  Grants operational permission to a verified responder.

* **`transfer-recovery-director(new-director)`**
  Transfers the director role to another verified principal.

---

### 2. **Emergency Declaration and Fund Allocation**

* **`declare-disaster-emergency(name, budget, disaster-type, region)`**
  Creates a new disaster record with an allocated budget.

* **`allocate-emergency-funds(emergency-id, amount)`**
  Allocates and transfers funds into the contract’s emergency pool for a declared disaster.

---

### 3. **Claims Processing**

* **`file-recovery-claim(emergency-id, claim-id, damage-description, claimed-amount)`**
  A claimant submits a disaster recovery request for review.

* **`verify-recovery-claim(emergency-id, claim-id, approved-amount)`**
  The director reviews and verifies claims, setting approved amounts.

* **`approve-recovery-claim(emergency-id, claim-id)`**
  Marks verified claims as approved for fund disbursement.

* **`disburse-recovery-funds(emergency-id, claim-id)`**
  The coordinator executes fund disbursement to the approved claimant.

---

### 4. **Emergency Lifecycle Management**

* **`transition-to-recovery(emergency-id)`**
  Moves a disaster’s state from *active* to *recovery*, signaling the transition phase.

* **`close-emergency(emergency-id)`**
  Closes an emergency after all claims and disbursements are completed.

---

## Data Tracking

* **Emergency Responders:**
  Stores details like name, type, verification status, and authorization state.

* **Disaster Emergencies:**
  Tracks all declared disasters, budgets, regions, coordinators, and current status.

* **Recovery Claims:**
  Records claim submissions, approval status, and verification details.

* **Claim Disbursements:**
  Logs payment transactions with timestamps and claim references.

* **Counters and Metrics:**

  * `emergency-counter` → Total declared emergencies
  * `total-claims-processed` → Number of completed claims
  * `total-recovery-funds-distributed` → Total funds disbursed
  * `disbursement-counter` → Number of fund disbursement transactions

---

## Error Handling

| Error Code | Meaning                        |
| ---------- | ------------------------------ |
| `u100`     | Unauthorized access            |
| `u101`     | Record not found               |
| `u102`     | Invalid state for operation    |
| `u103`     | Insufficient funds             |
| `u104`     | Invalid input data             |
| `u105`     | Duplicate entry                |
| `u106`     | Amount exceeds permitted limit |
| `u107`     | Emergency not verified         |

---

## Security and Validation

* **Strict Role Verification:** Only verified and authorized responders can declare disasters or process claims.
* **Input Validation:** All string and amount inputs are validated to prevent overflow or corruption.
* **Double-Entry Protection:** Duplicate records for claims or emergencies are disallowed.
* **Transparent On-Chain Auditing:** All transactions and updates are traceable through blockchain data.

---

## Summary

This smart contract forms the foundation for **trustless, efficient, and transparent disaster recovery operations** on the blockchain.
It combines **role-based permissions**, **financial accountability**, and **structured disaster lifecycle management** to ensure that emergency relief and recovery activities are conducted responsibly and effectively.
