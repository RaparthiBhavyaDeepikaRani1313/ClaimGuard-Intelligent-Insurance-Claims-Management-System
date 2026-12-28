
@IsTest
private class FraudDetectionServiceTest {

    @TestSetup
    static void setupData() {
        Contact customer = new Contact(
            LastName = 'Fraud Test Customer'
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

    private static Insurance_Claim__c createClaim(
        Id policyId,
        Id contactId,
        Decimal amount,
        Date incidentDate,
        String description
    ) {
        return new Insurance_Claim__c(
            Policy__c = policyId,
            Policyholder__c = contactId,
            Claim_Type__c = 'Health',
            Incident_Date__c = incidentDate,
            Claimed_Amount__c = amount,
            Description__c = description,
            Claim_Status__c = 'Submitted'
        );
    }

    private static void insertPreviousClaims(
        Id policyId,
        Id contactId,
        Integer numberOfClaims,
        String description
    ) {
        List<Insurance_Claim__c> oldClaims =
            new List<Insurance_Claim__c>();

        for (Integer i = 0; i < numberOfClaims; i++) {
            oldClaims.add(
                createClaim(
                    policyId,
                    contactId,
                    10000,
                    Date.today().addDays(-5),
                    description
                )
            );
        }

        insert oldClaims;
    }

    @IsTest
    static void testLowRiskClaim() {
        Insurance_Policy__c policy = [
            SELECT Id, Policyholder__c
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c,
            10000,
            Date.today(),
            'Routine medical expense'
        );

        Test.startTest();
        FraudDetectionService.evaluateClaims(
            new List<Insurance_Claim__c>{ claim }
        );
        Test.stopTest();

        System.assertEquals(0, claim.Risk_Score__c);
        System.assertEquals('Low', claim.Risk_Level__c);
    }

    @IsTest
    static void testMediumRiskClaim() {
        Insurance_Policy__c policy = [
            SELECT Id, Policyholder__c
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        insertPreviousClaims(
            policy.Id,
            policy.Policyholder__c,
            2,
            'Previous medical treatment'
        );

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c,
            80000,
            Date.today(),
            'Different medical incident'
        );

        Test.startTest();
        FraudDetectionService.evaluateClaims(
            new List<Insurance_Claim__c>{ claim }
        );
        Test.stopTest();

        System.assertEquals(50, claim.Risk_Score__c);
        System.assertEquals('Medium', claim.Risk_Level__c);
    }

    @IsTest
    static void testHighRiskClaim() {
        Insurance_Policy__c policy = [
            SELECT Id, Policyholder__c
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        insertPreviousClaims(
            policy.Id,
            policy.Policyholder__c,
            2,
            'Repeated medical incident'
        );

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c,
            80000,
            Date.today().addDays(-60),
            'Repeated medical incident'
        );

        Test.startTest();
        FraudDetectionService.evaluateClaims(
            new List<Insurance_Claim__c>{ claim }
        );
        Test.stopTest();

        System.assertEquals(100, claim.Risk_Score__c);
        System.assertEquals('High', claim.Risk_Level__c);
    }

    @IsTest
    static void testRepeatedDescriptionNormalization() {
        Insurance_Policy__c policy = [
            SELECT Id, Policyholder__c
            FROM Insurance_Policy__c
            LIMIT 1
        ];

        insertPreviousClaims(
            policy.Id,
            policy.Policyholder__c,
            1,
            '  Vehicle   damage claim  '
        );

        Insurance_Claim__c claim = createClaim(
            policy.Id,
            policy.Policyholder__c,
            10000,
            Date.today(),
            'vehicle damage claim'
        );

        Test.startTest();
        FraudDetectionService.evaluateClaims(
            new List<Insurance_Claim__c>{ claim }
        );
        Test.stopTest();

        System.assertEquals(20, claim.Risk_Score__c);
        System.assertEquals('Low', claim.Risk_Level__c);
    }

    @IsTest
    static void testNullAndEmptyInput() {
        Test.startTest();

        FraudDetectionService.evaluateClaims(null);
        FraudDetectionService.evaluateClaims(
            new List<Insurance_Claim__c>()
        );

        Test.stopTest();

        System.assert(true, 'Null and empty inputs should return safely.');
    }
}
