# November 2026 security analytics with Databricks and Delta Lake

Open index.html in a browser. The 12 slides run offline. Use the arrow keys to navigate and select Open on slide 7 to explore the 31 high or critical events still open. The slides use a fixed snapshot of fictional data.

## Reproduce the demo

1. Import November.sql into a Databricks workspace as a source notebook. Run all cells with permission to create tables in workspace.default. Each run replaces only soc_nov26_a3_bronze, soc_nov26_a3_silver and soc_nov26_a3_gold.
2. Bronze stores 722 JSON records. Silver excludes one invalid ID and one replay. Gold retains 720 events with flags for the dashboard. The final SQL checks should run without an exception.
3. In Dashboards, import November Gold.lvdash.json and select a SQL warehouse. The dataset reads the Gold table. Expect 720 total, 68 critical and 154 open. Filter to Open to see 15 critical cases.
4. The slideshow runs separately from Databricks. Refresh its embedded counts if the sample changes.

## Presentation notes

Start with the triage question. Use slide 5 to explain why a raw string can survive ingestion even when its ID cannot become an integer. On slide 6, explain why the duplicate would overstate the workload. On slide 7, distinguish critical alone (15 open) from high plus critical (31 open). Finish by comparing the needs of a reporting team and a team storing archives.

All events are synthetic. The final slide links to Databricks documentation and describes AI assistance.
