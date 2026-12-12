-- Query by example: find what's closest to one product photo.
SELECT base.modality, base.uri, base.parent_uri, base.position, ROUND(distance, 4) AS distance
FROM VECTOR_SEARCH(
  (SELECT * FROM `${PROJECT_ID}.${DATASET}.assets` WHERE embedding.result IS NOT NULL),
  'embedding.result',
  (SELECT AI.EMBED(ref, connection_id => '${CONN_ID}', endpoint => 'gemini-embedding-2',
                   model_params => JSON '{"dimension": ${EMBED_DIM}}').result AS q
   FROM `${PROJECT_ID}.${DATASET}.objects`
   WHERE uri = 'gs://${BUCKET}/images/${EXAMPLE_IMAGE}'),
  'q',
  top_k => 8, distance_type => 'COSINE');
