
import { LightningElement, wire } from 'lwc';

import getAnalyticsSummary
    from '@salesforce/apex/ClaimGuardAnalyticsService.getAnalyticsSummary';

import { refreshApex } from '@salesforce/apex';

import Toast from 'lightning/toast';

export default class ClaimGuardAnalyticsDashboard extends LightningElement {

    summary;
    errorMessage;
    isLoading = true;

    wiredAnalyticsResult;

    @wire(getAnalyticsSummary)
    wiredAnalytics(result) {

        this.wiredAnalyticsResult = result;

        const { data, error } = result;

        if (data) {
            this.summary = data;
            this.errorMessage = undefined;
            this.isLoading = false;
        } else if (error) {
            this.summary = undefined;
            this.errorMessage = this.getErrorMessage(error);
            this.isLoading = false;
        }
    }

    get hasData() {
        return this.summary !== undefined &&
            this.summary !== null;
    }

    // Claim status chart

    get claimStatusData() {

        if (!this.summary) {
            return [];
        }

        const total = this.summary.totalClaims || 0;

        const statuses = [
            {
                label: 'Submitted',
                count: this.summary.submittedClaims || 0
            },
            {
                label: 'Under Review',
                count: this.summary.underReviewClaims || 0
            },
            {
                label: 'Pending Documents',
                count: this.summary.pendingDocumentsClaims || 0
            },
            {
                label: 'Investigation',
                count: this.summary.investigationClaims || 0
            },
            {
                label: 'Approved',
                count: this.summary.approvedClaims || 0
            },
            {
                label: 'Rejected',
                count: this.summary.rejectedClaims || 0
            },
            {
                label: 'Settled',
                count: this.summary.settledClaims || 0
            }
        ];

        return statuses.map(item => ({
            ...item,
            percentage: total > 0
                ? Math.min((item.count / total) * 100, 100)
                : 0
        }));
    }

    // Fraud risk chart

    get riskData() {

        if (!this.summary) {
            return [];
        }

        const total = this.summary.totalClaims || 0;

        const risks = [
            {
                label: 'Low Risk',
                count: this.summary.lowRiskClaims || 0
            },
            {
                label: 'Medium Risk',
                count: this.summary.mediumRiskClaims || 0
            },
            {
                label: 'High Risk',
                count: this.summary.highRiskClaims || 0
            }
        ];

        return risks.map(item => ({
            ...item,
            percentage: total > 0
                ? Math.min((item.count / total) * 100, 100)
                : 0
        }));
    }

    // Refresh dashboard data

    async handleRefresh() {

        if (!this.wiredAnalyticsResult) {
            return;
        }

        this.isLoading = true;
        this.errorMessage = undefined;

        try {

            await refreshApex(this.wiredAnalyticsResult);

            Toast.show({
                label: 'Dashboard Refreshed',
                message: 'Analytics data has been updated.',
                variant: 'success'
            }, this);

        } catch (error) {

            this.errorMessage = this.getErrorMessage(error);

            Toast.show({
                label: 'Refresh Failed',
                message: this.errorMessage,
                variant: 'error'
            }, this);

        } finally {

            this.isLoading = false;
        }
    }

    // Error handling

    getErrorMessage(error) {

        if (error?.body?.message) {
            return error.body.message;
        }

        if (error?.message) {
            return error.message;
        }

        return 'Unable to load analytics data.';
    }
}
