# Game Design Document - Compile Errors: The Bit Loom (Book 19)

Status: M0 complete; M1 complete; M2 complete (three capture tiers, 1024 RGB icon and web copy, 14 hash-unique store frames, 12 gallery JPEGs, three static English ASCII pages, facts table, metadata draft, iOS export preset, CI workflow, shared quality gate fails=0 warns=0). M3 not started: no GitHub repository, Pages deployment, review recording, archive, App Store Connect record or submission exists for this book. Date: 2027-01-01. Engine target: Godot 4.8 / Xcode 27 iOS 27 SDK, iPhone and iPad portrait, iOS 16.0+.

## 1. Identity

- Series: Compile Errors: Volume II, Book 19.
- App name: `Compile Errors: The Bit Loom` (28 characters, App Store limit 30).
- Subtitle: `Binary Parity Logic Puzzle` (26 characters).
- Bundle ID: `com.lixing.compileerrorsbitloom`.
- SKU: `bitloom-ios-001`.
- Price plan: USD 2.99 premium buyout. No ads, no in-app purchases, no accounts, no subscriptions.
- Category plan: Games / Puzzle / Board (GAMES, GAMES_PUZZLE, GAMES_BOARD).
- Age rating plan: 4+.
- Languages: English only across UI, comments, metadata and pages. ASCII only in code, data, docs and pages.
- Privacy and connectivity: fully offline, no analytics, no third-party SDK; Data Not Collected.
- Supply plan: all App Store territories except mainland China (174 of 175).
- Installment theme: Kestrel Looms pattern room before the mill bell, where the warp and weft are set as two-state threads on a punched-card loom. Plum-aubergine ink, raw-silk cream, reed gold, woad blue and madder red; deliberately unlike Book 18's harbor ink/brass/coral, Book 17's oxblood/parchment bindery and Book 16's sage timber yard.
- Original fiction: Kestrel Looms, its pattern room, the warp and weft threads and all eight press notes are invented for this game and refer to no real mill, institution, person, event or document.

## 2. Puzzle family choice

Books 01 through 18 used: seven-segment stroke toggles, date zero padding, odd-coin search, token repair, wheel ciphers, dish diffusion, mirror light paths, skyscrapers, tents and trees, Shikaku, missing-zero subset sums, row-rotation column sums, Futoshiki, Akari, Star Battle, Slant/Gokigen Naname, Dominosa and Hashiwokakero (plus the spin-off number-grid and path titles already in the catalogue).

Book 19 needed a fresh family outside stroke cycling, shading/partition, light-path, Latin-square, star placement, diagonal-line groups, domino tiling, arithmetic grids and island bridge networks. Chosen family: **Binairo (Takuzu)**, the binary parity puzzle. Every row and column holds the same number of 0 and 1 tokens, no line contains three equal tokens in a row, and fixed givens leave exactly one completion. Both symbols stay visible as printed numerals, so this is parity and run-length logic rather than shading, and it has no regions or permutation rows like a Latin square.

Rejected alternatives:
- Ripple Effect (Hakyuu): irregular room permutations overlap Latin-square and room-fill books, and the distance ripple is hard to read at thumbnail size without a second annotation layer.
- Battleship fleet placement: hidden ship inventories require rotate/mark modes and long narrow multi-cell targets that cannot guarantee 44 logical pixel single taps on a phone.
- Minesweeper deduction: separate reveal and flag modes plus hidden safe cells muddy the first-tap contract and drift toward a generic board-game listing rather than a pure logic puzzle.
- Masyu: still rejected for thin loop gestures and path overlap with Slant.
- Nurikabe, Hitori, Kakuro, KenKen and Galaxies: still rejected for shading, arithmetic or region overlap.

Why Binairo fits: every cell is a large square target. At the 360 reference width the maximum 8-column board is 352 logical pixels wide, 44 logical pixels per cell with 4-pixel side margins, so every tap target meets the 44-pixel floor without scrolling. The whole interaction is one tap on a blank cell to cycle two printed tokens. Rows of open rings and solid bobbins crossed by matching columns give a woven two-state silhouette unlike any earlier book's grid, tile, beam or island network.

## 3. Rules and formal model

