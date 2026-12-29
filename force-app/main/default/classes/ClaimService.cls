public with sharing class ClaimService {

    @AuraEnabled
    public static Id submitClaim(
        Id policyId,
        String claimType,
        Date incidentDate,
        Decimal claimedAmount,
        String description
    ) {
        if (policyId == null) {
            throw new AuraHandledException(
                'Please select an insurance policy.'
            );
        }

        if (String.isBlank(claimType)) {
            throw new AuraHandledException(
                'Claim type is required.'
            );
        }

        if (incidentDate == null) {
            throw new AuraHandledException(
                'Incident date is required.'
            );
        }

        if (claimedAmount == null || claimedAmount <= 0) {
            throw new AuraHandledException(
                'Claim amount must be greater than zero.'
            );
        }

        try {
            Insurance_Policy__c policy = [
                SELECT Id, Policyholder__c
                FROM Insurance_Policy__c
                WHERE Id = :policyId
                WITH USER_MODE
                LIMIT 1
            ];

            Insurance_Claim__c newClaim =
                new Insurance_Claim__c(
                    Policy__c = policy.Id,
                    Policyholder__c = policy.Policyholder__c,
                    Claim_Type__c = claimType,
                    Incident_Date__c = incidentDate,
                    Submission_Date__c = Datetime.now(),
                    Claimed_Amount__c = claimedAmount,
                    Description__c = description,
                    Claim_Status__c = 'Submitted'
                );

            Database.insert(newClaim, AccessLevel.SYSTEM_MODE);

            return newClaim.Id;

        } catch (AuraHandledException ex) {
            throw ex;
        } catch (DmlException ex) {
            throw new AuraHandledException(
                'Claim submission failed: ' + ex.getDmlMessage(0)
            );
        } catch (Exception ex) {
            throw new AuraHandledException(
                'Unable to submit claim. Check your policy and permissions.'
            );
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Insurance_Claim__c> getRecentClaims() {

        return [
            SELECT Id,
                   Name,
                   Claim_Type__c,
                   Claimed_Amount__c,
                   Approved_Amount__c,
                   Claim_Status__c,
                   Risk_Score__c,
                   Risk_Level__c,
                   Incident_Date__c,
                   Submission_Date__c,
                   Policy__c,
                   Policy__r.Name
            FROM Insurance_Claim__c
            WITH USER_MODE
            ORDER BY CreatedDate DESC
            LIMIT 50
        ];
    }
}