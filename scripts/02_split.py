"""Cut the originals down to what gemini-embedding-2 accepts, and upload the pieces under
chunks/ with custom object metadata the object table can read:

  - manuals/*.pdf  -> chunks/manuals/<name>-p001.pdf   one page each   position = page number
  - calls/*.mp3    -> chunks/calls/<name>-s0000.mp3    170 s or less   position = start second

Every chunk gets parent_uri (the original), position, and pii (copied from the original).
Chunks with pii=true go under chunks/restricted/ instead, so a row access policy on the
object table can filter them by path (a policy that reads custom metadata failed in testing).

    python3 scripts/02_split.py
"""
import os
import subprocess
import tempfile

from google.cloud import storage
from pypdf import PdfReader, PdfWriter

BUCKET = os.environ["BUCKET"]
CLIP_SECONDS = 170          # under the 180-second audio limit, with headroom


def upload(bucket, path, name, content_type, meta):
    blob = bucket.blob(name)
    blob.metadata = meta
    blob.upload_from_filename(path, content_type=content_type)
    return name


def split_pdfs(bucket, tmp):
    for src in bucket.list_blobs(prefix="manuals/"):
        if not src.name.endswith(".pdf"):
            continue
        local = os.path.join(tmp, os.path.basename(src.name))
        src.download_to_filename(local)
        stem = os.path.basename(src.name)[:-4]
        reader = PdfReader(local)
        for page_no, page in enumerate(reader.pages, start=1):
            out = os.path.join(tmp, f"{stem}-p{page_no:03d}.pdf")
            w = PdfWriter()
            w.add_page(page)
            with open(out, "wb") as f:
                w.write(f)
            upload(bucket, out, f"chunks/manuals/{stem}-p{page_no:03d}.pdf", "application/pdf",
                   {"parent_uri": f"gs://{BUCKET}/{src.name}", "position": str(page_no), "pii": "false"})
        print(f"{src.name}: {len(reader.pages)} pages")


def split_calls(bucket, tmp):
    for src in bucket.list_blobs(prefix="calls/"):
        if not src.name.endswith(".mp3"):
            continue
        src.reload()
        pii = (src.metadata or {}).get("pii", "false")
        local = os.path.join(tmp, os.path.basename(src.name))
        src.download_to_filename(local)
        stem = os.path.basename(src.name)[:-4]
        pattern = os.path.join(tmp, f"{stem}-part%03d.mp3")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", local, "-f", "segment",
                        "-segment_time", str(CLIP_SECONDS), "-ac", "1", "-ar", "24000",
                        "-b:a", "64k", pattern], check=True)
        parts = sorted(p for p in os.listdir(tmp) if p.startswith(f"{stem}-part"))
        for i, part in enumerate(parts):
            start = i * CLIP_SECONDS
            prefix = "chunks/restricted/calls" if pii == "true" else "chunks/calls"
            upload(bucket, os.path.join(tmp, part), f"{prefix}/{stem}-s{start:04d}.mp3",
                   "audio/mpeg",
                   {"parent_uri": f"gs://{BUCKET}/{src.name}", "position": str(start), "pii": pii})
        print(f"{src.name}: {len(parts)} clip(s), pii={pii}")


def main():
    bucket = storage.Client().bucket(BUCKET)
    with tempfile.TemporaryDirectory() as tmp:
        split_pdfs(bucket, tmp)
        split_calls(bucket, tmp)


if __name__ == "__main__":
    main()