Let a puzzle be `(R, C, g, s)` where `R` and `C` are even, `g: cells -> {-1, 0, 1}` is the visible given (`-1` blank), and `s: cells -> {0, 1}` is the stored unique solution. Every row of length `C` holds `C/2` zeros and `C/2` ones; every column of length `R` holds `R/2` zeros and `R/2` ones; no three consecutive cells in any row or column hold the same symbol. Every given equals the solution and is fixed.

1. A state is a vector `v: cells -> {-1, 0, 1}` initialized to `g`, plus tap count, budget lock and history.
2. A board is legal when it is full and satisfies the row balance, column balance and no-three rules. Every stored puzzle has exactly one legal solution, so any solved board equals `s`.
3. Interaction: tapping a blank cell cycles `-1 -> 0 -> 1 -> -1`. Each cycle step, including clearing back to blank, costs one tap. Tapping a given cell is refused at no cost with `GIVEN THREAD. TAP A BLANK CELL.` Out-of-range taps are ignored at no cost.
4. Clean tap cost of a blank cell is 1 if its solution is 0 (one tap `-1 -> 0`) and 2 if its solution is 1 (two taps `-1 -> 0 -> 1`). Thus `par = sum over blanks of (1 if s == 0 else 2)` is the exact clean tap count, and `budget = par + 10`.
5. A tap that would make `taps + 1 > budget` is refused, sets `locked = true` and leaves the board unchanged with status `TAPS SPENT. UNDO A TAP OR RESTART.` Reaching the budget exactly is allowed and not yet locked. While locked, all cell taps are refused. Undo always clears the lock; Restart also clears it.
6. Live conflict checks run on the current values, ignoring blanks:
   - `triple_violation`: scanning rows top to bottom left to right for a window of three equal filled symbols, first returns `THREE ZEROS IN ROW r.` or `THREE ONES IN ROW r.`; then columns left to right top to bottom return `THREE ZEROS IN COLUMN c.` or `THREE ONES IN COLUMN c.`
   - `count_violation`: then rows top to bottom return `ROW r HAS TOO MANY ZEROS.` or `ROW r HAS TOO MANY ONES.` when a symbol count exceeds half the row; then columns left to right return `COLUMN c HAS TOO MANY ZEROS.` or `COLUMN c HAS TOO MANY ONES.` when a symbol count exceeds half the column.
7. Status priority: solved `WEAVE COMPLETE.`; locked `TAPS SPENT. UNDO A TAP OR RESTART.`; first triple violation; first count violation; last event message; otherwise `TAP A BLANK CELL TO CYCLE 0 AND 1.` Event messages are `ROW r COL c SET TO 0.`, `ROW r COL c SET TO 1.`, `ROW r COL c CLEARED.`, `ROW r COL c UNDONE.`, given tap, empty undo `NOTHING TO UNDO.` and restart `FRAME RESET. START AGAIN.` with 1-based row and column.
8. A puzzle is solved when every cell is filled, no triple violation remains and no count overflow remains. On a full board without overflow every row and column automatically has exactly half of each symbol.
9. Ratings on a solved board: `TRUE WEAVE` at `taps <= par`; `STEADY WEAVE` at `par < taps <= par + 6`; `STRAINED WEAVE` at `par + 6 < taps <= budget`; `SNAGGED WEAVE` above budget (defensive branch only). Solved outranks a lock flag in status.
10. Hint is free and never changes state, taps or history. Precedence: solved returns `WEAVE COMPLETE.`; first non-blank cell in row-major order whose value differs from the solution returns `ROW r COL c: CLEAR THE TILE.`; otherwise the first blank cell in row-major order returns `ROW r COL c: SET v.` naming its solution symbol directly.
11. Undo restores the most recent value-changing tap's exact previous value and prior tap count, clears any budget lock and reports `ROW r COL c UNDONE.` Empty undo is refused with `NOTHING TO UNDO.` Restart restores all givens, zero taps, unlocked state, empty history and `FRAME RESET. START AGAIN.`

## 4. Content structure

- Campaign: 90 patterns across 6 chapters of 15 patterns. Chapter titles: First Warp, Double Heddle, Twill Turning, Crossed Weft, Tight Selvage, The Final Bolt.
- Tier ladder:
  - Patterns 1-15: 6x6 boards, 15 patterns, clues 8-11, par 36-42, budget 46-52, difficulty nodes 1-6.
  - Patterns 16-45: 6x8 boards, 30 patterns, clues 9-14, par 47-61, budget 57-71, difficulty nodes 1-8.
  - Patterns 46-90: 8x8 boards, 45 patterns, clues 12-18, par 68-81, budget 78-91, difficulty nodes 1-17.
