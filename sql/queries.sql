-- Validation Query: Quantify transactions occurring before user signup_date (invalid chronological records)
SELECT
    COUNT(*) AS total_raw_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) AS pre_signup_txns,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 2) AS pre_signup_pct,
    ROUND(SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END), 2) AS pre_signup_volume_kes
FROM transactions t
LEFT JOIN users u ON t.user_id = u.user_id;

-- Question a: Overall valid transaction volume, transaction count, and active user reach across PesaPap
SELECT
    COUNT(DISTINCT u.user_id) AS total_users,
    COUNT(DISTINCT t.user_id) AS active_users,
    COUNT(t.txn_id) AS valid_txn_count,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS total_valid_volume_kes,
    ROUND(COALESCE(AVG(t.amount), 0), 2) AS avg_order_value_kes
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
   AND t.txn_date >= u.signup_date;

-- Question b: Performance breakdown by product line (valid transactions only)
SELECT
    t.product,
    COUNT(t.txn_id) AS txn_count,
    ROUND(100.0 * COUNT(t.txn_id) / SUM(COUNT(t.txn_id)) OVER (), 2) AS txn_share_pct,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(SUM(t.amount), 2) AS total_volume_kes,
    ROUND(100.0 * SUM(t.amount) / SUM(SUM(t.amount)) OVER (), 2) AS volume_share_pct,
    ROUND(AVG(t.amount), 2) AS avg_txn_amount_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY t.product
ORDER BY total_volume_kes DESC;

-- Question c: Performance breakdown by county across users and valid transactions
SELECT
    u.county,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT t.user_id) AS transacting_users,
    COUNT(t.txn_id) AS valid_txn_count,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS valid_volume_kes,
    ROUND(COALESCE(SUM(t.amount) * 1.0 / NULLIF(COUNT(DISTINCT u.user_id), 0), 0), 2) AS arpu_kes
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
   AND t.txn_date >= u.signup_date
GROUP BY u.county
ORDER BY valid_volume_kes DESC;

-- Question d: Performance breakdown by acquisition channel (valid transactions and conversion/activity)
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id) AS registered_users,
    COUNT(DISTINCT t.user_id) AS transacting_users,
    ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 2) AS activation_rate_pct,
    COUNT(t.txn_id) AS valid_txn_count,
    ROUND(COALESCE(SUM(t.amount), 0), 2) AS valid_volume_kes,
    ROUND(COALESCE(SUM(t.amount) * 1.0 / NULLIF(COUNT(DISTINCT u.user_id), 0), 0), 2) AS arpu_kes
FROM users u
LEFT JOIN transactions t
    ON u.user_id = t.user_id
   AND t.txn_date >= u.signup_date
GROUP BY u.acquisition_channel
ORDER BY valid_volume_kes DESC;

-- Question e: Monthly trend of valid transaction volume, transaction count, and active users
SELECT
    strftime('%Y-%m', t.txn_date) AS txn_month,
    COUNT(t.txn_id) AS valid_txn_count,
    COUNT(DISTINCT t.user_id) AS active_users,
    ROUND(SUM(t.amount), 2) AS monthly_volume_kes,
    ROUND(AVG(t.amount), 2) AS avg_txn_amount_kes
FROM transactions t
JOIN users u ON t.user_id = u.user_id
WHERE t.txn_date >= u.signup_date
GROUP BY strftime('%Y-%m', t.txn_date)
ORDER BY txn_month;

-- Question f: User-level transaction frequency and spend distribution (valid transactions)
SELECT
    CASE
        WHEN txn_cnt = 0 THEN '0 txns (Inactive)'
        WHEN txn_cnt = 1 THEN '1 txn'
        WHEN txn_cnt BETWEEN 2 AND 3 THEN '2-3 txns'
        WHEN txn_cnt BETWEEN 4 AND 6 THEN '4-6 txns'
        ELSE '7+ txns'
    END AS frequency_tier,
    COUNT(*) AS users_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS user_share_pct,
    ROUND(SUM(total_spend), 2) AS tier_volume_kes
