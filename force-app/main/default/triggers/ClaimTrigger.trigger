
trigger ClaimTrigger on Insurance_Claim__c (
    before insert,
    before update
) {
    if (Trigger.isBefore && Trigger.isInsert) {
        ClaimTriggerHandler.beforeInsert(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        ClaimTriggerHandler.beforeUpdate(Trigger.new);
    }
}
