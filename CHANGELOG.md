# Changelog

All notable changes to StemTube will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Desktop Friend 2.3.0] - 2026-11-23

The Friend edition is brought level with the Standard edition and takes its
version number. Everything below, down to the 1.0.1 entry, is new for anyone
coming from the 1.0.1 release.

### Added — the interface in 20 languages (2026-12-21)

- The interface follows the language of the system, or the one picked in Settings >
  Language: English, French, Spanish, German, Portuguese, Italian, Dutch, Swedish,
  Polish, Russian, Ukrainian, Turkish, Arabic, Hindi, Chinese, Japanese, Korean, Thai,
  Vietnamese, Indonesian. Song titles, lyrics and chord names are left as they are.
- `static/js/i18n.js` translates the page as it is shown, from `static/i18n/<code>.json`
  (about 1,660 texts per language); `tools/i18n.py` lists the texts of the code that
  have no translation and checks the dictionaries.
- The texts that were written in French (mixer tooltips, MIDI tracks, pre-mix, export,
  graphics-card messages, instrument names) are now English in the code; their French
  wording is in `static/i18n/fr.json`. The update notes follow the app language.

### Changed — packaging

- **Installing 2.3.0 over 1.0.1 replaces the engine.** The 1.0.1 engine has no
  in-app updater and its Python environment lacks what this version needs, so
  the shell sets it aside and downloads the new one. Engines now state the
  generation of their environment in an `ENGINE_GENERATION` file; the library,
  the database and the settings live beside the engine and are not touched.
- **From this version on, updates arrive inside the app** (Settings → Updates),
  as in the Standard edition.
- The uninstaller stops the engine and removes it (it used to leave several GB
  behind).

### Added — auto remix, MIDI companion tracks

- **Auto remix** (`core/automix/`, wand button next to "Open Mixer"). Turns the
  stems of a song — typically a rehearsal recorded on a phone — into a new
  library entry with cleaned, balanced stems in a chosen mixing style (pop, rock,
  metal, soul/funk, jazz, acoustic/folk, reggae, blues). The source song is left
  untouched; the copy inherits its tempo, key, beat grid, chords and lyrics, and
  its stems add up to the finished mix at unity gain, so the mixer opens on the
  style and every fader, the tempo and the pitch still work on top.
  Chain: empty stems dropped, bleed pushed down where another stem owns the
  sound, misfiled sparse harmonic passages given back to the main instrument,
  corrective EQ toward a neutral instrument spectrum (`neutral_reference.json`,
  medians measured on studio recordings), style tone and balance, compression or
  drum attack lift, stereo image, reverb, then a master stage (tonal balance,
  glue, -14 LUFS, limiter) applied to every stem. numpy/scipy only.
  Optional: the lead vocal can be dried of its room with anvuew's
  `dereverb_room` BS-Roformer model (GPL-3.0, ~118 MB, downloaded on first use,
  never shipped).
