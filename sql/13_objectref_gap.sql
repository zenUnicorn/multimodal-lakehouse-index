-- Run as the analyst. With bigquery.objectRefs.read on the connection, anyone can build an
-- ObjectRef to ANY object the connection can reach and read it, row policies or not.
SELECT OBJ.GET_ACCESS_URL(
         OBJ.MAKE_REF('gs://${BUCKET}/calls/call-02-harness-return.mp3', '${CONN_ID}'),
         'r') AS pii_call_url;
