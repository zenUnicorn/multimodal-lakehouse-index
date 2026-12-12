-- Turn chunk hits into something a person can open: parent file plus page or timestamp.
SELECT base.modality, base.parent_uri,
       CASE base.modality
         WHEN 'pdf_page'   THEN FORMAT('page %d', base.position)
         WHEN 'audio_clip' THEN FORMAT('from %d:%02d', DIV(base.position, 60), MOD(base.position, 60))
         ELSE 'whole image' END AS location_in_source,
       ROUND(distance, 4) AS distance
FROM AI.SEARCH(
  TABLE `${PROJECT_ID}.${DATASET}.assets`,
  'ref',
  'how do I set the meal schedule on the automatic feeder',
  top_k => 5)
ORDER BY distance;
