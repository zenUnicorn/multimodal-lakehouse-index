#!/usr/bin/env bash
# Run the MERGE as a scheduled query every 30 minutes (matches the object table's max_staleness).
set -euo pipefail
source "$(dirname "$0")/../config.env"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SQL=$(grep -v '^\s*--' "${ROOT}/sql/09_merge.sql" | subst | sed '/^SELECT modality/,$d')
bq mk --transfer_config --project_id="${PROJECT_ID}" --location="${LOCATION}" \
  --data_source=scheduled_query --display_name="media index merge" \
  --schedule="every 30 minutes" \
  --params="$(python3 -c 'import json,sys; print(json.dumps({"query": sys.argv[1]}))' "${SQL}")"
