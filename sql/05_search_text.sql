-- One text question, ranked across images, manual pages, and call clips.
-- AI.SEARCH embeds the question with the same model as the generated column.
SELECT base.modality, base.uri, base.parent_uri, base.position, ROUND(distance, 4) AS distance
FROM AI.SEARCH(
  TABLE `${PROJECT_ID}.${DATASET}.assets`,
  'ref',
  'my cat scratching post wobbles when the cat jumps on it',
  top_k => 10);
