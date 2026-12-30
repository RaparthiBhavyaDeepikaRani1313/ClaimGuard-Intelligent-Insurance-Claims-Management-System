public with sharing class FraudRules {

    public interface Rule {
        Integer score(Insurance_Claim__c claim, Context context);
    }

    public class Context {
        public Insurance_Policy__c policy;
        public Integer previousClaims;
        public Set<String> previousDescriptions;
        public String description;
    }

    public abstract class BaseRule implements Rule {
        private String ruleName;
        private Integer fallback;

        protected BaseRule(String ruleName, Integer fallback) {
            this.ruleName = ruleName;
            this.fallback = fallback;
        }

        public Integer score(Insurance_Claim__c claim, Context context) {
            if (!matches(claim, context)) {
                return 0;
            }
            Fraud_Rule__mdt setting = Fraud_Rule__mdt.getInstance(ruleName);
            return setting == null || setting.Weight__c == null
                ? fallback : setting.Weight__c.intValue();
        }

        protected abstract Boolean matches(
            Insurance_Claim__c claim, Context context);
    }

    public class RepeatedClaims extends BaseRule {
        public RepeatedClaims() { super('Repeated_Claims', 25); }
        protected override Boolean matches(
                Insurance_Claim__c claim, Context context) {
            return context.previousClaims >= 2;
        }
    }

    public class HighAmount extends BaseRule {
        public HighAmount() { super('High_Amount', 25); }
        protected override Boolean matches(
                Insurance_Claim__c claim, Context context) {
            return context.policy != null
                && context.policy.Coverage_Amount__c != null
                && claim.Claimed_Amount__c != null
                && claim.Claimed_Amount__c >=
                    context.policy.Coverage_Amount__c * 0.75;
        }
    }

    public class InvalidPolicyDate extends BaseRule {
        public InvalidPolicyDate() { super('Invalid_Policy_Date', 30); }
        protected override Boolean matches(
                Insurance_Claim__c claim, Context context) {
            return context.policy != null
                && context.policy.Start_Date__c != null
                && claim.Incident_Date__c != null
                && claim.Incident_Date__c < context.policy.Start_Date__c;
        }
    }

    public class RepeatedIncident extends BaseRule {
        public RepeatedIncident() { super('Repeated_Incident', 20); }
        protected override Boolean matches(
                Insurance_Claim__c claim, Context context) {
            return context.description != null
                && context.previousDescriptions.contains(context.description);
        }
    }

    public static List<Rule> all() {
        return new List<Rule>{ new RepeatedClaims(), new HighAmount(),
            new InvalidPolicyDate(), new RepeatedIncident() };
    }
}