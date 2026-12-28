
import { LightningElement } from 'lwc';

import submitClaim from '@salesforce/apex/ClaimService.submitClaim';

import Toast from 'lightning/toast';

export default class ClaimSubmission extends LightningElement {

    policyId = '';
    claimType = '';
    incidentDate = '';
    claimedAmount = '';
    description = '';

    isSubmitting = false;

    claimTypeOptions = [
        { label: 'Health', value: 'Health' },
        { label: 'Vehicle', value: 'Vehicle' },
        { label: 'Life', value: 'Life' },
        { label: 'Property', value: 'Property' }
    ];

    matchingInfo = {
        primaryField: {
            fieldPath: 'Name',
            mode: 'contains'
        }
    };

    displayInfo = {
        primaryField: 'Name',
        additionalFields: ['Policy_Type__c']
    };

    get today() {
        const date = new Date();

        const year = date.getFullYear();
        const month = String(date.getMonth() + 1).padStart(2, '0');
        const day = String(date.getDate()).padStart(2, '0');

        return `${year}-${month}-${day}`;
    }

    handlePolicyChange(event) {
        this.policyId = event.detail.recordId;
    }

    handleClaimTypeChange(event) {
        this.claimType = event.detail.value;
    }

    handleIncidentDateChange(event) {
        this.incidentDate = event.detail.value;
    }

    handleAmountChange(event) {
        this.claimedAmount = event.detail.value;
    }

    handleDescriptionChange(event) {
        this.description = event.detail.value;
    }

    validateForm() {
        const fields = [
            ...this.template.querySelectorAll(
                'lightning-input, lightning-combobox, lightning-textarea'
            )
        ];

        const allValid = fields.reduce((valid, field) => {
            field.reportValidity();
            return field.checkValidity() && valid;
        }, true);

        if (!this.policyId) {
            this.showToast(
                'Missing Policy',
                'Please select an insurance policy.',
                'error'
            );
            return false;
        }

        if (
            !this.claimType ||
            !this.incidentDate ||
            !this.claimedAmount ||
            !this.description.trim()
        ) {
            this.showToast(
                'Missing Information',
                'Please complete all required fields.',
                'error'
            );
            return false;
        }

        if (Number(this.claimedAmount) <= 0) {
            this.showToast(
                'Invalid Amount',
                'Claimed amount must be greater than zero.',
                'error'
            );
            return false;
        }

        if (this.incidentDate > this.today) {
            this.showToast(
                'Invalid Date',
                'Incident date cannot be in the future.',
                'error'
            );
            return false;
        }

        return allValid;
    }

    async handleSubmit() {
        if (this.isSubmitting) {
            return;
        }

        if (!this.validateForm()) {
            return;
        }

        this.isSubmitting = true;

        try {
            const claimId = await submitClaim({
                policyId: this.policyId,
                claimType: this.claimType,
                incidentDate: this.incidentDate,
                claimedAmount: Number(this.claimedAmount),
                description: this.description.trim()
            });

            this.showToast(
                'Claim Submitted Successfully',
                'Your insurance claim has been submitted successfully.',
                'success'
            );

            this.resetForm();

        } catch (error) {
            const message =
                error?.body?.message ||
                'Unable to submit the insurance claim.';

            this.showToast(
                'Claim Submission Failed',
                message,
                'error'
            );

        } finally {
            this.isSubmitting = false;
        }
    }

    handleReset() {
        this.resetForm();
    }

    resetForm() {
        this.policyId = '';
        this.claimType = '';
        this.incidentDate = '';
        this.claimedAmount = '';
        this.description = '';

        const recordPicker = this.template.querySelector(
            'lightning-record-picker'
        );

        if (recordPicker) {
            recordPicker.clearSelection();
        }
    }

    showToast(label, message, variant) {
        Toast.show(
            {
                label,
                message,
                variant
            },
            this
        );
    }
}
