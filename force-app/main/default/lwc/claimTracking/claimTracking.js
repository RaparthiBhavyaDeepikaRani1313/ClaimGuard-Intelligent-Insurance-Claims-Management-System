
import { LightningElement, wire } from 'lwc';

import getRecentClaims
    from '@salesforce/apex/ClaimService.getRecentClaims';

import { refreshApex } from '@salesforce/apex';

export default class ClaimTracking extends LightningElement {

    claims = [];
    error;
    isLoading = true;

    wiredClaimsResult;

    @wire(getRecentClaims)
    wiredClaims(result) {
        this.wiredClaimsResult = result;

        const { data, error } = result;

        if (data) {
            this.claims = data.map(claim => ({
                ...claim,

                statusClass:
                    this.getStatusClass(claim.Claim_Status__c),

                riskClass:
                    this.getRiskClass(claim.Risk_Level__c)
            }));

            this.error = undefined;
            this.isLoading = false;

        } else if (error) {
            this.claims = [];
            this.error =
                error?.body?.message ||
                'Unable to load insurance claims.';

            this.isLoading = false;
        }
    }

    get hasClaims() {
        return this.claims.length > 0;
    }

    get totalClaims() {
        return this.claims.length;
    }

    get underReviewCount() {
        return this.claims.filter(
            claim =>
                claim.Claim_Status__c === 'Under Review'
        ).length;
    }

    get approvedCount() {
        return this.claims.filter(
            claim =>
                claim.Claim_Status__c === 'Approved'
        ).length;
    }

    get highRiskCount() {
        return this.claims.filter(
            claim =>
                claim.Risk_Level__c === 'High'
        ).length;
    }

    getStatusClass(status) {
        const classes = {
            'Submitted': 'status-badge submitted',
            'Under Review': 'status-badge review',
            'Pending Documents': 'status-badge pending',
            'Investigation': 'status-badge investigation',
            'Approved': 'status-badge approved',
            'Rejected': 'status-badge rejected',
            'Settled': 'status-badge settled'
        };

        return classes[status] || 'status-badge';
    }

    getRiskClass(level) {
        const classes = {
            'Low': 'risk-badge low',
            'Medium': 'risk-badge medium',
            'High': 'risk-badge high'
        };

        return classes[level] || 'risk-badge';
    }

    async handleRefresh() {
        this.isLoading = true;

        try {
            await refreshApex(this.wiredClaimsResult);
        } finally {
            this.isLoading = false;
        }
    }
}
