
import { LightningElement } from 'lwc';

import createPayment from '@salesforce/apex/ClaimPaymentService.createPayment';
import updatePaymentStatus from '@salesforce/apex/ClaimPaymentService.updatePaymentStatus';
import getPaymentHistory from '@salesforce/apex/ClaimPaymentService.getPaymentHistory';

import Toast from 'lightning/toast';

const PAYMENT_STATUS_OPTIONS = [
    { label: 'Initiated', value: 'Initiated' },
    { label: 'Processing', value: 'Processing' },
    { label: 'Completed', value: 'Completed' },
    { label: 'Failed', value: 'Failed' },
    { label: 'Cancelled', value: 'Cancelled' }
];

export default class ClaimPaymentManagement extends LightningElement {

    selectedClaimId = null;
    paymentAmount = '';
    transactionReference = '';
    paymentRemarks = '';

    payments = [];
    isLoading = false;
    errorMessage = '';

    statusOptions = PAYMENT_STATUS_OPTIONS;

    get hasPayments() {
        return this.payments && this.payments.length > 0;
    }

    // Select a claim and load its payment history.
    async handleClaimChange(event) {
        this.selectedClaimId = event.detail.recordId;
        this.payments = [];
        this.errorMessage = '';

        if (this.selectedClaimId) {
            await this.loadPayments();
        }
    }

    handleAmountChange(event) {
        this.paymentAmount = event.target.value;
    }

    handleReferenceChange(event) {
        this.transactionReference = event.target.value;
    }

    handleRemarksChange(event) {
        this.paymentRemarks = event.target.value;
    }

    // Retrieve payment history from Apex.
    async loadPayments() {
        if (!this.selectedClaimId) {
            this.payments = [];
            return;
        }

        this.isLoading = true;
        this.errorMessage = '';

        try {
            const result = await getPaymentHistory({
                claimId: this.selectedClaimId
            });

            this.payments = result || [];

        } catch (error) {
            this.payments = [];
            this.errorMessage = this.getErrorMessage(error);

            this.showToast(
                'History Loading Failed',
                this.errorMessage,
                'error'
            );

        } finally {
            this.isLoading = false;
        }
    }

    // Create a new payment.
    async handleCreatePayment() {

        if (!this.selectedClaimId) {
            this.showToast(
                'Missing Claim',
                'Please select an insurance claim.',
                'warning'
            );
            return;
        }

        const amount = Number(this.paymentAmount);

        if (!this.paymentAmount || !Number.isFinite(amount) || amount <= 0) {
            this.showToast(
                'Invalid Amount',
                'Enter a payment amount greater than zero.',
                'warning'
            );
            return;
        }

        if (!this.transactionReference.trim()) {
            this.showToast(
                'Missing Reference',
                'Please enter a transaction reference.',
                'warning'
            );
            return;
        }

        this.isLoading = true;

        try {
            await createPayment({
                claimId: this.selectedClaimId,
                paymentAmount: amount,
                transactionReference: this.transactionReference,
                remarks: this.paymentRemarks
            });

            this.showToast(
                'Payment Initiated',
                'Payment record created successfully.',
                'success'
            );

            this.paymentAmount = '';
            this.transactionReference = '';
            this.paymentRemarks = '';

            await this.loadPayments();

        } catch (error) {
            this.showToast(
                'Payment Failed',
                this.getErrorMessage(error),
                'error'
            );

        } finally {
            this.isLoading = false;
        }
    }

    // Update an individual payment's status.
    async handleStatusChange(event) {

        const paymentId = event.target.dataset.id;
        const newStatus = event.detail.value;

        if (!paymentId || !newStatus) {
            return;
        }

        this.isLoading = true;

        try {
            await updatePaymentStatus({
                paymentId: paymentId,
                newStatus: newStatus
            });

            this.showToast(
                'Status Updated',
                'Payment status changed to ' + newStatus + '.',
                'success'
            );

            await this.loadPayments();

        } catch (error) {
            this.showToast(
                'Status Update Failed',
                this.getErrorMessage(error),
                'error'
            );

            await this.loadPayments();

        } finally {
            this.isLoading = false;
        }
    }

    // Display Salesforce toast notifications.
    showToast(label, message, variant) {
        Toast.show({
            label: label,
            message: message,
            variant: variant
        }, this);
    }

    // Extract a useful message from Apex errors.
    getErrorMessage(error) {
        if (error?.body?.message) {
            return error.body.message;
        }

        if (error?.message) {
            return error.message;
        }

        return 'An unexpected error occurred.';
    }
}
