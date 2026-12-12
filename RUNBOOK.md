# Run order

Everything runs from Cloud Shell in the repo folder. SQL steps can also be pasted into
BigQuery Studio (replace the `${...}` values by hand).

```bash
sed -i 's/your-project-id/YOUR_PROJECT/' config.env
source config.env && chmod +x scripts/*.sh
```

| Step | Command |
|---|---|
| 1. Setup | `./scripts/00_setup.sh` |
| 2. Synthetic calls | `python3 scripts/01_make_calls.py` |
| 3. Split to model limits | `python3 scripts/02_split.py` |
| 4. Object table | `./scripts/bq.sh sql/01_object_table.sql 01_object_table` then `sql/02_inspect_objects.sql 02_inspect` |
| 5. Index table + generated embeddings | `./scripts/bq.sh sql/03_index_table.sql 03_index_table` |
| 6. Watch embeddings | `./scripts/bq.sh sql/04_embedding_status.sql 04_status` (repeat until pending is 0) |
| 7. Search | `05_search_text.sql 05_search_text`, `05b_search_text_vector.sql 05b_search_vector`, `06_search_by_image.sql 06_by_image`, `07_map_to_source.sql 07_map` |
| 8. Known-answer check | `08_known_answers.sql 08_known_answers` |
| 9. Vector index | `10_vector_index.sql 10_vector_index` |
| 10. Freshness | `./scripts/03_freshness.sh` |
| 11. Scheduled MERGE | `./scripts/05_schedule_merge.sh` |
| 12. Access control | `./scripts/04_access_test.sh` |
| 13. Clean up | `./scripts/99_cleanup.sh` |
