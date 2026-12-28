
public with sharing class ClaimTriggerHandler {

    public static void beforeInsert(
        List<Insurance_Claim__c> newClaims
    ) {
        processClaims(newClaims);
    }

    public static void beforeUpdate(
        List<Insurance_Claim__c> newClaims
    ) {
        processClaims(newClaims);
    }

    private static void processClaims(
        List<Insurance_Claim__c> claims
    ) {
        if (claims == null || claims.isEmpty()) {
            return;
        }

        Set<Id> policyIds = new Set<Id>();

        for (Insurance_Claim__c claim : claims) {
            if (claim.Policy__c != null) {
                policyIds.add(claim.Policy__c);
            } else {
                claim.addError('An insurance policy is required.');
            }
        }

        Map<Id, Insurance_Policy__c> policies =
            new Map<Id, Insurance_Policy__c>();

        if (!policyIds.isEmpty()) {
            policies = new Map<Id, Insurance_Policy__c>([
                SELECT Id,
                       Policy_Status__c,
                       Start_Date__c,
                       Expiry_Date__c,
                       Coverage_Amount__c
                FROM Insurance_Policy__c
                WHERE Id IN :policyIds
            ]);
        }

        // Validate each claim against its policy.
        for (Insurance_Claim__c claim : claims) {

            if (claim.Policy__c == null) {
                continue;
            }

            Insurance_Policy__c policy =
                policies.get(claim.Policy__c);

            if (policy == null) {
                claim.addError('The selected insurance policy was not found.');
                continue;
            }

            try {
                PolicyValidationService.validatePolicy(
                    claim,
                    policy
                );
            } catch (Exception ex) {
                claim.addError(ex.getMessage());
            }
        }

        // Calculate fraud risk only for claims
        // that passed policy validation.
        List<Insurance_Claim__c> validClaims =
            new List<Insurance_Claim__c>();

        for (Insurance_Claim__c claim : claims) {
            if (claim.hasErrors()) {
                continue;
            }

            validClaims.add(claim);
        }

        if (!validClaims.isEmpty()) {
            try {
                FraudDetectionService.evaluateClaims(validClaims);
            } catch (Exception ex) {
                for (Insurance_Claim__c claim : validClaims) {
                    claim.addError(
                        'Fraud risk evaluation failed. Please contact the administrator.'
                    );
                }
            }
        }
    }
}
