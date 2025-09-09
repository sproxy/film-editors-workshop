
# Film Editors Workshop (Docker)

Dockerized workshop environment for editors: ingest/QC, proxy generation, Whisper STT, and a smoke test with synthetic media.

---

## Quick Start
From the project root:

```bash
**make up**       # build & start the system
**make smoke**    # run a test ingest with synthetic media
**make ingest**   # process new footage dropped in media/inbox/
````

After this:

* Proxies appear in **media/proxies/**
* QC reports go to **reports/qc/**
* Whisper transcripts land in **reports/transcripts/**

---

## What is Docker?

Docker is like a **shipping container for software**. Instead of installing every tool
(ffmpeg, HandBrake, Whisper, Python scripts) one by one, Docker bundles each tool with
everything it needs into a portable container. Wherever Docker runs (Mac, Windows, Linux),
that container behaves the same.

---

## How this workshop system uses Docker

Each job you care about lives in its own container:

| Container        | What it does                                        |
| ---------------- | --------------------------------------------------- |
| **workbench**    | Swiss-army knife: ffmpeg, mediainfo, exiftool       |
| **proxy-worker** | Takes raw footage and makes editor-friendly proxies |
| **whisper**      | Turns audio into subtitles via speech-to-text       |
| **handbrake**    | Friendly GUI transcoder in your web browser         |
| **dailies-web**  | Placeholder for browsing/reviewing dailies          |

---

## Shared Storage

All containers see the same project folders:

* **media/inbox** → Drop new footage here.
* **media/proxies** → Proxy outputs, ready for the NLE.
* **reports/** → QC logs, transcripts, checksums.

So you copy footage into **inbox/**, run **`make ingest`**, and the containers
take over—proxies, checks, transcripts—without cluttering your editing system.

---

## Typical DAC & Editor Workflows

### DAC (Data Wrangler)

1. New card arrives
   Mount card or shuttle drive and copy contents into `volumes/media/inbox/`.
2. Ingest the media
   Run **`make ingest`** to:

   * Verify checksums (optional extension)
   * Generate proxies into `volumes/media/proxies/`
   * Write QC reports into `volumes/reports/qc/`
   * Produce transcripts (if configured) into `volumes/reports/transcripts/`
3. Move or archive originals
   Optionally move ingested files from `inbox/` into `originals/` for safekeeping.

### Editor

1. Relink to proxies
   In your NLE, relink the project media to the proxy files in `volumes/media/proxies/`.
2. Review dailies and subs

   * HandBrake GUI at [http://localhost:5800](http://localhost:5800) for manual transcodes.
   * Placeholder dailies-web at [http://localhost:8080](http://localhost:8080).
   * Subtitles from Whisper appear in `reports/transcripts/`.
3. Cut as usual
   All editing proceeds against lightweight proxies. Originals are preserved for conform/online later.

---

## Why this is useful to you

* **Consistency** → Same tool versions everywhere. No "works on my laptop" issues.
* **Speed** → One-command ingest workflow. New card in → **`make ingest`** → proxies appear.
* **Portability** → Walk into a new machine, run **`make up`** once, and you’re live.
* **Isolation** → Tools don’t clutter or conflict with your OS or NLE.

---

## Mental Model

Picture a row of sealed workstations: one does transcoding, one does QC, one does subtitles.
They all share the same drives. **`make ingest`** is just the button that tells them to run in order.
You don’t install anything—you just ask the right container to do its job.

---

## Bottom line

Docker makes the technical setup invisible, so you can focus on editing.
As a DAC, you can trust that ingest, checksums, and proxies will always be consistent.
As an Editor, you can expect your proxies and transcripts to be there without surprises.

---

## Project Commands

```make
make up         # build & start all services
make down       # stop everything
make rebuild    # rebuild and restart all services
make samples    # generate synthetic test media
make smoke      # run ingest + QC + transcription test
make ingest     # (customizable) copy new footage into inbox & proxy it
make whisper    # start Whisper service only
```

---

## Services

* **Workbench**: ffmpeg, mediainfo, exiftool, etc.
* **Proxy Worker**: auto-creates H.264 proxies from `/media/inbox`.
* **HandBrake**: GUI transcoder at [http://localhost:5800](http://localhost:5800)
* **Whisper**: speech-to-text API at [http://localhost:9000](http://localhost:9000)
* **Dailies Web**: placeholder for browser-based review app at [http://localhost:8080](http://localhost:8080)

---

## Media Volumes

* `volumes/media/inbox` → drop raw footage here
* `volumes/media/proxies` → proxy outputs
* `volumes/media/mezz` → mezzanine (future use)
* `volumes/media/audio` → audio renders
* `volumes/media/subs` → subtitles

---

## Reports

* `volumes/reports/qc/` → QC CSVs
* `volumes/reports/transcripts/` → Whisper SRT transcripts
* `volumes/reports/checksums.txt` → optional checksum logs

---

## Notes

* Whisper model defaults to **small** (CPU-friendly).
* HandBrake container runs a lightweight GUI — useful for manual transcodes.
* Dailies Web is a placeholder container — replace with a real review app when ready.

