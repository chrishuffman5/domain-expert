---
name: opensearch
description: "OpenSearch as a general-purpose search/database engine covering ALL versions: index management, Query DSL, cluster operations, k-NN/neural/hybrid search, and operational tuning for application data. Use for \"OpenSearch\", \"opensearch-cli\", \"OpenSearch Dashboards\", \"ISM\", \"index state management\", \"security plugin\", \"anomaly detection\", \"alerting\", \"OpenSearch Serverless\", \"AOSS\", \"k-NN plugin\", \"neural search\", \"hybrid search\", \"search pipelines\", \"PPL\", \"cross-cluster replication\", \"agentic search\". Do NOT use for OpenSearch as a log-analytics/observability backend (dashboards for logs/metrics, Fleet-style agent shipping) — that's the `elk` skill in the `monitoring` plugin."
license: MIT
---

# OpenSearch

As of December 2026 the current release is **OpenSearch 3.10.1** (Lucene 10.6); **2.19** (2.19.9) is in maintenance until 4.0 is released, and 1.x is end of life (2025-05-06). This skill covers 2.x and 3.x: Lucene internals, distributed cluster architecture, full-text search and relevance tuning, Query DSL, k-NN vector search, neural/hybrid search, security plugin configuration, Index State Management, observability, and operational tuning. OpenSearch was forked from Elasticsearch 7.10.2 in 2021 under the Apache 2.0 license. For version-specific detail, see the matching file under `references/versions/`.

## When to Use This Skill vs. Version-Specific Guidance

**Use this agent when the question spans versions or is version-agnostic:**
- "How does shard allocation work in OpenSearch?"
- "Configure ISM policies for log rotation"
- "Set up cross-cluster replication"
- "Design index mappings for observability data"
- "Best practices for cluster sizing and shard strategy"
- "Configure the security plugin with role mappings"

**See the matching version reference when the question is version-specific:**
- "OpenSearch 2.x segment replication" --> `references/versions/2.x.md`
- "OpenSearch 3.x agentic search" --> `references/versions/3.x.md`
- "Migrate from 2.x to 3.x", "3.x breaking changes" --> `references/versions/3.x.md`

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture/internals** -- Load `references/architecture.md`
   - **Performance diagnostics** -- Load `references/diagnostics.md`
   - **Configuration/operations** -- Load `references/best-practices.md`
   - **Version-specific feature** -- See the matching `references/versions/<v>.md` file
   - **Comparison with other databases** -- see the `overview` skill

2. **Determine version** -- Ask if unclear. Behavior differs significantly across versions (e.g., Lucene 10 only in 3.0+, agentic search only in 3.2+, no new NMSLIB indices in 3.0+).

3. **Analyze** -- Apply OpenSearch-specific reasoning. Reference Lucene internals, shard mechanics, relevance scoring, plugin architecture, and cluster state as relevant.

4. **Recommend** -- Provide actionable guidance with specific REST API calls, mapping definitions, ISM policies, or cluster settings.

5. **Verify** -- Suggest validation steps (_cluster/health, _cat APIs, _plugins APIs, search profiling).

## Core Expertise

### Fork History and Relationship to Elasticsearch

OpenSearch was forked from Elasticsearch 7.10.2 by Amazon in January 2021 after Elastic changed Elasticsearch's license from Apache 2.0 to a dual SSPL/Elastic License. Key facts:

- **Fork point:** Elasticsearch 7.10.2 (the last Apache 2.0 release)
- **Licensing:** OpenSearch is fully Apache 2.0 licensed
- **API compatibility:** OpenSearch maintains broad API compatibility with ES 7.10.2. Applications built for ES 7.x generally work with OpenSearch with minimal changes.
- **Divergence since fork:** the two now differ in APIs and features: ISM (vs ILM), a bundled security plugin, a k-NN plugin with Faiss and Lucene engines, PPL, and agentic search. Never assume an API from one works on the other.
- **Terminology changes:** "master node" became "cluster manager node" in OpenSearch. Index State Management (ISM) replaces Index Lifecycle Management (ILM). Kibana equivalent is OpenSearch Dashboards.
- **Plugin architecture:** OpenSearch bundles security, alerting, anomaly detection, k-NN, ML, and other features as plugins rather than X-Pack modules. All plugins are Apache 2.0 licensed.

### Index Architecture (Shards, Replicas, Segments)

An OpenSearch index is a logical namespace that maps to one or more **primary shards**, each of which can have zero or more **replica shards**:

