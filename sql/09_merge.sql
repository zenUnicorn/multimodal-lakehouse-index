-- Sync the index with the object table. The key is URI plus generation: an overwritten
-- file has a new generation, so its old row is deleted and a new row is inserted, and
-- BigQuery re-embeds the new row in the background. Deleted files are removed.
MERGE `${PROJECT_ID}.${DATASET}.assets` T
USING `${PROJECT_ID}.${DATASET}.asset_source` S
ON T.uri = S.uri AND T.version = S.version
WHEN NOT MATCHED BY TARGET THEN
  INSERT (uri, version, modality, parent_uri, position, pii, ref)
  VALUES (S.uri, S.version, S.modality, S.parent_uri, S.position, S.pii, S.ref)
WHEN NOT MATCHED BY SOURCE THEN DELETE;

SELECT modality, COUNT(*) AS rows_,
       COUNTIF(embedding.result IS NULL) AS awaiting_embedding
FROM `${PROJECT_ID}.${DATASET}.assets` GROUP BY modality ORDER BY modality;
