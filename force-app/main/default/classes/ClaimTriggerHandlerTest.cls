
@IsTest
private class ClaimTriggerHandlerTest {

    @TestSetup
    static void setupData() {
        Contact customer = new Contact(
            LastName = 'Trigger Test Customer'
        );
        insert customer;

        Insurance_Policy__c policy =
            new Insurance_Policy__c(
                Policyholder__c = customer.Id,
                Policy_Type__c = 'Health',
                Coverage_Amount__c = 100000,
                Premium_Amount__c = 5000,
                Start_Date__c = Date.today().addDays(-30),
                Expiry_Date__c = Date.today().addDays(365),
                Policy_Status__c = 'Active'
            );
        insert policy;
    }

    private static Insurance_Policy__c getPolicy() {
        return [
            SELECT Id, Policyholder__c
            FROM Insurance_Policy__c
            LIMIT 1
        ];
    }

    private static Insurance_Claim__c createClaim(
        Id policyId,
        Id contactId
    ) {
        return new Insurance_Claim__c(
            Policy__c = policyId,
            Policyholder__c = contactId,
            Claim_Type__c = 'Health',
            Incident_Date__c = Date.today(),
            Claimed_Amount__c = 10000,
            Description__c = 'Routine medical expense',
            Claim_Status__c = 'Submitted'
        );
    }

    @IsTest
    static void testBeforeInsertWithValidClaim() {
        Insurance_Policy__c policy = getPolicy();

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c
        );

        Test.startTest();
        insert claim;
        Test.stopTest();

        Insurance_Claim__c savedClaim = [
            SELECT Risk_Score__c, Risk_Level__c
            FROM Insurance_Claim__c
            WHERE Id = :claim.Id
        ];

        System.assertEquals(0, savedClaim.Risk_Score__c);
        System.assertEquals('Low', savedClaim.Risk_Level__c);
    }

    @IsTest
    static void testBeforeUpdate() {
        Insurance_Policy__c policy = getPolicy();

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c
        );
        insert claim;

        claim.Description__c = 'Updated medical expense';

        Test.startTest();
        update claim;
        Test.stopTest();

        Insurance_Claim__c updatedClaim = [
            SELECT Description__c, Risk_Score__c, Risk_Level__c
            FROM Insurance_Claim__c
            WHERE Id = :claim.Id
        ];

        System.assertEquals(
            'Updated medical expense',
            updatedClaim.Description__c
        );
        System.assertEquals(0, updatedClaim.Risk_Score__c);
    }

    @IsTest
    static void testClaimWithoutPolicy() {
        Insurance_Claim__c claim = new Insurance_Claim__c(
            Claim_Type__c = 'Health',
            Incident_Date__c = Date.today(),
            Claimed_Amount__c = 10000,
            Claim_Status__c = 'Submitted'
        );

        Test.startTest();
        Database.SaveResult result = Database.insert(claim, false);
        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
        System.assert(
            result.getErrors()[0].getMessage().contains(
                'An insurance policy is required.'
            )
        );
    }

    @IsTest
    static void testClaimWithInactivePolicy() {
        Insurance_Policy__c policy = getPolicy();
        policy.Policy_Status__c = 'Expired';
        update policy;

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c
        );

        Test.startTest();
        Database.SaveResult result = Database.insert(claim, false);
        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
        System.assert(
            result.getErrors()[0].getMessage().contains(
                'The insurance policy is not active.'
            )
        );
    }

    @IsTest
    static void testClaimWithAmountExceedingCoverage() {
        Insurance_Policy__c policy = getPolicy();

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c
        );
        claim.Claimed_Amount__c = 150000;

        Test.startTest();
        Database.SaveResult result = Database.insert(claim, false);
        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
        System.assert(
            result.getErrors()[0].getMessage().contains(
                'Claimed amount exceeds the policy coverage amount.'
            )
        );
    }

    @IsTest
    static void testNullAndEmptyInputs() {
        Test.startTest();

        ClaimTriggerHandler.beforeInsert(null);
        ClaimTriggerHandler.beforeInsert(
            new List<Insurance_Claim__c>()
        );

        ClaimTriggerHandler.beforeUpdate(null);
        ClaimTriggerHandler.beforeUpdate(
            new List<Insurance_Claim__c>()
        );

        Test.stopTest();

        System.assert(true, 'Null and empty inputs should return safely.');
    }

    @IsTest
    static void testInvalidClaimDate() {
        Insurance_Policy__c policy = getPolicy();

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c
        );
        claim.Incident_Date__c = Date.today().addDays(-60);

        Test.startTest();
        Database.SaveResult result = Database.insert(claim, false);
        Test.stopTest();

        System.assertEquals(false, result.isSuccess());
        System.assert(
            result.getErrors()[0].getMessage().contains(
                'Incident date must fall within the policy coverage period.'
            )
        );
    }
}
