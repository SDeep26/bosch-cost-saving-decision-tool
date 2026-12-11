# Bosch Cost-Saving Decision Tool

Ranks production units by failure risk and picks the inspection level that minimises total cost (inspection spend plus the cost of missed defects).

**Result:** inspecting the riskiest 1% of units catches 27% of failures and cuts cost by about 24% (illustrative costs).

## Problem
Only about 0.58% of units fail final inspection, so accuracy is meaningless: a model predicting "all pass" is 99.4% accurate and catches nothing. The real question is how many units to inspect and what it saves.

## Data
Bosch Production Line Performance (Kaggle competition), numeric features. I used the first 400,000 rows (2,316 failures, 0.58%). The raw data is not included; join the competition on Kaggle to download it.

## Method
- Stratified 80/20 train/test split (80,000 test units, 463 failures)
- LightGBM on the raw features: no PCA, no SMOTE, natural failure rate kept
- Evaluated with PR-AUC and the failure catch rate when inspecting only the riskiest units
- Cost model: each unit inspected costs GBP 10; each missed defect costs GBP 500 (illustrative assumptions, not real Bosch costs)
- SHAP to identify the main drivers

## Results
- PR-AUC 0.087 vs 0.0058 for random: about 15x better than chance
- Inspecting the riskiest 1% of units (800) catches 126 failures (27% of all failures) with 15.8% precision
- Total cost on the test set: GBP 176,500 with the model vs GBP 231,500 inspecting nothing and GBP 800,000 inspecting everything
- Saving: about GBP 68,750 per 100k units (24%)

### Sensitivity to the cost of a missed defect
| Cost per miss | Best % inspected | Saving |
|---|---|---|
| GBP 100 | 0.5% | 9.9% |
| GBP 250 | 1.0% | 20.3% |
| GBP 500 | 1.0% | 23.8% |
| GBP 1,000 | 2.0% | 26.3% |
| GBP 2,500 | 42.5% | 15.6% |

### Main risk drivers (SHAP)
Failure risk concentrates in production line 3, stations 29, 30 and 33. The top feature is L3_S29_F3351, roughly twice as influential as the next. These are associations to investigate, not proven causes.

## Files
- bosch_cost_saving_model.ipynb: full Python analysis (model, cost analysis, SHAP)
- scored_test_set.csv: actual outcome and predicted risk for each test unit
- cost_by_cutoff.csv: cost curve calculated in Python
- sensitivity.csv: results under different miss costs
- shap_importance.csv: top 20 features
- analysis.sql: PostgreSQL queries (cost curve, lift by decile)
- cost_curve.csv, lift_by_decile.csv: SQL outputs used by the dashboard
- bosch_dashboard.pbix, dashboard.png: Power BI dashboard and screenshot

## Limitations
- Costs are illustrative; real figures would change the optimal cutoff
- The best cutoff was chosen on the same test set, so the savings are slightly optimistic; a separate validation set or time-based split would be better
- The sample is the first 400,000 rows, not a random sample, and only one dataset was used
- Precision is low in absolute terms (15.8% at the top 1%); the value is in ranking risk
- The Bosch features are anonymised, so SHAP results are indicative only

## SQL and dashboard
SQL (PostgreSQL) on the scored test set: cost by inspection level, lift by risk decile, and the cost curve (see analysis.sql). Power BI dashboard (bosch_dashboard.pbix; open in Power BI Desktop) with an adjustable inspection cutoff.

![Dashboard](dashboard.png)

- Lift by decile: the riskiest 10% of units fail at 2.26%, which is 3.9x the average, and hold 181 of the 463 failures. The ranking is strongest at the top; the middle deciles are noisy.
- Inspecting more than about 12% of units costs more than inspecting nothing under these assumptions.

## Tools
Python, pandas, scikit-learn, LightGBM, SHAP (Kaggle Notebooks); PostgreSQL, DBeaver; Power BI Desktop.
