
@IsTest
private class FraudAlertServiceTest {

    @TestSetup
    static void setupData() {

        Contact contact = new Contact(
            LastName = 'Fraud Test Policyholder'
        );
        insert contact;

        Insurance_Policy__c policy =
            new Insurance_Policy__c(
                Policyholder__c = contact.Id,
                Policy_Type__c = 'Health',
                Coverage_Amount__c = 100000,
                Premium_Amount__c = 5000,
                Start_Date__c = Date.today().addDays(-30),
                Expiry_Date__c = Date.today().addDays(365),
                Policy_Status__c = 'Active'
            );

        insert policy;

        // Insert two previous claims.
        for (Integer i = 0; i < 2; i++) {

            Insurance_Claim__c previousClaim =
                new Insurance_Claim__c(
                    Policy__c = policy.Id,
                    Policyholder__c = contact.Id,
                    Claim_Type__c = 'Health',
                    Incident_Date__c = Date.today(),
                    Submission_Date__c = Datetime.now(),
                    Claimed_Amount__c = 10000,
                    Claim_Status__c = 'Submitted',
                    Description__c = 'Previous claim ' + i
                );

            insert previousClaim;
        }

        // Insert matching description before the High-risk claim.
        Insurance_Claim__c matchingDescriptionClaim =
            new Insurance_Claim__c(
                Policy__c = policy.Id,
                Policyholder__c = contact.Id,
                Claim_Type__c = 'Health',
                Incident_Date__c = Date.today(),
                Submission_Date__c = Datetime.now(),
                Claimed_Amount__c = 10000,
                Claim_Status__c = 'Submitted',
                Description__c = 'Repeated fraud test incident'
            );

        insert matchingDescriptionClaim;

        // Expected risk score:
        // Repeated claims = 25
        // High amount = 25
        // Repeated description = 20
        // Total = 70 (High).

        Insurance_Claim__c highRiskClaim =
            new Insurance_Claim__c(
                Policy__c = policy.Id,
                Policyholder__c = contact.Id,
                Claim_Type__c = 'Health',
                Incident_Date__c = Date.today(),
                Submission_Date__c = Datetime.now(),
                Claimed_Amount__c = 80000,
                Claim_Status__c = 'Submitted',
                Description__c = 'Repeated fraud test incident'
            );

        insert highRiskClaim;
    }

    // Retrieve the High-risk test claim.
    private static Insurance_Claim__c getTestClaim() {

        return [
            SELECT Id,
                   Risk_Score__c,
                   Risk_Level__c
            FROM Insurance_Claim__c
            WHERE Claimed_Amount__c = 80000
            LIMIT 1
        ];
    }

    // Helper method to create a fraud alert.
    private static Id createTestAlert() {

        Insurance_Claim__c claim = getTestClaim();

        return FraudAlertService.createAlert(
            claim.Id,
            'Unusual claim pattern detected.'
        );
    }