- **MIDI companion tracks** (`core/midi/`). After the chords, the extraction
  transcribes every stem to notes and renders a companion track with a synth:
  it shows in the mixer right under its stem as "<stem> MIDI", muted by default.
  - Transcription: Spotify's Basic Pitch model (Apache-2.0) through onnxruntime,
    ported in `core/midi/basic_pitch.py` with its 230 KB model file — no
    TensorFlow. Drum pieces are read from their attacks (kick, snare, three tom
    sizes, closed/open hat, crash); a whole kit is split by frequency band.
  - Two modes on the stems that play chords or arpeggios: **Normal** (every
    note) and **Simplifié** (one block chord per chord change and per bar, from
    the chords already detected for the song, only where the instrument plays).
  - Sound chosen per track from the ♪ button: sampled General MIDI instruments
    and drum kits (TinySoundFont + GeneralUser GS, ~31 MB, downloaded on first
    use) and six built-in synth engines compiled with numba — virtual analog
    (band-limited oscillators, resonant ladder filter), FM, wavetable, plucked
    string physical model (with an amp stage for the overdriven guitar),
    tonewheel organ, and an analog drum machine (808/909 voices).
    Changing a setting renders that one track again and reloads only its audio.
  - `.mid` files per stem and for the whole song (toolbar ♪ button), carrying the
    song tempo. The same button creates the tracks of a song extracted earlier.
  - The tracks live in a sidecar folder (`<stems>/midi/`), not in the database.
    They take part in the mix-down export and follow their stem into an auto
    remix copy (same notes, mode and sound, levelled on the remixed stem).
  - `enable_midi_tracks` in the config switches the extraction step off.
  - **Seated in the mix** (`core/midi/seat.py`). A track is no longer levelled on
    the stem it doubles, which is wrong whenever that stem is not clean (on a
    rehearsal the toms stem read louder than the snare). Kit pieces follow the
    standard kit balance of the auto remix, anchored on the recorded drums as a
    whole; a pitched track takes the level of its stem minus the share of that
    stem that is bleed. Each render then gets a corrective EQ toward the neutral
    spectrum of its instrument family, the tone of the style when the song is a
    remix, a room, and a limiter instead of a plain peak scale; velocities are
    evened out on the notes.
  - **Notes shown and editable.** The lane of a MIDI track is a piano roll. A
    docked editor (`static/js/poc/midi-editor.js`, double-click the lane or the
    track's menu) moves, stretches, draws, deletes and quantizes notes on the
    song's own beat grid, with velocity and undo; an edit is rendered about a
    second after the last change and only that track is reloaded.
  - **Presets and swap.** The toolbar menu sets which tracks play as audio and
    which as MIDI (audio only, MIDI + vocals, MIDI drums + audio, vocals + MIDI on
    the stems that are mostly bleed, audio doubled by MIDI); the swap button of a
    track plays its MIDI instead of its audio.
- **Pre-mix from the mixer** (toolbar button, `static/js/poc/premix.js`,
  `/api/automix/premix/<extraction_id>`). Redoes the mix of the tracks that
  currently play (mute, solo, a MIDI track standing in for its audio stem) in a
  chosen style, as a new song with independent stems: same cleaning, shaping,
  balance and placement as the auto remix, without the master stage (one plain
  gain to -18 LUFS for every stem). A MIDI track standing in for its silent
  stem with its default sound takes the name of that stem; one whose sound was
  chosen, or that plays next to its audio stem, stays a separate stem named
  after its instrument (`ensemble_de_cordes`), mixed as the stem it plays the
  part of and given its own MIDI track (`role` in the sidecar).
- **A MIDI track goes by the name of its instrument** once its sound was chosen
  (mixer row, popover, editor), instead of the name of the stem it doubles.
- **Quantize the song** (`core/retime/`, MIDI menu of the mixer). Creates a
  "(Recalé)" copy on a regular beat grid at the average tempo of the song: every
  audio stem is time-warped along the same map (WSOLA with shared splice points,
  so the stems stay aligned and the voice follows), the MIDI notes are moved with
  it and pulled onto the chosen grid, and beats, chords, lyrics and structure are
  moved too. "Every beat" puts each beat of the drummer on the grid, "tempo only"
  keeps the feel inside the bar. Measured on a rehearsal: kick hits from 64 ms to
  10 ms median distance to the grid. A source that has no MIDI tracks yet gets
  them first; MIDI tracks created later on a straightened copy are pulled onto
  its grid as well.

### Added — updates say what they bring (2026-12-20)
- **A summary of each update** (`static/update-notes.json`, `static/js/update-notes.js`). The
  updater used to replace files and restart without a word. Each delivery now comes with an
  entry written by hand (title and a few lines, French and English); when the app opens
  after an update, a window lists the entries not read yet, and Settings > Updates keeps the
  latest ones. "Check for updates" shows what it has just installed.
- **No delivery without its summary**: `tools/gen_manifest.py` copies the entries into the
  manifest (`notes`) and refuses to replace a manifest when no entry was added since the
  previous one (`--no-notes` for an update nobody can notice).

### Added — count-in before the voice (ported from the server edition, 2026-12-20)
- **4 3 2 1 before the voice comes back** (`LyricsCountdown` in `static/js/follow-scroll.js`,
  Lyrics tab and full view). After an instrumental passage (6 s or 8 beats without a word,
  intro included), a small translucent badge at the top of the lyrics counts on the four
  beats before the first word, taken from the song's beat grid, so it follows the tempo.

### Added — live chart (ported from the server edition, 2026-12-20)
- **Live chart: the whole song on one A4 page** (`core/live_chart.py`, `core/live_chart_pdf.py`).
  The "PDF" button of the Chords tab now gives it (`chart.pdf?layout=live`, the default); the
  former export stays behind "PDF détaillé" (`layout=full`). One cell per bar, eight per row,
  a coloured band per part (name, bars, ×N), large bold chords, a diagonal for two chords in a
  bar, never a second page. The detection is cleaned for the stand: one chord per bar,
  passing and pedal chords dropped, anticipations written on the next bar, repeats made to
  agree, flats spelled from the key, a `?` on a doubtful bar. Parts come from the repetition
  of the chords; a verse that returns with one or two different bars keeps its name with
  those bars in yellow; a short closing loop is written once with "tourner N fois".
  Tuned on one song so far: other songs get a first draft.
- **Stem activity** (`core/stem_activity.py`): per beat, how loud each stem is against its
  own loud passages, measured once and cached next to the stems (`analysis/activity.json`).
  It tells where the song is sung and where an instrument takes a solo; the live chart
  names its parts with it and, on a fine-stem extraction, names the soloing instrument.
- **Chords under a solo are read without the soloist** (`_reread_solos` in
  `core/chord_refiner.py`): the chord model otherwise follows the soloist's notes. Songs
  analysed earlier need "Réanalyser" to get it.

### Fixed
- **Lyrics (and chord grids) stopped following the song** after a manual scroll, after a visit
  to another tab, or when leaving the full view (`FollowScroll`, `static/js/follow-scroll.js`;
  ported from the server edition, 2026-12-20). The follow was paused by ANY scroll event the
  helper had not caused, including the ones the browser fires when a tab is shown again or a
  view resized, and stayed off until "Now" was pressed. A pause now needs a gesture (wheel,
  touch, scrollbar, key); the follow comes back 5 s after the last one and at once when the
  view is shown again. "Now" still resumes immediately.
- **Chords named from the bass** (`core/chord_refiner.py`: `bass_track`, `name_over_bass`;
  ported from the server edition, 2026-12-20). The chord model hears the notes but not which
  one is at the bottom: on a D#m held over a bass walking down D#, C#, C, B (Portishead,
  *Glory Box*) it answered D#m, **F#**, D#m6, B, with changes a beat late. The bass stem is
  now read (YIN, one note per beat, kept when held for about a bar) and each chord named from
  the note under it: `D#m/C#` when only the bass moves, `Cm7b5` for a D#m6 on C, `Am7` for a C
  on A, `G/B` for a chord that sits on its third from end to end. Walking lines and root-fifth
  patterns are ignored; a bar-long bass note may move a change onto a stronger beat, never
  off it. Both chord names carry the slash bass and transposition moves it. Songs analysed
  earlier need "Réanalyser" to get it.