- Within each tier, campaign patterns are ordered by exact-solver search-node count ascending, with the full givens vector as deterministic tie-break. `difficulty_nodes` is a solver search-node proxy only, not a human difficulty claim.
- Daily: 366 deterministic patterns from 2027-01-01 through 2028-01-01 inclusive. Tier cycles by day: day 1 is 6x6, day 2 is 6x8, day 3 is 8x8, repeating, yielding 122 patterns per tier. Each tier's 122 patterns are sorted by `difficulty_nodes` ascending before interleaving, so each recurring tier grows through the year.
- Press notes: 8 unlockable notes at patterns 1, 12, 26, 40, 54, 68, 80 and 90, forming a dawn-shift story at Kestrel Looms: Press Note I The First Warp, II Two Threads Rule, III Half and Half, IV Crossed Columns, V The Selvage Test, VI The Reed Room, VII One True Pattern, VIII The Bit Loom.
- Save file planned for M1: local only `user://bit_loom_save.json`; completed patterns, best taps and ratings, daily dates completed, opened notes, sound preference, tutorial-seen flag and last selected pattern. No network and no account.

## 5. Data schema

`data/levels.json` top-level keys:
- `meta`: title, series, book 19, campaign_count 90, daily_count 366, daily_start `2027-01-01`, daily_end `2028-01-01`, chapter_titles list of 6, tiers list of 3 objects (`rows`, `cols`, `campaign`, `daily`, `daily_tier`), seeds (`campaign` 20270131, `daily` 20270132).
- `chapters`: six objects with `index` 0..5 and `title`.
- `notes`: eight objects with `id` `n01`..`n08`, `slot` 0..7, `unlock_pattern` 1,12,26,40,54,68,80,90, `kicker` `PRESS NOTE I`..`PRESS NOTE VIII`, `title`, `body` ASCII prose.
- `campaign`: 90 objects with `id` `pattern_01`..`pattern_90`, `index` 1..90, `chapter` 0..5, `no` 1..15, `name` `Pattern 01`..`Pattern 90`, optional `note` id on the eight unlock patterns, `rows`, `cols`, `givens` flat row-major list of -1/0/1, `solution` flat row-major list of 0/1, `clues`, `blanks`, `par`, `budget`, `difficulty_nodes`.
- `daily`: 366 objects with `id` `daily_YYYY-MM-DD`, `date`, `day` 1..366, `tier` 1..3, `rows`, `cols`, `givens`, `solution`, `clues`, `blanks`, `par`, `budget`, `difficulty_nodes`.

Cell index is `r * cols + c`. A puzzle's global key is `(rows, cols, givens)`. Every campaign and daily key is unique across all 456 records. The givens in every puzzle have at least one clue and at least one blank.

## 6. UI, readability and audio direction (planned for M1)

- Portrait layout 360x640 reference, expanding on taller phones and iPad. At 360 width the maximum 8-column board is 352 logical pixels wide with 4-pixel side margins: 44 logical pixels per cell, meeting the 44-pixel hit floor without scrolling. Smaller 6-column boards use the same or larger cells. All buttons must be at least 44x44 and pairwise non-overlapping. The board is centered and never scroll-clipped.
- Palette: plum-aubergine ink background `#231b2b`, deep loom panel `#342840`, raw-silk card `#f1e6d0`, reed gold `#d7a246`, woad blue `#4f78a8`, madder red `#c75b4a`, chalk thread `#d8cfc4`. Givens sit on raw-silk tiles with dark glossy numerals and a small reed-gold pin at the upper-left corner. Blank cells are recessed plum wells with a faint cross-thread dot. A player 0 is an open woad-blue ring with the printed numeral 0; a player 1 is a solid madder-red bobbin with the printed numeral 1. Shape plus printed glyph plus color means the two symbols stay distinct without color. A wrong tile gets a reed-gold perimeter mark only when a conflict or hint calls it out, never hiding the glyph.
- HUD: `CHAPTER I / PATTERN 01 / 90` or `DAILY WEAVE / 01 JAN 2027`; inside the card `TAPS 00  PAR 40  BUDGET 50`, and the message line for hints, triple warnings (`THREE ZEROS IN ROW 2.`), overflow warnings (`ROW 2 HAS TOO MANY ONES.`), budget lock and solved rating. Solved overlay shows rating, taps and par with NEXT / AGAIN / INDEX (DONE / AGAIN for daily).
- Planned 14 screens: title, first-run coach card with a tiny 4x4 worked example, pattern 1 fresh, a mid-game board with a triple conflict highlighted, solved overlay, first 6x8 pattern, first 8x8 pattern, final pattern 90, pattern index with six chapter tabs, press notes page 1, note detail, how-to-play manual, daily weave and settings. Capture at 360x640, 360x780 and 480x640 for 42 review captures.
- Audio: synthesized runtime tones only; soft reed tick for a 0, lower wooden clack for a 1, muted snag for clearing or refused given, warm two-note chime for solved; sound toggle in Settings.

