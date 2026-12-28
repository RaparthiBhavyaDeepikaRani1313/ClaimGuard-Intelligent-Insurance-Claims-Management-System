
@IsTest
private class ClaimGuardAnalyticsServiceTest {

    @TestSetup
    static void setupTestData() {

        Contact contact = new Contact(
            LastName = 'Analytics Test',
            Email = 'analytics@example.com'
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

        List<Insurance_Claim__c> claims =
            new List<Insurance_Claim__c>();

        claims.add(new Insurance_Claim__c(
            Policy__c = policy.Id,
            Policyholder__c = contact.Id,
            Claim_Type__c = 'Health',
            Incident_Date__c = Date.today().addDays(-5),
            Submission_Date__c = Datetime.now(),
            Claimed_Amount__c = 20000,
            Claim_Status__c = 'Submitted',
            Description__c = 'Analytics submitted claim'
        ));

        claims.add(new Insurance_Claim__c(
            Policy__c = policy.Id,
            Policyholder__c = contact.Id,
            Claim_Type__c = 'Health',
            Incident_Date__c = Date.today().addDays(-4),
            Submission_Date__c = Datetime.now(),
            Claimed_Amount__c = 30000,
            Approved_Amount__c = 25000,
            Claim_Status__c = 'Approved',
            Description__c = 'Analytics approved claim'
        ));

        insert claims;
    }

    @IsTest
    static void testGetAnalyticsSummary() {

        Test.startTest();

        ClaimGuardAnalyticsService.AnalyticsSummary result =
            ClaimGuardAnalyticsService.getAnalyticsSummary();

        Test.stopTest();

        System.assertNotEquals(
            null,
            result,
            'Analytics summary should not be null.'
        );

        System.assertEquals(
            2,
            result.totalClaims,
            'Expected two claims.'
        );

        System.assertEquals(
            1,
            result.submittedClaims,
            'Expected one submitted claim.'
        );

        System.assertEquals(
            1,
            result.approvedClaims,
            'Expected one approved claim.'
        );

        System.assertEquals(
            0,
            result.rejectedClaims,
            'Expected zero rejected claims.'
        );

        System.assertEquals(
            1,
            result.totalPolicies,
            'Expected one insurance policy.'
        );

        System.assertEquals(
            100,
            result.approvalRate,
            'Expected 100 percent approval rate among decided claims.'
        );

        System.assertEquals(
            0,
            result.totalPayments,
            'Expected zero payments.'
        );

        System.assertEquals(
            0,
            result.totalPaymentAmount,
            'Expected zero payment amount.'
        );
    }

    @IsTest
    static void testEmptyAnalyticsSummary() {

        delete [
            SELECT Id
            FROM Claim_Payment__c
        ];

        delete [
            SELECT Id
            FROM Insurance_Claim__c
        ];

        delete [
            SELECT Id
            FROM Insurance_Policy__c
        ];

        Test.startTest();

        ClaimGuardAnalyticsService.AnalyticsSummary result =
            ClaimGuardAnalyticsService.getAnalyticsSummary();

        Test.stopTest();

        System.assertEquals(0, result.totalClaims);
        System.assertEquals(0, result.totalPolicies);
        System.assertEquals(0, result.totalPayments);
        System.assertEquals(0, result.approvalRate);
        System.assertEquals(0, result.highRiskClaims);
    }
}
