-- Query by example: the query value is an ObjectRef, embedded with the same model.
SELECT base.modality, base.uri, base.position, ROUND(distance, 4) AS distance
FROM AI.SEARCH(
  TABLE `${PROJECT_ID}.${DATASET}.assets`,
  'ref',
  OBJ.FETCH_METADATA(OBJ.MAKE_REF('gs://${BUCKET}/images/${EXAMPLE_IMAGE}', '${CONN_ID}')),
  top_k => 8);
