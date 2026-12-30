@IsTest
private class PolicyExpiryBatchTest {

    @IsTest
    static void expiresOnlyPastPolicies() {
        Contact person = new Contact(LastName = 'Batch Test');
        insert person;

        List<Insurance_Policy__c> policies = new List<Insurance_Policy__c>();
        for (Integer i = 0; i < 200; i++) {
            policies.add(new Insurance_Policy__c(
                Policyholder__c = person.Id,
                Policy_Type__c = 'Health',
                Coverage_Amount__c = 100000,
                Premium_Amount__c = 5000,
                Start_Date__c = Date.today().addDays(-400),
                Expiry_Date__c = Date.today().addDays(i < 199 ? -1 : 30),
                Policy_Status__c = 'Active'
            ));
        }
        insert policies;

        Test.startTest();
        new PolicyExpiryBatch().execute((SchedulableContext) null);
        Test.stopTest();

        System.assertEquals(199, [SELECT COUNT() FROM Insurance_Policy__c
                                  WHERE Policy_Status__c = 'Expired']);
        System.assertEquals(1, [SELECT COUNT() FROM Insurance_Policy__c
                                WHERE Policy_Status__c = 'Active']);
    }
}