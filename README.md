# Multimodal Lakehouse Index: Images, PDFs, and Audio with Lakehouse Object Tables

Sample code for the article on indexing images, PDF pages, and audio clips in Cloud Storage
with a Lakehouse object table, a BigQuery index table whose embeddings BigQuery generates
with `gemini-embedding-2`, and cross-modal search in SQL.

| Path | What it does |
|---|---|
| `config.env` | Project, US multi-region, bucket, dataset, connection |
| `scripts/00_setup.sh` | APIs, bucket with the Cymbal Pets sample images and manual, dataset, connection, IAM |
| `scripts/01_make_calls.py` | Synthesizes six support calls with Cloud Text-to-Speech (no real customer audio) |
| `scripts/02_split.py` | Splits the manual into pages and calls into clips of 170 s or less, with custom metadata |
| `scripts/bq.sh` | Runs a SQL file and saves the output to `captures/` |
| `sql/01`–`02` | Object table and what it holds |
| `sql/03`–`04` | Index table, generated embedding column, background job status |
| `sql/05`–`08` | Text search, search by image, mapping chunks to sources, known-answer check |
| `sql/09`–`10` | MERGE to keep the index current, vector index coverage |
| `sql/11`–`13` | Row access policies, analyst checks, the ObjectRef permission gap |
| `scripts/03_freshness.sh` | Measures upload-to-searchable lag |
| `scripts/04_access_test.sh` | Runs the access checks as a test analyst |
| `scripts/05_schedule_merge.sh` | Schedules the MERGE |
| `scripts/99_cleanup.sh` | Deletes everything |

## Notes

- **Model limits.** Inputs follow the Gemini API limits for `gemini-embedding-2`: PNG or JPEG
  images, PDFs of up to 6 pages (one page per PDF here), MP3 or WAV audio of up to 180 seconds.
- **Embedding size.** gemini-embedding-2 returns 3,072 dimensions by default, and this repo keeps
  that size. The model's size key is `outputDimensionality` (`dimension` belongs to
  multimodalembedding@001). In our run, the generated embedding column rejected `model_params` with
  either key; a direct `AI.EMBED` call with `outputDimensionality` returned 768 dimensions.
- **Access.** Never grant analysts `bigquery.objectRefs.read` on the connection. It lets them
  read any object the connection can reach, whatever the row access policies say.
- **Cost.** Embeddings are billed through Vertex AI; filter billing on the `bigquery_ml_job`
  label to see them. Run `scripts/99_cleanup.sh` when done.
