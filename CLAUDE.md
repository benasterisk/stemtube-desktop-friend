# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

**See `../CLAUDE.md` for full architecture, commands, and shared patterns.**

## Edition: StemTube Desktop Friend

- `edition.py`: `EDITION="friend"`, `HAS_YOUTUBE=True`, `HAS_LICENSE=False`
- YouTube enabled via yt-dlp (search, download, cookie management)
- No licensing or trial — free to use
- 12 blueprints (no `license_bp`), auto-login single-user mode

## Friend-Specific Configuration

| Setting | Value |
|---------|-------|
| YouTube | Enabled (yt-dlp with cookie support) |
| Licensing | Disabled |
| Beat Detection | Madmom (CNN + CRF + downbeat tracking) |
| Chord Detection | BTC Transformer + madmom fallback |
| Auto-login | Yes (single desktop user) |

## Key Files

| File | Purpose |
|------|---------|
| `edition.py` | `EDITION="friend"`, `HAS_YOUTUBE=True`, `HAS_LICENSE=False` |
| `core/aiotube_client.py` | yt-dlp wrapper for YouTube search and video info |
| `routes/downloads.py` | YouTube search/download routes restored |
| `routes/admin_api.py` | Includes cookie upload/management routes |
| `core/madmom_chord_detector.py` | Beat/chord detection with compiled-mode path fix |
| `core/live_chart.py` / `core/live_chart_pdf.py` | Live chart, the default of `chart.pdf` (`layout=live`, "PDF" button; "PDF détaillé" = `layout=full`, the former export): the whole song on one A4 page, one cell per bar, parts named from the chord repetition and the stem activity, chords cleaned bar by bar; PDF text in French. Same code as the server edition |
| `core/stem_activity.py` | Per beat, how loud each stem is against its own loud passages, cached in `<stems_dir>/analysis/activity.json`; `sung_flags`, `solo_spans`. Read by the live chart and by `chord_refiner._reread_solos` (chords under a solo read without the soloing stem) |

## Auto remix and MIDI companion tracks

| Path | Purpose |
|------|---------|
| `core/automix/engine.py` | `remix(stem_paths, out_dir, style, dereverb=None, ...)`: cleaning, per-stem tone and dynamics, style balance, stereo, master; writes stems that sum to the mix. `dsp.py` holds the numpy/scipy blocks, `styles.py` the eight styles and the stem-name to family map, `neutral_reference.json` the target spectra |
| `core/automix/job.py` | Duplicates a library song: new `video_id` (`autoremix_...`), folder named after the new title, analysis columns copied, the source's `drums_full` copied so the mixer's beat snapping matches, MIDI tracks carried over |
| `core/automix/dereverb.py` | Optional vocal de-reverb (anvuew `dereverb_room`, GPL-3.0 weights downloaded to `<user data>/models/dereverb/`), reuses `core.msst` |
| `routes/automix.py`, `static/js/app-automix.js` | `/api/automix` (+ `/styles`, `/status/<id>`), Socket.IO `automix_progress/complete/error`, wand button and dialog in the library |
| `core/midi/transcribe.py` | Stem to notes: `basic_pitch.py` (ONNX port of Spotify Basic Pitch) for pitched stems, attack detection for drums |
| `core/midi/simplify.py` | "Simplified" mode: block chords from the song's `chords_data` and beat grid |
| `core/midi/synths.py` | numba synth engines: analog, fm, wavetable, pluck, organ, drum machine. `soundfont.py` plays GeneralUser GS through tinysoundfont (bank downloaded to `<user data>/models/soundfonts/`, player installed on first need with `--no-deps`). `instruments.py` is the per-stem catalogue (English labels, translated by `static/js/i18n.js`) |
| `core/midi/tracks.py` | The sidecar `<stems_dir>/midi/` (`tracks.json`, `<stem>.mid`, `<stem>.simple.mid`, `<stem>.mp3`, `song.mid`): `build` (`keep_notes=True` renders again without transcribing), `build_for_video`, `update`, `notes_of`, `set_notes`, `describe`, `carry_over` |
| `core/midi/seat.py` | Seats a render in the mix: `bleed_shares`, `targets` (level from a mix model, not from the stem), `process` (family EQ + room), `finish` (level, limiter), `even_velocities` |
| `routes/midi.py`, `static/js/poc/midi.js`, `midi-editor.js` | `/api/midi/<extraction_id>/tracks|track|notes|generate|file/<name>`; lanes as piano rolls, per-track popover, swap button, presets, piano-roll editor |
| `core/retime/warp.py` | `beat_map` (recording time to a regular grid), `splice_plan` + `warp` (WSOLA, same splice points for every stem), `map_notes`, `map_times` |
| `core/retime/job.py`, `routes/retime.py` | `/api/retime/<extraction_id>`: the "(Recalé)" copy of a song (warped stems, pre-rendered `metronome_*.wav` so the mixer does not snap the grid back on the drums, MIDI carried over through `carry_over(notes_map=...)`, timed analysis columns moved) |

MIDI tracks are named `<stem>_midi` in the mixer only: they are added to the meta
payload on every request (`routes/poc_mixer.py: meta`), never to `stems_paths`
and never to the mixer cache signature. Anything iterating `stems_paths`
therefore never sees them.

## Mixer engine: tempo, heard position, chord grid

Same rules as the server edition (`static/js/poc/audio.js`, `static/js/mixer/chord-display.js`).

- **SoundTouch's `tempo` parameter stays at 1.0, always** (`computeParams`). The source is
  read at the tempo ratio (`playbackRate`), slower or faster, and SoundTouch only restores
  the pitch (`pitch = musical pitch / playbackRate`; the metronome gets `1 / playbackRate`).
  A worklet node receives and emits 128 frames per quantum: a time-stretch has nowhere to
  put the difference (the former slow-down path piled it up in the node: clicks after
  ~20 s, a jump on every tempo change, a silent end of song).