    @IsTest
    static void testSuccessfulAlertCreation() {

        Insurance_Claim__c claim = getTestClaim();

        System.assertEquals(
            'High',
            claim.Risk_Level__c,
            'Test claim must be High risk.'
        );

        System.assertEquals(
            70,
            claim.Risk_Score__c,
            'Expected risk score should be 70.'
        );

        Test.startTest();

        Id alertId = FraudAlertService.createAlert(
            claim.Id,
            'Unusual claim pattern detected.'
        );

        Test.stopTest();

        Fraud_Alert__c alert = [
            SELECT Id,
                   Claim__c,
                   Risk_Score__c,
                   Risk_Level__c,
                   Alert_Reason__c,
                   Alert_Status__c
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        System.assertEquals(claim.Id, alert.Claim__c);
        System.assertEquals(claim.Risk_Score__c, alert.Risk_Score__c);
        System.assertEquals(claim.Risk_Level__c, alert.Risk_Level__c);
        System.assertEquals('New', alert.Alert_Status__c);

        System.assertEquals(
            'Unusual claim pattern detected.',
            alert.Alert_Reason__c
        );
    }

    @IsTest
    static void testNonHighRiskClaimRejected() {

        Insurance_Claim__c claim = getTestClaim();

        claim.Claimed_Amount__c = 10000;
        claim.Description__c =
            'Ordinary claim without suspicious activity';

        update claim;

        claim = [
            SELECT Id, Risk_Level__c
            FROM Insurance_Claim__c
            WHERE Id = :claim.Id
        ];

        System.assertNotEquals('High', claim.Risk_Level__c);

        try {

            FraudAlertService.createAlert(
                claim.Id,
                'Testing non-high risk rejection'
            );

            System.assert(
                false,
                'Expected High-risk validation failure.'
            );

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testMissingClaimId() {

        try {

            FraudAlertService.createAlert(
                null,
                'Suspicious activity'
            );

            System.assert(false, 'Expected an exception.');

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testMissingAlertReason() {

        Insurance_Claim__c claim = getTestClaim();

        try {

            FraudAlertService.createAlert(
                claim.Id,
                ' '
            );

            System.assert(false, 'Expected an exception.');

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testSuccessfulStatusUpdate() {

        Id alertId = createTestAlert();

        Test.startTest();

        FraudAlertService.updateAlertStatus(
            alertId,
            'Under Investigation'
        );

        Test.stopTest();

        Fraud_Alert__c alert = [
            SELECT Alert_Status__c,
                   Investigated_By__c,
                   Investigation_Date__c
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        System.assertEquals(
            'Under Investigation',
            alert.Alert_Status__c
        );

        System.assertEquals(
            UserInfo.getUserId(),
            alert.Investigated_By__c
        );

        System.assertNotEquals(
            null,
            alert.Investigation_Date__c
        );
    }

    @IsTest
    static void testConfirmedStatusUpdate() {

        Id alertId = createTestAlert();

        FraudAlertService.updateAlertStatus(
            alertId,
            'Confirmed'
        );

        Fraud_Alert__c alert = [
            SELECT Alert_Status__c,
                   Investigated_By__c
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        System.assertEquals('Confirmed', alert.Alert_Status__c);

        System.assertEquals(
            UserInfo.getUserId(),
            alert.Investigated_By__c
        );
    }

    @IsTest
    static void testFalsePositiveStatusUpdate() {

        Id alertId = createTestAlert();

        FraudAlertService.updateAlertStatus(
            alertId,
            'False Positive'
        );

        Fraud_Alert__c alert = [
            SELECT Alert_Status__c
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        System.assertEquals(
            'False Positive',
            alert.Alert_Status__c
        );
    }

    @IsTest
    static void testClosedStatusPreservesInvestigationDetails() {

        Id alertId = createTestAlert();

        FraudAlertService.updateAlertStatus(
            alertId,
            'Under Investigation'
        );

        Fraud_Alert__c beforeClose = [
            SELECT Investigated_By__c,
                   Investigation_Date__c
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        FraudAlertService.updateAlertStatus(
            alertId,
            'Closed'
        );

        Fraud_Alert__c alert = [
            SELECT Alert_Status__c,
                   Investigated_By__c,
                   Investigation_Date__c
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        System.assertEquals('Closed', alert.Alert_Status__c);

        System.assertEquals(
            beforeClose.Investigated_By__c,
            alert.Investigated_By__c
        );

        System.assertEquals(
            beforeClose.Investigation_Date__c,
            alert.Investigation_Date__c
        );
    }

    @IsTest
    static void testInvalidAlertStatus() {

        Id alertId = createTestAlert();

        try {

            FraudAlertService.updateAlertStatus(
                alertId,
                'Invalid Status'
            );

            System.assert(false, 'Expected an exception.');

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testMissingAlertId() {

        try {

            FraudAlertService.updateAlertStatus(
                null,
                'Confirmed'
            );

            System.assert(false, 'Expected an exception.');

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testGetAlertsForClaim() {

        Insurance_Claim__c claim = getTestClaim();

        // Account for alerts that may already exist
        // due to other Salesforce automation.
        Integer existingCount =
            FraudAlertService.getAlertsForClaim(claim.Id).size();

        // Create two additional alerts.
        createTestAlert();
        createTestAlert();

        Test.startTest();

        List<Fraud_Alert__c> alerts =
            FraudAlertService.getAlertsForClaim(claim.Id);

        Test.stopTest();

        System.assertEquals(
            existingCount + 2,
            alerts.size(),
            'Two additional alerts should be returned.'
        );

        for (Fraud_Alert__c alert : alerts) {
            System.assertEquals(claim.Id, alert.Claim__c);
        }
    }

    @IsTest
    static void testGetAlertsWithNullClaim() {

        try {

            FraudAlertService.getAlertsForClaim(null);

            System.assert(false, 'Expected an exception.');

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testMissingClaimRecord() {

        Insurance_Claim__c claim = getTestClaim();
        Id claimId = claim.Id;

        delete claim;

        try {

            FraudAlertService.createAlert(
                claimId,
                'Testing missing claim'
            );

            System.assert(false, 'Expected an exception.');

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testMissingAlertRecord() {

        Id alertId = createTestAlert();

        Fraud_Alert__c alert = [
            SELECT Id
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        delete alert;

        try {

            FraudAlertService.updateAlertStatus(
                alertId,
                'Confirmed'
            );

            System.assert(false, 'Expected an exception.');

        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testNewStatusClearsInvestigationDetails() {

        Id alertId = createTestAlert();

        FraudAlertService.updateAlertStatus(
            alertId,
            'Under Investigation'
        );

        FraudAlertService.updateAlertStatus(
            alertId,
            'New'
        );

        Fraud_Alert__c alert = [
            SELECT Alert_Status__c,
                   Investigated_By__c,
                   Investigation_Date__c
            FROM Fraud_Alert__c
            WHERE Id = :alertId
        ];

        System.assertEquals('New', alert.Alert_Status__c);
        System.assertEquals(null, alert.Investigated_By__c);
        System.assertEquals(null, alert.Investigation_Date__c);
    }

    @IsTest
    static void testEmptyAlertHistory() {

        Insurance_Policy__c policy = [
            SELECT Id, Policyholder__c
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        // Create a separate ordinary claim.
        // Its risk score should remain below High.
        Insurance_Claim__c lowRiskClaim =
            new Insurance_Claim__c(
                Policy__c = policy.Id,
                Policyholder__c = policy.Policyholder__c,
                Claim_Type__c = 'Health',
                Incident_Date__c = Date.today(),
                Submission_Date__c = Datetime.now(),
                Claimed_Amount__c = 10000,
                Claim_Status__c = 'Submitted',
                Description__c = 'Unique ordinary test claim'
            );

        insert lowRiskClaim;

        Test.startTest();

        List<Fraud_Alert__c> alerts =
            FraudAlertService.getAlertsForClaim(lowRiskClaim.Id);

        Test.stopTest();

        System.assertEquals(
            0,
            alerts.size(),
            'A claim without a fraud alert should return empty history.'
        );
    }
}
