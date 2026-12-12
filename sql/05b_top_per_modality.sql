-- One typed question lands closest to spoken audio, so a single mixed list is dominated by
-- call clips. Ranking within each modality gives the best photo, page, and clip side by side.
-- At this size a brute-force cosine distance over all rows is instant.
WITH q AS (
  SELECT AI.EMBED('my cat scratching post wobbles when the cat jumps on it',
                  connection_id => '${CONN_ID}', endpoint => 'gemini-embedding-2').result AS vec),
scored AS (
  SELECT a.modality, a.uri, a.parent_uri, a.position,
         ML.DISTANCE(a.embedding.result, q.vec, 'COSINE') AS distance
  FROM `${PROJECT_ID}.${DATASET}.assets` AS a, q
  WHERE a.embedding.result IS NOT NULL)
SELECT modality, uri, position, ROUND(distance, 4) AS distance
FROM scored
QUALIFY ROW_NUMBER() OVER (PARTITION BY modality ORDER BY distance) <= 3
ORDER BY modality, distance;