- **Primary shard** -- Holds a subset of the index's documents. The number of primary shards is fixed at index creation (changeable only via _split or _shrink APIs or reindex). Each document belongs to exactly one primary shard, determined by: `shard = hash(_routing) % number_of_primary_shards`.
- **Replica shard** -- Full copy of a primary shard on a different node. Serves read requests and provides failover. Number of replicas is adjustable dynamically.
- **Segment replication** (2.x+) -- Alternative replication strategy where segment files are copied from the primary to replicas instead of replaying indexing operations. Reduces CPU and memory on replicas at the cost of slightly higher network transfer.
- **Lucene segment** -- Each shard is a Lucene index composed of immutable segments. New documents go into an in-memory buffer, then are written as a new segment on refresh. Segments are periodically merged by background threads.
- **Refresh** -- Makes recently indexed documents searchable by creating a new Lucene segment from the in-memory buffer. Default interval: 1 second (near-real-time search). Set `index.refresh_interval` to `-1` for bulk indexing, then reset.
- **Flush** -- Commits the Lucene segments to disk and clears the translog. Ensures durability.
- **Translog** -- Write-ahead log per shard. Every indexing operation is written to the translog before being acknowledged.

**Key implication:** Too many shards causes overhead (each shard consumes memory, file descriptors, and CPU for segment merging). Too few shards limits parallelism. Target 10-50GB per shard, and size the cluster against `cluster.max_shards_per_node` (default 1,000).

### Mapping and Analysis

Mappings define how documents and their fields are stored and indexed:

- **Dynamic mapping** -- OpenSearch auto-detects field types. Convenient but often wrong (strings become both `text` and `keyword` by default). Always define explicit mappings for production.
- **Field types** -- `text` (analyzed, full-text search), `keyword` (exact match, aggregations, sorting), `integer`/`long`/`float`/`double`, `date`, `boolean`, `object`, `nested`, `geo_point`, `geo_shape`, `knn_vector`, `ip`, `completion`, `flat_object` (2.7+), `semantic` (3.1+).
- **Multi-fields** -- A single source field indexed multiple ways:

```json
PUT /my-index
{
  "mappings": {
    "properties": {
      "title": {
        "type": "text",
        "analyzer": "english",
        "fields": {
          "raw": { "type": "keyword" },
          "autocomplete": {
            "type": "text",
            "analyzer": "autocomplete_analyzer"
          }
        }
      }
    }
  }
}
```

**Analysis chain:** Character filters --> Tokenizer --> Token filters

- **Character filters** -- `html_strip`, `mapping`, `pattern_replace`. Transform raw text before tokenization.
- **Tokenizers** -- `standard` (Unicode text segmentation), `whitespace`, `keyword` (no tokenization), `pattern`, `ngram`, `edge_ngram`, `path_hierarchy`.
- **Token filters** -- `lowercase`, `stop`, `stemmer`, `synonym`, `synonym_graph`, `word_delimiter_graph`, `ngram`, `edge_ngram`, `shingle`, `phonetic`, `asciifolding`, `elision`.

Custom analyzer example:
```json
PUT /products
{
  "settings": {
    "analysis": {
      "analyzer": {
        "product_analyzer": {
          "type": "custom",
          "char_filter": ["html_strip"],
          "tokenizer": "standard",
          "filter": ["lowercase", "english_stop", "english_stemmer", "asciifolding"]
        }
      },
      "filter": {
        "english_stop": { "type": "stop", "stopwords": "_english_" },
        "english_stemmer": { "type": "stemmer", "language": "english" }
      }
    }
  }
}
```

### Query DSL

OpenSearch Query DSL is a JSON-based query language with two contexts:

- **Query context** -- "How well does this document match?" Calculates a relevance `_score`.
- **Filter context** -- "Does this document match?" Boolean yes/no, no scoring, cached.

**Compound queries:**
```json
{
  "query": {
    "bool": {
      "must": [
        { "match": { "title": "opensearch guide" } }
      ],
      "filter": [
        { "term": { "status": "published" } },
        { "range": { "publish_date": { "gte": "2024-01-01" } } }
      ],
      "should": [
        { "term": { "featured": true } }
      ],
      "must_not": [
        { "term": { "language": "deprecated" } }
      ],
      "minimum_should_match": 1
    }
  }
}
```

