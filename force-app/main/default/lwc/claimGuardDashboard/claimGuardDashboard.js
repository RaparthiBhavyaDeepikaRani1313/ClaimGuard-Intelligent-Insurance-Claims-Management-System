
import { LightningElement, wire } from 'lwc';

import getRecentClaims from
    '@salesforce/apex/ClaimService.getRecentClaims';

export default class ClaimGuardDashboard extends LightningElement {

    claims = [];
    isLoading = true;
    errorMessage = '';

    // Retrieve recent claims from Apex.
    @wire(getRecentClaims)
    wiredClaims({ error, data }) {

        this.isLoading = false;

        if (data) {

            this.errorMessage = '';

            this.claims = data.map(claim => ({
                ...claim,

                statusClass: this.getStatusClass(
                    claim.Claim_Status__c
                ),

                riskClass: this.getRiskClass(
                    claim.Risk_Level__c
                )
            }));

        } else if (error) {

            this.claims = [];

            this.errorMessage =
                this.getErrorMessage(error);
        }
    }

    // KPI calculations.

    get totalClaims() {
        return this.claims.length;
    }

    get pendingClaims() {
        return this.claims.filter(claim =>
            [
                'Submitted',
                'Under Review',
                'Pending Documents',
                'Investigation'
            ].includes(claim.Claim_Status__c)
        ).length;
    }

    get approvedClaims() {
        return this.claims.filter(claim =>
            claim.Claim_Status__c === 'Approved'
        ).length;
    }

    get rejectedClaims() {
        return this.claims.filter(claim =>
            claim.Claim_Status__c === 'Rejected'
        ).length;
    }

    get submittedClaims() {
        return this.claims.filter(claim =>
            claim.Claim_Status__c === 'Submitted'
        ).length;
    }

    get underReviewClaims() {
        return this.claims.filter(claim =>
            claim.Claim_Status__c === 'Under Review'
        ).length;
    }

    get highRiskClaims() {
        return this.claims.filter(claim =>
            claim.Risk_Level__c === 'High'
        ).length;
    }

    get mediumRiskClaims() {
        return this.claims.filter(claim =>
            claim.Risk_Level__c === 'Medium'
        ).length;
    }

    get lowRiskClaims() {
        return this.claims.filter(claim =>
            claim.Risk_Level__c === 'Low'
        ).length;
    }

    get hasClaims() {
        return this.claims.length > 0;
    }

    // Progress bar percentages.

    get submittedPercentage() {
        return this.getProgressPercentage(
            this.submittedClaims
        );
    }

    get reviewPercentage() {
        return this.getProgressPercentage(
            this.underReviewClaims
        );
    }

    get approvedPercentage() {
        return this.getProgressPercentage(
            this.approvedClaims
        );
    }

    get rejectedPercentage() {
        return this.getProgressPercentage(
            this.rejectedClaims
        );
    }

    getProgressPercentage(count) {

        if (!this.totalClaims) {
            return 0;
        }

        return (count / this.totalClaims) * 100;
    }

    // Claim status styling.

    getStatusClass(status) {

        const statusClasses = {

            'Submitted':
                'status-badge submitted',

            'Under Review':
                'status-badge review',

            'Pending Documents':
                'status-badge pending',

            'Investigation':
                'status-badge investigation',

            'Approved':
                'status-badge approved',

            'Rejected':
                'status-badge rejected',

            'Settled':
                'status-badge settled'
        };

        return statusClasses[status] ||
            'status-badge';
    }

    // Fraud risk styling.

    getRiskClass(risk) {

        const riskClasses = {

            'Low':
                'risk-badge low-risk',

            'Medium':
                'risk-badge medium-risk',

            'High':
                'risk-badge high-risk'
        };

        return riskClasses[risk] ||
            'risk-badge';
    }

    // Error handling.

    getErrorMessage(error) {

        if (error?.body?.message) {
            return error.body.message;
        }

        if (error?.body?.pageErrors?.length) {
            return error.body.pageErrors[0].message;
        }

        return 'Unable to load dashboard data. Please check your access and try again.';
    }
}
