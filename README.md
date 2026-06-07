# Databricks

A hands-on Databricks learning workspace combining exported lab notebooks and a production-style **dbt** analytics pipeline on **Unity Catalog** and **Delta Lake**.

This repository documents practical work across the Databricks Lakehouse stack — from SQL and governance to streaming, ML lifecycle management, and modern data transformation with dbt.

---

## Overview

| Area | Description |
|------|-------------|
| **Lab notebooks** | Seven Databricks lab modules exported as static HTML notebooks |
| **dbt project** | Medallion-style pipeline transforming bronze sources into staging views and gold marts |
| **Storage format** | Delta Lake throughout |
| **Catalog** | Unity Catalog (`learning.bronze` → `silver` / `gold`) |

---

## Repository structure

```
Databricks/
├── README.md
├── index.html                          # Lab notebook index
├── Databricks SQL.html
├── Delta Lake Foundations 1.html
├── Delta Lake Foundations 2.html
├── MLFlow.html
├── PySpark + Streaming 1.html
├── PySpark + Streaming 2.html
├── Unity Catalog Governance.html
└── dbt_databricks_project/
    ├── dbt_project.yml
    ├── models/
    │   ├── staging/
    │   │   ├── sources.yml             # Bronze source definitions + tests
    │   │   └── stg_customers.sql
    │   └── marts/
    │       ├── dim_customers.sql
    │       └── fct_orders.sql          # Incremental merge on Delta
    ├── macros/
    ├── seeds/
    └── tests/
```

---

## Lab modules

Open `index.html` in a browser to navigate the full lab collection. Each module is a self-contained Databricks notebook export.

| Module | Topics |
|--------|--------|
| **Databricks SQL** | SQL warehouses, queries, dashboards |
| **Delta Lake Foundations 1 & 2** | ACID transactions, time travel, schema evolution, OPTIMIZE/VACUUM |
| **PySpark + Streaming 1 & 2** | Structured Streaming, foreachBatch, checkpointing |
| **MLflow** | Experiment tracking, model registry, deployment |
| **Unity Catalog Governance** | Catalogs, schemas, permissions, data lineage |

> **Note:** Lab HTML files load Databricks CDN assets. An internet connection is required for full rendering.

---

## dbt analytics pipeline

The `dbt_databricks_project` implements a classic **bronze → silver → gold** pattern on Databricks SQL.

### Data flow

```mermaid
flowchart LR
    subgraph Bronze["Unity Catalog — learning.bronze"]
        B1[customers]
        B2[orders]
    end

    subgraph Silver["Staging — views"]
        S1[stg_customers]
    end

    subgraph Gold["Marts — Delta tables"]
        G1[dim_customers]
        G2[fct_orders]
    end

    B1 --> S1
    B1 --> G1
    S1 --> G1
    B2 --> G2
    S1 --> G2
```

### Models

| Layer | Model | Materialization | Description |
|-------|-------|-----------------|-------------|
| Staging | `stg_customers` | View (Delta) | Cleans and standardizes bronze customers |
| Marts | `dim_customers` | Table (Delta) | Customer dimension |
| Marts | `fct_orders` | Incremental merge (Delta) | Order facts enriched with customer attributes |

### Key patterns demonstrated

- **Source freshness & quality** — `not_null` and `unique` tests on bronze columns via `sources.yml`
- **Incremental loading** — `fct_orders` uses merge strategy with `loaded_at` watermark
- **Schema evolution** — `on_schema_change: sync_all_columns` on incremental models
- **Delta Lake native** — all models configured with `file_format: delta`

### Source configuration

Bronze tables are declared in `models/staging/sources.yml`:

```yaml
sources:
  - name: bronze
    catalog: learning
    schema: bronze
    tables:
      - name: customers
      - name: orders
```

---

## Prerequisites

