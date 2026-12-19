-- Analysts see no PII rows in either table; the owner (you) sees everything.
-- ${ME} is your Google account email, ${ANALYST} the test service account.
CREATE OR REPLACE ROW ACCESS POLICY owner_all
ON `${PROJECT_ID}.${DATASET}.assets`
GRANT TO ('user:${ME}') FILTER USING (TRUE);

CREATE OR REPLACE ROW ACCESS POLICY analysts_no_pii
ON `${PROJECT_ID}.${DATASET}.assets`
GRANT TO ('serviceAccount:${ANALYST}') FILTER USING (pii = FALSE);

CREATE OR REPLACE ROW ACCESS POLICY owner_all
ON `${PROJECT_ID}.${DATASET}.objects`
GRANT TO ('user:${ME}') FILTER USING (TRUE);

-- The object table has no pii column. A policy that reads the custom metadata
-- (TO_JSON_STRING(metadata)) returned an internal error for the analyst in testing, so PII
-- chunks live under chunks/restricted/ and the policy filters on that path.
CREATE OR REPLACE ROW ACCESS POLICY analysts_no_pii
ON `${PROJECT_ID}.${DATASET}.objects`
GRANT TO ('serviceAccount:${ANALYST}')
FILTER USING (NOT STARTS_WITH(uri, 'gs://${BUCKET}/chunks/restricted/'));
