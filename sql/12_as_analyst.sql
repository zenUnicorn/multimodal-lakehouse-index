-- Run as the analyst (scripts/04_access_test.sh does this).
-- 1. Row-level policy: PII rows are invisible in the index table.
SELECT modality, COUNT(*) AS visible_rows, COUNTIF(pii) AS visible_pii_rows
FROM `${PROJECT_ID}.${DATASET}.assets` GROUP BY modality ORDER BY modality;

-- 2. Signed URLs come from the object table, so they respect its row policy.
SELECT COUNT(*) AS signed_urls,
       COUNTIF(uri LIKE '%call-02%' OR uri LIKE '%call-05%') AS pii_urls
FROM EXTERNAL_OBJECT_TRANSFORM(TABLE `${PROJECT_ID}.${DATASET}.objects`, ['SIGNED_URL']);
