# Changelog

All notable changes to StemTube will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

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