## 7. Retrospective readback before M0

Book 18 (`Compile Errors: The Tide Chain`) is WAITING_FOR_REVIEW at App Store Connect; its pre-launch retrospective is `docs/GDD.md` section 10 in `lm203688/tidechain` and skill postmortem `references/postmortems/tidechain.md`. Book 17 (`Compile Errors: Domino Ledger`) pre-launch retrospective was also read (`references/postmortems/dominoledger.md`). Carried-forward gates applied here:
- Fresh puzzle family outside Books 01-18, rejected alternatives, original setting and distinct silhouette documented before coding.
- Single-source deterministic generator plus independent verifier; in-house uniqueness solver cross-checked against naive brute force on tiny boards.
- At least 30,000 rule assertions with 0 failures; every cell and button at least 44 logical pixels at three viewports, including the 8-column board; first meaningful move is a single tap on any blank cell; first-run coach explains the two rules in one glance.
- 14 captures x 3 tiers inspected; 14 hash-unique store frames (8 iPhone 6.9-inch + 6 iPad 13-inch), first frame live gameplay with HUD; regenerate all downstream assets after any re-shoot.
- All CI-invoked tools live inside app from commit 1; project.godot must set `application/config/icon="res://assets/icon.png"` and `rendering/textures/vram_compression/import_etc2_astc=true` before the first archive. The base project.godot for Book 19 already sets `import_etc2_astc=true` and Godot 4.8 features; icon is an M1/M2 deliverable.
- Review recording via review-lab with blackdetect trim, recorded dimensions/duration/fps/frame count/bytes/MD5 and inspected contact sheet; check the driver log semantically because Book 18's first recording solved zero puzzles; final notes 3,500-3,999 ASCII chars with all seven Guideline 2.1 answers, no pending text, demoAccountRequired false.
- While WAITING_FOR_REVIEW freeze binary and ASC metadata; calibrate any market or retention claim only with real App Store Connect data after launch.

## 8. M0 verification record

