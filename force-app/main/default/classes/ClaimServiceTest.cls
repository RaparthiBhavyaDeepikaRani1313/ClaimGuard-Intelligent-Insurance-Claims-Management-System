
@IsTest
private class ClaimServiceTest {

    @TestSetup
    static void createTestData() {

        Contact testContact = new Contact(
            LastName = 'ClaimGuard Test Customer'
        );
        insert testContact;

        Insurance_Policy__c testPolicy =
            new Insurance_Policy__c(
                Policyholder__c = testContact.Id,
                Policy_Type__c = 'Health',
                Coverage_Amount__c = 100000,
                Premium_Amount__c = 5000,
                Start_Date__c = Date.today().addDays(-30),
                Expiry_Date__c = Date.today().addDays(365),
                Policy_Status__c = 'Active'
            );

        insert testPolicy;
    }

    @IsTest
    static void testSuccessfulClaimSubmission() {

        Insurance_Policy__c policy = [
            SELECT Id, Policyholder__c
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        Test.startTest();

        Id claimId = ClaimService.submitClaim(
            policy.Id,
            'Health',
            Date.today(),
            25000,
            'Medical treatment claim for testing'
        );

        Test.stopTest();

        System.assertNotEquals(
            null,
            claimId,
            'Claim should be created successfully.'
        );

        Insurance_Claim__c savedClaim = [
            SELECT Id, Policy__c, Policyholder__c,
                   Claim_Type__c, Claimed_Amount__c,
                   Claim_Status__c, Risk_Score__c
            FROM Insurance_Claim__c
            WHERE Id = :claimId
        ];

        System.assertEquals(policy.Id, savedClaim.Policy__c);
        System.assertEquals(
            policy.Policyholder__c,
            savedClaim.Policyholder__c
        );
        System.assertEquals('Health', savedClaim.Claim_Type__c);
        System.assertEquals(25000, savedClaim.Claimed_Amount__c);
        System.assertEquals('Submitted', savedClaim.Claim_Status__c);
        System.assertNotEquals(null, savedClaim.Risk_Score__c);
    }

    @IsTest
    static void testClaimSubmissionWithoutPolicy() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            ClaimService.submitClaim(
                null,
                'Health',
                Date.today(),
                10000,
                'Testing missing policy'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'Submission without a policy should fail.'
        );
    }

    @IsTest
    static void testClaimSubmissionWithInvalidAmount() {

        Insurance_Policy__c policy = [
            SELECT Id
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            ClaimService.submitClaim(
                policy.Id,
                'Health',
                Date.today(),
                0,
                'Testing invalid amount'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'Zero claim amount should be rejected.'
        );
    }

    @IsTest
    static void testRecentClaimsRetrieval() {

        Insurance_Policy__c policy = [
            SELECT Id
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        Test.startTest();

        ClaimService.submitClaim(
            policy.Id,
            'Health',
            Date.today(),
            15000,
            'Dashboard retrieval test'
        );

        List<Insurance_Claim__c> claims =
            ClaimService.getRecentClaims();

        Test.stopTest();

        System.assertNotEquals(
            null,
            claims,
            'The dashboard should return a claim list.'
        );

        System.assert(
            !claims.isEmpty(),
            'The dashboard should contain the submitted claim.'
        );
    }

@IsTest
static void testMissingClaimType() {
    Insurance_Policy__c policy = [
        SELECT Id FROM Insurance_Policy__c LIMIT 1
    ];

    Boolean failed = false;

    Test.startTest();
    try {
        ClaimService.submitClaim(
            policy.Id, '', Date.today(), 10000, 'Test'
        );
    } catch (AuraHandledException ex) {
        failed = true;
    }
    Test.stopTest();

    System.assert(failed, 'Missing claim type must be rejected.');
}

@IsTest
static void testMissingIncidentDate() {
    Insurance_Policy__c policy = [
        SELECT Id FROM Insurance_Policy__c LIMIT 1
    ];

    Boolean failed = false;

    Test.startTest();
    try {
        ClaimService.submitClaim(
            policy.Id, 'Health', null, 10000, 'Test'
        );
    } catch (AuraHandledException ex) {
        failed = true;
    }
    Test.stopTest();

    System.assert(failed, 'Missing incident date must be rejected.');
}

@IsTest
static void testInactivePolicy() {
    Insurance_Policy__c policy = [
        SELECT Id, Policy_Status__c
        FROM Insurance_Policy__c
        LIMIT 1
    ];

    policy.Policy_Status__c = 'Suspended';
    update policy;

    Boolean failed = false;

    Test.startTest();
    try {
        ClaimService.submitClaim(
            policy.Id, 'Health', Date.today(), 10000, 'Test'
        );
    } catch (AuraHandledException ex) {
        failed = true;
    }
    Test.stopTest();

    System.assert(failed, 'Claims against suspended policies must fail.');
}

@IsTest
static void testClaimAmountExceedsCoverage() {
    Insurance_Policy__c policy = [
        SELECT Id, Coverage_Amount__c
        FROM Insurance_Policy__c
        LIMIT 1
    ];

    Boolean failed = false;

    Test.startTest();
    try {
        ClaimService.submitClaim(
            policy.Id,
            'Health',
            Date.today(),
            policy.Coverage_Amount__c + 1000,
            'Excess coverage test'
        );
    } catch (AuraHandledException ex) {
        failed = true;
    }
    Test.stopTest();

    System.assert(
        failed,
        'Claims exceeding policy coverage must fail.'
    );
}

@IsTest
static void testSubmissionWithDeletedPolicy() {
    Insurance_Policy__c policy = [
        SELECT Id
        FROM Insurance_Policy__c
        LIMIT 1
    ];

    Id deletedPolicyId = policy.Id;
    delete policy;

    Boolean exceptionThrown = false;

    Test.startTest();

    try {
        ClaimService.submitClaim(
            deletedPolicyId,
            'Health',
            Date.today(),
            10000,
            'Testing deleted policy'
        );
    } catch (AuraHandledException ex) {
        exceptionThrown = true;
    }

    Test.stopTest();

    System.assert(
        exceptionThrown,
        'Submission using a deleted policy should fail.'
    );
}


}
