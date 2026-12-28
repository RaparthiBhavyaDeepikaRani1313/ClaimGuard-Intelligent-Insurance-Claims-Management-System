
import { LightningElement, track } from 'lwc';

import createNotification
    from '@salesforce/apex/ClaimNotificationService.createNotification';

import updateDeliveryStatus
    from '@salesforce/apex/ClaimNotificationService.updateDeliveryStatus';

import getNotificationHistory
    from '@salesforce/apex/ClaimNotificationService.getNotificationHistory';

import Toast from 'lightning/toast';

export default class ClaimNotificationManagement extends LightningElement {

    selectedClaimId = '';
    recipientEmail = '';
    notificationType = '';
    message = '';

    @track notifications = [];

    isLoading = false;

    notificationTypeOptions = [
        { label: 'Claim Submitted', value: 'Claim Submitted' },
        { label: 'Claim Assigned', value: 'Claim Assigned' },
        { label: 'Documents Required', value: 'Documents Required' },
        { label: 'Claim Approved', value: 'Claim Approved' },
        { label: 'Claim Rejected', value: 'Claim Rejected' },
        { label: 'Claim Settled', value: 'Claim Settled' }
    ];

    deliveryStatusOptions = [
        { label: 'Pending', value: 'Pending' },
        { label: 'Sent', value: 'Sent' },
        { label: 'Failed', value: 'Failed' }
    ];

    // Summary getters

    get totalNotifications() {
        return this.notifications.length;
    }

    get sentCount() {
        return this.notifications.filter(
            item => item.Delivery_Status__c === 'Sent'
        ).length;
    }

    get pendingCount() {
        return this.notifications.filter(
            item => item.Delivery_Status__c === 'Pending'
        ).length;
    }

    get failedCount() {
        return this.notifications.filter(
            item => item.Delivery_Status__c === 'Failed'
        ).length;
    }

    get hasNotifications() {
        return this.notifications.length > 0;
    }

    // Claim selection

    async handleClaimChange(event) {

        this.selectedClaimId = event.detail.recordId;

        this.notifications = [];

        if (this.selectedClaimId) {
            await this.loadNotificationHistory();
        }
    }

    handleEmailChange(event) {
        this.recipientEmail = event.target.value;
    }

    handleTypeChange(event) {
        this.notificationType = event.detail.value;
    }

    handleMessageChange(event) {
        this.message = event.target.value;
    }

    // Load notification history

    async loadNotificationHistory() {

        if (!this.selectedClaimId) {
            this.notifications = [];
            return;
        }

        this.isLoading = true;

        try {

            const result = await getNotificationHistory({
                claimId: this.selectedClaimId
            });

            this.notifications = (result || []).map(item => {

                let statusClass = 'status-badge';

                if (item.Delivery_Status__c === 'Sent') {
                    statusClass += ' status-sent';
                } else if (item.Delivery_Status__c === 'Failed') {
                    statusClass += ' status-failed';
                } else {
                    statusClass += ' status-pending';
                }

                return {
                    ...item,
                    statusClass
                };
            });

        } catch (error) {

            this.showToast(
                'History Loading Failed',
                this.getErrorMessage(error),
                'error'
            );

        } finally {

            this.isLoading = false;
        }
    }

    // Create notification

    async handleCreateNotification() {

        if (!this.selectedClaimId) {
            this.showToast(
                'Validation Error',
                'Please select a claim.',
                'warning'
            );
            return;
        }

        if (!this.recipientEmail.trim()) {
            this.showToast(
                'Validation Error',
                'Please enter recipient email.',
                'warning'
            );
            return;
        }

        if (!this.notificationType) {
            this.showToast(
                'Validation Error',
                'Please select notification type.',
                'warning'
            );
            return;
        }

        if (!this.message.trim()) {
            this.showToast(
                'Validation Error',
                'Please enter notification message.',
                'warning'
            );
            return;
        }

        this.isLoading = true;

        try {

            await createNotification({

                claimId: this.selectedClaimId,

                recipientEmail: this.recipientEmail.trim(),

                notificationType: this.notificationType,

                message: this.message.trim()

            });

            this.showToast(
                'Success',
                'Notification created successfully.',
                'success'
            );

            this.recipientEmail = '';
            this.notificationType = '';
            this.message = '';

            await this.loadNotificationHistory();

        } catch (error) {

            this.showToast(
                'Creation Failed',
                this.getErrorMessage(error),
                'error'
            );

        } finally {

            this.isLoading = false;
        }
    }

    // Update delivery status

    async handleStatusChange(event) {

        const notificationId = event.target.dataset.id;
        const newStatus = event.detail.value;

        if (!notificationId || !newStatus) {
            return;
        }

        this.isLoading = true;

        try {

            await updateDeliveryStatus({

                notificationId: notificationId,

                newStatus: newStatus

            });

            this.showToast(
                'Status Updated',
                'Notification delivery status updated successfully.',
                'success'
            );

            await this.loadNotificationHistory();

        } catch (error) {

            this.showToast(
                'Update Failed',
                this.getErrorMessage(error),
                'error'
            );

        } finally {

            this.isLoading = false;
        }
    }

    // Manual refresh

    async handleRefresh() {
        await this.loadNotificationHistory();
    }

    // Reset form

    handleReset() {

        this.recipientEmail = '';
        this.notificationType = '';
        this.message = '';

        const inputs = this.template.querySelectorAll(
            'lightning-input, lightning-combobox, lightning-textarea'
        );

        inputs.forEach(input => {
            input.value = '';
        });
    }

    // Toast helper

    showToast(title, message, variant) {

        Toast.show({
            label: title,
            message: message,
            variant: variant
        }, this);
    }

    // Error helper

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
