-- Scratch tables from the generated-column check, no longer needed.
DROP TABLE IF EXISTS `${PROJECT_ID}.${DATASET}.gen_check`;
DROP TABLE IF EXISTS `${PROJECT_ID}.${DATASET}.gen_check2`;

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

-- The index table: a standard table, because object tables are read-only.
CREATE OR REPLACE TABLE `${PROJECT_ID}.${DATASET}.assets` AS
SELECT * FROM `${PROJECT_ID}.${DATASET}.asset_source`;

-- BigQuery generates and maintains the embedding in background jobs.
-- gemini-embedding-2 returns 3,072 dimensions by default. Its size key is outputDimensionality
-- (dimension is the multimodalembedding@001 key). In our run the generated column rejected
-- model_params with either key, so no model_params is passed and the default is kept.
ALTER TABLE `${PROJECT_ID}.${DATASET}.assets`
ADD COLUMN embedding STRUCT<result ARRAY<FLOAT64>, status STRING>
GENERATED ALWAYS AS (
  AI.EMBED(ref, connection_id => '${CONN_ID}', endpoint => 'gemini-embedding-2'))
STORED OPTIONS (asynchronous = TRUE);

SELECT modality, COUNT(*) AS rows_, COUNTIF(pii) AS pii_rows
FROM `${PROJECT_ID}.${DATASET}.assets` GROUP BY modality ORDER BY modality;
