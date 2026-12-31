@IsTest
private class ClaimAssignmentServiceTest {

    @TestSetup
    static void setupData() {
        Contact contact = new Contact(
            LastName = 'Test Policyholder'
        );
        insert contact;

        Insurance_Policy__c policy = new Insurance_Policy__c(
            Policyholder__c = contact.Id,
            Policy_Type__c = 'Health',
            Coverage_Amount__c = 100000,
            Premium_Amount__c = 5000,
            Start_Date__c = Date.today().addDays(-30),
            Expiry_Date__c = Date.today().addDays(365),
            Policy_Status__c = 'Active'
        );
        insert policy;

        Insurance_Claim__c claim = new Insurance_Claim__c(
            Policy__c = policy.Id,
            Policyholder__c = contact.Id,
            Claim_Type__c = 'Health',
            Incident_Date__c = Date.today(),
            Submission_Date__c = Datetime.now(),
            Claimed_Amount__c = 10000,
            Claim_Status__c = 'Submitted',
            Description__c = 'Test medical claim'
        );
        insert claim;
    }

    private static Id getAdjusterRoleId() {
        List<UserRole> roles = [
            SELECT Id
            FROM UserRole
            WHERE Name = 'ClaimGuard Adjuster'
            LIMIT 1
        ];

        System.assert(
            !roles.isEmpty(),
            'ClaimGuard Adjuster role must exist.'
        );

        return roles[0].Id;
    }

    private static User createTestUser(Boolean active) {
        String uniqueValue =
            String.valueOf(Crypto.getRandomLong());

        User testUser = new User(
            Alias = 'adjtest',
            Email = 'adjuster' + uniqueValue + '@example.test',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Test Adjuster',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata',
            Username = 'adjuster' + uniqueValue + '@example.test',
            ProfileId = UserInfo.getProfileId(),
            UserRoleId = getAdjusterRoleId(),
            IsActive = active
        );

        insert testUser;
        insert new PermissionSetAssignment(
            AssigneeId = testUser.Id,
            PermissionSetId = [SELECT Id FROM PermissionSet
                               WHERE Name = 'ClaimGuard_Manager'].Id
        );
        return testUser;
    }

    private static Id getClaimId() {
        return [
            SELECT Id
            FROM Insurance_Claim__c
            LIMIT 1
        ].Id;
    }

    @IsTest
    static void testSuccessfulAssignment() {
        Id claimId = getClaimId();
        User adjuster = createTestUser(true);
        Id assignmentId;

        Test.startTest();
        System.runAs(adjuster) {
            assignmentId = ClaimAssignmentService.assignClaim(
                claimId,
                adjuster.Id,
                'Initial assignment'
            );
        }
        Test.stopTest();

        System.assertNotEquals(null, assignmentId);

        Claim_Assignment__c assignment = [
            SELECT Assignment_Status__c, Adjuster__c
            FROM Claim_Assignment__c
            WHERE Id = :assignmentId
        ];

        System.assertEquals(
            'Assigned',
            assignment.Assignment_Status__c
        );
        System.assertEquals(
            adjuster.Id,
            assignment.Adjuster__c
        );

        Insurance_Claim__c updatedClaim = [
            SELECT Assigned_Adjuster__c
            FROM Insurance_Claim__c
            WHERE Id = :claimId
        ];

        System.assertEquals(
            adjuster.Id,
            updatedClaim.Assigned_Adjuster__c
        );
    }

