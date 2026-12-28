
@IsTest
private class ClaimPaymentServiceTest {

    private static Insurance_Claim__c createClaim(
        String status,
        Decimal claimedAmount,
        Decimal approvedAmount
    ) {
        Contact contact = new Contact(
            LastName = 'Payment Test'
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
            Incident_Date__c = Date.today(),
            Submission_Date__c = Datetime.now(),
            Claimed_Amount__c = claimedAmount,
            Approved_Amount__c = approvedAmount,
            Claim_Status__c = status,
            Description__c = 'Payment service test claim'
        );
        insert claim;

        return claim;
    }

    @IsTest
    static void testSuccessfulPaymentCreation() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        Test.startTest();
        Id paymentId = ClaimPaymentService.createPayment(
            claim.Id,
            5000,
            'TXN-TEST-001',
            'Initial payment'
        );
        Test.stopTest();

        Claim_Payment__c payment = [
            SELECT Claim__c, Payment_Amount__c,
                   Payment_Status__c, Transaction_Reference__c
            FROM Claim_Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals(claim.Id, payment.Claim__c);
        System.assertEquals(5000, payment.Payment_Amount__c);
        System.assertEquals('Initiated', payment.Payment_Status__c);
        System.assertEquals('TXN-TEST-001',
            payment.Transaction_Reference__c);
    }

    @IsTest
    static void testNullClaimId() {
        try {
            ClaimPaymentService.createPayment(
                null, 1000, 'TXN-NULL', 'Test'
            );
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testInvalidPaymentAmount() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        try {
            ClaimPaymentService.createPayment(
                claim.Id, 0, 'TXN-ZERO', 'Test'
            );
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testMissingTransactionReference() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        try {
            ClaimPaymentService.createPayment(
                claim.Id, 1000, '', 'Test'
            );
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testPaymentForUnapprovedClaim() {
        Insurance_Claim__c claim =
            createClaim('Submitted', 10000, 8000);

        try {
            ClaimPaymentService.createPayment(
                claim.Id, 1000, 'TXN-UNAPPROVED', 'Test'
            );
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testPaymentExceedsApprovedAmount() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 3000);

        try {
            ClaimPaymentService.createPayment(
                claim.Id, 4000, 'TXN-EXCEED', 'Test'
            );
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testDuplicateTransactionReference() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        ClaimPaymentService.createPayment(
            claim.Id, 1000, 'TXN-DUPLICATE', 'First'
        );

        try {
            ClaimPaymentService.createPayment(
                claim.Id, 1000, 'TXN-DUPLICATE', 'Second'
            );
            System.assert(false, 'Expected duplicate reference exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testSuccessfulStatusUpdate() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        Id paymentId = ClaimPaymentService.createPayment(
            claim.Id, 2000, 'TXN-STATUS-001', 'Test'
        );

        Test.startTest();
        ClaimPaymentService.updatePaymentStatus(
            paymentId, 'Completed'
        );
        Test.stopTest();

        Claim_Payment__c payment = [
            SELECT Payment_Status__c, Payment_Date__c
            FROM Claim_Payment__c
            WHERE Id = :paymentId
        ];

        System.assertEquals('Completed', payment.Payment_Status__c);
        System.assertEquals(Date.today(), payment.Payment_Date__c);
    }

    @IsTest
    static void testInvalidPaymentStatus() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        Id paymentId = ClaimPaymentService.createPayment(
            claim.Id, 2000, 'TXN-STATUS-002', 'Test'
        );

        try {
            ClaimPaymentService.updatePaymentStatus(
                paymentId, 'Invalid'
            );
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testNullPaymentId() {
        try {
            ClaimPaymentService.updatePaymentStatus(
                null, 'Completed'
            );
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testPaymentHistory() {
        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        ClaimPaymentService.createPayment(
            claim.Id, 1000, 'TXN-HISTORY-001', 'First'
        );

        ClaimPaymentService.createPayment(
            claim.Id, 2000, 'TXN-HISTORY-002', 'Second'
        );

        Test.startTest();
        List<Claim_Payment__c> payments =
            ClaimPaymentService.getPaymentHistory(claim.Id);
        Test.stopTest();

        System.assertEquals(2, payments.size());
    }

    @IsTest
    static void testNullClaimPaymentHistory() {
        try {
            ClaimPaymentService.getPaymentHistory(null);
            System.assert(false, 'Expected exception');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    // Test 1: Multiple payments cannot exceed approved amount.
    @IsTest
    static void testCumulativePaymentLimit() {

        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        ClaimPaymentService.createPayment(
            claim.Id,
            5000,
            'TXN-CUMULATIVE-001',
            'First payment'
        );

        try {
            ClaimPaymentService.createPayment(
                claim.Id,
                4000,
                'TXN-CUMULATIVE-002',
                'Second payment'
            );

            System.assert(
                false,
                'Expected cumulative payment validation exception.'
            );

        } catch (AuraHandledException ex) {
            System.assert(true);
        }

        List<Claim_Payment__c> payments = [
            SELECT Id
            FROM Claim_Payment__c
            WHERE Claim__c = :claim.Id
        ];

        System.assertEquals(
            1,
            payments.size(),
            'The excessive payment must not be inserted.'
        );
    }


    // Test 2: Failed payments should not reserve funds.
    @IsTest
    static void testFailedPaymentExcludedFromCumulativeTotal() {

        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        Id firstPayment =
            ClaimPaymentService.createPayment(
                claim.Id,
                5000,
                'TXN-FAILED-001',
                'First payment'
            );

        ClaimPaymentService.updatePaymentStatus(
            firstPayment,
            'Failed'
        );

        Test.startTest();

        Id secondPayment =
            ClaimPaymentService.createPayment(
                claim.Id,
                8000,
                'TXN-FAILED-002',
                'Replacement payment'
            );

        Test.stopTest();

        Claim_Payment__c payment = [
            SELECT Payment_Amount__c, Payment_Status__c
            FROM Claim_Payment__c
            WHERE Id = :secondPayment
        ];

        System.assertEquals(8000, payment.Payment_Amount__c);
        System.assertEquals('Initiated', payment.Payment_Status__c);
    }


    // Test 3: Failed payment cannot be reactivated
    // if doing so would exceed the approved amount.
    @IsTest
    static void testReactivatingPaymentCannotExceedLimit() {

        Insurance_Claim__c claim =
            createClaim('Approved', 10000, 8000);

        Id firstPayment =
            ClaimPaymentService.createPayment(
                claim.Id,
                5000,
                'TXN-REACTIVATE-001',
                'First payment'
            );

        ClaimPaymentService.updatePaymentStatus(
            firstPayment,
            'Failed'
        );

        ClaimPaymentService.createPayment(
            claim.Id,
            5000,
            'TXN-REACTIVATE-002',
            'Second payment'
        );

        try {
            ClaimPaymentService.updatePaymentStatus(
                firstPayment,
                'Processing'
            );

            System.assert(
                false,
                'Expected cumulative payment validation exception.'
            );

        } catch (AuraHandledException ex) {
            System.assert(true);
        }

        Claim_Payment__c payment = [
            SELECT Payment_Status__c
            FROM Claim_Payment__c
            WHERE Id = :firstPayment
        ];

        System.assertEquals(
            'Failed',
            payment.Payment_Status__c,
            'The failed payment should remain failed.'
        );
    }

}
