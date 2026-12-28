public class ClaimConstants {

    // Claim Status Values
    public static final String STATUS_SUBMITTED = 'Submitted';
    public static final String STATUS_UNDER_REVIEW = 'Under Review';
    public static final String STATUS_PENDING_DOCUMENTS = 'Pending Documents';
    public static final String STATUS_INVESTIGATION = 'Investigation';
    public static final String STATUS_APPROVED = 'Approved';
    public static final String STATUS_REJECTED = 'Rejected';
    public static final String STATUS_SETTLED = 'Settled';

    // Fraud Risk Levels
    public static final String RISK_LOW = 'Low';
    public static final String RISK_MEDIUM = 'Medium';
    public static final String RISK_HIGH = 'High';

    // Risk Score Thresholds
    public static final Integer LOW_RISK_MAX = 29;
    public static final Integer MEDIUM_RISK_MAX = 59;
    public static final Integer MAX_RISK_SCORE = 100;

    // Fraud Risk Weights
    public static final Integer REPEATED_CLAIMS_WEIGHT = 25;
    public static final Integer HIGH_AMOUNT_WEIGHT = 25;
    public static final Integer INVALID_POLICY_DATE_WEIGHT = 30;
    public static final Integer REPEATED_INCIDENT_WEIGHT = 20;
    public static final Integer MISSING_DOCUMENT_WEIGHT = 10;

    private ClaimConstants() {
    }
}