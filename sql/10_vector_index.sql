-- BigQuery only populates a vector index on tables of 10 MB or more. This corpus is
-- smaller, so the index stays unused and searches run as brute force. Coverage shows it.
CREATE VECTOR INDEX IF NOT EXISTS assets_embedding_idx
ON `${PROJECT_ID}.${DATASET}.assets`(embedding)
OPTIONS (index_type = 'IVF', distance_type = 'COSINE');

SELECT table_name, index_name, index_status, coverage_percentage,
       last_refresh_time, disable_reason
FROM `${PROJECT_ID}.${DATASET}.INFORMATION_SCHEMA.VECTOR_INDEXES`;

SELECT ROUND(size_bytes / 1048576, 2) AS table_mb
FROM `${PROJECT_ID}.${DATASET}.__TABLES__` WHERE table_id = 'assets';
