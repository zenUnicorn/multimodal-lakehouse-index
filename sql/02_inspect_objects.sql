-- What the object table holds per file type.
SELECT content_type, COUNT(*) AS objects, ROUND(SUM(size) / 1048576, 1) AS total_mb
FROM `${PROJECT_ID}.${DATASET}.objects`
GROUP BY content_type ORDER BY objects DESC;

-- One row per file type: custom metadata and the ObjectRef.
SELECT content_type, uri, generation, metadata, TO_JSON_STRING(ref) AS ref
FROM `${PROJECT_ID}.${DATASET}.objects`
QUALIFY ROW_NUMBER() OVER (PARTITION BY content_type ORDER BY uri) = 1;
