#!/usr/bin/env bash
# Run one SQL file in BigQuery (US) and save the output to captures/.
#   ./scripts/bq.sh sql/01_object_table.sql 01_object_table
# You can also paste any sql/ file into BigQuery Studio, replacing ${...} by hand.
set -uo pipefail
source "$(dirname "$0")/../config.env"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "${ROOT}/captures"
SQL=$(grep -v '^\s*--' "$1" | subst)
{ echo "-- $1"; echo "${SQL}"; echo; } > "${ROOT}/captures/$2.txt"
bq query --project_id="${PROJECT_ID}" --location="${LOCATION}" --use_legacy_sql=false \
  --format=pretty --max_rows=100 "${SQL}" 2>&1 | tee -a "${ROOT}/captures/$2.txt"
