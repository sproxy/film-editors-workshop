from fastapi import FastAPI, UploadFile, File, Form
from fastapi.responses import PlainTextResponse
from faster_whisper import WhisperModel
import os, tempfile, shutil

app = FastAPI(title="Whisper STT Service")

MODEL_NAME = os.getenv("WHISPER_MODEL", "small")
BEAM_SIZE = int(os.getenv("WHISPER_BEAM_SIZE", "5"))
COMPUTE_TYPE = os.getenv("WHISPER_COMPUTE_TYPE", "int8")

_model = None
def get_model():
    global _model
    if _model is None:
        _model = WhisperModel(MODEL_NAME, compute_type=COMPUTE_TYPE)
    return _model

def segments_to_srt(segments):
    def fmt_ts(ts):
        ms = int(round((ts - int(ts)) * 1000))
        h = int(ts // 3600)
        m = int((ts % 3600) // 60)
        s = int(ts % 60)
        return f"{h:02}:{m:02}:{s:02},{ms:03}"
    lines, idx = [], 1
    for seg in segments:
        text = (seg.text or "").strip().replace("\n", " ")
        if not text:
            continue
        lines.append(str(idx))
        lines.append(f"{fmt_ts(seg.start)} --> {fmt_ts(seg.end)}")
        lines.append(text)
        lines.append("")
        idx += 1
    return "\n".join(lines).strip() + "\n"

@app.post("/transcribe", response_class=PlainTextResponse)
async def transcribe(file: UploadFile = File(None), media_path: str = Form(None)):
    model = get_model()
    src_path, cleanup = None, None

    if file is not None:
        fd, tmp_path = tempfile.mkstemp(suffix=os.path.splitext(file.filename)[1])
        os.close(fd)
        with open(tmp_path, "wb") as f:
            shutil.copyfileobj(file.file, f)
        src_path = tmp_path
        def _cleanup():
            try: os.remove(tmp_path)
            except: pass
        cleanup = _cleanup
    elif media_path:
        if not media_path.startswith("/media/"):
            return PlainTextResponse("media_path must be under /media", status_code=400)
        if not os.path.exists(media_path):
            return PlainTextResponse("media_path not found", status_code=404)
        src_path = media_path
    else:
        return PlainTextResponse("Provide a file or media_path", status_code=400)

    try:
        segments, _ = model.transcribe(src_path, beam_size=BEAM_SIZE, vad_filter=True)
        srt = segments_to_srt(segments)
        if media_path:
            out_path = media_path + ".srt"
        else:
            os.makedirs("/reports/transcripts", exist_ok=True)
            base = os.path.splitext(os.path.basename(src_path))[0]
            out_path = os.path.join("/reports/transcripts", base + ".srt")
        with open(out_path, "w", encoding="utf-8") as f:
            f.write(srt)
        return PlainTextResponse(srt, media_type="text/plain; charset=utf-8")
    finally:
        if cleanup:
            cleanup()
