#!/usr/bin/env bash
# Delete everything this tutorial created.
set -uo pipefail
source "$(dirname "$0")/../config.env"
for T in $(bq ls --transfer_config --transfer_location="${LOCATION}" --project_id="${PROJECT_ID}" --format=json \
           | python3 -c 'import json,sys; [print(c["name"]) for c in json.load(sys.stdin) if c.get("displayName")=="media index merge"]'); do
  bq rm -f --transfer_config "${T}"
done
bq rm -r -f --dataset "${PROJECT_ID}:${DATASET}"
bq rm -f --connection "${CONN_ID}"
gcloud storage rm -r "gs://${BUCKET}" --quiet
gcloud iam service-accounts delete "${ANALYST_SA}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --project="${PROJECT_ID}" --quiet
echo "Left over (should be empty):"
bq ls --project_id="${PROJECT_ID}" | grep -w "${DATASET}"
gcloud storage ls --project="${PROJECT_ID}" | grep "${BUCKET}"
