public with sharing class ClaimPaymentService {

    private static final Set<String> VALID_STATUSES =
        new Set<String>{
            'Initiated',
            'Processing',
            'Completed',
            'Failed',
            'Cancelled'
        };

    private static final Set<String> RESERVED_STATUSES =
        new Set<String>{
            'Initiated',
            'Processing',
            'Completed'
        };


    // =====================================================
    // 1. CREATE PAYMENT
    // =====================================================

    @AuraEnabled
    public static Id createPayment(
        Id claimId,
        Decimal paymentAmount,
        String transactionReference,
        String remarks
    ) {

        if (claimId == null) {
            throw new AuraHandledException(
                'Please select an insurance claim.'
            );
        }

        if (paymentAmount == null || paymentAmount <= 0) {
            throw new AuraHandledException(
                'Payment amount must be greater than zero.'
            );
        }

        if (String.isBlank(transactionReference)) {
            throw new AuraHandledException(
                'Transaction reference is required.'
            );
        }

        try {

            // Lock the parent claim to prevent concurrent
            // payment requests from exceeding the approved amount.
            Insurance_Claim__c claim = [
                SELECT Id,
                       Claim_Status__c,
                       Approved_Amount__c
                FROM Insurance_Claim__c
                WHERE Id = :claimId
                WITH USER_MODE
                LIMIT 1
                FOR UPDATE
            ];

            if (claim.Claim_Status__c != 'Approved') {
                throw new AuraHandledException(
                    'Payments can only be initiated for approved claims.'
                );
            }

            if (claim.Approved_Amount__c == null ||
                claim.Approved_Amount__c <= 0) {
                throw new AuraHandledException(
                    'The claim does not have a valid approved amount.'
                );
            }

            // Calculate all existing reserved payments.
            Decimal existingReservedAmount =
                getReservedPaymentAmount(claimId, null);

            Decimal totalAfterPayment =
                existingReservedAmount + paymentAmount;

            // Enforce cumulative payment limit.
            if (totalAfterPayment > claim.Approved_Amount__c) {

                Decimal remainingAmount =
                    claim.Approved_Amount__c -
                    existingReservedAmount;

                throw new AuraHandledException(
                    'Payment exceeds the remaining approved amount. ' +
                    'Remaining payable amount: ' +
                    String.valueOf(remainingAmount)
                );
            }

            Claim_Payment__c payment =
                new Claim_Payment__c(
                    Claim__c = claim.Id,
                    Payment_Amount__c = paymentAmount,
                    Payment_Status__c = 'Initiated',
                    Transaction_Reference__c =
                        transactionReference.trim(),
                    Payment_Remarks__c = remarks
                );

            Database.insert(payment, AccessLevel.USER_MODE);

            return payment.Id;

        } catch (AuraHandledException ex) {
            throw ex;

        } catch (QueryException ex) {
            throw new AuraHandledException(
                'Claim could not be found, locked, or access was denied.'
            );

        } catch (DmlException ex) {
            throw new AuraHandledException(
                'Payment creation failed: ' +
                ex.getDmlMessage(0)
            );

        } catch (Exception ex) {
            throw new AuraHandledException(
                'Unable to create the payment.'
            );
        }
    }
    // =====================================================
    // 2. UPDATE PAYMENT STATUS
    // =====================================================

    @AuraEnabled
    public static void updatePaymentStatus(
        Id paymentId,
        String newStatus
    ) {

        if (paymentId == null) {
            throw new AuraHandledException(
                'Please select a payment.'
            );
        }

        if (String.isBlank(newStatus) ||
            !VALID_STATUSES.contains(newStatus)) {
            throw new AuraHandledException(
                'Please select a valid payment status.'
            );
        }

        try {

            // First retrieve the related claim ID.
            Claim_Payment__c initialPayment = [
                SELECT Id, Claim__c
                FROM Claim_Payment__c
                WHERE Id = :paymentId
                WITH USER_MODE
                LIMIT 1
            ];

            // Lock the parent claim before calculating totals.
            Insurance_Claim__c claim = [
                SELECT Id,
                       Claim_Status__c,
                       Approved_Amount__c
                FROM Insurance_Claim__c
                WHERE Id = :initialPayment.Claim__c
                WITH USER_MODE
                LIMIT 1
                FOR UPDATE
            ];

            // Re-query payment after acquiring the parent lock.
            Claim_Payment__c payment = [
                SELECT Id,
                       Claim__c,
                       Payment_Amount__c,
                       Payment_Status__c,
                       Payment_Date__c
                FROM Claim_Payment__c
                WHERE Id = :paymentId
                WITH USER_MODE
                LIMIT 1
            ];
                        if (payment.Payment_Status__c == 'Completed' &&
                newStatus != 'Completed') {
                throw new AuraHandledException(
                    'A completed payment cannot be changed.'
                );
            }
            // Only approved claims can have completed payments.
            if (newStatus == 'Completed' &&
                claim.Claim_Status__c != 'Approved') {

                throw new AuraHandledException(
                    'A payment can only be completed for an approved claim.'
                );
            }

            // Check cumulative amount whenever the new status
            // reserves funds.
            if (isReservedStatus(newStatus)) {

                if (claim.Approved_Amount__c == null ||
                    claim.Approved_Amount__c <= 0) {

                    throw new AuraHandledException(
                        'The claim does not have a valid approved amount.'
                    );
                }

                // Exclude the current payment from the existing total.
                Decimal otherReservedAmount =
                    getReservedPaymentAmount(
                        claim.Id,
                        payment.Id
                    );

                Decimal totalAfterUpdate =
                    otherReservedAmount +
                    payment.Payment_Amount__c;

                if (totalAfterUpdate > claim.Approved_Amount__c) {

                    throw new AuraHandledException(
                        'This status change would exceed the approved claim amount.'
                    );
                }
            }

            payment.Payment_Status__c = newStatus;

            // Record the payment date when completed.
            if (newStatus == 'Completed' &&
                payment.Payment_Date__c == null) {

                payment.Payment_Date__c = Date.today();
            }

            Database.update(payment, AccessLevel.USER_MODE);
                        if (newStatus == 'Completed') {
                AggregateResult paid = [
                    SELECT SUM(Payment_Amount__c) total
                    FROM Claim_Payment__c
                    WHERE Claim__c = :claim.Id
                    AND Payment_Status__c = 'Completed'
                ];
                if ((Decimal) paid.get('total') >= claim.Approved_Amount__c) {
                    claim.Claim_Status__c = 'Settled';
                    Database.update(claim, AccessLevel.USER_MODE);
                }
            }
        } catch (AuraHandledException ex) {
            throw ex;

        } catch (QueryException ex) {
            throw new AuraHandledException(
                'Payment or related claim could not be found, or access was denied.'
            );

        } catch (DmlException ex) {
            throw new AuraHandledException(
                'Payment status update failed: ' +
                ex.getDmlMessage(0)
            );

        } catch (Exception ex) {
            throw new AuraHandledException(
                'Unable to update the payment.'
            );
        }
    }


    // =====================================================
    // 3. CHECK WHETHER PAYMENT STATUS RESERVES FUNDS
    // =====================================================

    private static Boolean isReservedStatus(String status) {

        return RESERVED_STATUSES.contains(status);
    }


    // =====================================================
    // 4. CALCULATE CUMULATIVE RESERVED PAYMENT AMOUNT
    // =====================================================

    private static Decimal getReservedPaymentAmount(
        Id claimId,
        Id excludedPaymentId
    ) {

        Decimal total = 0;

        List<Claim_Payment__c> payments = [
            SELECT Id,
                   Payment_Amount__c,
                   Payment_Status__c
            FROM Claim_Payment__c
            WHERE Claim__c = :claimId
            AND Payment_Status__c IN (
                'Initiated',
                'Processing',
                'Completed'
            )
            WITH USER_MODE
        ];

        for (Claim_Payment__c payment : payments) {

            // Avoid counting the current payment twice
            // during a status update.
            if (payment.Id == excludedPaymentId) {
                continue;
            }

            if (payment.Payment_Amount__c != null) {
                total += payment.Payment_Amount__c;
            }
        }

        return total;
    }


    // =====================================================
    // 5. RETRIEVE PAYMENT HISTORY
    // =====================================================

   
@AuraEnabled
public static List<Claim_Payment__c> getPaymentHistory(Id claimId) {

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
                   Payment_Amount__c,
                   Payment_Date__c,
                   Payment_Status__c,
                   Transaction_Reference__c,
                   Payment_Remarks__c,
                   CreatedDate
            FROM Claim_Payment__c
            WHERE Claim__c = :claimId
            WITH USER_MODE
            ORDER BY CreatedDate DESC
        ];

    } catch (QueryException ex) {
        throw new AuraHandledException(
            'Unable to load payment history. Check Claim Payment object and field permissions.'
        );

    } catch (Exception ex) {
        throw new AuraHandledException(
            'Unexpected error while loading payment history.'
        );
    }
}

}