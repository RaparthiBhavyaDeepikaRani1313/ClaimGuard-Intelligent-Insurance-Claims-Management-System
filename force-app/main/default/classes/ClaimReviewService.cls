
public with sharing class ClaimReviewService {

    private static final Set<String> VALID_DECISIONS =
        new Set<String>{
            'Pending',
            'Recommended Approval',
            'Recommended Rejection',
            'Request Documents',
            'Escalate'
        };

    // Submit a claim review.
    @AuraEnabled
    public static Id submitReview(
        Id claimId,
        String decision,
        String comments,
        Decimal recommendedAmount
    ) {

        if (claimId == null) {
            throw new AuraHandledException(
                'Please select an insurance claim.'
            );
        }

        if (String.isBlank(decision) ||
            !VALID_DECISIONS.contains(decision)) {

            throw new AuraHandledException(
                'Please select a valid review decision.'
            );
        }

        if (recommendedAmount != null &&
            recommendedAmount < 0) {

            throw new AuraHandledException(
                'Recommended amount cannot be negative.'
            );
        }

        if (decision == 'Recommended Approval' &&
            recommendedAmount == null) {

            throw new AuraHandledException(
                'Recommended amount is required for approval recommendations.'
            );
        }

        try {

            // Retrieve the selected insurance claim.
            Insurance_Claim__c claim = [
                SELECT Id, Claimed_Amount__c
                FROM Insurance_Claim__c
                WHERE Id = :claimId
                WITH USER_MODE
                LIMIT 1
            ];

            // Validate recommended amount.
            if (recommendedAmount != null &&
                recommendedAmount > claim.Claimed_Amount__c) {

                throw new AuraHandledException(
                    'Recommended amount cannot exceed the claimed amount.'
                );
            }

            // Create the review record.
            Claim_Review__c review =
                new Claim_Review__c(
                    Claim__c = claimId,
                    Reviewer__c = UserInfo.getUserId(),
                    Review_Date__c = Datetime.now(),
                    Decision__c = decision,
                    Review_Comments__c = comments,
                    Recommended_Amount__c = recommendedAmount
                );

            // Insert using current user's permissions.
            Database.insert(
                review,
                AccessLevel.USER_MODE
            );

            return review.Id;

        } catch (AuraHandledException ex) {

            throw ex;

        } catch (QueryException ex) {

            throw new AuraHandledException(
                'Claim could not be found or access was denied.'
            );

        } catch (DmlException ex) {

            throw new AuraHandledException(
                'Review submission failed: ' +
                ex.getDmlMessage(0)
            );

        } catch (Exception ex) {

            throw new AuraHandledException(
                'Unable to submit the claim review.'
            );
        }
    }

    // Retrieve fresh review history for a selected claim.
    @AuraEnabled
    public static List<Claim_Review__c> getReviewHistory(
        Id claimId
    ) {

        if (claimId == null) {
            throw new AuraHandledException(
                'Please select an insurance claim.'
            );
        }

        try {

            return [
                SELECT Id,
                       Name,
                       Claim__c,
                       Claim__r.Name,
                       Reviewer__c,
                       Reviewer__r.Name,
                       Review_Date__c,
                       Decision__c,
                       Review_Comments__c,
                       Recommended_Amount__c
                FROM Claim_Review__c
                WHERE Claim__c = :claimId
                WITH USER_MODE
                ORDER BY Review_Date__c DESC
            ];

        } catch (QueryException ex) {

            throw new AuraHandledException(
                'Unable to retrieve review history. Check your record and field permissions.'
            );

        } catch (Exception ex) {

            throw new AuraHandledException(
                'An unexpected error occurred while retrieving review history.'
            );
        }
    }
}
