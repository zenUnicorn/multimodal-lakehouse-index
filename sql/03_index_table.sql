-- The index table: a standard table with one row per indexable object, its ObjectRef,
-- and the fields search results need. Object tables are read-only, so the embedding
-- column has to live here.
-- The projection lives in a view, so the initial load and the MERGE in 09 share it.
CREATE OR REPLACE VIEW `${PROJECT_ID}.${DATASET}.asset_source` AS
SELECT
  uri,
  generation AS version,
  CASE
    WHEN content_type LIKE 'image/%'      THEN 'image'
    WHEN content_type = 'application/pdf' THEN 'pdf_page'
    WHEN content_type LIKE 'audio/%'      THEN 'audio_clip'
  END AS modality,
  COALESCE((SELECT value FROM UNNEST(metadata) WHERE name = 'parent_uri'), uri) AS parent_uri,
  SAFE_CAST((SELECT value FROM UNNEST(metadata) WHERE name = 'position') AS INT64) AS position,
  COALESCE((SELECT value FROM UNNEST(metadata) WHERE name = 'pii') = 'true', FALSE) AS pii,
  ref
FROM `${PROJECT_ID}.${DATASET}.objects`;

CREATE OR REPLACE TABLE `${PROJECT_ID}.${DATASET}.assets` AS
SELECT * FROM `${PROJECT_ID}.${DATASET}.asset_source`;

-- BigQuery generates and maintains the embedding in the background.
ALTER TABLE `${PROJECT_ID}.${DATASET}.assets`
ADD COLUMN embedding STRUCT<result ARRAY<FLOAT64>, status STRING>
GENERATED ALWAYS AS (
  AI.EMBED(ref,
           connection_id => '${CONN_ID}',
           endpoint      => 'gemini-embedding-2',
           model_params  => JSON '{"dimension": ${EMBED_DIM}}'))
STORED OPTIONS (asynchronous = TRUE);

SELECT modality, COUNT(*) AS rows_, COUNTIF(pii) AS pii_rows
FROM `${PROJECT_ID}.${DATASET}.assets` GROUP BY modality ORDER BY modality;
