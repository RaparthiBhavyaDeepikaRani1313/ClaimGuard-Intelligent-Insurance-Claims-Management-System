trigger ClaimTrigger on Insurance_Claim__c (
    before insert,
    before update
) {
        Trigger_Setting__mdt setting =
        Trigger_Setting__mdt.getInstance('ClaimTrigger');
    if (setting != null && !setting.Enabled__c) {
        return;
    }
    if (Trigger.isBefore && Trigger.isInsert) {
        ClaimTriggerHandler.beforeInsert(Trigger.new);
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        ClaimTriggerHandler.beforeUpdate(Trigger.new);
    }
}