
import { LightningElement } from 'lwc';

import createAlert from '@salesforce/apex/FraudAlertService.createAlert';
import updateAlertStatus from '@salesforce/apex/FraudAlertService.updateAlertStatus';
import getAlertsForClaim from '@salesforce/apex/FraudAlertService.getAlertsForClaim';

import Toast from 'lightning/toast';

export default class FraudManagement extends LightningElement {
    claimId = '';
    alertReason = '';
    alerts = [];

    isSubmitting = false;
    isLoading = false;

    claimMatchingInfo = {
        primaryField: {
            fieldPath: 'Name',
            mode: 'contains'
        }
    };

    claimDisplayInfo = {
        primaryField: 'Name',
        additionalFields: [
            'Risk_Level__c',
            'Risk_Score__c',
            'Claim_Status__c'
        ]
    };

    // Only high-risk claims can be selected for new alerts.
    claimFilter = {
        criteria: [
            {
                fieldPath: 'Risk_Level__c',
                operator: 'eq',
                value: 'High'
            }
        ]
    };

    statusOptions = [
        { label: 'New', value: 'New' },
        { label: 'Under Investigation', value: 'Under Investigation' },
        { label: 'Confirmed', value: 'Confirmed' },
        { label: 'False Positive', value: 'False Positive' },
        { label: 'Closed', value: 'Closed' }
    ];

    get hasAlerts() {
        return this.alerts.length > 0;
    }

    get totalAlerts() {
        return this.alerts.length;
    }

    get highRiskCount() {
        return this.alerts.filter(
            alert => alert.Risk_Level__c === 'High'
        ).length;
    }

    get investigatingCount() {
        return this.alerts.filter(
            alert => alert.Alert_Status__c === 'Under Investigation'
        ).length;
    }

    get confirmedCount() {
        return this.alerts.filter(
            alert => alert.Alert_Status__c === 'Confirmed'
        ).length;
    }

    handleClaimChange(event) {
        this.claimId = event.detail.recordId;
        this.alerts = [];

        if (this.claimId) {
            this.loadAlerts();
        }
    }

    handleReasonChange(event) {
        this.alertReason = event.detail.value;
    }

    async loadAlerts() {
        if (!this.claimId) {
            this.alerts = [];
            return;
        }

        this.isLoading = true;

        try {
            const result = await getAlertsForClaim({
                claimId: this.claimId
            });

            this.alerts = result.map(alert => ({
                ...alert,
                investigatorName:
                    alert.Investigated_By__r?.Name || 'Not assigned',
                riskClass: this.getRiskClass(alert.Risk_Level__c)
            }));

        } catch (error) {
            this.alerts = [];

            this.showToast(
                'Loading Failed',
                error?.body?.message || 'Unable to retrieve fraud alerts.',
                'error'
            );

        } finally {
            this.isLoading = false;
        }
    }

    async handleRefresh() {
        if (!this.claimId) {
            this.showToast(
                'Select Claim',
                'Please select an insurance claim first.',
                'warning'
            );
            return;
        }

        await this.loadAlerts();
    }

    async handleCreateAlert() {
        if (this.isSubmitting) {
            return;
        }

        if (!this.claimId || !this.alertReason.trim()) {
            this.showToast(
                'Missing Information',
                'Select a high-risk claim and enter the alert reason.',
                'error'
            );
            return;
        }

        this.isSubmitting = true;

        try {
            await createAlert({
                claimId: this.claimId,
                alertReason: this.alertReason.trim()
            });

            this.showToast(
                'Fraud Alert Created',
                'The fraud alert has been created successfully.',
                'success'
            );

            this.alertReason = '';

            const reasonField =
                this.template.querySelector('lightning-textarea');

            if (reasonField) {
                reasonField.value = '';
            }

            await this.loadAlerts();

        } catch (error) {
            this.showToast(
                'Alert Creation Failed',
                error?.body?.message || 'Unable to create fraud alert.',
                'error'
            );

        } finally {
            this.isSubmitting = false;
        }
    }

    async handleStatusChange(event) {
        const alertId = event.target.dataset.id;
        const newStatus = event.detail.value;

        try {
            await updateAlertStatus({
                alertId,
                newStatus
            });

            this.showToast(
                'Status Updated',
                'Fraud alert status updated successfully.',
                'success'
            );

            await this.loadAlerts();

        } catch (error) {
            this.showToast(
                'Update Failed',
                error?.body?.message || 'Unable to update fraud alert status.',
                'error'
            );

            await this.loadAlerts();
        }
    }

    getRiskClass(level) {
        const classes = {
            Low: 'risk-badge low',
            Medium: 'risk-badge medium',
            High: 'risk-badge high'
        };

        return classes[level] || 'risk-badge';
    }

    handleReset() {
        this.claimId = '';
        this.alertReason = '';
        this.alerts = [];

        const picker =
            this.template.querySelector('lightning-record-picker');

        if (picker) {
            picker.clearSelection();
        }

        const textarea =
            this.template.querySelector('lightning-textarea');

        if (textarea) {
            textarea.value = '';
        }
    }

    showToast(label, message, variant) {
        Toast.show(
            { label, message, variant },
            this
        );
    }
}