| Tool | Version | Purpose |
|------|---------|---------|
| [Databricks CLI](https://docs.databricks.com/en/dev-tools/cli/) | ≥ 0.292.0 | Workspace auth & resource management |
| [dbt-databricks](https://docs.getdbt.com/docs/core/connect-data-platform/databricks-setup) | ≥ 1.8 | Transformations |
| Python | 3.10+ | dbt runtime |
| Databricks workspace | — | SQL warehouse or cluster |

### Recommended IDE setup

- [Databricks extension for VS Code / Cursor](https://docs.databricks.com/en/dev-tools/vscode-ext/) — deploy notebooks, manage bundles, run workflows locally

---

## Getting started

### 1. Clone the repository

```bash
git clone https://github.com/SebAustin/Databricks.git
cd Databricks
```

### 2. Authenticate with Databricks

```bash
databricks auth login --host https://<your-workspace>.cloud.databricks.com
databricks auth profiles   # verify profile
```

### 3. Set up the dbt environment

```bash
cd dbt_databricks_project
python -m venv databricks-env
source databricks-env/bin/activate   # Windows: databricks-env\Scripts\activate
pip install dbt-databricks
```

### 4. Configure dbt profile

Create `~/.dbt/profiles.yml` (never commit this file):

```yaml
databricks_project:
  target: dev
  outputs:
    dev:
      type: databricks
      catalog: learning
      schema: silver          # staging models land here
      host: https://<your-workspace>.cloud.databricks.com
      http_path: /sql/1.0/warehouses/<warehouse-id>
      token: <your-personal-access-token>
      threads: 4
```

> Use a separate schema (e.g. `gold`) for marts via dbt model configs or custom schema macros if your environment requires it.

### 5. Run dbt

```bash
dbt debug          # validate connection
dbt deps           # install packages (if any)
dbt run            # build models
dbt test           # run source + model tests
dbt docs generate  # generate documentation
dbt docs serve     # browse lineage locally
```

---

## Unity Catalog layout

| Catalog | Schema | Objects | Role |
|---------|--------|---------|------|
| `learning` | `bronze` | `customers`, `orders` | Raw ingested data |
| `learning` | `silver` | `stg_customers` | Cleaned staging views |
| `learning` | `gold` | `dim_customers`, `fct_orders` | Analytics-ready marts |

Adjust catalog and schema names in `sources.yml` and your dbt profile to match your workspace.

---

## Tech stack

- **Databricks Lakehouse** — unified analytics platform
- **Delta Lake** — open table format (ACID, time travel, schema enforcement)
- **Unity Catalog** — centralized governance and lineage
- **dbt** — SQL-based transformation framework
- **PySpark / Structured Streaming** — batch and real-time processing
- **MLflow** — ML experiment tracking and model registry
- **Databricks SQL** — serverless warehousing and BI

---

## Development workflow

```bash
# Typical iteration loop
dbt run --select stg_customers+    # run model and downstream
dbt test --select source:bronze    # test bronze sources only
dbt build                          # run + test in dependency order
```

For Databricks Asset Bundles (DABs), jobs, and pipelines, see the [Databricks CLI documentation](https://docs.databricks.com/en/dev-tools/cli/bundle-commands.html).

---

## Security

The following are excluded from version control (see `.gitignore`):

- `profiles.yml` and `.env` — credentials and tokens
- `databricks-env/`, `dbt-env/` — Python virtual environments
- `target/`, `logs/` — dbt build artifacts

Never commit personal access tokens, service principal secrets, or workspace URLs with embedded credentials.

---

## Roadmap

- [x] Add `profiles.yml.example` with placeholder values
- [ ] Seed data for local development and CI
- [ ] Databricks Asset Bundle for job orchestration
- [ ] GitHub Actions CI with `dbt build` on pull requests
- [ ] Convert lab HTML exports to native `.ipynb` notebooks

---

## Author

**Sebastien Henry** — [GitHub @SebAustin](https://github.com/SebAustin)

---

## License

This project is for educational and portfolio purposes. Databricks and related trademarks belong to their respective owners.