- **Slowing a song down no longer degrades after about twenty seconds.** The
  slow-down path played the source at normal speed and asked SoundTouch to
  stretch it, but an audio worklet node receives and emits 128 frames per render
  quantum: the stretched surplus had nowhere to go and piled up inside the node
  (5 s of audio after 20 s at 80 %). Hence the clicks and the drift, a jump of
  the sound on every tempo change, and a silent end of song. The source is now
  read at the tempo ratio in both directions and SoundTouch only restores the
  pitch (`AudioEngine.computeParams`), as acceleration always did.
- **Chords, lyrics and the beat pulse coincide with the music.** Three causes:
  the chord grid was a fixed-tempo grid offset by `beat_offset` seconds, which
  put a chord up to 0.7 beat early on a song whose tempo breathes (cells are
  now the real beats of the beat grid); every display followed the position the
  sources were reading, about 0.13 s ahead of what is heard (SoundTouch node
  delay plus the device's output latency; they now read
  `AudioEngine.heardPos()`, the Stage window included); and bar lines move to
  the beat where the chords change when the detected downbeat is clearly off.
- **The chord carousel shows the next chord at once.** It used to show the
  current chord again until its second or third beat; it now looks for the next
  different chord from the first beat.
- **WebKit browsers (Safari, GNOME Web) no longer miss the audio deadline with
  many stems.** The SoundTouch worklet takes turns computing ("burst
  scheduling", 16 quanta of cushion, 43 ms) instead of every node computing in
  the same quantum; other engines keep the original path.
  `node tests/soundtouch_worklet_test.js` checks the output is unchanged.
  (These four ported from the server edition, 2026-12-20.)
- **Every request could end in a 500 after days of uptime.** The logging
  context swapped the process-wide log record factory on enter and put the
  previous one back on exit; two requests overlapping in two threads restored
  each other's wrapper, one more layer stayed installed each time, and after
  about a thousand layers every log call raised `RecursionError`. The context
  now lives in a context variable read by a single factory installed once.
  (Seen in production on a sister application sharing this module; delivered
  by the updater on 2026-11-23 where one exists.)
- **A reloaded mixer page never loaded its stems.** Loading waited for
  `AudioContext.resume()`, which Chromium leaves pending until the user has
  clicked or typed in the page: after a browser reload, or for the song reopened
  at startup, no stem was ever fetched. Loading no longer waits; the context is
  started by the first gesture.
- **Faint but real stems were dropped from the mixer.** The silent-stem test
  compared each stem with a fixed -40 dB level: on a dull recording the cymbals
  stem, which held nearly all the treble at -46 dBFS, was judged empty. Stems
  left out by that test now get a second opinion relative to the song
  (`_rescue_quiet_stems`): they come back when their level is within 30 dB of
  the song, or when they carry at least a quarter of one octave band.
- **Mix-down export left out the fine stems.** `core/poc/export_mix.py` only
  mixed the six classic stem names, so kick, snare, organ... of a 17-stem song
  were silently missing from exports. Every stem of the song is mixed now.

### Added — backported from the server edition

- **Lyrics from LRCLIB aligned on Whisper**, replacing Musixmatch, whose
  unofficial API stopped serving anonymous clients around April 2026. LRCLIB is
  free and needs no account; faster-whisper supplies word timings and the LRCLIB
  words are placed on them. Below a 30% match rate the alignment is rejected and
  the record's own line timing (or Whisper alone) is used.
- **Language detected on voiced parts only** (VAD, three 30 s windows) instead of
  Whisper's first 30 seconds — the reason French songs with an instrumental intro
  came out transcribed as English. Whisper's credit hallucinations over
  instrumentals are dropped.
- **Mixer scrub** — drag the timeline ruler to move the playhead and hear short
  slices as you go.
- **Loop controls** — draggable edge handles, fields accepting a timecode
  (`1:23.45`) or a bar (`b17`), and a clear button. Defining a loop is now
  Shift+drag on both the ruler and the lanes, so a plain drag no longer creates
  one by accident.
- **Shared snap-to-beat toggle** for loop bounds and the Start/Stop markers, with
  Alt still overriding it for a single drag.
- **Stage-prompter lyrics popup** — real font scaling up to 3x (the text reflows
  instead of overflowing), size remembered between sessions, active line parked
  mid-screen, per-line timecodes hidden.
- **Explicit re-extraction** — a button next to Open Mixer re-runs a song with
  another model and replaces the stems.
- **`POST /api/extractions/<id>/analyze-structure`** to run MSAF on one song.
- **Mixer artifacts are pre-built after an extraction**, so the first mixer open
  is a cache hit instead of a wait.

### Fixed

- **Analysis data could be wiped**: the analysis writer overwrote every column,
  so a caller passing None for chords, structure or lyrics erased them, and
  omitting beat_offset/music_start_time reset Skip Intro and the beat offset.
  Every column is now written with COALESCE, so NULL preserves what is stored.
- **Playback died until the page was reloaded**: each stem's gain and pan nodes
  stayed connected to the master bus on stop, so every seek leaked a full chain.
- **Silence when seeking with a loop armed**: a source started past loopEnd never
  wraps, so the stems ran to the end of their buffers while the playhead kept
  looping.
- **Structure detection was dead code**: msaf 0.1.80 imports `scipy.inf` and
  `scipy.signal.gaussian`, both removed in SciPy 1.12/1.13, so it failed to
  import and `structure_data` stayed NULL for every song. Sections are now
  labelled A, B, C… by similarity cluster.
- **Downbeat detection crashed on numpy ≥ 1.24**: madmom's compiled `hmm.pyx`
  reads `np.int` at runtime, which `patch_madmom.py` cannot reach.
- **The stems ZIP 404'd** for any song not extracted in the current process —
  i.e. everything after a restart. Resolution is now database-first.
- **Tempo leaked between songs**: a session state saved before the tempo module
  had loaded stretched the next song to 120 BPM.
- **One manual scroll stuck the mixer in Manual mode**: the transient value was
  saved instead of the mode chosen with the toolbar button.
- Waveform peaks are built at the file's own sample rate and vectorized
  (2.3 s → 0.34 s for a 3-minute stem).

### Removed

- **De-bleed** (Demucs speaker-bleed removal on recordings) — it never worked,
  and the server edition dropped it.
- `musixmatch_client.py`, `syncedlyrics_client.py`, the dead `lyrics_aligner.py`
  and `vocal_onset_detector.py`, and the `syncedlyrics` dependency.

---

## [Desktop Friend 1.0.1] - 2026-07-05

### Added
- **A/B loop** - Drag-select a region on any track's waveform (spans all tracks); seamless native Web Audio looping, Loop button in the transport bar
- **Metronome instrument selector** - Real CC0 samples (congas, clave, cross-stick, cowbell, woodblock, shaker) in addition to the synthetic click/beep
- **YouTube cookies upload UI** - Settings panel to upload a cookies.txt (fixes bot-detection/age-gated downloads)
- **Bundled Deno JS runtime** - Ships in the backend (auto-downloaded as fallback); yt-dlp needs it to solve YouTube challenges, end-user PCs no longer need Node.js

### Fixed
- **Launcher: real CPU/GPU backend selection** - nvidia-smi result was ignored; CPU machines now get the 595 MB CPU archive instead of the 2.8 GB GPU one
- **Launcher: venv self-repair** - Shipped venvs are not relocatable; the launcher now rewrites pyvenv.cfg against a portable CPython downloaded on demand (fixes exit code 103 on every non-build machine)
- **Downloads failed with "Requested format is not available"** on machines without Node.js - bundled Deno + dropped the obsolete ios+web player_client pin (which limited every machine to a single 360p format; now full format list, opus audio, up to 2160p)
- **Mixer stuck loading on CPU installs** - the CPU archive shipped madmom 0.16.1 (incompatible with numpy 1.26, beat analysis crashed); now ships the VS-built 0.17.dev0
- **Count-in played only 2 clicks** regardless of the 2/4/8 setting
- **Chord tab lyrics placement** - word-level alignment on the beat grid (was chaotic under chords)
- **Startup timeout on slow machines** - yt-dlp update check moved off the critical path (37s → 4s to port bind), launcher budget raised 120s → 300s for cold first boots

---

## [2.2.0] - 2026-01-25

### Added
- **Deno JavaScript runtime** - Integration for YouTube challenge solving (replaces aiotube dependency)
- **yt-dlp automatic updates** - Nightly update check at startup ensures latest YouTube compatibility
- **Cookie.txt browser export** - Admin system for YouTube authentication via browser cookies
- **LRCLIB synchronized lyrics** - Primary lyrics source with faster-whisper fallback for alignment
- **PWA support** - Installable mobile app with offline mode and audio caching
- **Mobile Settings tab** - Cache management and offline audio controls
- **Mobile admin menu** - Full admin access on mobile devices
- **YouTube search toggle** - Admin interface toggle for YouTube search functionality
- **Desktop Settings/Admin separation** - Cleaner UI with distinct settings and admin panels

### Changed
- **Admin panel reorganization** - Now organized into 4 tabs: Users, Logs, Settings, Cleanup
- **YouTube download backend** - Replaced aiotube dependency with pure yt-dlp + Deno runtime

---

## [2.1.2] - 2026-01-13

### Fixed
- **Admin cleanup session sync** - Downloads deleted via admin cleanup now immediately disappear from all active user sessions without requiring logout/login
- **Bulk delete session sync** - Bulk delete operations now also clear downloads from active user sessions
- **Mixer stems loading after extraction** - Fixed race condition where stems wouldn't load on first click after extraction completion
  - Database persistence now happens BEFORE socket events are emitted
  - Mixer route now properly parses `stems_paths` JSON from database into `output_paths`

### Added
- `remove_download_by_video_id()` method to DownloadManager for clearing specific downloads from session
- `clear_download_from_all_sessions()` method to UserSessionManager for admin cleanup operations
- Debug logging for cleanup operations to track session clearing

---

## [2.1.1] - 2026-01-11

### Added
- **GridView2 chord transposition** - Chords now update in real-time when pitch changes via `updateGridView2Chords()` method
- **Fullscreen Lyrics chord transposition** - Chords update when pitch changes via `updateFullscreenLyricsChords()` method

### Fixed
- **GridView2 Play button** - Fixed play button not working in Grid View popup by moving `initGridView2Controls()` to main initialization
- **Duplicate event listeners** - Added guards to prevent multiple event listener registration in GridView2 popup

### Changed
- **Tempo/Pitch popup style** - Converted from full-screen overlay to floating popup at bottom of screen
- **Popup backdrop** - Reduced opacity from 80% to 30% for better content visibility while adjusting tempo/pitch

---

## [2.1.0] - 2025-12-31

### Added
- **Songbook chord display** - Chords displayed above lyrics in karaoke view (desktop)
- **Pitch shift event listener** - Lyrics popup now updates chord transpositions when pitch changes
- **setPitchShift() method** - Direct semitone control (-12 to +12) for full octave range

### Fixed
- **Grid View scroll interruption** - Changed from smooth to auto scroll behavior to prevent jitter
- **Pitch slider range** - Extended from ±6 to ±12 semitones for full octave transposition
- **Pitch slider snap-back** - Fixed slider resetting to center when exceeding ±6
- **Pitch value display** - Now updates correctly when moving popup sliders
- **Lyrics popup text size** - Size slider now works using CSS transform scale
- **Lyrics popup scroll focus** - Fixed lyrics scrolling out of view in popup mode
- **Nested scroll containers** - Removed conflicting overflow-y on popup karaoke-lyrics

### Changed
- **Popup sizes increased** - Both Lyrics Focus and Grid View popups now use 98vw × 98vh
- **Lyrics popup element refresh** - Now dynamically finds lyrics element when opening popup

---

## [2.0.0] - 2025-12-28

### Added
- **BTC Transformer chord detection** (170 chord vocabulary) - Most accurate backend
- **3 chord detection backends** with automatic fallback (BTC → madmom → hybrid)
- **Complete documentation overhaul** - Reorganized into user/admin/developer/feature guides
- **French comment translation** - All ~600 French comments translated to English
- **CONTRIBUTING.md** - Comprehensive contribution guidelines
- **CHANGELOG.md** - Project history tracking

### Changed
- **Documentation structure** - Reorganized into logical categories (user-guides/, admin-guides/, developer-guides/, feature-guides/)
- **README.md** - Modernized with badges, concise quick start, correct port (5011)
- **ARCHITECTURE.md** - Updated endpoint count (69), added BTC chord detector, removed stale notes

### Fixed
- **Port references** - Corrected from 5012 to 5011 throughout documentation
- **Endpoint count** - Updated from 78 to accurate 69 endpoints

### Documentation
- Created new documentation structure with 7 categories
- Archived 12+ outdated mobile documentation files
- Updated all internal cross-references
- Added feature-specific guides for BTC, GPU setup, mobile architecture

---

## [1.2.0] - 2025-11-24

### Added
- **Automated GPU setup** - `os.execv()` in app.py for cuDNN configuration
- **Dependency conflict resolution** - Individual package installation
- **madmom auto-patching** - Numpy compatibility automatic
- Professional chord detection with madmom CRF
- Music structure analysis via MSAF
- Lyrics/karaoke system with faster-whisper
- Chord transposition in mixer
- Structure timeline visualization
- File upload system
- Silent stem detection
- Admin interface integration
- Global library system

### Changed
- Documentation consolidation - README.md comprehensive, CLAUDE.md technical-only
- Codebase cleanup - 16 obsolete files removed

### Fixed
- GPU library path configuration
- Dependency installation conflicts
- madmom numpy compatibility issues

---

## [1.1.0] - 2025-10-15

### Added
- **Mobile-optimized interface** (`/mobile` route)
  - iOS audio unlock mechanism
  - Touch-optimized controls
  - 9 mobile-specific JavaScript modules
  - Responsive timeline and chord display
  - SVG chord diagrams with guitar-chords-db-json
- **Pitch/tempo control** - SoundTouch integration
  - Independent pitch shifting (-12 to +12 semitones)
  - Tempo control (0.5x to 2.0x)
  - Hybrid SoundTouch/playbackRate engine
- **Real-time chord display** - Synchronized with playback
- **Karaoke lyrics display** - Word-level highlighting
- **Structure timeline** - Visual song section markers

### Changed
- Frontend architecture - Modular JavaScript design (11 mixer modules)
- Audio processing - Web Audio API with AudioWorklet
- State persistence - LocalStorage for mixer settings

### Fixed
- iOS audio playback restrictions
- Android touch responsiveness
- Mobile waveform rendering
- Cross-platform audio synchronization

---

## [1.0.0] - 2025-09-01

### Added
- **Core Features**
  - Audio source retrieval (yt-dlp)
  - AI stem separation with Demucs (4-stem and 6-stem models)
  - GPU acceleration support (CUDA 11.x-13.x)
  - Multi-user authentication system
  - Global file deduplication
  - Interactive web-based mixer
- **Audio Analysis**
  - BPM detection (custom autocorrelation algorithm)
  - Musical key detection
  - madmom chord recognition (24 chord types)
  - MSAF structure analysis
- **Database**
  - SQLite with 3-table design
  - Global downloads tracking
  - User access management
  - Download/extraction metadata
- **Admin Features**
  - User management interface
  - Storage statistics
  - Download cleanup tools
  - System configuration
- **API**
  - 69 REST endpoints
  - WebSocket real-time updates
  - File upload/download
  - Extraction management

### Technical Stack
- **Backend**: Flask 3.x, SocketIO, PyTorch 2.x, Demucs 4.x
- **Frontend**: Vanilla JavaScript ES6+, Web Audio API, SoundTouchJS
- **Audio**: madmom, librosa, scipy, faster-whisper, MSAF
- **Database**: SQLite3
- **Dependencies**: ~120 packages (18 essential)

---

## Version History

- **[2.2.0]** - January 2026 - PWA support, LRCLIB lyrics, Deno/yt-dlp migration, admin panel redesign
- **[2.0.0]** - December 2025 - Documentation overhaul, BTC chord detector, French translation
- **[1.2.0]** - November 2025 - GPU automation, dependency fixes, feature additions
- **[1.1.0]** - October 2025 - Mobile interface, pitch/tempo control, karaoke
- **[1.0.0]** - September 2025 - Initial release with core features

---

## Upgrade Notes

### 2.0.0 → Current
- Documentation paths updated - Update any hardcoded references to docs
- No breaking changes to code or database

### 1.2.0 → 2.0.0
- No database migrations required
- GPU setup now fully automatic
- All French comments translated (for contributors)

### 1.1.0 → 1.2.0
- Recommended: Clear browser cache for updated mixer interface
- Optional: Re-run `setup_dependencies.py` for GPU improvements

### 1.0.0 → 1.1.0
- **CRITICAL**: HTTPS now required for pitch/tempo features
- Database schema unchanged (backward compatible)
- New dependencies installed via `setup_dependencies.py`

---

## Deprecation Notices

### Removed in 2.0.0
- Old scattered mobile documentation (archived in `docs/archive/`)
- SESSION_NOTES*.md files (archived)
- Obsolete migration guides (archived)

### Removed in 1.2.0
- 16 obsolete development files
- Redundant setup scripts
- Old dependency management approach

---

## Contributors

Special thanks to all contributors who have helped improve StemTube!

**Major Contributors:**
- Core development and architecture
- GPU acceleration implementation
- Mobile interface development
- Documentation overhaul
- French translation efforts

---

## Links

- **Repository**: https://github.com/Benasterisk/StemTube_R2
- **Documentation**: [docs/](docs/)
- **Issues**: https://github.com/Benasterisk/StemTube_R2/issues
- **Contributing**: [CONTRIBUTING.md](CONTRIBUTING.md)

---

**Last Updated**: January 25, 2026
