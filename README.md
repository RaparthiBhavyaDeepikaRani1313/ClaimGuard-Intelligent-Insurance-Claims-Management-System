# ClaimGuard – Intelligent Insurance Claims Management System

A Salesforce application that manages insurance claims from submission to settlement.

## Problem
Manual claim handling can cause delays, unclear ownership, missed fraud signals and payment errors.

## Features
- Claim submission with policy validation
- Rule-based fraud risk scoring and investigation
- Adjuster assignment with record sharing
- Recommendation and manager approval
- Payment limits and automatic settlement
- Claim documents, reports and a dynamic dashboard
- Role-based access for Admin, Manager, Adjuster and Policyholder

## Technology
Apex (triggers, batch, tests), Lightning Web Components, Flows, Approval Process, Custom Metadata

## Structure
- `force-app/main/default/classes` – Apex classes and tests
- `force-app/main/default/lwc` – user interface components
- `force-app/main/default/objects` – data model

## Testing
101 Apex tests (100 in the last full run, plus 1 batch test added later), all passing.

## Known limitations
- Email delivery is not working because the sender domain lacks DKIM.
- The main dashboard totals only the latest 50 claims.

## Author
Raparthi Bhavya Deepika Rani, B.Tech CSE, ANITS Visakhapatnam
