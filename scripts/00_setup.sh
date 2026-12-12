#!/usr/bin/env bash
# APIs, bucket with the Cymbal Pets sample files, dataset, connection, and IAM.  Cloud Shell.
set -euo pipefail
source "$(dirname "$0")/../config.env"

gcloud services enable bigquery.googleapis.com bigqueryconnection.googleapis.com \
  aiplatform.googleapis.com texttospeech.googleapis.com storage.googleapis.com \
  --project="${PROJECT_ID}"

gcloud storage buckets create "gs://${BUCKET}" --project="${PROJECT_ID}" \
  --location="${LOCATION}" --uniform-bucket-level-access
# Originals: product images (indexed as is) and the product manual (split into pages later).
gcloud storage cp "${SAMPLES}/images/*.png" "gs://${BUCKET}/images/" --quiet
gcloud storage cp "${SAMPLES}/documents/*.pdf" "gs://${BUCKET}/manuals/" --quiet

bq --location="${LOCATION}" mk --dataset "${PROJECT_ID}:${DATASET}"
bq mk --connection --location=us --project_id="${PROJECT_ID}" \
  --connection_type=CLOUD_RESOURCE "${CONNECTION}"
CONN_SA=$(bq show --format=json --connection "${PROJECT_ID}.us.${CONNECTION}" \
  | python3 -c 'import json,sys; print(json.load(sys.stdin)["cloudResource"]["serviceAccountId"])')
echo "Connection service account: ${CONN_SA}"

# The connection reads the bucket and calls the embedding model.
gcloud storage buckets add-iam-policy-binding "gs://${BUCKET}" \
  --member="serviceAccount:${CONN_SA}" --role="roles/storage.objectViewer" > /dev/null
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${CONN_SA}" \
  --role="roles/aiplatform.user" --condition=None --quiet > /dev/null

# Python libraries and ffmpeg for the two file-preparation scripts.
pip install --quiet --user pypdf google-cloud-storage google-cloud-texttospeech
command -v ffmpeg > /dev/null || sudo apt-get install -y -qq ffmpeg
echo "Images:  $(gcloud storage ls "gs://${BUCKET}/images/" | wc -l)"
echo "Manuals: $(gcloud storage ls "gs://${BUCKET}/manuals/")"
