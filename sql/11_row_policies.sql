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

-- The object table has no pii column, only custom metadata, so the filter reads it there.
CREATE OR REPLACE ROW ACCESS POLICY analysts_no_pii
ON `${PROJECT_ID}.${DATASET}.objects`
GRANT TO ('serviceAccount:${ANALYST}')
FILTER USING ('pii=true' NOT IN UNNEST(ARRAY(SELECT CONCAT(m.name, '=', m.value) FROM UNNEST(metadata) AS m)));
