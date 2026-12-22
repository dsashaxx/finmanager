# Lad — Personal Finance Manager

![Status](https://img.shields.io/badge/status-in%20development-467491)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1)
![JavaScript](https://img.shields.io/badge/JavaScript-ES6-F7DF1E)
![Docker](https://img.shields.io/badge/Docker-2496ED)
![License](https://img.shields.io/badge/license-not%20specified-lightgrey)

Lad is a personal finance management application designed to help
users understand their spending habits, plan monthly budgets and
achieve financial goals.

The application aims to provide personalized budget recommendations
based on historical bank transactions, individual financial preferences,
inflation rates and regional price changes.

The project is currently under active development.

## Table of Contents

- [About the Project](#about-the-project)
- [Key Features](#key-features)
- [Financial Planning Modes](#financial-planning-modes)
- [Technology Stack](#technology-stack)
- [System Architecture](#system-architecture)
- [Database Design](#database-design)
- [Machine Learning](#machine-learning)
- [Roadmap](#roadmap)
- [Project Status](#project-status)

## About the Project

Managing personal finances becomes more challenging as living
costs change and individual spending habits evolve.

Lad aims to simplify financial planning by analyzing transaction
history, identifying spending patterns and estimating future expenses.

Users will be able to compare different budgeting strategies,
protect essential expenses and adjust their financial plans
according to their priorities.

The initial version focuses on individual users, bank statements
from Sberbank and transactions in Russian rubles (RUB).

## Key Features

### Transaction Management

- Bank statement import
- Automatic transaction categorization
- Manual transaction management
- Duplicate transaction detection
- Transaction splitting across multiple categories
- Internal transfer detection
- Support for multiple bank accounts

### Budget Planning

- Personalized monthly budget recommendations
- Six financial planning modes
- Custom spending limits
- Protected expense categories
- Budget adjustment based on actual spending
- Financial goal tracking

### Financial Analytics

- Income and expense analysis
- Spending distribution by category
- Historical spending trends
- Recurring payment detection
- Expense forecasting
- Unusual spending detection

### Economic Data Integration

- Inflation-adjusted expense forecasting
- Regional consumer price indices
- Utility and service tariffs
- Personal inflation estimation

### AI-Powered Financial Assistant

- Personalized financial recommendations
- Natural language interaction
- Spending behavior analysis
- Financial scenario simulation

## Financial Planning Modes

Lad supports six budgeting strategies designed for different
financial priorities.

| Mode | Description |
|------|-------------|
| Comfortable | Maintain current spending habits |
| Balanced | Balance everyday expenses and savings |
| Economy | Reduce non-essential expenses |
| Maximum Savings | Maximize savings while protecting essential expenses |
| Goal-Oriented | Adjust spending to reach a specific savings target |
| Custom | Define individual spending limits and preferences |

## Technology Stack

| Layer | Technologies | Status |
|-------|--------------|--------|
| Frontend | HTML5, CSS3, JavaScript | Implemented prototype |
| Database | PostgreSQL 16 | Implemented |
| Infrastructure | Docker, Docker Compose | Configured |
| Backend | Python, FastAPI | Planned |
| ORM | SQLAlchemy | Planned |
| Database Migrations | Alembic | Planned |
| Frontend Framework | React, TypeScript, Vite | Planned |
| Data Processing | Pandas, NumPy | Planned |
| Machine Learning | Scikit-learn, CatBoost | Planned |
| Optimization | SciPy, OR-Tools | Planned |
| Background Tasks | Celery, Redis | Planned |
| Mobile Application | React Native | Planned |
| Testing | Pytest, Playwright | Planned |
| CI/CD | GitHub Actions | Planned |

## System Architecture

The planned architecture follows a modular monolith approach
with a REST API shared by web and mobile applications.

```mermaid
flowchart TD
    A[Web Application] --> C[REST API]
    B[Mobile Application] --> C

    C --> D[Authentication]
    C --> E[Transaction Management]
    C --> F[Budget Planning]
    C --> G[Financial Analytics]

    D --> H[(PostgreSQL)]
    E --> H
    F --> H
    G --> H

    E --> I[Bank Statement Parser]
    F --> J[Budget Optimization]
    G --> K[Machine Learning]

    L[External Economic Data] --> M[Data Processing]
    M --> H
    K --> H

    G --> N[AI Financial Assistant]
```

## Database Design

The PostgreSQL database consists of 32 tables organized into
seven functional modules.

| Module | Tables |
|--------|-------:|
| User Management and Authentication | 4 |
| Bank Accounts and Transactions | 6 |
| Transaction Categorization | 5 |
| Budget Planning | 5 |
| Financial Goals | 3 |
| Economic Indicators | 5 |
| Machine Learning and Recommendations | 4 |
| **Total** | **32** |

### Database Features

- UUID-based primary keys
- Foreign key constraints
- Row-Level Security (RLS)
- Transaction integrity validation
- Duplicate import prevention
- Transaction splitting validation
- User-specific category preferences
- Database views for financial analytics
- SQL triggers and functions

### Entity Relationship Diagram

![Database ER Diagram](database/diagrams/lad.svg)

[View DBML source](database/diagrams/lad.dbml)

## Machine Learning

The project will include custom machine learning models
for transaction analysis and financial forecasting.

| Task | Candidate Algorithms |
|------|----------------------|
| Transaction Categorization | TF-IDF, Logistic Regression, CatBoost |
| Expense Forecasting | CatBoost, SARIMA |
| Anomaly Detection | Isolation Forest |
| Recurring Payment Detection | Clustering, Time Series Analysis |
| Budget Optimization | Mathematical Optimization |

User corrections will support personalized transaction
categorization. Training shared models on user data will
require explicit consent.

Financial calculations will be performed by the application
backend. External language models will be used to generate
explanations and recommendations from aggregated financial data.

## Security and Privacy

The application is designed with the following security
requirements in mind:

- Secure password hashing
- Mandatory email verification
- User data isolation
- Refresh token management
- Role-based access control
- Secure bank statement processing
- Data minimization
- User-controlled data deletion

Original bank statements will not be shared with external
AI providers.

## Roadmap

### Phase 1 — Foundation

- [x] Define product concept
- [x] Identify functional requirements
- [x] Develop initial UI prototype
- [x] Implement basic budgeting algorithms
- [x] Design database architecture
- [x] Create Entity Relationship Diagram
- [x] Implement PostgreSQL schema
- [x] Configure Docker Compose
- [x] Implement database integrity tests

### Phase 2 — Backend Development

- [ ] Initialize FastAPI application
- [ ] Configure SQLAlchemy and Alembic
- [ ] Implement user registration
- [ ] Implement authentication and authorization
- [ ] Implement email verification
- [ ] Develop REST API endpoints
- [ ] Connect frontend to backend

### Phase 3 — Financial Data Processing

- [ ] Implement Sberbank PDF statement parser
- [ ] Develop automatic transaction categorization
- [ ] Implement transaction splitting interface
- [ ] Detect internal transfers
- [ ] Implement recurring payment detection
- [ ] Develop financial analytics dashboard

### Phase 4 — Intelligent Budget Planning

- [ ] Integrate external economic data
- [ ] Implement personal inflation estimation
- [ ] Train transaction classification models
- [ ] Develop expense forecasting models
- [ ] Implement budget optimization algorithms
- [ ] Develop financial recommendation system

### Phase 5 — Product Expansion

- [ ] Integrate AI financial assistant
- [ ] Implement financial scenario simulation
- [ ] Add support for additional banks
- [ ] Develop mobile application
- [ ] Configure CI/CD pipelines
- [ ] Deploy production environment

## Project Status

**Current stage:** Database implementation and backend preparation.

The frontend prototype and PostgreSQL database are currently
developed as separate components.

The next development milestone is to implement the backend API
and connect the existing frontend to the database.

## Author

**Your Name**

- GitHub: [@your-username](https://github.com/your-username)