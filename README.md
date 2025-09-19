

# Decentralized Freelancer Escrow Platform

A blockchain-based escrow system designed for freelancers and clients to securely manage projects, payments, and disputes. The platform supports **milestone-based releases**, transparent reputation tracking, and fair dispute resolution.

---

## Features

* **Freelancer & Client Profiles**

  * Freelancers can showcase skills, hourly rates, and reputation scores.
  * Clients can create verified profiles to post projects and manage budgets.

* **Project Management**

  * Clients can create projects with defined budgets and deadlines.
  * Freelancers are linked directly to projects for transparency.

* **Milestone Payments**

  * Projects can be broken down into milestones.
  * Freelancers submit deliverables, and clients approve before payments are released.

* **Escrow System**

  * Funds are escrowed and only released upon milestone approval.
  * Prevents payment defaults and ensures fair compensation.

* **Dispute Resolution**

  * Either party can raise disputes.
  * Platform owner or a governance mechanism can resolve conflicts.

* **Reputation Tracking**

  * Completed projects and total earnings/spending affect reputation scores.
  * Verified users gain more credibility.

* **Platform Commission**

  * A **3% commission** is deducted from payments.
  * Dispute resolution carries a **50 STX fee**.

---

## Data Structures

* **Projects**: Contains title, description, client, freelancer, budget, escrow, status, and deadlines.
* **Milestones**: Tracks deliverables with payment amounts, deadlines, and submission hashes.
* **Freelancer Profiles**: Stores details like skills, rates, completed projects, and reputation.
* **Client Profiles**: Includes company name, total spend, projects posted, and reputation.
* **Disputes**: Manages dispute details, raised-by, reasons, and resolutions.

---

## Core Functions

### Profile Management

* `create-freelancer-profile (name skills hourly-rate)`
* `create-client-profile (company-name)`

### Project Management

* `create-project (title description freelancer total-budget deadline)`
* `create-milestone (project-id title description payment-amount deadline)`

### Milestone Workflow

* `submit-milestone (milestone-id submission-hash)`
* `approve-milestone (milestone-id)`

### Dispute Handling

* `raise-dispute (project-id reason)`

### Read-only Functions

* `get-project (project-id)`
* `get-milestone (milestone-id)`
* `get-freelancer-profile (freelancer)`
* `get-client-profile (client)`
* `get-dispute (project-id)`
* `get-platform-commission`

---

## Error Codes

* `u400` – Unauthorized
* `u401` – Project not found
* `u402` – Insufficient funds
* `u403` – Invalid status
* `u404` – Milestone not found
* `u405` – Already completed
* `u406` – Dispute active
* `u407` – Invalid input
* `u408` – Deadline passed

---

## Usage Flow

1. **Freelancer** creates a profile.
2. **Client** creates a profile and posts a project.
3. **Milestones** are defined with budgets and deadlines.
4. **Freelancer** submits deliverables for each milestone.
5. **Client** approves deliverables and releases payments.
6. **Disputes** can be raised if disagreements occur.
7. **Reputation scores** update after project completion.

