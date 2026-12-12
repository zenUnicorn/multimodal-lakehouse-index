-- A small known-answer check, not a benchmark: for each question, is the expected source
-- among the top 3 results of its modality? Extend the image and manual rows once you've
-- looked at the corpus (02_inspect_objects.sql).
WITH questions AS (
  SELECT * FROM UNNEST([
    STRUCT('q1' AS qid, 'audio_clip' AS modality, 'the dog harness is too small and I want to return it' AS question, 'calls/call-02-harness-return.mp3' AS expected),
    ('q2', 'audio_clip', 'aquarium filter rattles after cleaning',                    'calls/call-03-aquarium-filter.mp3'),
    ('q3', 'audio_clip', 'squirrels are eating all the bird seed',                    'calls/call-04-bird-feeder.mp3'),
    ('q4', 'audio_clip', 'self-cleaning litter box stopped turning, warranty claim',  'calls/call-05-litter-box-warranty.mp3'),
    ('q5', 'audio_clip', 'can the dog bed go in the washing machine',                 'calls/call-06-pet-bed-washing.mp3'),
    ('q6', 'image',      'cat scratching post with a condo on top',                   'images/${EXAMPLE_IMAGE}')
  ])),
q AS (
  SELECT qid, modality, expected,
         AI.EMBED(question, connection_id => '${CONN_ID}', endpoint => 'gemini-embedding-2',
                  model_params => JSON '{"dimension": ${EMBED_DIM}}').result AS q
  FROM questions),
hits AS (
  SELECT query.qid, query.modality AS want, query.expected, base.modality, base.parent_uri, distance
  FROM VECTOR_SEARCH(
    (SELECT * FROM `${PROJECT_ID}.${DATASET}.assets` WHERE embedding.result IS NOT NULL),
    'embedding.result', TABLE q, 'q', top_k => 40, distance_type => 'COSINE')),
ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY qid ORDER BY distance) AS rank_in_modality
  FROM hits WHERE modality = want),
per_question AS (
  SELECT qid, want AS modality,
         LOGICAL_OR(rank_in_modality <= 3 AND ENDS_WITH(parent_uri, expected)) AS hit_at_3
  FROM ranked GROUP BY qid, want)
SELECT modality, COUNT(*) AS questions, COUNTIF(hit_at_3) AS hits_at_3
FROM per_question GROUP BY modality ORDER BY modality;