    @IsTest
    static void testDuplicateAssignment() {
        Id claimId = getClaimId();
        User adjuster = createTestUser(true);
        Boolean exceptionThrown = false;

        Test.startTest();
        System.runAs(adjuster) {
            ClaimAssignmentService.assignClaim(
                claimId,
                adjuster.Id,
                'First assignment'
            );

            try {
                ClaimAssignmentService.assignClaim(
                    claimId,
                    adjuster.Id,
                    'Duplicate assignment'
                );
            } catch (AuraHandledException ex) {
                exceptionThrown = true;
            }
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testMissingClaim() {
        User adjuster = createTestUser(true);
        Boolean exceptionThrown = false;

        Test.startTest();
        System.runAs(adjuster) {
            try {
                ClaimAssignmentService.assignClaim(
                    null,
                    adjuster.Id,
                    'Missing claim'
                );
            } catch (AuraHandledException ex) {
                exceptionThrown = true;
            }
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testMissingAdjuster() {
        Id claimId = getClaimId();
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            ClaimAssignmentService.assignClaim(
                claimId,
                null,
                'Missing adjuster'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testAssignmentHistory() {
        Id claimId = getClaimId();
        User adjuster = createTestUser(true);
        List<Claim_Assignment__c> history;

        Test.startTest();
        System.runAs(adjuster) {
            ClaimAssignmentService.assignClaim(
                claimId,
                adjuster.Id,
                'History test'
            );

            history =
                ClaimAssignmentService.getAssignmentHistory(claimId);
        }
        Test.stopTest();

        System.assertEquals(1, history.size());
        System.assertEquals(
            'Assigned',
            history[0].Assignment_Status__c
        );
    }

    @IsTest
    static void testMissingClaimForHistory() {
        User adjuster = createTestUser(true);
        Boolean exceptionThrown = false;

        Test.startTest();
        System.runAs(adjuster) {
            try {
                ClaimAssignmentService.getAssignmentHistory(null);
            } catch (AuraHandledException ex) {
                exceptionThrown = true;
            }
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testReassignmentToAnotherAdjuster() {
        Id claimId = getClaimId();

        User firstAdjuster = createTestUser(true);
        User secondAdjuster = createTestUser(true);

        Id firstAssignmentId;
        Id secondAssignmentId;

        Test.startTest();
        System.runAs(firstAdjuster) {
            firstAssignmentId =
                ClaimAssignmentService.assignClaim(
                    claimId,
                    firstAdjuster.Id,
                    'First adjuster'
                );

            secondAssignmentId =
                ClaimAssignmentService.assignClaim(
                    claimId,
                    secondAdjuster.Id,
                    'Reassigned to second adjuster'
                );
        }
        Test.stopTest();

        Claim_Assignment__c firstAssignment = [
            SELECT Assignment_Status__c
            FROM Claim_Assignment__c
            WHERE Id = :firstAssignmentId
        ];

        Claim_Assignment__c secondAssignment = [
            SELECT Assignment_Status__c, Adjuster__c
            FROM Claim_Assignment__c
            WHERE Id = :secondAssignmentId
        ];

        System.assertEquals(
            'Reassigned',
            firstAssignment.Assignment_Status__c
        );

        System.assertEquals(
            'Assigned',
            secondAssignment.Assignment_Status__c
        );

        System.assertEquals(
            secondAdjuster.Id,
            secondAssignment.Adjuster__c
        );
    }

    @IsTest
    static void testInactiveAdjuster() {
        Id claimId = getClaimId();
        User inactiveAdjuster = createTestUser(false);
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            ClaimAssignmentService.assignClaim(
                claimId,
                inactiveAdjuster.Id,
                'Inactive adjuster test'
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);

        System.assertEquals(
            0,
            [
                SELECT COUNT()
                FROM Claim_Assignment__c
                WHERE Claim__c = :claimId
            ]
        );
    }

    @IsTest
    static void testNonexistentClaim() {
        String claimPrefix =
            Insurance_Claim__c.SObjectType
                .getDescribe().getKeyPrefix();

        Id nonexistentClaimId =
            (Id)(claimPrefix + '000000000001');

        User adjuster = createTestUser(true);
        Boolean exceptionThrown = false;

        Test.startTest();
        System.runAs(adjuster) {
            try {
                ClaimAssignmentService.assignClaim(
                    nonexistentClaimId,
                    adjuster.Id,
                    'Nonexistent claim test'
                );
            } catch (AuraHandledException ex) {
                exceptionThrown = true;
            }
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }
}