- Generator: `tools/gen_levels.py`, pure standard library, deterministic seeds `20270131` (campaign) and `20270132` (daily). For each candidate it generates a complete legal solved board by randomized backtracking over valid row patterns, derives givens, then tries removing cells in shuffled order, keeping a removal only while an in-house propagation plus MRV solver still counts exactly one completion. Final givens are re-counted; the stored solution is the planted legal grid.
- Generator output: 456 trials produced 456 accepted puzzles, no candidate was discarded and no global key collided; elapsed 30.68 s; `data/levels.json` is 190,418 bytes ASCII. Tier splits: campaign 15 6x6 + 30 6x8 + 45 8x8; daily 122 6x6 + 122 6x8 + 122 8x8. Campaign par 36-81, clues 8-18, difficulty nodes 1-17. Daily par 35-80, clues 6-19, difficulty nodes 1-30. Ranges are solver search nodes and only order puzzles deterministically within each tier.
- Independent verifier: `tools/verify_levels.py` does not import the generator. It rebuilds valid row patterns, independently validates every stored solution's row and column balance and no-three rule, checks givens consistency with the solution, clue and blank counts, the par formula and budget, then counts completions with a separate row-pattern DFS capped at two. Before the full audit, `SELFTEST OK: independent row-pattern solver matches naive brute force on 40 tiny boards` cross-checks it against 2^blanks enumeration on 4x4 boards. Final output: `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique (1.92s)`.
- Pure Godot engine: `scripts/engine.gd` implements givens, blank to 0 to 1 to blank cycling, one-tap cost per cycle step, free given and invalid taps, exact clean par, budget lock and unlock, triple and count violation scans, status priority, solved test, rating tiers, actionable hint precedence, exact Undo and Restart.
- Godot rule test: `tests/test_rules.gd` passed `RULE CHECKS: 280500 assertions, 0 failures` and `RULE TEST PASS`. For every one of the 456 puzzles it checks dimensions, cell-level symbols, givens consistency, initial state, first hint and hint freedom, free given tap, out-of-range refusal, empty undo, complete clean solve with real taps only at exact par and TRUE WEAVE, solved status/hint/rating, all rating thresholds including the defensive SNAGGED branch, undo of the final tap and redo, and full Restart. Synthetic tests cover the cycle and event messages, triple violations in rows and columns for zeros and ones, triple priority over overflow, row and column overflow of zeros and ones, undo recovery, budget lock at exactly par+10, unlock by Undo, Relock, Restart reset and hint precedence after a wrong tile.
- Not yet done at M0: playable UI scene, save/load, UI smoke, icon, captures, contact sheets, store frames, web pages, metadata, export preset, CI, GitHub repository, review recording, archive, App Store Connect and submission. No approval or launch is claimed.

## 9. Milestone plan (M1-M3)

### M1 - playable UI, save/load and smoke

- Implement `scenes/Main.tscn`, `scripts/main.gd`, `scripts/capture_shots.gd`, `tests/smoke_ui.gd`, bundled fonts, save/load, title, first-run coach (two rule lines plus tiny 4x4 example), campaign play with 44-pixel cells, tap cycling, live conflict highlights, undo, restart, hint, budget lock, rating overlay, six-chapter pattern index, daily weave, eight press notes, manual and settings with armed erase and sound toggle.
- UI smoke must drive real pointer taps through every campaign pattern at par (stored-solution tap walk, one tap per zero and two per one) and cover daily today, end-date and out-of-range fallback; `UI CHECKS` 0 failures.
- Run shared `godot_quality_gate.py`; fix any FAIL before M2. Q2 must show every cell tap target at least 44 logical pixels at 360x640, 360x780 and 480x640.

### M2 - release assets and pages

- Deterministic 14-screen captures at 360x640, 360x780 and 480x640; inspect three contact sheets by eye and re-shoot if any semantic state is wrong.
- 8 iPhone 6.9-inch (1320x2868) + 6 iPad 13-inch (2064x2752) hash-unique store frames, first frame live gameplay with HUD; opaque 1024x1024 RGB icon and web copy; 12 gallery JPEGs; three static English ASCII pages index/privacy/support with no script or external URL; web facts from source data; metadata draft with 3,500-3,999 ASCII review notes; export preset bundle `com.lixing.compileerrorsbitloom`, minimum iOS 16.0; CI workflow containing every invoked tool; `check_pages.py` PASS; shared quality gate fails=0 warns=0.

### M3 - release pipeline and submission

- Public repo `lm203688/bitloom`, Pages live with index/privacy/support HTTP 200, remote CI success and artifact verified.
- Review-lab x11-demo driver covering coach, 0 and 1 placement, triple conflict, overflow conflict, undo, hint, clean par solves across tiers, index, notes, manual, daily and settings; blackdetect trim, record dimension/duration/fps/frame count/bytes/MD5, inspect contact sheet, upload attachment COMPLETE.
- Review notes 3,500-3,999 ASCII chars with all seven Guideline 2.1 answers, `9. Review recording` section included, no pending text, demoAccountRequired false.
- Archive workflow pinned `xcode-27` with Xcode>=27 / iOS 27 SDK guard and Godot 4.8; preflight assert `project.godot` has `application/config/icon` pointing to an existing 1024x1024 icon and `import_etc2_astc=true`; archive-export-verify-upload succeeds; Build 1 VALID, minOs 16.0, usesNonExemptEncryption false; bind to version 1.0.
- ASC record with price USD 2.99, GAMES/GAMES_PUZZLE/GAMES_BOARD, 4+, copyright 2026 Xing Li, 14/14 screenshots COMPLETE, Data Not Collected published, 174/175 territories on with only CHN off; submit via reviewSubmissions; read back submission, appStoreState and appVersionState WAITING_FOR_REVIEW; freeze in-review binary and metadata.

