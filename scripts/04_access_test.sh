#!/usr/bin/env bash
# Access control: a test analyst service account, row policies on both tables, then the
# same checks run as the analyst, first without and then with bigquery.objectRefs.read.
set -uo pipefail
source "$(dirname "$0")/../config.env"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export ME=$(gcloud config get-value account 2>/dev/null)
export ANALYST="${ANALYST_SA}@${PROJECT_ID}.iam.gserviceaccount.com"

gcloud iam service-accounts create "${ANALYST_SA}" --project="${PROJECT_ID}" \
  --display-name="Media analyst (test)" 2>/dev/null || true
sleep 10
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${ANALYST}" \
  --role="roles/bigquery.jobUser" --condition=None --quiet > /dev/null
gcloud projects add-iam-policy-binding "${PROJECT_ID}" --member="serviceAccount:${ANALYST}" \
  --role="roles/bigquery.dataViewer" --condition=None --quiet > /dev/null
# Lets you run queries as the analyst.
gcloud iam service-accounts add-iam-policy-binding "${ANALYST}" --project="${PROJECT_ID}" \
  --member="user:${ME}" --role="roles/iam.serviceAccountTokenCreator" --quiet > /dev/null

"${ROOT}/scripts/bq.sh" "${ROOT}/sql/11_row_policies.sql" 15_row_policies
sleep 180   # IAM and policy propagation (impersonation can take a few minutes)

as_analyst() { CLOUDSDK_AUTH_IMPERSONATE_SERVICE_ACCOUNT="${ANALYST}" "${ROOT}/scripts/bq.sh" "$@"; }
echo "=== analyst, no ObjectRef permission ==="
as_analyst "${ROOT}/sql/12_as_analyst.sql" 16_analyst_rows
as_analyst "${ROOT}/sql/13_objectref_gap.sql" 17_objectref_without_role

echo "=== analyst WITH bigquery.objectRefs.read on the connection (the gap) ==="
bq add-iam-policy-binding --member="serviceAccount:${ANALYST}" \
  --role="roles/bigquery.objectRefReader" --connection "${CONN_ID}" > /dev/null 2>&1 \
  || echo "(grant ObjectRef Reader on the connection in the console if this command isn't supported)"
sleep 60
as_analyst "${ROOT}/sql/13_objectref_gap.sql" 18_objectref_with_role

echo "=== removing the role again ==="
bq remove-iam-policy-binding --member="serviceAccount:${ANALYST}" \
  --role="roles/bigquery.objectRefReader" --connection "${CONN_ID}" > /dev/null 2>&1 || true
