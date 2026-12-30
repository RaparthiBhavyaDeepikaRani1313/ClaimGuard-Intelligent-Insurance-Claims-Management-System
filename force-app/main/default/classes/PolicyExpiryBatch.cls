public without sharing class PolicyExpiryBatch
        implements Database.Batchable<SObject>, Schedulable {

    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator([
            SELECT Id, Policy_Status__c
            FROM Insurance_Policy__c
            WHERE Policy_Status__c = 'Active'
            AND Expiry_Date__c < TODAY
        ]);
    }

    public void execute(Database.BatchableContext context,
                        List<Insurance_Policy__c> policies) {
        for (Insurance_Policy__c policy : policies) {
            policy.Policy_Status__c = 'Expired';
        }
        Database.update(policies, false);
    }

    public void finish(Database.BatchableContext context) {
    }

    public void execute(SchedulableContext context) {
        Database.executeBatch(new PolicyExpiryBatch(), 200);
    }
}