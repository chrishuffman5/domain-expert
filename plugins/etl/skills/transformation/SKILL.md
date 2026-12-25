---
name: transformation
description: "Cross-platform guidance for data transformation technologies. Compares dbt Core, dbt Cloud, Spark, and DuckDB. WHEN: \"data transformation\", \"dbt vs Spark\", \"which transform tool\", \"medallion architecture\", \"ELT transformation tool comparison\". Do NOT use for dbt-specific questions (models, Jinja, incremental strategies) -- use `dbt-core` or `dbt-cloud`. Do NOT use for Spark-specific questions (DataFrame API, Catalyst, tuning) -- use the `spark` skill. Do NOT use for DuckDB-specific ETL questions -- use the `duckdb` skill."
license: MIT
---

# Transformation

This skill helps determine which data transformation technology best matches a given need, and covers cross-tool comparison and selection guidance directly.

## Decision Matrix

| Signal | See Skill |
|--------|----------|
| dbt, model, ref(), source(), macro, Jinja, incremental, snapshot, seed, test, dbt Core, dbt v2 | `dbt-core` |
| dbt platform (dbt Cloud), platform CLI, dbt Mesh, Semantic Layer, Catalog (dbt Explorer), Cloud IDE | `dbt-cloud` |
| Spark, PySpark, DataFrame, RDD, SparkSQL, Catalyst, Tungsten, spark-submit, Databricks | `spark` |
| DuckDB for transformation, local SQL, file-based ETL, in-process analytics | See `duckdb` skill |
| Transformation comparison, "dbt vs Spark", SQL vs DataFrame, which transform tool | Handled directly (below) |

## How to Choose

1. **Extract technology signals** from the question -- tool names, file extensions (.sql models, .py scripts), CLI commands (dbt run, spark-submit), function names (ref(), spark.read).
2. **Check for version specifics** -- if a version is mentioned (dbt 1.12 or v2, Spark 4.3), see the technology skill, which points to the version reference.
3. **Comparison requests** -- if comparing transformation tools, use the framework below.
4. **Ambiguous requests** -- if the request is "transform data in the warehouse" without specifying a tool, gather context (warehouse platform, data volume, team skills, SQL vs code preference) before recommending one.

## Tool Selection Framework

### Comparison Matrix

| Dimension | dbt (Core 1.x or v2) | dbt platform (dbt Cloud) | Apache Spark | DuckDB |
|---|---|---|---|---|
| **Language** | SQL + Jinja2, Python models on some warehouses | SQL + Jinja2, Python models on some warehouses | Python, Scala, Java, SQL | SQL |
| **Execution** | Compiles SQL, warehouse executes | Managed runtime, warehouse executes | Distributed cluster | In-process, single node |
| **Scale** | Warehouse-limited (TB-scale typical) | Warehouse-limited | Petabyte-scale | One machine; larger-than-memory steps spill to disk |
| **Cost** | Free (1.x and `dbt-oss` are Apache 2.0; `dbt` v2 is free but proprietary) + warehouse compute | Seats plus usage (Developer plan free) + warehouse compute | Cluster compute (Databricks, EMR, Dataproc) | Free |
| **Testing** | Built-in (unique, not_null, relationships, custom) | Built-in + CI/CD integration | Manual (pytest, chispa, deequ) | Standard SQL assertions |
| **Lineage** | Auto-generated DAG, docs | Enhanced lineage, Explorer UI | Manual (OpenLineage, SparkListener) | None built-in |
| **Best For** | Analytics engineering, warehouse-native ELT | Managed dbt for teams, scheduling + IDE | Large-scale ETL, ML pipelines, lakehouse | Local dev, CI testing, small-scale ETL |
| **Version** | Core 1.12 and v2.0 | Managed release tracks (v1 or v2) | 3.5 LTS (security fixes), 4.x (4.3.0 current) | 2.0 LTS (2.0.1) |

### When to Pick Which

**Choose self-hosted dbt when:**
- Transformations are SQL-expressible (joins, aggregations, window functions, CTEs)
- Team values version-controlled, tested, documented SQL
- Warehouse provides sufficient compute (Snowflake, BigQuery, Redshift, Databricks SQL)
- Analytics engineering workflow (staging > intermediate > marts)

**Choose the dbt platform when:**
- Team wants managed scheduling, browser IDE, and built-in CI
- dbt Mesh (cross-project references) or Semantic Layer is needed
- Organization prefers SaaS over self-hosted infrastructure

**Choose Spark when:**
- Data volume exceeds warehouse cost tolerance (multi-TB+)
- Transformations require imperative logic (ML features, complex parsing, graph algorithms)
- Lakehouse architecture (Delta Lake, Iceberg, Hudi) is the target
- Databricks is the primary platform (see the database plugin's `databricks` skill)

**Choose DuckDB when:**
- The largest single step fits one machine, including disk space for spilling
- Local development or CI testing of transformation logic
- File-based ETL (Parquet/CSV transformations without a warehouse)
- Cost-sensitive workloads where warehouse compute is overkill

## Anti-Patterns

1. **Spark for small data** -- A Spark cluster for datasets under 100 GB adds JVM overhead, cluster management, and cost. dbt or DuckDB handles this faster.
2. **dbt for real-time** -- dbt models are batch-oriented. Sub-minute transformation requires Spark Structured Streaming, Kafka Streams, or Flink.
3. **Ignoring dbt tests** -- dbt tests are zero-cost to add and catch data quality issues before they propagate to dashboards. Skipping them is technical debt.
4. **One-size-fits-all tool** -- Using Spark for everything (including 50-row lookup tables) or dbt for everything (including ML feature engineering). Match the tool to the task.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

Transformation engines read and write warehouses and lakes, so the exposure is the driver/connector TLS to those systems; PQC is decided by the engine's runtime (Python OpenSSL 3.5+, Go 1.24+; Java on JDK 27+ or 25.0.5+ (JEP 527)) or the warehouse vendor, not by the transformation framework.

- **Always check the runtime image that executes the transformations** and verify warehouse endpoints with `openssl s_client -tls1_3 -groups X25519MLKEM768`.
- See the `dbt-core`, `dbt-cloud`, `spark` and `duckdb` skills for specifics.

## Reference Files

- The `overview` skill's `references/paradigm-transformation.md` -- Transformation paradigm fundamentals (in-warehouse vs distributed vs in-process, common patterns). Read for comparison and architectural questions.
- The `overview` skill's `references/concepts.md` -- ETL/ELT fundamentals (SCD types, incremental processing, data quality) that apply across all transformation tools.
