#!/usr/bin/env python3
"""Lets the computer voice Klaus (Azure Speech) read every sentence of the voice table in README.md.

Usage:  az login
        AZURE_SPEECH_ID=<resource id> AZURE_SPEECH_REGION=swedencentral python3 tools/make_voices.py
Only missing files are made, so delete a file after changing its sentence. Own recordings are never overwritten.
Every file is written to tests/generated_voices.sha256: only those may be published, see tests/check_private.sh.
Needs ffmpeg. Only the sentences of the game are sent.
"""
import hashlib
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from xml.sax.saxutils import escape

VOICE = "de-DE-Klaus:MAI-Voice-2.1"
STYLE = "joyful"
# How words are written for the voice when it says them wrong. Klaus shouts every sentence with an exclamation mark,
# so he gets a full stop instead.
SAY = {"Palatschinke": "Palačinke", " ml ": " Milliliter ", "!": "."}
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "audio" / "voice"
LIST = ROOT / "tests" / "generated_voices.sha256"


def sentences():
    table = (ROOT / "README.md").read_text().split("| Dateiname | Text |")[1].split("\n\n")[0]
    return re.findall(r"^\| `([a-z_0-9]+)` \| (.+) \|$", table, re.M)


def speak(words, token):
    for written, spoken in SAY.items():
        words = words.replace(written, spoken)
    ssml = (f'<speak version="1.0" xmlns="http://www.w3.org/2001/10/synthesis" '
            f'xmlns:mstts="http://www.w3.org/2001/mstts" xml:lang="de-AT">'
            f'<voice name="{VOICE}"><mstts:express-as style="{STYLE}">'
            f'{escape(words)}</mstts:express-as></voice></speak>')
    request = urllib.request.Request(
        f"https://{os.environ['AZURE_SPEECH_REGION']}.tts.speech.microsoft.com/cognitiveservices/v1", ssml.encode(),
        {"Authorization": f"Bearer aad#{os.environ['AZURE_SPEECH_ID']}#{token}", "Content-Type": "application/ssml+xml",
         "X-Microsoft-OutputFormat": "riff-48khz-16bit-mono-pcm", "User-Agent": "make-voices"})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(request, timeout=60) as answer:
                return answer.read()
        except urllib.error.HTTPError as error:
            if error.code not in (429, 500, 502, 503) or attempt == 4:
                raise
            time.sleep(2 ** attempt)


def make(words, names, token):
    sound = speak(words, token)
    if len(sound) < 20000:
        raise RuntimeError(f"Too short: {words}")
    # Same loudness everywhere, and no long silence at the start.
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "-", "-af",
                    "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,loudnorm=I=-18:TP=-2", "-ar", "44100",
                    "-c:a", "libvorbis", "-q:a", "4", str(OUT / f"{names[0]}.ogg")], input=sound, check=True)
    data = (OUT / f"{names[0]}.ogg").read_bytes()
    for name in names[1:]:
        (OUT / f"{name}.ogg").write_bytes(data)
    return [(hashlib.sha256(data).hexdigest(), name) for name in names]


def main():
    todo = {}
    for name, words in sentences():
        if not any((OUT / f"{name}.{kind}").exists() for kind in ("ogg", "mp3", "wav")):
            todo.setdefault(words, []).append(name)
    if not todo:
        return print("Every sentence has a file.")
    token = subprocess.run(["az", "account", "get-access-token", "--resource", "https://cognitiveservices.azure.com",
                            "--query", "accessToken", "-o", "tsv"], capture_output=True, text=True, check=True).stdout.strip()
    known = {}
    if LIST.exists():
        known = {line[66:]: line[:64] for line in LIST.read_text().splitlines()}
    failed = 0
    with ThreadPoolExecutor(6) as pool:
        jobs = {words: pool.submit(make, words, names, token) for words, names in todo.items()}
        for words, job in jobs.items():
            try:
                for digest, name in job.result():
                    known[f"audio/voice/{name}.ogg"] = digest
            except Exception as error:  # one bad sentence must not lose the others
                failed += 1
                print(f"FAILED: {words}: {error}", file=sys.stderr)
    LIST.write_text("".join(f"{known[path]}  {path}\n" for path in sorted(known) if (ROOT / path).exists()))
    print(f"{len(todo) - failed} sentences, {sum(map(len, todo))} characters sent, {failed} failed")
    sys.exit(1 if failed else 0)


main()
