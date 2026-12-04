# PesaPap Growth Analytics (`plp-da-a7-pesapap-growth-analytics`)

Growth KPI scorecard, SQL analytics, cohort/RFM diagnostics, onboarding experiment evaluation, and executive recommendation memo for **PesaPap** (synthetic dataset generated with `seed=77`).

## Repository Structure & Table Keys

| File / Table | Primary Key | Foreign Keys & Notes |
| :--- | :--- | :--- |
| `users.csv` (`users`) | `user_id` | User registration attributes (`signup_date`, `county`, `acquisition_channel`). |
| `transactions.csv` (`transactions`) | `txn_id` | `user_id` -> `users.user_id` (validated where `txn_date >= signup_date`; 3,737 pre-signup rows excluded in validation). |
| `experiment.csv` (`experiment`) | `user_id` | `user_id` -> `users.user_id` (`group` in `A`, `B`; binary `converted` flag). |
| `generate_data.py` | — | Reproducible PesaPap generator (`seed=77`) producing `users.csv`, `transactions.csv`, and `experiment.csv`. |
| `sql/queries.sql` | — | Validation query plus SQL questions `a`–`h` (`g` and `h` use CTE, `CASE WHEN`, and `LAG`). |
| `pesapap_analysis.ipynb` | — | Builds `pesapap.db`, executes SQL via `pd.read_sql`, and presents KPIs, RFM, cohorts, and A/B test analysis. |
| `reports/growth_memo.md` | — | One-page executive memo structured as **Result**, **Impact**, **Recommendation**, and **Caveats**. |
| `.gitignore` | — | Excludes `*.db` and generated CSV files (`users.csv`, `transactions.csv`, `experiment.csv`). |
| `requirements.txt` | — | Python dependencies (`pandas`, `numpy`, `scipy`). |

## How to Run

1. Install dependencies:
   ```bash
   pip install -r requirements.txt