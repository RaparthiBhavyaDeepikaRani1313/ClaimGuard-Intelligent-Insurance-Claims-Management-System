public with sharing class ClaimGuardAnalyticsService {

    public class AnalyticsSummary {

        @AuraEnabled public Integer totalClaims { get; set; }
        @AuraEnabled public Integer submittedClaims { get; set; }
        @AuraEnabled public Integer underReviewClaims { get; set; }
        @AuraEnabled public Integer pendingDocumentsClaims { get; set; }
        @AuraEnabled public Integer investigationClaims { get; set; }
        @AuraEnabled public Integer approvedClaims { get; set; }
        @AuraEnabled public Integer rejectedClaims { get; set; }
        @AuraEnabled public Integer settledClaims { get; set; }

        @AuraEnabled public Integer lowRiskClaims { get; set; }
        @AuraEnabled public Integer mediumRiskClaims { get; set; }
        @AuraEnabled public Integer highRiskClaims { get; set; }

        @AuraEnabled public Integer totalPolicies { get; set; }

        @AuraEnabled public Decimal totalPaymentAmount { get; set; }
        @AuraEnabled public Integer totalPayments { get; set; }
        @AuraEnabled public Integer completedPayments { get; set; }
        @AuraEnabled public Integer pendingPayments { get; set; }
        @AuraEnabled public Integer failedPayments { get; set; }

        @AuraEnabled public Decimal approvalRate { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static AnalyticsSummary getAnalyticsSummary() {

        AnalyticsSummary result = new AnalyticsSummary();

        result.totalClaims = 0;
        result.submittedClaims = 0;
        result.underReviewClaims = 0;
        result.pendingDocumentsClaims = 0;
        result.investigationClaims = 0;
        result.approvedClaims = 0;
        result.rejectedClaims = 0;
        result.settledClaims = 0;

        result.lowRiskClaims = 0;
        result.mediumRiskClaims = 0;
        result.highRiskClaims = 0;

        result.totalPolicies = 0;

        result.totalPaymentAmount = 0;
        result.totalPayments = 0;
        result.completedPayments = 0;
        result.pendingPayments = 0;
        result.failedPayments = 0;

        result.approvalRate = 0;

        try {

            // 1. Claim statistics

            for (AggregateResult item : [
                SELECT COUNT(Id) total,
                       Claim_Status__c status
                FROM Insurance_Claim__c
                WITH USER_MODE
                GROUP BY Claim_Status__c
            ]) {

                Integer countValue = (Integer)item.get('total');
                String status = (String)item.get('status');

                result.totalClaims += countValue;

                if (status == 'Submitted') {
                    result.submittedClaims = countValue;
                }
                else if (status == 'Under Review') {
                    result.underReviewClaims = countValue;
                }
                else if (status == 'Pending Documents') {
                    result.pendingDocumentsClaims = countValue;
                }
                else if (status == 'Investigation') {
                    result.investigationClaims = countValue;
                }
                else if (status == 'Approved') {
                    result.approvedClaims = countValue;
                }
                else if (status == 'Rejected') {
                    result.rejectedClaims = countValue;
                }
                else if (status == 'Settled') {
                    result.settledClaims = countValue;
                }
            }

            // 2. Fraud risk statistics

            for (AggregateResult item : [
                SELECT COUNT(Id) total,
                       Risk_Level__c riskLevel
                FROM Insurance_Claim__c
                WITH USER_MODE
                GROUP BY Risk_Level__c
            ]) {

                Integer countValue = (Integer)item.get('total');
                String riskLevel = (String)item.get('riskLevel');

                if (riskLevel == 'Low') {
                    result.lowRiskClaims = countValue;
                }
                else if (riskLevel == 'Medium') {
                    result.mediumRiskClaims = countValue;
                }
                else if (riskLevel == 'High') {
                    result.highRiskClaims = countValue;
                }
            }

            // 3. Policy statistics

            result.totalPolicies = [
                SELECT COUNT()
                FROM Insurance_Policy__c
                WITH USER_MODE
            ];

            // 4. Payment statistics

            AggregateResult paymentStats = [
                SELECT COUNT(Id) total,
                       SUM(Payment_Amount__c) totalAmount
                FROM Claim_Payment__c
                WITH USER_MODE
            ];

            result.totalPayments =
                (Integer)paymentStats.get('total');

                        AggregateResult paidStats = [
                SELECT SUM(Payment_Amount__c) totalAmount
                FROM Claim_Payment__c
                WHERE Payment_Status__c = 'Completed'
                WITH USER_MODE
            ];

            Decimal paymentAmount =
                (Decimal)paidStats.get('totalAmount');

            result.totalPaymentAmount =
                paymentAmount == null ? 0 : paymentAmount;

            // 5. Payment status distribution

            for (AggregateResult item : [
                SELECT COUNT(Id) total,
                       Payment_Status__c status
                FROM Claim_Payment__c
                WITH USER_MODE
                GROUP BY Payment_Status__c
            ]) {

                Integer countValue = (Integer)item.get('total');
                String status = (String)item.get('status');

                if (status == 'Completed') {
                    result.completedPayments = countValue;
                }
                else if (status == 'Initiated' ||
                         status == 'Processing') {
                    result.pendingPayments += countValue;
                }
                else if (status == 'Failed') {
                    result.failedPayments = countValue;
                }
            }

            // 6. Approval rate calculation

                        Integer approvedTotal =
                result.approvedClaims + result.settledClaims;
            Integer decidedClaims =
                approvedTotal + result.rejectedClaims;

            if (decidedClaims > 0) {
                result.approvalRate =
                    (Decimal.valueOf(approvedTotal) / decidedClaims) * 100;
            }

            return result;

        } catch (Exception ex) {

            throw new AuraHandledException(
                'Unable to load analytics: ' + ex.getMessage()
            );
        }
    }
}