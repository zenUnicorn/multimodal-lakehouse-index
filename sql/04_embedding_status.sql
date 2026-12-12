-- Progress per modality: embedded, still pending, failed.
SELECT modality,
       COUNT(*)                                                       AS rows_,
       COUNTIF(embedding.result IS NOT NULL)                          AS embedded,
       COUNTIF(embedding.result IS NULL AND IFNULL(embedding.status, '') = '') AS pending,
       COUNTIF(IFNULL(embedding.status, '') != '')                    AS failed,
       ANY_VALUE(NULLIF(embedding.status, ''))                        AS sample_error,
       MAX(ARRAY_LENGTH(embedding.result))                            AS dims
FROM `${PROJECT_ID}.${DATASET}.assets`
GROUP BY modality ORDER BY modality;

-- Blocking errors on the generated column, if any.
SELECT column_name, is_generated, async_generation_status
FROM `${PROJECT_ID}.${DATASET}.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'assets' AND is_generated = 'ALWAYS';

-- The background jobs BigQuery ran (job IDs start with gc_).
SELECT job_id, creation_time, state, TIMESTAMP_DIFF(end_time, start_time, SECOND) AS seconds,
       total_slot_ms, error_result.message AS error
FROM `region-us`.INFORMATION_SCHEMA.JOBS
WHERE job_id LIKE 'gc_%' AND creation_time > TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 DAY)
ORDER BY creation_time;
