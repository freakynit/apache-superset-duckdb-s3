## Apache Superset + DuckDB + Any S3 compatible storage + Local files - Super fast and scalable data analytics

- Tested to work with Cloudflare R2. Most probably should work with any S3 compatible storage. Not tested though for AWS S3. Contributions welcome for this (I don't have an active AWS account).
- Local files are supported too; see [Reading Local Files](#reading-local-files).
- Make sure to copy `.env.example` to `.env` and update with correct values.

### Instance Setup

On Linux/Mac deployments, create the bind-mounted folders before starting Docker.
The Superset container runs as a non-root user and needs write access to
`./superset_data` for its metadata SQLite database:

```bash
mkdir -p superset_data local_data
sudo chown -R 1000:1000 superset_data
chmod 755 superset_data
```

The official Superset image normally runs as UID `1000`. If you need to verify
the user in your built image, run:

```bash
docker compose run --rm --entrypoint id superset
```

### Step 1: Run

```bash
docker compose up --build
```

### Step 2: Create the DuckDB Database Connection with S3 Config

Go to **Settings → Database Connections → + Database**.

Select **DuckDB** and switch to "Connect this database with a SQLAlchemy URI string instead".

Set the URI to a **persistent file path** (so views/settings persist):

```
duckdb:////app/superset_home/superset_duckdb.db
```

### Step 3: Install and load httpfs (one-time)

Navigate to **SQL → SQL Lab**, select your `DuckDB` connection, your schema (`superset_duckdb.main`) and run these one-time setup commands:

```sql
INSTALL httpfs;
LOAD httpfs;
```

### Step 4: Test it out on one parquet file
```sql
SELECT count(1) FROM read_parquet('s3://dev-apache-superset/tenders/aoc_list_queue.parquet');
```

### Step 5: Allow DML/DDL queries

Go to edit connection screen -> Advanced -> `SQL Lab` tab -> Select all these:

1. Create table
2. Create view
3. Allow ddl and dml

### Step 6: Sample ways to create views on single/multiple files

Every time you query the view, DuckDB re-reads the file listing from S3 — so new files are automatically picked up:

```sql
-- Single file
CREATE VIEW v_all AS SELECT * FROM read_parquet('s3://dev-apache-superset/tenders/**/*.parquet');
-- Make sure schema across files is compatible

-- Multiple folders, combined
CREATE VIEW v_events AS
  SELECT * FROM read_parquet([
    's3://my-bucket/events/2026/*.parquet',
    's3://my-bucket/events/2025/*.parquet'
  ]);

-- Hive-partitioned parquet (auto-discovers partition columns)
CREATE VIEW places AS
  SELECT * FROM read_parquet(
    's3://my-bucket/places/**/*.parquet',
    hive_partitioning = true
  );

-- With filename tracking
CREATE VIEW logs AS
  SELECT * FROM read_parquet(
    's3://my-bucket/logs/*.parquet',
    filename = true
  );
```

> IMPORTANT: For `tenders` specific views and sample queries example, refer [VIEWS.md](./VIEWS.md).

### Step 7: Create Superset Datasets from Views

Once your views exist in DuckDB:

1. Go to **SQL → SQL Lab**
2. Run: `SELECT * FROM v_all LIMIT 10;`
3. Click **Save → Save Dataset**, give it a name like "Tenders Data"
4. This creates a **physical dataset** in Superset that points to your DuckDB view

Alternatively, create **Virtual Datasets** for more complex queries:

1. Write a more complex SQL query in SQL Lab
2. Click **Explore** → **Save as new** → name it → **Save & Explore**

---

### Step 8: Organizing New Data as It Arrives (the workflow)

When new data arrives, you simply:

| Action | How |
|---|---|
| **Add files to existing table** | Drop new `.parquet` files into the same S3 prefix the glob already matches (e.g., `s3://my-bucket/sales/`). Queries pick them up immediately. |
| **Create a new table/view** | Run a new `CREATE VIEW` in SQL Lab (or add via Superset API). No restart needed. |
| **Schema evolution** | Use `union_by_name = true` in `read_parquet` to handle files with differing columns. |
| **Track which file each row came from** | Use `filename = true` in `read_parquet`. |

**Example — schema-tolerant view for evolving data:**

```sql
CREATE VIEW flexible_events AS
  SELECT * FROM read_parquet(
    's3://my-bucket/events/**/*.parquet',
    hive_partitioning = true,
    union_by_name = true
  );
```

---

### Reading Local Files

Mount a host folder into the Superset container:

```yaml
volumes:
  - ./superset_data:/app/superset_home
  - ./local_data:/data/local_data:ro
```

Use the container path in DuckDB:

```sql
SELECT count(*) FROM read_parquet('/data/local_data/file.parquet');
SELECT * FROM read_csv('/data/local_data/**/*.csv');
```

If another service uploads files as `root`, make sure directories are readable/searchable and files are readable:

```bash
find ./local_data -type d -exec chmod 755 {} \;
find ./local_data -type f -exec chmod 644 {} \;
```
