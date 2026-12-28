
@IsTest
private class ClaimReviewServiceTest {

    @TestSetup
    static void setupData() {

        Contact contact = new Contact(
            LastName = 'Test Policyholder'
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

        Insurance_Claim__c claim =
            new Insurance_Claim__c(
                Policy__c = policy.Id,
                Policyholder__c = contact.Id,
                Claim_Type__c = 'Health',
                Incident_Date__c = Date.today(),
                Submission_Date__c = Datetime.now(),
                Claimed_Amount__c = 50000,
                Claim_Status__c = 'Submitted',
                Description__c = 'Test medical insurance claim'
            );
        insert claim;
    }

    private static Insurance_Claim__c getTestClaim() {
        return [
            SELECT Id, Claimed_Amount__c
            FROM Insurance_Claim__c
            LIMIT 1
        ];
    }

    @IsTest
    static void testSuccessfulReviewSubmission() {

        Insurance_Claim__c claim = getTestClaim();

        Test.startTest();

        Id reviewId = ClaimReviewService.submitReview(
            claim.Id,
            'Recommended Approval',
            'Documents verified. Recommend approval.',
            40000
        );

        Test.stopTest();

        Claim_Review__c review = [
            SELECT Id, Claim__c, Reviewer__c, Decision__c,
                   Recommended_Amount__c
            FROM Claim_Review__c
            WHERE Id = :reviewId
        ];

        System.assertEquals(claim.Id, review.Claim__c);
        System.assertEquals(UserInfo.getUserId(), review.Reviewer__c);
        System.assertEquals('Recommended Approval', review.Decision__c);
        System.assertEquals(40000, review.Recommended_Amount__c);
    }

    @IsTest
    static void testOtherValidDecisions() {

        Insurance_Claim__c claim = getTestClaim();

        List<String> decisions = new List<String>{
            'Pending',
            'Recommended Rejection',
            'Request Documents',
            'Escalate'
        };

        for (String decision : decisions) {
            Id reviewId = ClaimReviewService.submitReview(
                claim.Id,
                decision,
                'Review comment',
                null
            );

            System.assertNotEquals(null, reviewId);
        }
    }

    @IsTest
    static void testMissingClaimId() {

        try {
            ClaimReviewService.submitReview(
                null,
                'Pending',
                'Comments',
                null
            );
            System.assert(false, 'Expected an exception.');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testInvalidDecision() {

        Insurance_Claim__c claim = getTestClaim();

        try {
            ClaimReviewService.submitReview(
                claim.Id,
                'Invalid Decision',
                'Comments',
                null
            );
            System.assert(false, 'Expected an exception.');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testNegativeRecommendedAmount() {

        Insurance_Claim__c claim = getTestClaim();

        try {
            ClaimReviewService.submitReview(
                claim.Id,
                'Pending',
                'Comments',
                -100
            );
            System.assert(false, 'Expected an exception.');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testApprovalWithoutRecommendedAmount() {

        Insurance_Claim__c claim = getTestClaim();

        try {
            ClaimReviewService.submitReview(
                claim.Id,
                'Recommended Approval',
                'Comments',
                null
            );
            System.assert(false, 'Expected an exception.');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testRecommendedAmountExceedsClaimAmount() {

        Insurance_Claim__c claim = getTestClaim();

        try {
            ClaimReviewService.submitReview(
                claim.Id,
                'Recommended Approval',
                'Comments',
                60000
            );
            System.assert(false, 'Expected an exception.');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }

    @IsTest
    static void testGetReviewHistory() {

        Insurance_Claim__c claim = getTestClaim();

        ClaimReviewService.submitReview(
            claim.Id,
            'Recommended Approval',
            'Verified',
            40000
        );

        Test.startTest();

        List<Claim_Review__c> reviews =
            ClaimReviewService.getReviewHistory(claim.Id);

        Test.stopTest();

        System.assertEquals(1, reviews.size());
        System.assertEquals(
            'Recommended Approval',
            reviews[0].Decision__c
        );
    }

    @IsTest
    static void testGetReviewHistoryWithNullClaim() {

        try {
            ClaimReviewService.getReviewHistory(null);
            System.assert(false, 'Expected an exception.');
        } catch (AuraHandledException ex) {
            System.assert(true);
        }
    }
}
