
@IsTest
private class PolicyValidationServiceTest {

    private static Insurance_Policy__c createPolicy() {
        return new Insurance_Policy__c(
            Policy_Status__c = 'Active',
            Start_Date__c = Date.today().addDays(-30),
            Expiry_Date__c = Date.today().addDays(30),
            Coverage_Amount__c = 100000
        );
    }

    private static Insurance_Claim__c createClaim() {
        return new Insurance_Claim__c(
            Claimed_Amount__c = 10000,
            Incident_Date__c = Date.today()
        );
    }

    private static void expectFailure(
        Insurance_Claim__c claim,
        Insurance_Policy__c policy
    ) {
        Boolean exceptionThrown = false;

        try {
            PolicyValidationService.validatePolicy(claim, policy);
        } catch (IllegalArgumentException ex) {
            exceptionThrown = true;
        }

        System.assert(
            exceptionThrown,
            'Expected policy validation to reject invalid input.'
        );
    }

    @IsTest
    static void testValidPolicyAndClaim() {
        Insurance_Claim__c claim = createClaim();
        Insurance_Policy__c policy = createPolicy();

        Test.startTest();
        PolicyValidationService.validatePolicy(claim, policy);
        Test.stopTest();

        System.assert(true, 'Valid claim should pass validation.');
    }

    @IsTest
    static void testNullClaim() {
        expectFailure(null, createPolicy());
    }

    @IsTest
    static void testNullPolicy() {
        expectFailure(createClaim(), null);
    }

    @IsTest
    static void testZeroClaimAmount() {
        Insurance_Claim__c claim = createClaim();
        claim.Claimed_Amount__c = 0;

        expectFailure(claim, createPolicy());
    }

    @IsTest
    static void testInactivePolicy() {
        Insurance_Policy__c policy = createPolicy();
        policy.Policy_Status__c = 'Expired';

        expectFailure(createClaim(), policy);
    }

    @IsTest
    static void testMissingRequiredDates() {
        Insurance_Claim__c claim = createClaim();
        claim.Incident_Date__c = null;

        expectFailure(claim, createPolicy());
    }

    @IsTest
    static void testIncidentBeforePolicyStart() {
        Insurance_Claim__c claim = createClaim();
        claim.Incident_Date__c = Date.today().addDays(-60);

        expectFailure(claim, createPolicy());
    }

    @IsTest
    static void testIncidentAfterPolicyExpiry() {
        Insurance_Claim__c claim = createClaim();
        claim.Incident_Date__c = Date.today().addDays(60);

        expectFailure(claim, createPolicy());
    }

    @IsTest
    static void testClaimExceedsCoverage() {
        Insurance_Claim__c claim = createClaim();
        claim.Claimed_Amount__c = 150000;

        expectFailure(claim, createPolicy());
    }

    @IsTest
    static void testMissingCoverageAmount() {
        Insurance_Policy__c policy = createPolicy();
        policy.Coverage_Amount__c = null;

        expectFailure(createClaim(), policy);
    }
}
