WITH costs AS (
    SELECT policy, sum(cpu_ns) AS cpu_ns, sum(missed) AS missed, sum(test_count) AS test_count
    FROM replay GROUP BY policy
), baseline AS (SELECT cpu_ns FROM costs WHERE policy = 'full')
SELECT policy, test_count, missed, costs.cpu_ns AS cpu_ns, baseline.cpu_ns-costs.cpu_ns AS saved_cpu_ns,
       CASE WHEN baseline.cpu_ns > costs.cpu_ns
            THEN 60000000000.0 * missed / (baseline.cpu_ns-costs.cpu_ns) END AS misses_per_cpu_minute
FROM costs CROSS JOIN baseline ORDER BY policy;