FROM (
    SELECT
        u.user_id,
        COUNT(t.txn_id) AS txn_cnt,
        COALESCE(SUM(t.amount), 0) AS total_spend
    FROM users u
    LEFT JOIN transactions t
        ON u.user_id = t.user_id
       AND t.txn_date >= u.signup_date
    GROUP BY u.user_id
) user_agg
GROUP BY frequency_tier
ORDER BY tier_volume_kes DESC;

-- Question g: Month-over-month valid volume growth and momentum classification using CTE, CASE WHEN, and LAG
WITH monthly_vol AS (
    SELECT
        strftime('%Y-%m', t.txn_date) AS txn_month,
        ROUND(SUM(t.amount), 2) AS volume_kes,
        COUNT(t.txn_id) AS txn_count
    FROM transactions t
    JOIN users u ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
    GROUP BY strftime('%Y-%m', t.txn_date)
),
mom_calc AS (
    SELECT
        txn_month,
        txn_count,
        volume_kes,
        LAG(volume_kes) OVER (ORDER BY txn_month) AS prev_month_volume_kes,
        ROUND(
            100.0 * (volume_kes - LAG(volume_kes) OVER (ORDER BY txn_month))
            / NULLIF(LAG(volume_kes) OVER (ORDER BY txn_month), 0),
            2
        ) AS mom_growth_pct
    FROM monthly_vol
)
SELECT
    txn_month,
    txn_count,
    volume_kes,
    prev_month_volume_kes,
    mom_growth_pct,
    CASE
        WHEN prev_month_volume_kes IS NULL THEN 'Baseline Month'
        WHEN mom_growth_pct >= 10.0 THEN 'Strong Growth'
        WHEN mom_growth_pct > 0.0 THEN 'Modest Growth'
        WHEN mom_growth_pct = 0.0 THEN 'Flat'
        ELSE 'Contraction'
    END AS mom_status
FROM mom_calc
ORDER BY txn_month;

-- Question h: Cohort monthly retention and month-over-month retention delta using CTE, CASE WHEN, and LAG
WITH valid_user_txns AS (
    SELECT
        u.user_id,
        strftime('%Y-%m', u.signup_date) AS cohort_month,
        strftime('%Y-%m', t.txn_date) AS active_month
    FROM users u
    JOIN transactions t
        ON u.user_id = t.user_id
       AND t.txn_date >= u.signup_date
),
cohort_sizes AS (
    SELECT
        strftime('%Y-%m', signup_date) AS cohort_month,
        COUNT(DISTINCT user_id) AS cohort_users
    FROM users
    GROUP BY strftime('%Y-%m', signup_date)
),
cohort_activity AS (
    SELECT
        v.cohort_month,
        v.active_month,
        c.cohort_users,
        COUNT(DISTINCT v.user_id) AS retained_users,
        ROUND(100.0 * COUNT(DISTINCT v.user_id) / c.cohort_users, 2) AS retention_pct
    FROM valid_user_txns v
    JOIN cohort_sizes c ON v.cohort_month = c.cohort_month
    GROUP BY v.cohort_month, v.active_month, c.cohort_users
),
cohort_lag AS (
    SELECT
        cohort_month,
        active_month,
        cohort_users,
        retained_users,
        retention_pct,
        LAG(retention_pct) OVER (PARTITION BY cohort_month ORDER BY active_month) AS prev_month_retention_pct
    FROM cohort_activity
)
SELECT
    cohort_month,
    active_month,
    cohort_users,
    retained_users,
    retention_pct,
    ROUND(retention_pct - prev_month_retention_pct, 2) AS mom_retention_delta_pp,
    CASE
        WHEN prev_month_retention_pct IS NULL THEN 'Initial Observed Month'
        WHEN retention_pct - prev_month_retention_pct >= 5.0 THEN 'Rebound / Expansion'
        WHEN retention_pct - prev_month_retention_pct >= -5.0 THEN 'Steady Retention'
        ELSE 'Notable Churn Drop'
    END AS retention_trend_label
FROM cohort_lag
ORDER BY cohort_month, active_month;
