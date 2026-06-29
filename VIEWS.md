### Create views
```sql
CREATE OR REPLACE VIEW v_tenders AS
SELECT *
FROM read_parquet('s3://dev-apache-superset/tenders/tenders_clean.parquet');

CREATE OR REPLACE VIEW v_tender_details AS
SELECT *
FROM read_parquet('s3://dev-apache-superset/tenders/tender_details_clean.parquet');

CREATE OR REPLACE VIEW v_aoc_tenders AS
SELECT *
FROM read_parquet('s3://dev-apache-superset/tenders/aoc_tenders_clean.parquet');

CREATE OR REPLACE VIEW v_aoc_details AS
SELECT *
FROM read_parquet('s3://dev-apache-superset/tenders/aoc_details_clean.parquet');

CREATE OR REPLACE VIEW v_aoc_list_queue AS
SELECT *
FROM read_parquet('s3://dev-apache-superset/tenders/aoc_list_queue.parquet');
```

### Test it out
```sql
SELECT 'tenders' AS table_name, COUNT(*) AS row_count FROM v_tenders
UNION ALL
SELECT 'tender_details', COUNT(*) FROM v_tender_details
UNION ALL
SELECT 'aoc_tenders', COUNT(*) FROM v_aoc_tenders
UNION ALL
SELECT 'aoc_details', COUNT(*) FROM v_aoc_details
UNION ALL
SELECT 'aoc_list_queue', COUNT(*) FROM v_aoc_list_queue;
```

### Test speed
```sql
SELECT
  status,
  COUNT(*) AS row_count
FROM v_tenders
GROUP BY status
ORDER BY row_count DESC;

--

SELECT
  MIN(e_published_date) AS min_date,
  MAX(e_published_date) AS max_date,
  COUNT(*) AS row_count
FROM v_tenders
WHERE e_published_date >= TIMESTAMP '2024-01-01'
  AND e_published_date < TIMESTAMP '2025-01-01';

--

SELECT
  organisation_name,
  COUNT(*) AS tender_count
FROM v_tenders
WHERE organisation_name IS NOT NULL
  AND organisation_name <> ''
GROUP BY organisation_name
ORDER BY tender_count DESC
LIMIT 20;
```
