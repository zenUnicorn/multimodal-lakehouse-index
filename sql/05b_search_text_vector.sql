-- Same question through VECTOR_SEARCH, embedding the query with the same model.
-- Use this if AI.SEARCH isn't available on the ObjectRef column.
SELECT base.modality, base.uri, base.parent_uri, base.position, ROUND(distance, 4) AS distance
FROM VECTOR_SEARCH(
  (SELECT * FROM `${PROJECT_ID}.${DATASET}.assets` WHERE embedding.result IS NOT NULL),
  'embedding.result',
  (SELECT AI.EMBED('my cat scratching post wobbles when the cat jumps on it',
                   connection_id => '${CONN_ID}', endpoint => 'gemini-embedding-2',
                   model_params => JSON '{"dimension": ${EMBED_DIM}}').result AS q),
  'q',
  top_k => 10, distance_type => 'COSINE');
