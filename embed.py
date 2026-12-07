# /// script
# requires-python = ">=3.12,<3.14"
# dependencies = ["sherpa-onnx==2.0.3"]
# ///
"""Speaker embeddings for WAV clips, computed locally.

    uv run --quiet embed.py a.wav b.wav ...

stdout: one JSON array, an L2-normalised embedding (or null) per input file.
"""
import array
import hashlib
import json
import math
import os
import sys
import urllib.request
import wave

# ERes2Net (3D-Speaker, trained on VoxCeleb). Of the sherpa-onnx speaker models
# tried on real read speech it lost the least when the two clips came through
# different codecs, which is the normal case for the same person in two meetings.
MODEL = "3dspeaker_speech_eres2net_sv_en_voxceleb_16k.onnx"
MODEL_URL = "https://github.com/k2-fsa/sherpa-onnx/releases/download/speaker-recongition-models/" + MODEL
MODEL_SHA256 = "c4947caf150b8502fdd75bbe4089b971ab1ec42e90ee3ba547faca2cde44d9ee"
CACHE_DIR = os.path.expanduser("~/.cache/kol")

# Under 3 s of speech a third or more of same-speaker pairs score below any
# threshold that keeps different speakers apart.
MIN_SPEECH_SECONDS = 3.0
FRAME = 320  # 20 ms at 16 kHz
SPEECH_RMS = 32768 * 10 ** (-50 / 20)  # frames quieter than -50 dBFS count as silence


def log(*a):
    print("embed.py:", *a, file=sys.stderr)


def model_path():
    path = os.path.join(CACHE_DIR, MODEL)
    if os.path.exists(path):
        return path
    os.makedirs(CACHE_DIR, exist_ok=True)
    log("downloading", MODEL_URL)
    with urllib.request.urlopen(MODEL_URL, timeout=60) as r:
        data = r.read()
    if hashlib.sha256(data).hexdigest() != MODEL_SHA256:
        raise RuntimeError("model download failed the SHA-256 check")
    tmp = f"{path}.{os.getpid()}.part"
    with open(tmp, "wb") as f:
        f.write(data)
    os.replace(tmp, path)
    return path


def speech_seconds(samples, rate):
    frame = FRAME * rate // 16000
    voiced = 0
    for i in range(0, len(samples) - frame + 1, frame):
        if math.sqrt(sum(s * s for s in samples[i:i + frame]) / frame) >= SPEECH_RMS:
            voiced += 1
    return voiced * frame / rate


def embed(extractor, path):
    with wave.open(path) as w:
        if w.getnchannels() != 1 or w.getsampwidth() != 2:
            raise ValueError("expected mono 16-bit PCM")
        rate = w.getframerate()
        samples = array.array("h", w.readframes(w.getnframes()))
    if sys.byteorder == "big":
        samples.byteswap()
    speech = speech_seconds(samples, rate)
    if speech < MIN_SPEECH_SECONDS:
        log(f"{path}: {speech:.1f} s of speech, need {MIN_SPEECH_SECONDS:.0f} s")
        return None
    stream = extractor.create_stream()
    stream.accept_waveform(rate, [s / 32768 for s in samples])
    stream.input_finished()
    if not extractor.is_ready(stream):
        return None
    e = extractor.compute(stream)
    norm = math.sqrt(sum(x * x for x in e))
    return [round(x / norm, 6) for x in e] if norm > 0 else None


def main(paths):
    if not paths:
        log("usage: embed.py a.wav b.wav ...")
        return 2
    try:
        import sherpa_onnx
        extractor = sherpa_onnx.SpeakerEmbeddingExtractor(
            sherpa_onnx.SpeakerEmbeddingExtractorConfig(model=model_path(), num_threads=2)
        )
    except Exception as e:
        log("cannot load the model:", e)
        return 1
    out = []
    for p in paths:
        try:
            out.append(embed(extractor, p))
        except Exception as e:
            log(f"{p}: {e}")
            out.append(None)
    print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
