#!/usr/bin/env bash
# Upload a new image, then measure how long it takes to (1) appear in the object table,
# (2) reach the index through the MERGE, and (3) get an embedding.  Cloud Shell.
set -uo pipefail
source "$(dirname "$0")/../config.env"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${ROOT}/captures/14_freshness.txt"
NEW="gs://${BUCKET}/images/new-arrival-demo.jpg"
q() { bq query --project_id="${PROJECT_ID}" --location="${LOCATION}" --use_legacy_sql=false --format=csv "$1" | tail -1; }

gcloud storage cp gs://cloud-samples-data/vision/demo-img.jpg "${NEW}" --quiet
T0=$(date +%s); echo "uploaded ${NEW} at $(date -u +%H:%M:%S) UTC" | tee "${OUT}"

while [[ $(q "SELECT COUNT(*) FROM \`${PROJECT_ID}.${DATASET}.objects\` WHERE uri = '${NEW}'") == "0" ]]; do
  echo "$(( $(date +%s) - T0 )) s: not in the object table yet" | tee -a "${OUT}"; sleep 60
done
T1=$(date +%s); echo "in the object table after $((T1 - T0)) s" | tee -a "${OUT}"

"${ROOT}/scripts/bq.sh" "${ROOT}/sql/09_merge.sql" 14b_merge > /dev/null
T2=$(date +%s); echo "merged into the index after $((T2 - T0)) s" | tee -a "${OUT}"

while [[ $(q "SELECT COUNTIF(embedding.result IS NOT NULL) FROM \`${PROJECT_ID}.${DATASET}.assets\` WHERE uri = '${NEW}'") == "0" ]]; do
  echo "$(( $(date +%s) - T0 )) s: merged, waiting for the background embedding" | tee -a "${OUT}"; sleep 30
done
T3=$(date +%s); echo "searchable (embedding present) after $((T3 - T0)) s" | tee -a "${OUT}"