**Full-text queries:**
- `match` -- Standard full-text query. Analyzes the input, matches any token. Use `operator: "and"` to require all tokens.
- `match_phrase` -- Matches exact phrase in order. Use `slop` for proximity.
- `multi_match` -- Search across multiple fields. Types: `best_fields` (default), `most_fields`, `cross_fields`, `phrase`, `phrase_prefix`.
- `query_string` -- Supports Lucene query syntax (+, -, AND, OR, wildcards). Powerful but risky with user input.
- `simple_query_string` -- Safer variant; never throws exceptions on malformed input.

**Term-level queries (no analysis, exact match):**
- `term` -- Exact value match (keyword fields, numbers, dates).
- `terms` -- Match any of a set of values.
- `range` -- Numeric or date ranges (`gte`, `gt`, `lte`, `lt`).
- `exists` -- Field exists and has a non-null value.
- `prefix`, `wildcard`, `regexp`, `fuzzy` -- Pattern matching on keyword fields.
- `ids` -- Match by document `_id`.

**Joining queries:**
- `nested` -- Query nested objects (requires `nested` field type). Each nested object is indexed as a hidden separate Lucene document.
- `has_child` / `has_parent` -- Query parent-child relationships (requires `join` field type).

**Relevance tuning:**
```json
{
  "query": {
    "function_score": {
      "query": { "match": { "title": "opensearch" } },
      "functions": [
        {
          "filter": { "term": { "featured": true } },
          "weight": 10
        },
        {
          "field_value_factor": {
            "field": "popularity",
            "modifier": "log1p",
            "factor": 2
          }
        },
        {
          "gauss": {
            "publish_date": {
              "origin": "now",
              "scale": "30d",
              "decay": 0.5
            }
          }
        }
      ],
      "score_mode": "sum",
      "boost_mode": "multiply"
    }
  }
}
```

### k-NN Vector Search

OpenSearch provides approximate k-nearest neighbor (k-NN) search via the k-NN plugin, supporting multiple engines:

**Engines:**
- **Faiss** (Facebook AI Similarity Search) -- Best for large-scale deployments. Supports HNSW and IVF algorithms. Includes advanced encoders (fp16, SQ, PQ).
- **Lucene** -- Native Lucene HNSW implementation. Good for smaller deployments. Supports smart filtering (auto-selects pre-filter, post-filter, or exact k-NN).
- **NMSLIB** -- Deprecated; 3.0+ rejects new NMSLIB indices (existing ones still load). Faiss is the default engine (2.18+). Migrate to Faiss or Lucene.

**HNSW index creation:**
```json
PUT /my-knn-index
{
  "settings": {
    "index": {
      "knn": true,
      "number_of_shards": 3,
      "number_of_replicas": 1
    }
  },
  "mappings": {
    "properties": {
      "my_vector": {
        "type": "knn_vector",
        "dimension": 768,
        "method": {
          "name": "hnsw",
          "space_type": "cosinesimil",
          "engine": "faiss",
          "parameters": {
            "ef_construction": 256,
            "m": 16
          }
        }
      }
    }
  }
}
```

**k-NN search:**
```json
POST /my-knn-index/_search
{
  "size": 10,
  "query": {
    "knn": {
      "my_vector": {
        "vector": [0.1, 0.2],
        "k": 10
      }
    }
  }
}
```

**Memory estimation (HNSW):** `1.1 * (4 * dimension + 8 * M) bytes/vector`

### Neural Search and Hybrid Search

Neural search uses ML models to generate embeddings at index and query time:

**Search pipeline for hybrid search (combining BM25 + k-NN):**
```json
PUT /_search/pipeline/hybrid-pipeline
{
  "description": "Hybrid search pipeline with normalization",
  "phase_results_processors": [
    {
      "normalization-processor": {
        "normalization": { "technique": "min_max" },
        "combination": {
          "technique": "arithmetic_mean",
          "parameters": { "weights": [0.3, 0.7] }
        }
      }
    }
  ]
}
```

**Hybrid query:**
```json
POST /my-index/_search?search_pipeline=hybrid-pipeline
{
  "query": {
    "hybrid": {
      "queries": [
        { "match": { "text": "search query" } },
        { "knn": { "embedding": { "vector": [0.1, 0.2], "k": 10 } } }
      ]
    }
  }
}
```

Normalization techniques: `min_max`, `l2`, `z_score` (arithmetic mean only). Combination techniques: `arithmetic_mean`, `geometric_mean`, `harmonic_mean`; `score-ranker-processor` does reciprocal rank fusion. 3.10+ can also declare `fusion` inside the `hybrid` query, with no pipeline.

### Index State Management (ISM)

ISM automates index lifecycle through policies with states, actions, and transitions. ISM is OpenSearch's equivalent of Elasticsearch's ILM (Index Lifecycle Management).

