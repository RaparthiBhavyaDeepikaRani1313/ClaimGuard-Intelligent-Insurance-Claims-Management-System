@IsTest
private class ClaimGuardSecurityTest {

    @TestSetup
    static void setupData() {
        Contact person = new Contact(LastName = 'Security Test');
        insert person;

        Insurance_Policy__c policy = new Insurance_Policy__c(
            Policyholder__c = person.Id,
            Policy_Type__c = 'Health',
            Coverage_Amount__c = 100000,
            Premium_Amount__c = 5000,
            Start_Date__c = Date.today().addDays(-30),
            Expiry_Date__c = Date.today().addDays(365),
            Policy_Status__c = 'Active'
        );
        insert policy;

        List<Insurance_Claim__c> claims = new List<Insurance_Claim__c>();
        for (String status : new List<String>{
                'Submitted', 'Under Review', 'Pending Documents',
                'Investigation', 'Approved', 'Rejected', 'Settled' }) {
            claims.add(new Insurance_Claim__c(
                Policy__c = policy.Id,
                Policyholder__c = person.Id,
                Claim_Type__c = 'Health',
                Incident_Date__c = Date.today().addDays(-5),
                Claimed_Amount__c = 1000,
                Claim_Status__c = status
            ));
        }
        insert claims;
    }

    @IsTest
    static void analyticsCountsEveryStatus() {
        ClaimGuardAnalyticsService.AnalyticsSummary result =
            ClaimGuardAnalyticsService.getAnalyticsSummary();

        System.assertEquals(7, result.totalClaims);
        System.assertEquals(1, result.pendingDocumentsClaims);
        System.assertEquals(1, result.investigationClaims);
        System.assertEquals(1, result.rejectedClaims);
        System.assertEquals(1, result.settledClaims);
    }

    @IsTest
    static void userWithoutPermissionIsBlocked() {
        Id claimId = [SELECT Id FROM Insurance_Claim__c LIMIT 1].Id;
        Profile standard =
            [SELECT Id FROM Profile WHERE Name = 'Standard User'];
        User outsider = new User(
            LastName = 'Outsider',
            Alias = 'outs',
            Email = 'outsider@example.com',
            Username = 'outsider' + System.currentTimeMillis() + '@example.com',
            ProfileId = standard.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert outsider;

        Integer blocked = 0;
        System.runAs(outsider) {
            try { FraudAlertService.createAlert(claimId, 'Test'); }
            catch (Exception e) { blocked++; }
            try { FraudAlertService.updateAlertStatus(claimId, 'Confirmed'); }
            catch (Exception e) { blocked++; }
            try { FraudAlertService.getAlertsForClaim(claimId); }
            catch (Exception e) { blocked++; }
            try {
                ClaimReviewService.submitReview(
                    claimId, 'Recommended Rejection', 'Test', null);
            } catch (Exception e) { blocked++; }
            try { ClaimReviewService.getReviewHistory(claimId); }
            catch (Exception e) { blocked++; }
            try {
                ClaimPaymentService.createPayment(claimId, 100, 'SEC-1', 'Test');
            } catch (Exception e) { blocked++; }
            try {
                ClaimPaymentService.updatePaymentStatus(claimId, 'Completed');
            } catch (Exception e) { blocked++; }
            try { ClaimPaymentService.getPaymentHistory(claimId); }
            catch (Exception e) { blocked++; }
            try { ClaimGuardAnalyticsService.getAnalyticsSummary(); }
            catch (Exception e) { blocked++; }
        }

        System.assertEquals(9, blocked, 'Every call should be refused.');
    }
}