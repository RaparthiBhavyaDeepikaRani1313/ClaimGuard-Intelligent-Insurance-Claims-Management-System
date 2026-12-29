@IsTest
private class ClaimNotificationServiceTest {

    private static Insurance_Claim__c createTestClaim() {

        Contact contact = new Contact(
            LastName = 'Notification Test',
            Email = 'notification.test@example.com'
        );
        insert contact;

        Insurance_Policy__c policy = new Insurance_Policy__c(
            Policyholder__c = contact.Id,
            Policy_Type__c = 'Health',
            Coverage_Amount__c = 100000,
            Premium_Amount__c = 5000,
            Start_Date__c = Date.today().addDays(-30),
            Expiry_Date__c = Date.today().addDays(365),
            Policy_Status__c = 'Active'
        );
        insert policy;

        Insurance_Claim__c claim = new Insurance_Claim__c(
            Policy__c = policy.Id,
            Policyholder__c = contact.Id,
            Claim_Type__c = 'Health',
            Incident_Date__c = Date.today().addDays(-5),
            Submission_Date__c = Datetime.now(),
            Claimed_Amount__c = 20000,
            Claim_Status__c = 'Submitted',
            Description__c = 'Notification service test claim'
        );
        insert claim;

        return claim;
    }

    @TestSetup
    static void setupTestData() {
        createTestClaim();
    }

    private static Insurance_Claim__c getTestClaim() {
        return [
            SELECT Id, Name
            FROM Insurance_Claim__c
            LIMIT 1
        ];
    }

    @IsTest
    static void testCreateNotification() {

        Insurance_Claim__c claim = getTestClaim();

        Test.startTest();

        Id notificationId =
            ClaimNotificationService.createNotification(
                claim.Id,
                'customer@example.com',
                'Claim Submitted',
                'Your insurance claim has been submitted successfully.'
            );

        Test.stopTest();

        Claim_Notification__c notification = [
            SELECT Id, Claim__c, Recipient_Email__c,
                   Notification_Type__c, Message__c,
                   Delivery_Status__c, Sent_Date__c
            FROM Claim_Notification__c
            WHERE Id = :notificationId
        ];

        System.assertEquals(claim.Id, notification.Claim__c);
        System.assertEquals(
            'customer@example.com',
            notification.Recipient_Email__c
        );
        System.assertEquals(
            'Claim Submitted',
            notification.Notification_Type__c
        );
        System.assertEquals('Sent', notification.Delivery_Status__c);
        System.assertNotEquals(null, notification.Sent_Date__c);
    }

    @IsTest
    static void testUpdateDeliveryStatusToSent() {

        Insurance_Claim__c claim = getTestClaim();

        Id notificationId =
            ClaimNotificationService.createNotification(
                claim.Id,
                'customer@example.com',
                'Claim Approved',
                'Your claim has been approved.'
            );

        Test.startTest();

        ClaimNotificationService.updateDeliveryStatus(
            notificationId,
            'Sent'
        );

        Test.stopTest();

        Claim_Notification__c notification = [
            SELECT Delivery_Status__c, Sent_Date__c
            FROM Claim_Notification__c
            WHERE Id = :notificationId
        ];

        System.assertEquals('Sent', notification.Delivery_Status__c);
        System.assertNotEquals(null, notification.Sent_Date__c);
    }

    @IsTest
    static void testUpdateDeliveryStatusToFailed() {

        Insurance_Claim__c claim = getTestClaim();

        Id notificationId =
            ClaimNotificationService.createNotification(
                claim.Id,
                'customer@example.com',
                'Claim Assigned',
                'Your claim has been assigned.'
            );

        Test.startTest();

        ClaimNotificationService.updateDeliveryStatus(
            notificationId,
            'Failed'
        );

        Test.stopTest();

        Claim_Notification__c notification = [
            SELECT Delivery_Status__c, Sent_Date__c
            FROM Claim_Notification__c
            WHERE Id = :notificationId
        ];

        System.assertEquals('Failed', notification.Delivery_Status__c);
        System.assertEquals(null, notification.Sent_Date__c);
    }

    @IsTest
    static void testGetNotificationHistory() {
                delete [SELECT Id FROM Claim_Notification__c];
        Insurance_Claim__c claim = getTestClaim();

        ClaimNotificationService.createNotification(
            claim.Id,
            'customer@example.com',
            'Claim Submitted',
            'First notification.'
        );

        ClaimNotificationService.createNotification(
            claim.Id,
            'customer@example.com',
            'Documents Required',
            'Please upload the required documents.'
        );

        Test.startTest();

        List<Claim_Notification__c> history =
            ClaimNotificationService.getNotificationHistory(claim.Id);

        Test.stopTest();

        System.assertEquals(
            2,
            history.size(),
            'Expected exactly two notification records.'
        );

        Set<String> notificationTypes = new Set<String>();

        for (Claim_Notification__c notification : history) {
            notificationTypes.add(notification.Notification_Type__c);
        }

        System.assert(
            notificationTypes.contains('Claim Submitted'),
            'Claim Submitted notification should exist.'
        );

        System.assert(
            notificationTypes.contains('Documents Required'),
            'Documents Required notification should exist.'
        );
    }

    @IsTest
    static void testEmptyNotificationHistory() {
                delete [SELECT Id FROM Claim_Notification__c];
        Insurance_Claim__c claim = getTestClaim();

        Test.startTest();

        List<Claim_Notification__c> history =
            ClaimNotificationService.getNotificationHistory(claim.Id);

        Test.stopTest();

        System.assertEquals(0, history.size());
    }

    @IsTest
    static void testNullClaimIdForHistory() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            ClaimNotificationService.getNotificationHistory(null);
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testNullNotificationIdForStatusUpdate() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            ClaimNotificationService.updateDeliveryStatus(
                null,
                'Sent'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }
}