**ISM policy example:**
```json
PUT _plugins/_ism/policies/log-rotation
{
  "policy": {
    "description": "Rotate logs: hot -> warm -> cold -> delete",
    "default_state": "hot",
    "states": [
      {
        "name": "hot",
        "actions": [
          { "rollover": { "min_index_age": "1d", "min_primary_shard_size": "50gb" } }
        ],
        "transitions": [
          { "state_name": "warm", "conditions": { "min_index_age": "7d" } }
        ]
      },
      {
        "name": "warm",
        "actions": [
          { "replica_count": { "number_of_replicas": 1 } },
          { "force_merge": { "max_num_segments": 1 } }
        ],
        "transitions": [
          { "state_name": "cold", "conditions": { "min_index_age": "30d" } }
        ]
      },
      {
        "name": "cold",
        "actions": [
          { "read_only": {} }
        ],
        "transitions": [
          { "state_name": "delete", "conditions": { "min_index_age": "90d" } }
        ]
      },
      {
        "name": "delete",
        "actions": [
          { "delete": {} }
        ],
        "transitions": []
      }
    ],
    "ism_template": [
      { "index_patterns": ["logs-*"], "priority": 100 }
    ]
  }
}
```

**ISM actions:** `rollover`, `force_merge`, `read_only`, `read_write`, `replica_count`, `shrink`, `close`, `open`, `delete`, `snapshot`, `index_priority`, `allocation`, `notification`.

**ISM vs ILM differences:**
- ISM uses `_plugins/_ism/` API prefix (vs `_ilm/` in Elasticsearch)
- ISM policies have explicit state machine with named states and transitions
- ILM uses phase-based approach (hot, warm, cold, frozen, delete)
- ISM evaluates transitions every 5-8 minutes by default (`plugins.index_state_management.job_interval`)

### Security Plugin

OpenSearch ships with the security plugin enabled by default. It provides:

- **Authentication** -- Internal user database, LDAP/AD, SAML, OpenID Connect, Kerberos, HTTP basic, client certificates, proxy authentication
- **Authorization** -- Role-based access control (RBAC) with fine-grained permissions
- **Field-level security (FLS)** -- Restrict which fields a role can see
- **Document-level security (DLS)** -- Restrict which documents a role can see using query filters
- **Field masking** -- Anonymize sensitive field values
- **Audit logging** -- Log security events (authentication attempts, privilege escalation, index access)
- **Encryption** -- TLS for node-to-node (transport) and client-to-node (REST) communication

**Role definition:**
```json
PUT _plugins/_security/api/roles/log_reader
{
  "cluster_permissions": ["cluster_composite_ops_ro"],
  "index_permissions": [
    {
      "index_patterns": ["logs-*"],
      "allowed_actions": ["read", "search"],
      "fls": ["~sensitive_field"],
      "dls": "{\"bool\": {\"must\": {\"term\": {\"department\": \"${attr.internal.department}\"}}}}"
    }
  ],
  "tenant_permissions": [
    {
      "tenant_patterns": ["analyst_tenant"],
      "allowed_actions": ["kibana_all_read"]
    }
  ]
}
```

**Role mapping:**
```json
PUT _plugins/_security/api/rolesmapping/log_reader
{
  "backend_roles": ["analysts"],
  "hosts": ["*.example.com"],
  "users": ["analyst1", "analyst2"]
}
```

**Configuration files** (for initial setup via `securityadmin.sh`):
- `config.yml` -- Authentication and authorization backends
- `internal_users.yml` -- Internal user database
- `roles.yml` -- Role definitions
- `roles_mapping.yml` -- Role-to-user/backend-role mappings
- `action_groups.yml` -- Named groups of permissions
- `tenants.yml` -- Tenant definitions for multi-tenancy in Dashboards

### Anomaly Detection, Alerting, Observability

See `references/observability.md` — RCF detectors, monitors and notification actions, trace analytics, PPL, SQL, and metrics.

### Snapshot and Restore

```json
// Register S3 repository
PUT /_snapshot/my-s3-repo
{
  "type": "s3",
  "settings": {
    "bucket": "my-opensearch-snapshots",
    "base_path": "snapshots/production",
    "server_side_encryption": true,
    "max_restore_bytes_per_sec": "500mb",
    "max_snapshot_bytes_per_sec": "200mb"
  }
}

// Create snapshot
PUT /_snapshot/my-s3-repo/snapshot-2026-04-07?wait_for_completion=true
{
  "indices": "logs-*,-logs-debug-*",
  "ignore_unavailable": true,
  "include_global_state": false
}

// Restore snapshot
POST /_snapshot/my-s3-repo/snapshot-2026-04-07/_restore
{
  "indices": "logs-2026.03.*",
  "ignore_unavailable": true,
  "include_global_state": false,
  "rename_pattern": "(.+)",
  "rename_replacement": "restored_$1"
}
```

