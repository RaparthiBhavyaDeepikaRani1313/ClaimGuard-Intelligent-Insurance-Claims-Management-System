
import { LightningElement, wire } from 'lwc';

import assignClaim
    from '@salesforce/apex/ClaimAssignmentService.assignClaim';

import getAssignmentHistory
    from '@salesforce/apex/ClaimAssignmentService.getAssignmentHistory';

import getAvailableAdjusters
    from '@salesforce/apex/ClaimAssignmentService.getAvailableAdjusters';

import Toast from 'lightning/toast';

export default class ClaimAssignment extends LightningElement {

    claimId = '';
    adjusterId = '';
    remarks = '';

    history = [];
    historyLoaded = false;

    isSubmitting = false;

    adjusterOptions = [];
    adjusterLoading = true;

    // Load available adjusters from Apex.
    @wire(getAvailableAdjusters)
    wiredAdjusters({ data, error }) {

        this.adjusterLoading = false;

        if (data) {
            this.adjusterOptions = data.map(user => ({
                label: user.Name,
                value: user.Id
            }));

        } else if (error) {
            this.adjusterOptions = [];

            this.showToast(
                'Adjuster Loading Failed',
                error?.body?.message ||
                    'Unable to load available adjusters.',
                'error'
            );
        }
    }

    // Claim record picker configuration.
    claimMatchingInfo = {
        primaryField: {
            fieldPath: 'Name',
            mode: 'contains'
        }
    };

    claimDisplayInfo = {
        primaryField: 'Name',
        additionalFields: ['Claim_Type__c']
    };

    get hasHistory() {
        return this.history.length > 0;
    }

    get hasAdjusters() {
        return this.adjusterOptions.length > 0;
    }

    get adjusterPlaceholder() {
        if (this.adjusterLoading) {
            return 'Loading adjusters...';
        }

        if (!this.hasAdjusters) {
            return 'No active adjusters available';
        }

        return 'Select an adjuster';
    }

    get assignDisabled() {
        return this.isSubmitting ||
            this.adjusterLoading ||
            !this.hasAdjusters;
    }

    handleClaimChange(event) {
        this.claimId = event.detail.recordId;

        this.history = [];
        this.historyLoaded = false;

        if (this.claimId) {
            this.loadHistory();
        }
    }

    handleAdjusterChange(event) {
        this.adjusterId = event.detail.value;
    }

    handleRemarksChange(event) {
        this.remarks = event.detail.value;
    }

    async loadHistory() {

        if (!this.claimId) {
            return;
        }

        this.historyLoaded = false;

        try {
            this.history = await getAssignmentHistory({
                claimId: this.claimId
            });

        } catch (error) {
            this.history = [];

            this.showToast(
                'History Error',
                error?.body?.message ||
                    'Unable to load assignment history.',
                'error'
            );

        } finally {
            this.historyLoaded = true;
        }
    }

    async handleRefresh() {

        if (!this.claimId) {
            this.showToast(
                'Select Claim',
                'Please select a claim first.',
                'warning'
            );

            return;
        }

        await this.loadHistory();
    }

    async handleAssign() {

        if (this.isSubmitting) {
            return;
        }

        if (!this.claimId || !this.adjusterId) {
            this.showToast(
                'Missing Information',
                'Please select both a claim and an adjuster.',
                'error'
            );

            return;
        }

        this.isSubmitting = true;

        try {

            await assignClaim({
                claimId: this.claimId,
                adjusterId: this.adjusterId,
                remarks: this.remarks
            });

            this.showToast(
                'Assignment Successful',
                'The claim has been assigned successfully.',
                'success'
            );

            await this.loadHistory();

            this.resetForm();

        } catch (error) {

            this.showToast(
                'Assignment Failed',
                error?.body?.message ||
                    'Unable to assign the claim.',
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

        this.claimId = '';
        this.adjusterId = '';
        this.remarks = '';

        this.history = [];
        this.historyLoaded = false;

        const claimPicker =
            this.template.querySelector(
                'lightning-record-picker'
            );

        if (claimPicker) {
            claimPicker.clearSelection();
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
