
public with sharing class FraudAlertService {

    private static final Integer MAX_REASON_LENGTH = 255;

    private static final Set<String> VALID_STATUSES =
        new Set<String>{
            'New',
            'Under Investigation',
            'Confirmed',
            'False Positive',
            'Closed'
        };

    // Create a fraud alert using the claim's existing risk analysis.
    @AuraEnabled
    public static Id createAlert(Id claimId, String alertReason) {

        if (claimId == null) {
            throw new AuraHandledException(
                'Please select an insurance claim.'
            );
        }

        if (String.isBlank(alertReason)) {
            throw new AuraHandledException(
                'Please provide a reason for the fraud alert.'
            );
        }

        String cleanedReason = alertReason.trim();

        if (cleanedReason.length() > MAX_REASON_LENGTH) {
            throw new AuraHandledException(
                'Fraud alert reason cannot exceed 255 characters.'
            );
        }

        try {
            Insurance_Claim__c claim = [
                SELECT Id, Risk_Score__c, Risk_Level__c
                FROM Insurance_Claim__c
                WHERE Id = :claimId
                WITH USER_MODE
                LIMIT 1
            ];

            if (claim.Risk_Score__c == null ||
                claim.Risk_Level__c == null) {

                throw new AuraHandledException(
                    'The claim does not have a completed risk analysis.'
                );
            }

            // Only High-risk claims are eligible for fraud alerts.
            if (claim.Risk_Level__c != 'High') {
                throw new AuraHandledException(
                    'Fraud alerts can only be created for High-risk claims.'
                );
            }

            Fraud_Alert__c alert = new Fraud_Alert__c(
                Claim__c = claim.Id,
                Risk_Score__c = claim.Risk_Score__c,
                Risk_Level__c = claim.Risk_Level__c,
                Alert_Reason__c = cleanedReason,
                Alert_Status__c = 'New'
            );

            Database.insert(alert, AccessLevel.USER_MODE);

            return alert.Id;

        } catch (AuraHandledException ex) {
            throw ex;

        } catch (QueryException ex) {
            throw new AuraHandledException(
                'Claim could not be found or access was denied.'
            );

        } catch (DmlException ex) {
            throw new AuraHandledException(
                'Fraud alert creation failed: ' +
                ex.getDmlMessage(0)
            );

        } catch (Exception ex) {
            throw new AuraHandledException(
                'Unable to create the fraud alert.'
            );
        }
    }

    // Update the investigation status of an existing alert.
    @AuraEnabled
    public static void updateAlertStatus(
        Id alertId,
        String newStatus
    ) {

        if (alertId == null) {
            throw new AuraHandledException(
                'Please select a fraud alert.'
            );
        }

        if (String.isBlank(newStatus) ||
            !VALID_STATUSES.contains(newStatus)) {

            throw new AuraHandledException(
                'Please select a valid alert status.'
            );
        }

        try {
            Fraud_Alert__c alert = [
                SELECT Id, Alert_Status__c
                FROM Fraud_Alert__c
                WHERE Id = :alertId
                WITH USER_MODE
                LIMIT 1
            ];

            alert.Alert_Status__c = newStatus;

            // Resetting to New clears investigation details.
            if (newStatus == 'New') {

                alert.Investigated_By__c = null;
                alert.Investigation_Date__c = null;

            }
            // Closing preserves the original investigation details.
            else if (newStatus != 'Closed') {

                alert.Investigated_By__c = UserInfo.getUserId();
                alert.Investigation_Date__c = Datetime.now();
            }

            Database.update(alert, AccessLevel.USER_MODE);

        } catch (AuraHandledException ex) {
            throw ex;

        } catch (QueryException ex) {
            throw new AuraHandledException(
                'Fraud alert could not be found or access was denied.'
            );

        } catch (DmlException ex) {
            throw new AuraHandledException(
                'Alert status update failed: ' +
                ex.getDmlMessage(0)
            );

        } catch (Exception ex) {
            throw new AuraHandledException(
                'Unable to update the fraud alert.'
            );
        }
    }

    // Retrieve all fraud alerts associated with a claim.
    @AuraEnabled
    public static List<Fraud_Alert__c> getAlertsForClaim(Id claimId) {

        if (claimId == null) {
            throw new AuraHandledException(
                'Please select an insurance claim.'
            );
        }

        try {
            return [
                SELECT Id,
                       Claim__c,
                       Claim__r.Name,
                       Risk_Score__c,
                       Risk_Level__c,
                       Alert_Reason__c,
                       Alert_Status__c,
                       Investigated_By__c,
                       Investigated_By__r.Name,
                       Investigation_Date__c,
                       CreatedDate
                FROM Fraud_Alert__c
                WHERE Claim__c = :claimId
                WITH USER_MODE
                ORDER BY CreatedDate DESC
            ];

        } catch (QueryException ex) {
            throw new AuraHandledException(
                'Unable to load fraud alert history. Check your object and field permissions.'
            );

        } catch (Exception ex) {
            throw new AuraHandledException(
                'An unexpected error occurred while loading fraud alert history.'
            );
        }
    }
}