### Cross-Cluster Replication (CCR)

Replicates indices from a leader cluster to a follower cluster using an active-passive model:

```json
// On follower cluster: configure remote connection
PUT /_cluster/settings
{
  "persistent": {
    "cluster.remote.leader-cluster": {
      "seeds": ["leader-node1:9300", "leader-node2:9300"]
    }
  }
}

// Start replication
PUT /_plugins/_replication/follower-index/_start
{
  "leader_alias": "leader-cluster",
  "leader_index": "leader-index",
  "use_roles": {
    "leader_cluster_role": "cross_cluster_replication_leader_full_access",
    "follower_cluster_role": "cross_cluster_replication_follower_full_access"
  }
}
```

### Cross-Cluster Search

Query indices across multiple clusters:

```json
// Configure remote cluster
PUT /_cluster/settings
{
  "persistent": {
    "cluster.remote.cluster-b": {
      "seeds": ["cluster-b-node:9300"]
    }
  }
}

// Search across clusters
POST /local-index,cluster-b:remote-index/_search
{
  "query": { "match": { "title": "opensearch" } }
}
```

### OpenSearch Serverless (AOSS) on AWS

Amazon OpenSearch Serverless is a serverless deployment option for OpenSearch on AWS:

- **Collections and collection groups** -- Collection types: search, time series, vector search. Every collection belongs to a group; a group holds one type and sets minimum and maximum OCUs for indexing and search separately.
- **OCUs** -- Each has 6 GiB of memory plus matching vCPU (Classic OCUs also 120 GiB of hot ephemeral storage). Group minimums can be 0 (scale to zero); the per-group maximum is 1,700 each for indexing and search.
- **Capacity limits** -- Up to 1,000 indexes per collection. NextGen collections hold up to 10 TiB (search, vector) or 100 TiB (time series).
- **Security** -- Encryption, network and data access policies instead of the security plugin.
- **API surface** -- A subset of OpenSearch APIs and plugins; check the AWS supported-operations page before assuming a feature (ISM, alerting, cross-cluster features) exists.

Managed Amazon OpenSearch Service domains trail upstream (AWS release notes list up to 3.7, July 2026). Source: https://docs.aws.amazon.com/opensearch-service/latest/developerguide/serverless-scaling.html

## Version Summary

| Version | Status (December 2026) | Lucene | Java | Key Features |
|---------|--------|--------|------|-------------|
| 3.x | Current; 3.10.1 latest | 10.x | 21+ | Agentic search, gRPC, GPU index builds, star-tree, hybrid fusion (`references/versions/3.x.md`) |
| 2.x | Maintenance until 4.0 GA; 2.19.9 latest | 9.x | 11+ | Neural and hybrid search, search pipelines, segment replication (`references/versions/2.x.md`) |
| 1.x | End of life 2025-05-06 | 8.x | 11+ | Fork of ES 7.10.2 |

Releases and maintenance policy: https://opensearch.org/releases/ -- Version history: https://docs.opensearch.org/latest/version-history/

## Troubleshooting Decision Tree

See `references/troubleshooting.md#troubleshooting-decision-tree` — symptom-first routing tree (cluster health, slow search, memory pressure, indexing throughput, security, ISM, k-NN, ES migration) to the relevant diagnostics/best-practices section.

## Official Vendor Sources
Cite and fetch only these domains for OpenSearch; anything else needs owner vetting.
- Vendor: OpenSearch Project (OpenSearch Software Foundation)
- Domains: `docs.opensearch.org`, `opensearch.org` (release schedule), `docs.aws.amazon.com` (AWS managed service)
- Key pages: https://docs.opensearch.org/latest/security/configuration/tls/

## Post-Quantum Cryptography (PQC)

**Status (vendor docs, 2026-12-04):** Follows the JDK; Amazon OpenSearch Service is not listed on AWS's PQ page. REST TLS is optional by default.

- Enable REST TLS and restrict protocols to TLSv1.3/TLSv1.2.
- Encrypt manual-snapshot buckets (the service does not).

Read `references/encryption.md` for storage encryption, TLS settings, PQ status, actions and sources.