### Release aftermath

- On READY_FOR_SALE: notify the user with the App Store share link, back up source, 42 captures, 14 store frames, metadata, pages and releases to the `BitLoom` folder under the existing Windows iOS game backup root as zip plus extracted tree excluding `.git`, `.godot`, build caches and all secrets/tokens/credentials; update the backup manifest and checksum JSON. Calibrate the retrospective only with real App Store Connect data.

## 10. M1 verification record

- UI implementation: `scenes/Main.tscn`, `scripts/main.gd` (about 50 KB, ASCII), bundled Lato Regular/Bold/Black and ShareTechMono fonts under `assets/fonts/` with OFL text, runtime-synthesized tick0/clack1/snag/chime audio, local save `user://bit_loom_save.json`. Screens: title, first-run coach with 4x4 worked example, campaign game, solved overlay, budget-lock overlay, six-chapter pattern index, two-page press notes, note detail, manual, daily weave and settings with sound toggle and armed erase.
- Interaction and readability: one tap cycles a blank well `-1 -> 0 -> 1 -> -1`; given tap is free and shows `GIVEN THREAD. TAP A BLANK CELL.`; all cells are hit targets; conflicts mark every cell in the first-priority triple windows and overflow lines with pale reed-gold edges; hint highlights the first wrong tile or first blank for free; exact budget allows play at the limit and the next tap locks the frame; undo rescues and restart resets. At 360 wide 8-column boards use 44.0 logical pixels per cell; 6-column boards use 54.0; at 480x640 8x8 boards use 51.25.
- UI smoke: `tests/smoke_ui.gd` passed `UI CHECKS: 35918 assertions, 0 failures`, `UI TEST PASS`. It drives real pointer taps through all 90 campaign patterns at exact par with TRUE WEAVE, reads back the local save after all 90, and covers daily today 2027-01-01, end date 2028-01-01 and out-of-range fallback, tap cycle, given refusal, undo/restart/empty undo, row and column triple warnings, row overflow warning, free hint precedence, exact-budget lock and undo rescue, replay/next, index chapter controls, sealed and opened notes, manual, settings sound toggle and armed erase. Responsive layouts are checked at 360x640, 360x780 and 480x640 for coach, title, index, notes, note detail, settings, manual, patterns 1/16/46/90, solved overlay and failed overlay.
- Rule regression re-run: `RULE CHECKS: 280500 assertions, 0 failures`, `RULE TEST PASS`.
- Capture driver: `scripts/capture_shots.gd` produced 14 hash-unique 360x640 PNGs in `shots/`: 01 title, 02 coach, 03 pattern 1 fresh, 04 pattern 2 mid with `THREE ONES IN ROW 1.` and 4 highlighted cells, 05 pattern 2 solved TRUE WEAVE at 42 taps, 06 pattern 16 first 6x8, 07 pattern 46 first 8x8, 08 pattern 90 final 8x8, 09 pattern index chapter V, 10 press notes page 1, 11 note detail V, 12 manual, 13 daily 01 JAN 2027, 14 settings. All 14 were inspected by eye: layout, HUD, tokens, conflict borders, overlays and text render cleanly at 360x640.
- Shared quality gate: `docs/quality_gate.json` records `SUMMARY fails=0 warns=2`. Q2 PASS (23 literal buttons, 0 below 44, range 46-50), Q3 PASS (no low-contrast text colors), Q4 PASS (shots 14/14 unique), Q5 PASS, Q6 PASS, Q8 PASS, Q10 PASS. Q1 and Q9 are WARN only because tall/wide capture tiers and M2 store frames do not exist yet.
- Not yet done at M1: app icon, tall/wide capture tiers and contact sheets, store frames, gallery JPEGs, static web pages, web facts, metadata draft, export preset, CI workflow, GitHub repository, review recording, archive, App Store Connect record and submission. No launch claim is made. Next milestone: M2.

## 11. M2 verification record

