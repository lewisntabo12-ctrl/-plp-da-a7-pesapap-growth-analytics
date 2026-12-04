# PesaPap Growth & Onboarding Experiment Memo

**To:** Head of Growth, PesaPap  
**From:** Growth Analytics  
**Subject:** Onboarding Screen Rollout Recommendation, Validated Growth KPIs, and Key Caveats  

## Result

We recommend **rolling out the simplified onboarding screen (Group B) to 100% of new sign-ups**, supported by clean post-signup transaction validation (`seed=77`, 3,000 users, 12,000 raw transactions):

* **Onboarding Experiment Lift:** Group B converted at **13.81%** (215 / 1,557 users) vs. **10.46%** in Group A (151 / 1,443 users) — an absolute gain of **+3.34 percentage points** (**+31.96% relative lift**, 95% CI: **+1.01 pp to +5.67 pp**, $\chi^2 = 7.51$, $p = 0.0061$), with balanced group composition across counties ($p = 0.6987$).
* **Data Validation Catch:** **3,737 of 12,000 raw transactions (31.14%)**, representing **KES 5,022,531.00** in raw amount, have `txn_date < signup_date` and were excluded from validated growth metrics.
* **Validated Core KPIs:** Across **8,263 valid transactions** totaling **KES 10,956,778.00** across **2,716 active users** (90.5% of 3,000 registered users), validated **ARPU** is **KES 3,652.26**, **ARPPU** is **KES 4,034.16**, and **Average Order Value (AOV)** is **KES 1,326.00**.

## Impact

Applying the **+3.34 percentage point** conversion lift to a typical batch of **3,000 new sign-ups** yields roughly **~100 additional converted users** (from ~314 to ~414 conversions), or **~334 additional converted users per 10,000 sign-ups**. Using validated post-signup **ARPU (KES 3,652.26)** and **ARPPU (KES 4,034.16)** as directional benchmarks, converting more users into active transactors expands gross payment volume while keeping growth reporting grounded in true post-signup activity rather than inflated pre-signup records.

## Recommendation

1. **Ship Group B to 100% of New Users & Monitor Post-Onboarding Retention:** Roll out the simplified sign-up screen to all incoming sign-ups while tracking whether newly converted Group B users sustain repeat transactions across subsequent months (`Send Money`, `Airtime`, `Bill Pay`, and `Merchant Pay`).
2. **Fix Upstream Event Timestamps & Standardize on Validated Metrics:** Patch the logging pipeline responsible for the **3,737 pre-signup transactions (31.14%)** (`txn_date < signup_date`) and lock growth dashboards onto validated post-signup tables so budget and channel ROI decisions are not distorted.

## Caveats

* **Synthetic Data & Experiment Scope:** The dataset (`seed=77`) is synthetically generated, and `experiment.csv` measures onboarding `converted` rather than long-term post-conversion transaction volume or net margin.
* **Timestamp Anomaly & Window Censoring:** The 31.14% pre-signup transaction rate indicates a data-generation/logging anomaly that must be verified in production logs; additionally, later signup cohorts have shorter observable follow-up windows than earlier cohorts, making recent retention cells incomplete.
