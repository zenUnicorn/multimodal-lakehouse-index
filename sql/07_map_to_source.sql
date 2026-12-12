-- Turn chunk hits into something a person can open: parent file plus page or timestamp.
WITH hits AS (
  SELECT base.*, distance
  FROM VECTOR_SEARCH(
    (SELECT * FROM `${PROJECT_ID}.${DATASET}.assets` WHERE embedding.result IS NOT NULL),
    'embedding.result',
    (SELECT AI.EMBED('how do I return an item that is the wrong size',
                     connection_id => '${CONN_ID}', endpoint => 'gemini-embedding-2',
                     model_params => JSON '{"dimension": ${EMBED_DIM}}').result AS q),
    'q', top_k => 5, distance_type => 'COSINE'))
SELECT modality, parent_uri,
       CASE modality
         WHEN 'pdf_page'   THEN FORMAT('page %d', position)
         WHEN 'audio_clip' THEN FORMAT('from %d:%02d', DIV(position, 60), MOD(position, 60))
         ELSE 'whole image' END AS location_in_source,
       ROUND(distance, 4) AS distance
FROM hits ORDER BY distance;