- Regression after adding the icon config: Godot headless boot exit 0; `RULE CHECKS: 280500 assertions, 0 failures` and `RULE TEST PASS`; `UI CHECKS: 35918 assertions, 0 failures` and `UI TEST PASS`.
- Three capture tiers: `shots/` 14 PNG at 360x640, `shots_tall/` 14 PNG at 360x780 and `shots_wide/` 14 PNG at 480x640, each tier 14/14 hash-unique, 42 captures total. Each capture log records Pattern 2 conflict `THREE ONES IN ROW 1.` at 14 taps with 4 flagged cells, Pattern 2 clean solve at 42 taps with TRUE WEAVE, Daily 8 tapped cells and `CAPTURE DONE` for its tag. `docs/contact_sheet.png`, `contact_tall.png` and `contact_wide.png` were inspected by eye.
- Icon: `tools/make_icon.py` writes `assets/icon.png`, 203914 bytes, 1024x1024 RGB opaque, SHA-256 prefix 70f9fc42c0929e9c; `web/icon.png` is byte-identical and both pages reference it as the local favicon. Design: plum-aubergine field, rounded reed-gold loom plate, 4x4 true-weave grid with raw-silk given tiles, woad-blue hollow 0 rings and madder-red solid 1 bobbins, warp/weft threads above and below and a seven-token reed band along the bottom. Inspected by eye.
- Store frames: `tools/make_store_shots.py` writes `store/iphone-01..08.png` at 1320x2868 (8/8 unique) and `store/ipad-01..06.png` at 2064x2752 (6/6 unique). First frame is live gameplay with HUD. Captions were audited against `docs/web_facts.json` and corrected before final render: Pattern 1 shows nine given threads and par 41, Pattern 46 shows par 71. `docs/contact_store_iphone.png` and `docs/contact_store_ipad.png` inspected by eye.
- Web gallery and pages: `web/shots/shot-01..12.jpg` are 12 hash-unique 360x640 JPEGs. `index.html`, `privacy.html` and `support.html` are static English ASCII with no script and no external URL; local fonts and icon resolve against local HTTP. Headless Edge rendered all three pages with HTTP 200 for pages and local assets and a clean desktop layout; temporary preview PNGs were removed after inspection.
- Facts: `tools/make_web_facts.py` derives `docs/web_facts.json` from `data/levels.json`. Checked anchors: Pattern 1 6x6 clues 9 blanks 27 par 41 budget 51 hint `ROW 1 COL 1: SET 1.`; Pattern 16 6x8 clues 12 blanks 36 par 51 budget 61; Pattern 46 8x8 clues 16 blanks 48 par 71 budget 81; Pattern 90 8x8 clues 13 blanks 51 par 76 budget 86; Daily 2027-01-01 6x6 clues 9 blanks 27 par 42 budget 52; Daily 2028-01-01 8x8 clues 15 blanks 49 par 73 budget 83.
- Metadata draft: `docs/APP_STORE_METADATA_DRAFT.md` ASCII true, promotional text 128 chars, keywords 86 chars, description 1966 chars including `No guessing`, review notes 3958 chars within 3500-3999 with all seven Guideline 2.1 answers and a `9. Review recording` section that explicitly states M3 recording is still pending. No App Store Connect write was made.
- Export preset and CI: `project.godot` now sets `application/config/icon="res://assets/icon.png"`; `export_presets.cfg` declares the iOS preset with bundle `com.lixing.compileerrorsbitloom`, team 98KA35Y747, minimum iOS 16.0, device family 0, project-only export and plum launch color; `.github/workflows/ci.yml` runs import, config and icon guards, boot, rule test, UI smoke, three capture tiers, store frames, web shots, contact sheets, facts and `check_pages.py`, then uploads `bitloom-shots`.
- Final local gates: `python tools/check_pages.py` prints `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`. Shared `godot_quality_gate.py` prints Q1, Q2, Q3, Q4, Q5, Q6, Q8, Q9, Q10 all PASS and `SUMMARY fails=0 warns=0`; `docs/quality_gate.json` is updated. Full raw outputs are in `docs/M2_VERIFY.txt`.
- Not yet done at M2: GitHub repository, remote CI run, GitHub Pages deployment, review recording, App Store Connect app record, privacy questionnaire, archive, build upload, version binding, submission and launch. No public URL or approval is claimed. Next milestone: M3.
