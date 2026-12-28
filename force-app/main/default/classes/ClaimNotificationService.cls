public with sharing class ClaimNotificationService {
    @AuraEnabled
    public static Id createNotification(
        Id claimId,
        String recipientEmail,
        String notificationType,
        String message
    ) {
        if (claimId == null) {
            throw new AuraHandledException('Claim ID is required.');
        }

        Claim_Notification__c notification =
            new Claim_Notification__c(
                Claim__c = claimId,
                Recipient_Email__c = recipientEmail,
                Notification_Type__c = notificationType,
                Message__c = message,
                Delivery_Status__c = 'Pending'
            );

        insert notification;
        return notification.Id;
    }

    @AuraEnabled
    public static void updateDeliveryStatus(
        Id notificationId,
        String status
    ) {
        if (notificationId == null) {
            throw new AuraHandledException(
                'Notification ID is required.'
            );
        }
        if (String.isBlank(status)) {
            throw new AuraHandledException('Delivery status is required.');
        }

        Claim_Notification__c notification = [
            SELECT Id, Delivery_Status__c, Sent_Date__c
            FROM Claim_Notification__c
            WHERE Id = :notificationId
            LIMIT 1
        ];

        notification.Delivery_Status__c = status;

        if (status == 'Sent') {
            notification.Sent_Date__c = System.now();
        } else {
            notification.Sent_Date__c = null;
        }

        update notification;
    }

    @AuraEnabled
    public static List<Claim_Notification__c> getNotificationHistory(
        Id claimId
    ) {
        if (claimId == null) {
            throw new AuraHandledException('Claim ID is required.');
        }

        return [
            SELECT Id,
                   Name,
                   Claim__c,
                   Recipient_Email__c,
                   Notification_Type__c,
                   Message__c,
                   Delivery_Status__c,
                   Sent_Date__c,
                   CreatedDate
            FROM Claim_Notification__c
            WHERE Claim__c = :claimId
            ORDER BY CreatedDate DESC
        ];
    }
}