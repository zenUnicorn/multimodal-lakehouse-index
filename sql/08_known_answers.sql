-- A small known-answer check, not a benchmark. For each question: is the expected source
-- the best match of its own modality (hit@1 in modality), and is it in the overall top 5?
WITH questions AS (
  SELECT * FROM UNNEST([
    STRUCT('q01' AS qid, 'audio_clip' AS modality, 'the dog harness is too small and I want to return it' AS question, 'calls/call-02-harness-return.mp3' AS expected),
    ('q02', 'audio_clip', 'aquarium filter rattles after cleaning',                   'calls/call-03-aquarium-filter.mp3'),
    ('q03', 'audio_clip', 'squirrels are eating all the bird seed',                   'calls/call-04-bird-feeder.mp3'),
    ('q04', 'audio_clip', 'self-cleaning litter box stopped turning, warranty claim', 'calls/call-05-litter-box-warranty.mp3'),
    ('q05', 'audio_clip', 'can the dog bed go in the washing machine',                'calls/call-06-pet-bed-washing.mp3'),
    ('q06', 'image',      'cat scratching post with a condo on top',                  'images/cozy-naps-cat-scratching-post-with-condo.png'),
    ('q07', 'image',      'harness for a large dog',                                  'images/k9-guard-dog-harness.png'),
    ('q08', 'image',      'heater for a fish tank',                                   'images/aquaclear-aquarium-heater.png'),
    ('q09', 'image',      'exercise wheel for a hamster',                             'images/fluffy-buns-hamster-exercise-wheel.png'),
    ('q10', 'image',      'hammock a cat can lie in by the window',                   'images/cozy-naps-cat-window-hammock.png'),
    ('q11', 'pdf_page',   'how do I set the meal schedule on the automatic feeder',  'manuals/crittercuisine_5000_user_manual.pdf'),
    ('q12', 'pdf_page',   'cleaning the food container of the pet feeder',            'manuals/crittercuisine_5000_user_manual.pdf')
  ])),
q AS (
  SELECT qid, modality, expected,
         AI.EMBED(question, connection_id => '${CONN_ID}', endpoint => 'gemini-embedding-2').result AS vec
  FROM questions),
scored AS (
  SELECT q.qid, q.modality AS want, q.expected, a.modality, a.parent_uri,
         ML.DISTANCE(a.embedding.result, q.vec, 'COSINE') AS distance
  FROM q CROSS JOIN `${PROJECT_ID}.${DATASET}.assets` AS a
  WHERE a.embedding.result IS NOT NULL),
ranked AS (
  SELECT *,
         ROW_NUMBER() OVER (PARTITION BY qid ORDER BY distance) AS overall_rank,
         ROW_NUMBER() OVER (PARTITION BY qid, modality ORDER BY distance) AS modality_rank
  FROM scored),
per_question AS (
  SELECT qid, want AS modality,
         LOGICAL_OR(modality = want AND modality_rank = 1 AND ENDS_WITH(parent_uri, expected)) AS hit_at_1_in_modality,
         LOGICAL_OR(overall_rank <= 5 AND ENDS_WITH(parent_uri, expected))                    AS in_overall_top_5
  FROM ranked GROUP BY qid, want)
SELECT modality, COUNT(*) AS questions,
       COUNTIF(hit_at_1_in_modality) AS hit_at_1_in_modality,
       COUNTIF(in_overall_top_5)     AS in_overall_top_5
FROM per_question GROUP BY modality ORDER BY modality;
