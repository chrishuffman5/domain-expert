---
name: orchestration
description: "Cross-platform guidance for data pipeline orchestration technologies. Compares Airflow and SSIS. WHEN: \"orchestration\", \"Airflow vs SSIS\", \"DAG scheduling\", \"pipeline dependencies\", \"workflow automation\", \"data pipeline scheduling\", \"backfill\", \"task orchestration\", \"which scheduler\", \"orchestration tool comparison\". Do NOT use for Airflow-specific questions (DAGs, TaskFlow, executors, XCom) -- use the `airflow` skill. Do NOT use for SSIS-specific questions (packages, SSISDB, control flow) -- use the `ssis` skill."
license: MIT
---

# Orchestration

This skill helps determine which data pipeline orchestration technology best matches a given need, and covers cross-tool comparison and selection guidance directly.

## Decision Matrix

| Signal | See Skill |
|--------|----------|
| Airflow, DAG, TaskFlow, XCom, Executor, Provider, Sensor, timetable, data-aware scheduling | `airflow` |
| SSIS, DTSX, Integration Services, SQL Agent, SSISDB, control flow, data flow, package | `ssis` |
| Orchestration comparison, "which scheduler", Airflow vs SSIS, DAG vs package | Handled directly (below) |

## How to Choose

1. **Extract technology signals** from the question -- tool names, file extensions (.py DAGs, .dtsx packages), CLI commands (airflow dags trigger, dtutil), service names (MWAA, Cloud Composer, SSISDB).
2. **Check for version specifics** -- if a version is mentioned (Airflow 2.x, Airflow 3.x, SSIS 2022), see the technology skill, which points to the version reference.
3. **Comparison requests** -- if comparing orchestration tools, use the framework below.
4. **Ambiguous requests** -- if the request is "schedule my data pipeline" without specifying a tool, gather context (cloud provider, existing stack, team skills) before recommending one.

## Tool Selection Framework

### Comparison Matrix

| Dimension | Apache Airflow | SSIS |
|---|---|---|
| **Model** | Python DAGs, code-first | Visual designer, drag-and-drop |
| **Scheduling** | Cron, timetables, data-aware (2.4+ Datasets, 3.x Assets), event-driven | SQL Server Agent, SSISDB catalog, time-based |
| **Dependencies** | DAG edges, trigger rules, sensors, assets (datasets in 2.x) | Precedence constraints (success/failure/completion) |
| **Scalability** | Horizontal (Celery, Kubernetes, or edge executors) | Vertical (scale-up server), limited SSIS Scale Out |
| **Hosting** | Self-hosted, MWAA, Cloud Composer, Astronomer | Self-hosted (SQL Server), Azure-SSIS IR |
| **Ecosystem** | 100+ provider packages, Python-native | .NET custom components, Script tasks |
| **Monitoring** | Web UI, metrics export (StatsD/Prometheus), REST API | SSISDB execution reports, SQL Server Agent history |
| **Version** | 2.x (EOL 22 April 2026), 3.x (current, 3.4) | Tied to SQL Server (2019, 2022, 2025) |

### When to Pick Which

**Choose Airflow when:**
- Pipelines orchestrate multiple heterogeneous systems (APIs, Spark, dbt, cloud services, databases)
- Team has Python skills and prefers code-over-configuration
- Cloud-native or multi-cloud environment
- Need for dynamic DAG generation, parameterized backfill, or data-aware scheduling

**Choose SSIS when:**
- Data platform is SQL Server-centric (source and target are SQL Server)
- Team has .NET/SQL Server skills and prefers visual development
- ETL involves heavy in-pipeline data flow transformations (Lookup, Merge Join, Pivot, SCD)
- Existing SSIS investment is substantial and migration cost is unjustified

## Anti-Patterns

1. **Using Airflow as an ETL engine** -- Running Pandas/PySpark transformations inside Airflow workers. Airflow is an orchestrator, not a compute engine. Delegate heavy processing to Spark, dbt, or warehouse SQL.
2. **SSIS for non-SQL-Server targets** -- SSIS can connect to many sources, but its strength is SQL Server. Using SSIS primarily for Postgres-to-Snowflake ETL is fighting the tool.
3. **No backfill strategy** -- Building pipelines that only handle "today's data" and have no mechanism for reprocessing historical partitions. Both Airflow and SSIS should parameterize runs by date.
4. **Hardcoded credentials** -- Connection strings in DAG code or SSIS package configurations. Use Airflow Connections or SSIS catalog environment parameters.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

Orchestrators mostly move control, not data, but they hold every pipeline's credentials and their workers often open the data connections. PQC is decided by the worker runtime (Python/OpenSSL 3.5+, Go 1.24+; Java on JDK 27+ or 25.0.5+ (JEP 527)), not by the orchestrator.

- **Always protect the secrets backend and metadata DB connections first**, then the worker-to-source legs that carry data (harvest-now-decrypt-later).
- **Always check the runtime of the worker image**, not the scheduler; see the `airflow`, `adf` and `dbt-cloud` skills for tool specifics and the `pki` skill in the security plugin for standards.

## Reference Files

- The `overview` skill's `references/paradigm-orchestration.md` -- Orchestration paradigm fundamentals (when/why orchestration, common patterns, decision criteria). Read for comparison and architectural questions.
- The `overview` skill's `references/concepts.md` -- ETL/ELT fundamentals that apply across all orchestration tools.
