public with sharing class ClaimAssignmentService {

    // Retrieve only active users assigned the Adjuster role.
    @AuraEnabled(cacheable=true)
    public static List<User> getAvailableAdjusters() {

        return [
            SELECT Id, Name
            FROM User
            WHERE IsActive = true
            AND UserRole.Name = 'ClaimGuard Adjuster'
            WITH SYSTEM_MODE
            ORDER BY Name
        ];
    }

    // Assign or reassign an insurance claim.
    @AuraEnabled
    public static Id assignClaim(
        Id claimId,
        Id adjusterId,
        String remarks
    ) {
        if (claimId == null) {
            throw new AuraHandledException(
                'Please select an insurance claim.'
            );
        }

        if (adjusterId == null) {
            throw new AuraHandledException(
                'Please select an adjuster.'
            );
        }

        try {
            // Retrieve the selected claim.
            Insurance_Claim__c claim = [
                SELECT Id, Name, Assigned_Adjuster__c,
                       Claim_Status__c
                FROM Insurance_Claim__c
                WHERE Id = :claimId
                WITH USER_MODE
                LIMIT 1
            ];

            // Verify that the selected user is an active adjuster.
            List<User> adjusters = [
                SELECT Id, Name, IsActive, UserRole.Name
                FROM User
                WHERE Id = :adjusterId
                AND IsActive = true
                AND UserRole.Name = 'ClaimGuard Adjuster'
                WITH SYSTEM_MODE
                LIMIT 1
            ];

            if (adjusters.isEmpty()) {
                throw new AuraHandledException(
                    'Selected user is not an active ClaimGuard Adjuster.'
                );
            }

            // Retrieve previous active assignments.
            List<Claim_Assignment__c> previousAssignments = [
                SELECT Id, Adjuster__c, Assignment_Status__c
                FROM Claim_Assignment__c
                WHERE Claim__c = :claimId
                AND Assignment_Status__c IN (
                    'Assigned',
                    'Accepted',
                    'In Progress'
                )
                WITH USER_MODE
            ];

            // Prevent duplicate active assignment to the same adjuster.
            for (Claim_Assignment__c previous : previousAssignments) {
                if (previous.Adjuster__c == adjusterId) {
                    throw new AuraHandledException(
                        'This claim is already assigned to the selected adjuster.'
                    );
                }

                previous.Assignment_Status__c = 'Reassigned';
            }

            // Preserve assignment history.
            if (!previousAssignments.isEmpty()) {
                Database.update(
                    previousAssignments,
                    AccessLevel.USER_MODE
                );
            }

            // Create new assignment.
            Claim_Assignment__c newAssignment =
                new Claim_Assignment__c(
                    Claim__c = claimId,
                    Adjuster__c = adjusterId,
                    Assigned_Date__c = Datetime.now(),
                    Assignment_Status__c = 'Assigned',
                    Remarks__c = remarks
                );

            Database.insert(
                newAssignment,
                AccessLevel.USER_MODE
            );

            // Update the currently assigned adjuster on the claim.
            claim.Assigned_Adjuster__c = adjusterId;

            Database.update(
                claim,
                AccessLevel.USER_MODE
            );
                        Set<Id> oldAdjusters = new Set<Id>();
            for (Claim_Assignment__c previous : previousAssignments) {
                oldAdjusters.add(previous.Adjuster__c);
            }
            new SharingHelper().share(claimId, adjusterId, oldAdjusters);
            return newAssignment.Id;

        } catch (AuraHandledException ex) {
            throw ex;

        } catch (QueryException ex) {
            throw new AuraHandledException(
                'Claim could not be found or access was denied.'
            );

        } catch (DmlException ex) {
            throw new AuraHandledException(
                'Assignment failed: ' + ex.getDmlMessage(0)
            );

        } catch (Exception ex) {
            throw new AuraHandledException(
                'Unable to assign the claim. Please contact the administrator.'
            );
        }
    }

    // Retrieve assignment history for a claim.
    @AuraEnabled(cacheable=true)
    public static List<Claim_Assignment__c> getAssignmentHistory(
        Id claimId
    ) {
        if (claimId == null) {
            throw new AuraHandledException(
                'Please select an insurance claim.'
            );
        }

        return [
            SELECT Id,
                   Name,
                   Claim__c,
                   Claim__r.Name,
                   Adjuster__c,
                   Adjuster__r.Name,
                   Assigned_Date__c,
                   Assignment_Status__c,
                   Remarks__c
            FROM Claim_Assignment__c
            WHERE Claim__c = :claimId
            WITH USER_MODE
            ORDER BY Assigned_Date__c DESC
        ];
    }
        private without sharing class SharingHelper {
        void share(Id claimId, Id adjusterId, Set<Id> oldAdjusters) {
            delete [
                SELECT Id FROM Insurance_Claim__Share
                WHERE ParentId = :claimId
                AND UserOrGroupId IN :oldAdjusters
                AND RowCause = 'Manual'
            ];
                        Database.SaveResult result = Database.insert(new Insurance_Claim__Share(
                ParentId = claimId,
                UserOrGroupId = adjusterId,
                AccessLevel = 'Edit'
            ), false);

            if (!result.isSuccess()) {
                throw new AuraHandledException(
                    'Sharing failed: ' + result.getErrors()[0].getMessage());
            }
        }
    }
}