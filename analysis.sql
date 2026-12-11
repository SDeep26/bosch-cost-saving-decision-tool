-- Bosch cost-saving decision tool: SQL analysis
-- Source table: scored_test_set (actual, prob), imported from scored_test_set.csv
-- Costs are illustrative: GBP 10 per inspection, GBP 500 per missed defect

-- 1) Sanity check: 80,000 units, 463 failures
SELECT COUNT(*) AS units, SUM(actual) AS failures FROM scored_test_set;

-- 2) Lift by risk decile (decile 1 = riskiest 10% of units)
CREATE TABLE lift_by_decile AS
WITH d AS (
  SELECT actual, NTILE(10) OVER (ORDER BY prob DESC) AS decile
  FROM scored_test_set)
SELECT decile,
       COUNT(*) AS units,
       SUM(actual) AS failures,
       ROUND(100.0 * SUM(actual) / COUNT(*), 2) AS failure_rate_pct,
       ROUND((SUM(actual)::numeric / COUNT(*))
             / (SELECT AVG(actual)::numeric FROM scored_test_set), 1) AS lift
FROM d GROUP BY decile ORDER BY decile;

-- 3) Cost curve: cost, recall and precision at each inspection level (0.5% to 50%)
CREATE TABLE cost_curve AS
WITH ranked AS (
  SELECT actual, ROW_NUMBER() OVER (ORDER BY prob DESC) AS rnk
  FROM scored_test_set),
tot AS (SELECT COUNT(*) AS n, SUM(actual) AS fails FROM scored_test_set),
levels AS (SELECT generate_series(0.5, 50, 0.5) AS pct),
base AS (
  SELECT l.pct,
         FLOOR(t.n * l.pct / 100)::int AS units_inspected,
         SUM(CASE WHEN r.rnk <= FLOOR(t.n * l.pct / 100) THEN r.actual ELSE 0 END) AS failures_caught,
         t.fails, t.n
  FROM ranked r CROSS JOIN tot t CROSS JOIN levels l
  GROUP BY l.pct, t.n, t.fails)
SELECT pct AS pct_inspected, units_inspected, failures_caught,
       ROUND(failures_caught::numeric / fails, 3) AS recall,
       ROUND(failures_caught::numeric / units_inspected, 4) AS precision_rate,
       units_inspected * 10 + (fails - failures_caught) * 500 AS total_cost,
       fails * 500 AS cost_no_model,
       n * 10 AS cost_inspect_all
FROM base;