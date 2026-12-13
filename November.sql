-- Databricks notebook source
-- MAGIC %md
-- MAGIC # November 2026 SOC simulation
-- MAGIC This reproducible classroom example replaces only the three soc_nov26_a3_ tables below.

-- COMMAND ----------

-- Bronze retains one replay and one malformed record.
CREATE OR REPLACE TABLE workspace.default.soc_nov26_a3_bronze USING DELTA AS
WITH templates(event_id,event_type,severity) AS (VALUES
(101, 'Firewall', 'High'),
(102, 'Malware', 'Critical'),
(103, 'Login', 'Low'),
(104, 'DLP', 'High'),
(105, 'Firewall', 'Medium'),
(106, 'Malware', 'Critical'),
(107, 'Login', 'Medium'),
(108, 'Login', 'Low'),
(109, 'DLP', 'High'),
(110, 'Firewall', 'Medium'),
(111, 'Login', 'Low'),
(112, 'Malware', 'Critical')),
seeds AS (
 SELECT event_id * 60 + id AS k, event_type, severity AS original_severity
 FROM templates CROSS JOIN range(60)
), sample AS (
 SELECT k AS event_id, timestampadd(MINUTE,cast(pmod(xxhash64(k,'clock'),43200) AS INT),TIMESTAMP '2026-11-01 00:00:00') AS event_time,
 event_type, CASE WHEN pmod(xxhash64(k,'risk'),100)<40 THEN original_severity
 WHEN pmod(xxhash64(k,'level'),100)<55 THEN 'Low' ELSE 'Medium' END AS severity,
 CASE WHEN pmod(xxhash64(k,'case'),100)<25 THEN 'Open' WHEN pmod(xxhash64(k,'case'),100)<45 THEN 'Review' ELSE 'Closed' END AS status FROM seeds
)
, logs AS (
 SELECT event_id,to_json(named_struct('id',cast(event_id as string),'type',event_type,
 'severity',if(severity='High',' high ',severity),'status',status,'time',cast(event_time as string))) AS raw_json FROM sample
)
SELECT raw_json FROM logs
UNION ALL SELECT raw_json FROM logs WHERE event_id=6060
UNION ALL SELECT '{"id":"bad","type":"Login","severity":"High","status":"Open","time":"2026-11-01 00:00:00"}';
SELECT count(*) AS raw_rows FROM workspace.default.soc_nov26_a3_bronze;

-- COMMAND ----------

-- Silver uses exact-row deduplication. Conflicting updates would need a separate policy.
CREATE OR REPLACE TABLE workspace.default.soc_nov26_a3_silver USING DELTA AS
WITH parsed AS (
 SELECT try_cast(get_json_object(raw_json,'$.id') AS BIGINT) AS event_id,
 try_cast(get_json_object(raw_json,'$.time') AS TIMESTAMP) AS event_time,
 get_json_object(raw_json,'$.type') AS event_type,
 initcap(trim(get_json_object(raw_json,'$.severity'))) AS severity,
 get_json_object(raw_json,'$.status') AS status FROM workspace.default.soc_nov26_a3_bronze
)
SELECT DISTINCT * FROM parsed WHERE event_id IS NOT NULL AND event_time IS NOT NULL
AND severity IN ('High','Critical','Medium','Low') AND status IN ('Open','Review','Closed');
SELECT count(*) AS events,count(distinct event_id) AS unique_ids FROM workspace.default.soc_nov26_a3_silver;

-- COMMAND ----------

-- Gold keeps detail for filtering and adds counts per day, type, severity and status.
CREATE OR REPLACE TABLE workspace.default.soc_nov26_a3_gold USING DELTA AS
SELECT *,date(event_time) AS event_day,if(severity='Critical',1,0) AS critical_flag,
 if(status='Open',1,0) AS open_flag,
 count(*) OVER (PARTITION BY date(event_time),event_type,severity,status) AS group_size
FROM workspace.default.soc_nov26_a3_silver;
SELECT status, count(*) AS events, sum(critical_flag) AS critical,
 count_if(severity IN ('High','Critical')) AS high_or_critical FROM workspace.default.soc_nov26_a3_gold GROUP BY status;

-- COMMAND ----------

SELECT assert_true((SELECT count(*) FROM workspace.default.soc_nov26_a3_bronze)=722),
 assert_true(count(*)=720 AND count(distinct event_id)=720),
 assert_true(sum(critical_flag)=68 AND sum(open_flag)=154 AND sum(critical_flag*open_flag)=15),
 assert_true(count_if(status='Open' AND severity IN ('Critical','High'))=31)
FROM workspace.default.soc_nov26_a3_gold;
