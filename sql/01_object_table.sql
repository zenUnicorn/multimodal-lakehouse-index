-- Object table over the indexable prefixes only: product images and the split chunks.
-- manuals/ and calls/ hold the originals, which are too large to embed whole.
CREATE OR REPLACE EXTERNAL TABLE `${PROJECT_ID}.${DATASET}.objects`
WITH CONNECTION `${CONN_ID}`
OPTIONS (
  object_metadata     = 'SIMPLE',
  uris                = ['gs://${BUCKET}/images/*', 'gs://${BUCKET}/chunks/*'],
  max_staleness       = INTERVAL 30 MINUTE,
  metadata_cache_mode = 'AUTOMATIC');
