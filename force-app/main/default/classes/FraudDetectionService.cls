public with sharing class FraudDetectionService {

    /**
     * Evaluates a collection of claims and populates:
     * Risk_Score__c and Risk_Level__c.
     *
     * Designed for bulk processing.
     */
    public static void evaluateClaims(
        List<Insurance_Claim__c> claims
    ) {
        if (claims == null || claims.isEmpty()) {
            return;
        }

        Set<Id> policyholderIds = new Set<Id>();
        Set<Id> policyIds = new Set<Id>();
        Set<Id> existingClaimIds = new Set<Id>();

        for (Insurance_Claim__c claim : claims) {
            if (claim.Policyholder__c != null) {
                policyholderIds.add(claim.Policyholder__c);
            }

            if (claim.Policy__c != null) {
                policyIds.add(claim.Policy__c);
            }

            if (claim.Id != null) {
                existingClaimIds.add(claim.Id);
            }
        }

        // Retrieve associated policies.
        Map<Id, Insurance_Policy__c> policyMap =
            new Map<Id, Insurance_Policy__c>();

        if (!policyIds.isEmpty()) {
            policyMap = new Map<Id, Insurance_Policy__c>([
                SELECT Id, Start_Date__c, Coverage_Amount__c
                FROM Insurance_Policy__c
                WHERE Id IN :policyIds
            ]);
        }

        // Retrieve previous claims belonging to these policyholders.
        List<Insurance_Claim__c> previousClaims =
            new List<Insurance_Claim__c>();

        if (!policyholderIds.isEmpty()) {
            if (existingClaimIds.isEmpty()) {
                previousClaims = [
                    SELECT Id, Policyholder__c, Description__c
                    FROM Insurance_Claim__c
                    WHERE Policyholder__c IN :policyholderIds
                ];
            } else {
                previousClaims = [
                    SELECT Id, Policyholder__c, Description__c
                    FROM Insurance_Claim__c
                    WHERE Policyholder__c IN :policyholderIds
                    AND Id NOT IN :existingClaimIds
                ];
            }
        }

        // Count previous claims and track incident descriptions.
        Map<Id, Integer> claimCountMap = new Map<Id, Integer>();

        Map<Id, Set<String>> descriptionMap =
            new Map<Id, Set<String>>();

        for (Insurance_Claim__c oldClaim : previousClaims) {

            Id holderId = oldClaim.Policyholder__c;

            Integer count = claimCountMap.containsKey(holderId)
                ? claimCountMap.get(holderId)
                : 0;

            claimCountMap.put(holderId, count + 1);

            if (!descriptionMap.containsKey(holderId)) {
                descriptionMap.put(holderId, new Set<String>());
            }

            if (String.isNotBlank(oldClaim.Description__c)) {
                descriptionMap.get(holderId).add(
                    normalizeDescription(oldClaim.Description__c)
                );
            }
        }

        // Evaluate each incoming claim.
        for (Insurance_Claim__c claim : claims) {

                        Id holderId = claim.Policyholder__c;

            FraudRules.Context context = new FraudRules.Context();
            context.policy = policyMap.get(claim.Policy__c);
            context.previousClaims = claimCountMap.containsKey(holderId)
                ? claimCountMap.get(holderId) : 0;
            context.previousDescriptions = descriptionMap.containsKey(holderId)
                ? descriptionMap.get(holderId) : new Set<String>();
            context.description = String.isBlank(claim.Description__c)
                ? null : normalizeDescription(claim.Description__c);

            Integer score = 0;
            for (FraudRules.Rule rule : FraudRules.all()) {
                score += rule.score(claim, context);
            }
            // Prevent scores exceeding 100.
            score = Math.min(score, ClaimConstants.MAX_RISK_SCORE);

            claim.Risk_Score__c = score;

            // Determine risk classification.
            if (score <= ClaimConstants.LOW_RISK_MAX) {
                claim.Risk_Level__c = ClaimConstants.RISK_LOW;
            } else if (score <= ClaimConstants.MEDIUM_RISK_MAX) {
                claim.Risk_Level__c = ClaimConstants.RISK_MEDIUM;
            } else {
                claim.Risk_Level__c = ClaimConstants.RISK_HIGH;
            }
        }
    }

    /**
     * Normalize descriptions for basic duplicate detection.
     */
    private static String normalizeDescription(String value) {
        return value.trim().toLowerCase().replaceAll('\\s+', ' ');
    }
        
}