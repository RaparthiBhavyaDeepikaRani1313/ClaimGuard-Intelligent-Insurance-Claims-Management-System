
import { LightningElement } from 'lwc';

import submitReview
    from '@salesforce/apex/ClaimReviewService.submitReview';

import getReviewHistory
    from '@salesforce/apex/ClaimReviewService.getReviewHistory';

import Toast from 'lightning/toast';

export default class ClaimReview extends LightningElement {

    claimId = '';
    decision = '';
    comments = '';
    recommendedAmount = '';

    history = [];

    isSubmitting = false;
    isLoadingHistory = false;

    decisionOptions = [
        { label: 'Pending', value: 'Pending' },
        {
            label: 'Recommended Approval',
            value: 'Recommended Approval'
        },
        {
            label: 'Recommended Rejection',
            value: 'Recommended Rejection'
        },
        {
            label: 'Request Documents',
            value: 'Request Documents'
        },
        { label: 'Escalate', value: 'Escalate' }
    ];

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

    get requiresAmount() {
        return this.decision === 'Recommended Approval';
    }

    handleClaimChange(event) {
        this.claimId = event.detail.recordId;

        this.history = [];

        if (this.claimId) {
            this.loadHistory();
        }
    }

    handleDecisionChange(event) {
        this.decision = event.detail.value;

        if (!this.requiresAmount) {
            this.recommendedAmount = '';
        }
    }

    handleAmountChange(event) {
        this.recommendedAmount = event.detail.value;
    }

    handleCommentsChange(event) {
        this.comments = event.detail.value;
    }

    async loadHistory() {

        if (!this.claimId) {
            return;
        }

        this.isLoadingHistory = true;

        try {
            this.history = await getReviewHistory({
                claimId: this.claimId
            });

        } catch (error) {
            this.history = [];

            this.showToast(
                'History Error',
                error?.body?.message ||
                    'Unable to load review history.',
                'error'
            );

        } finally {
            this.isLoadingHistory = false;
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

    async handleSubmit() {

        if (this.isSubmitting) {
            return;
        }

        if (!this.claimId || !this.decision || !this.comments.trim()) {
            this.showToast(
                'Missing Information',
                'Please select a claim, decision and enter review comments.',
                'error'
            );

            return;
        }

        if (
            this.requiresAmount &&
            (
                this.recommendedAmount === '' ||
                !Number.isFinite(Number(this.recommendedAmount)) ||
                Number(this.recommendedAmount) <= 0
            )
        ) {
            this.showToast(
                'Invalid Amount',
                'Enter a recommended approval amount greater than zero.',
                'error'
            );

            return;
        }

        this.isSubmitting = true;

        try {

            await submitReview({

                claimId: this.claimId,

                decision: this.decision,

                comments: this.comments.trim(),

                recommendedAmount: this.requiresAmount
                    ? Number(this.recommendedAmount)
                    : null

            });

            this.showToast(
                'Review Submitted',
                'The claim review has been recorded successfully.',
                'success'
            );

            await this.loadHistory();

            this.resetReviewForm();

        } catch (error) {

            this.showToast(
                'Review Submission Failed',
                error?.body?.message ||
                    'Unable to submit the claim review.',
                'error'
            );

        } finally {

            this.isSubmitting = false;
        }
    }

    handleReset() {
        this.resetReviewForm();
    }

    resetReviewForm() {

        this.decision = '';
        this.comments = '';
        this.recommendedAmount = '';

        const decisionField =
            this.template.querySelector(
                'lightning-combobox'
            );

        if (decisionField) {
            decisionField.value = '';
        }

        const amountField =
            this.template.querySelector(
                'lightning-input'
            );

        if (amountField) {
            amountField.value = '';
        }

        const commentsField =
            this.template.querySelector(
                'lightning-textarea'
            );

        if (commentsField) {
            commentsField.value = '';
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
