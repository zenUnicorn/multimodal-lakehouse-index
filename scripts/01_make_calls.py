"""Synthesize six short pet-supply support calls with Cloud Text-to-Speech, so no real
customer audio is involved. Calls with hold time run past 180 seconds, which exercises the
audio split in 02_split.py. Calls where the customer reads out personal details are
uploaded with custom metadata pii=true.

    python3 scripts/01_make_calls.py
"""
import os
import subprocess
import tempfile

from google.cloud import storage, texttospeech

BUCKET = os.environ["BUCKET"]
AGENT = "en-US-Standard-C"
CUSTOMER = "en-US-Standard-D"

CALLS = {
    "call-01-scratching-post": {"pii": False, "turns": [
        ("A", "Thanks for calling Cymbal Pets support, how can I help?"),
        ("C", "Hi, I bought the cat scratching post with the condo on top, and it wobbles every time my cat jumps onto the platform."),
        ("A", "Sorry about that. The base has four bolts underneath. Could you check whether all four are tightened with the hex key from the box?"),
        ("C", "Two of them were loose. I tightened them and it's much steadier now."),
        ("A", "Great. If it still tips, place it against a wall or add the anti-tip strap described in the manual."),
        ("C", "Perfect, thank you."),
    ]},
    "call-02-harness-return": {"pii": True, "turns": [
        ("A", "Cymbal Pets support, this is Dana."),
        ("C", "Hi Dana, I need to return a dog harness. It's too small for my retriever."),
        ("A", "No problem. Can I have the phone number on the order?"),
        ("C", "Sure, it's five five five, two one four, eight eight three zero."),
        ("A", "Thanks. Please hold while I pull up the order."),
        ("HOLD", 95),
        ("A", "Thanks for holding. I see the small harness. I can send a prepaid label to your email and ship the large size today."),
        ("C", "That works. The shipping address is the same, twelve Oak Lane."),
        ("A", "Done. You'll get the label within the hour."),
        ("HOLD", 75),
        ("A", "One more thing: keep the tags on so the return goes through quickly."),
    ]},
    "call-03-aquarium-filter": {"pii": False, "turns": [
        ("A", "Thanks for calling Cymbal Pets, how can I help?"),
        ("C", "My aquarium filter is making a loud rattling noise since I cleaned it."),
        ("A", "That usually means the impeller isn't seated. Unplug the filter, take off the intake cover, and push the impeller back onto its shaft until it clicks."),
        ("C", "Okay, give me a minute to try that."),
        ("HOLD", 120),
        ("C", "It clicked, and it's quiet again."),
        ("A", "Great. Rinse the sponge in tank water rather than tap water next time, so you keep the good bacteria."),
        ("C", "Good to know, thanks."),
        ("HOLD", 60),
        ("A", "Is there anything else I can help with today?"),
        ("C", "No, that's everything."),
    ]},
    "call-04-bird-feeder": {"pii": False, "turns": [
        ("A", "Cymbal Pets support, how can I help?"),
        ("C", "Squirrels keep emptying the bird feeder I bought. Is there a way to stop them?"),
        ("A", "Hang it at least ten feet from anything they can jump from, and add the dome baffle above it. The feeder's perches also close under heavier weight."),
        ("C", "I'll move it away from the fence. Thanks."),
    ]},
    "call-05-litter-box-warranty": {"pii": True, "turns": [
        ("A", "Thanks for calling Cymbal Pets support."),
        ("C", "Hi, my self-cleaning litter box stopped rotating after three months. I'd like a warranty replacement."),
        ("A", "I can help. What's the email on your account?"),
        ("C", "It's jordan dot lee at example dot com, and my order number is C P four four two nine one."),
        ("A", "Thanks, Jordan. Please hold while I check the warranty."),
        ("HOLD", 105),
        ("A", "You're covered for a year. I'll ship a replacement motor unit, and you can keep the old one until it arrives."),
        ("C", "Thank you, that's great."),
        ("HOLD", 70),
        ("A", "The tracking number will come by email tonight."),
    ]},
    "call-06-pet-bed-washing": {"pii": False, "turns": [
        ("A", "Cymbal Pets support, how can I help?"),
        ("C", "Can I put the orthopedic dog bed in the washing machine?"),
        ("A", "The cover can go in on a cold, gentle cycle. The foam insert can't. Spot clean it and let it air dry."),
        ("C", "Got it, thanks."),
    ]},
}


def synth(client, text, voice, path):
    audio = client.synthesize_speech(
        input=texttospeech.SynthesisInput(text=text),
        voice=texttospeech.VoiceSelectionParams(language_code="en-US", name=voice),
        audio_config=texttospeech.AudioConfig(audio_encoding=texttospeech.AudioEncoding.MP3),
    )
    with open(path, "wb") as f:
        f.write(audio.audio_content)


def silence(seconds, path):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "lavfi", "-i",
                    "anullsrc=r=24000:cl=mono", "-t", str(seconds), "-q:a", "9", path], check=True)


def main():
    tts = texttospeech.TextToSpeechClient()
    bucket = storage.Client().bucket(BUCKET)
    with tempfile.TemporaryDirectory() as tmp:
        for name, call in CALLS.items():
            parts = []
            for i, (who, what) in enumerate(call["turns"]):
                p = os.path.join(tmp, f"{name}-{i:02d}.mp3")
                if who == "HOLD":
                    silence(what, p)
                else:
                    synth(tts, what, AGENT if who == "A" else CUSTOMER, p)
                parts.append(p)
            listing = os.path.join(tmp, f"{name}.txt")
            with open(listing, "w") as f:
                f.writelines(f"file '{p}'\n" for p in parts)
            out = os.path.join(tmp, f"{name}.mp3")
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0",
                            "-i", listing, "-ac", "1", "-ar", "24000", "-b:a", "64k", out], check=True)
            seconds = float(subprocess.run(
                ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", out],
                capture_output=True, text=True, check=True).stdout)
            blob = bucket.blob(f"calls/{name}.mp3")
            blob.metadata = {"pii": str(call["pii"]).lower()}
            blob.upload_from_filename(out, content_type="audio/mpeg")
            print(f"gs://{BUCKET}/calls/{name}.mp3  {seconds:6.1f} s  pii={call['pii']}")


if __name__ == "__main__":
    main()