- **WebKit gets `processorOptions.cushionQuanta = 16`** (`_stCushionQuanta()`), 0 elsewhere =
  the original worklet path. Never edit `static/wasm/soundtouch-worklet.js` without running
  `node tests/soundtouch_worklet_test.js`; a deadline problem cannot be seen in Chrome.
- **`pos()` is what the sources are READING** and drives transport, loop and recording;
  **`heardPos()` is what is being HEARD** (`pos()` minus `heardDelay()`: the SoundTouch
  node's ~4,850 samples, the WebKit cushion, the device's output latency). Anything that
  must coincide with the music on screen - chords, lyrics, the beat pulse, the Stage
  window - reads `heardPos()`.
- **Chord grid**: cell `i + pad` is the i-th REAL beat of `beat_times` (`_realToGridTime` /
  `_gridToRealTime`); never subtract `beat_offset` seconds from the clock. `pad` puts the
  first downbeat on a bar line, and `_barPhaseFromChords` moves the bar lines when the
  chords clearly change on another beat.

## In-app updater: what an update brings

`static/update-notes.json` tells the user, in words, what each delivery brings. Entries are
newest first: `{"id": next whole number, "date": "YYYY-MM-DD", "fr": {"title", "items": [...]},
"en": {...}}`. The file ships with the code like any other, so an install always holds the
notes of the code it runs.

- **Every delivery adds an entry**, committed with the change and before the manifest is
  generated. `tools/gen_manifest.py` copies the entries into the manifest (`notes`) and
  refuses to replace a manifest when the notes have no newer id than at the previous target
  (`--no-notes` only for an update nobody can notice). Write for the person who uses the app:
  what changes for them, no file or function names.
- `core/updater.py`: `load_notes()` reads the file on disk; `get_status()` returns `notes`
  (the latest 5) and `unseen_notes` (ids above the state key `notes_seen`). An install that
  took an update and has no mark is shown the recent entries once; a fresh install is shown
  none, and marks the entries it came with as read when it takes its first update.
- `static/js/update-notes.js` (loaded by `index.html`): the window shown when the app opens
  with unread entries (closing it posts `/api/admin/update-notes-seen`), the list in
  Settings > Updates, the summary under "Check for updates". Each entry may carry its
  text in other interface languages under `"texts": {"de": {...}, ...}` (`fr` and `en` stay on the
  entry): the app language picks one, English
  when it is missing.

## Interface languages

The interface is written in English and shown in 20 languages (the ones of the
website): English, French, Spanish, German, Portuguese (Brazil), Italian, Dutch,
Swedish, Polish, Russian, Ukrainian, Turkish, Arabic, Hindi, Chinese (simplified),
Japanese, Korean, Thai, Vietnamese, Indonesian.

- `static/js/i18n.js` is the first script of every template. It watches the page
  (MutationObserver) and replaces each English text by its entry in
  `static/i18n/<code>.json`, keyed by the English text as the page holds it: text
  nodes, `title` / `placeholder` / `aria-label`..., the messages of `alert()` and
  `confirm()`. The rest of the code knows nothing about it: **keep writing the
  interface in English**, in the templates, the scripts and the server messages.
- The language: `localStorage.stemtube_lang` (the list in Settings, any
  `<select data-lang-picker>`), else the browser's, else English. `?lang=xx` forces
  one for a page. `window.StemTubeI18n`: `lang`, `setLanguage(code)`, `t(text, ...values)`.
- Keys: a plain text; a text with run-time values written `{0}`, `{1}`... (matched as
  a pattern, so `"Error: {0}"` also translates the message it carries); a block that
  mixes text with `<strong>`, `<a>`... as ONE key with `<1>...</1>` tags. A
  translation may pick a form from a number: `{0|note|notes}`.
- Never translated: what belongs to the user (song titles, lyrics, chord symbols,
  user names): the `KEEP` selectors of `i18n.js`, or `translate="no"` on the element.
  A new place that shows user content must be covered by one of the two.
- Code must not read a text back from the page to decide something
  (`el.textContent === 'Yes'`): the page holds the translation. Use a class or a
  `data-` attribute.
- `python tools/i18n.py` lists the texts of the code that have no translation
  (`tools/i18n-ignore.txt`: those left as they are on purpose), `check` verifies the
  placeholders and tags of every dictionary, `stamp` writes a new `DICT_VERSION` in
  `i18n.js` (browsers keep a dictionary in localStorage until it changes: stamp after
  every edit of a dictionary). A screen opened with
  `localStorage.stemtube_i18n_debug = "1"` lists what it shows without a translation
  in `StemTubeI18n.missing`.
- A new text: write it in English, add its key to the 19 dictionaries (same key,
  one translation each), run `check` then `stamp`. A text without an entry simply
  stays in English.
- Not translated: the PDF charts (French), the names given to generated copies
  ("Retimed", "Pre-mix"...), the launcher window and the installers.

## Madmom Compiled-Mode Fix

When running as a compiled executable (PyInstaller/Nuitka), madmom cannot find its model files because `os.path.dirname(__file__)` resolves incorrectly. The fix in `core/madmom_chord_detector.py` detects frozen mode and patches `madmom.models.MODEL_PATH` at import time. Build scripts (`nuitka_build.py`, `stemtube-backend.spec`) include `madmom/models/` in the dist.

## Quick Start

```cmd
python setup_desktop.py
venv\Scripts\activate
python launcher.py
```
