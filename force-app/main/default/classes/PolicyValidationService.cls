public with sharing class PolicyValidationService {

    public static void validatePolicy(
        Insurance_Claim__c claimRecord,
        Insurance_Policy__c policyRecord
    ) {

        if (claimRecord == null || policyRecord == null) {
            throw new IllegalArgumentException(
                'Claim and policy information are required.'
            );
        }

        if (claimRecord.Claimed_Amount__c == null ||
            claimRecord.Claimed_Amount__c <= 0) {

            throw new IllegalArgumentException(
                'Claimed amount must be greater than zero.'
            );
        }

        if (policyRecord.Policy_Status__c != 'Active') {
            throw new IllegalArgumentException(
                'The insurance policy is not active.'
            );
        }

        if (claimRecord.Incident_Date__c == null ||
            policyRecord.Start_Date__c == null ||
            policyRecord.Expiry_Date__c == null) {

            throw new IllegalArgumentException(
                'Incident date and policy dates are required.'
            );
        }

        if (claimRecord.Incident_Date__c < policyRecord.Start_Date__c ||
            claimRecord.Incident_Date__c > policyRecord.Expiry_Date__c) {

            throw new IllegalArgumentException(
                'Incident date must fall within the policy coverage period.'
            );
        }

        if (policyRecord.Coverage_Amount__c == null ||
            claimRecord.Claimed_Amount__c > policyRecord.Coverage_Amount__c) {

            throw new IllegalArgumentException(
                'Claimed amount exceeds the policy coverage amount.'
            );
        }
    }
}