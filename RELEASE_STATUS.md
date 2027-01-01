# Release Status - Compile Errors: The Bit Loom

## Current state

- Book 19 of Compile Errors: Volume II.
- Version: 1.0 (M2 local release assets complete; no archive, upload, App Store Connect record or submission yet).
- Bundle ID: com.lixing.compileerrorsbitloom (planned; not yet registered in App Store Connect).
- SKU: bitloom-ios-001.
- App Apple ID: not assigned; no App Store Connect app record exists yet.
- State: M0, M1 and M2 complete locally. M3 repository, Pages deployment, review recording, ASC record, archive, upload and submission are not started. No approval or launch is claimed.
- Platform target: iPhone and iPad, iOS 16.0+, Godot 4.8; planned archive with Xcode 27 / iOS 27 SDK.
- Price: USD 2.99 premium; planned supply 174 of 175 territories with only China mainland off.

## M0 local verification completed

- Generator `tools/gen_levels.py` deterministic seeds 20270131 (campaign) and 20270132 (daily); wrote 90 campaign patterns + 366 daily weaves + 6 chapters + 8 Press Notes.
- Tiers: campaign 6x6 15, 6x8 30, 8x8 45; daily 6x6 122, 6x8 122, 8x8 122. Campaign par range 36-81; daily par range 35-80.
- Independent verifier `tools/verify_levels.py`: `SELFTEST OK: independent row-pattern solver matches naive brute force on 40 tiny boards`; `VERIFY OK: campaign 90/90, daily 366/366, total 456, all unique`.
- Godot rule test `tests/test_rules.gd`: `RULE CHECKS: 280500 assertions, 0 failures`, `RULE TEST PASS`.
- Contract: each row of length C holds C/2 zeros and ones; each column of length R holds R/2 zeros and ones; no three equal tokens in any row or column; blank cycle -1 -> 0 -> 1 -> -1 costs one tap per step; givens fixed and free; par counts one tap per solution 0 and two per solution 1; budget par + 10; TRUE/STEADY/STRAINED/SNAGGED WEAVE ratings.

## M1 local verification completed

- Playable files: `scenes/Main.tscn`, `scripts/main.gd`, `scripts/capture_shots.gd`, `tests/smoke_ui.gd`; bundled fonts in `assets/fonts/`; save file `user://bit_loom_save.json`.
- Screens: title, first-run coach, campaign play, six-chapter pattern index, daily weave, eight Press Notes in two pages, note detail, manual, settings, solved overlay, budget-lock overlay; tap cycling, given refusal, triple and overflow cues, undo, restart, free hint, sound and armed erase included.
- UI smoke `tests/smoke_ui.gd`: `UI CHECKS: 35918 assertions, 0 failures`, `UI TEST PASS`; all 90 campaign patterns solved by real pointer taps at par with TRUE WEAVE; daily today, end date and out-of-range fallback covered; responsive layout checked at 360x640, 360x780 and 480x640.
- Geometry: every tappable cell and button at least 44 logical pixels at 360 reference width; buttons measured 46 to 50 logical pixels; 8-column cells exactly 44.0 logical pixels at 360 wide, 6-column cells 54.0, and 8x8 cells 51.25 at 480x640.
- Captures: 14 PNGs in each of `shots/` (360x640), `shots_tall/` (360x780) and `shots_wide/` (480x640), 42 total; contact sheets `docs/contact_sheet.png`, `docs/contact_tall.png`, `docs/contact_wide.png` inspected with no clipping or overlap.
- Shared quality gate at M1: `SUMMARY fails=0 warns=2`; Q1 and Q9 WARN only because M2 tall/wide captures and store frames did not exist yet.

## M2 local verification completed

- Icon: `tools/make_icon.py` wrote `assets/icon.png`, 1024x1024 opaque RGB, 203,914 bytes; `web/icon.png` is a byte-identical copy (same SHA-256). Web fonts in `web/fonts/` are Lato Regular, Bold and Black, Share Tech Mono and OFL-Lato.txt; no Semibold file is shipped or referenced.
- Store frames: `tools/make_store_shots.py` wrote `store/iphone-01..08.png` (1320x2868) and `store/ipad-01..06.png` (2064x2752), 14 hash-unique frames. Frame 1 on iPhone is live gameplay of Pattern 2 midway with the live tap, par and budget HUD plus the row triple cue; frame 1 on iPad is live gameplay of Pattern 16 midway on a 6x8 frame. Contact sheets `docs/contact_store_iphone.png` and `docs/contact_store_ipad.png` inspected with no clipping or overlap.
- Web: `index.html`, `privacy.html`, `support.html` are static English ASCII pages with no script and no external URL; 12 gallery JPEGs in `web/shots/shot-01..12.jpg` at 360x640; `docs/web_facts.json` generated from `data/levels.json` and checked against source facts (Pattern 1 hint `ROW 1 COL 1: SET 1.`, Pattern 90 hint `ROW 1 COL 1: SET 0.`, opening daily hint `ROW 1 COL 1: SET 0.`, closing daily hint `ROW 1 COL 1: SET 1.`).
- Metadata: `docs/APP_STORE_METADATA_DRAFT.md` with identity, 128-char promotional text, description including "No guessing", 86-char keywords, planned URLs, privacy posture, final 3,958-char Guideline 2.1 review notes with a `9. Review recording` section and screenshot inventory.
- Config: `project.godot` sets `application/config/icon="res://assets/icon.png"` and keeps `import_etc2_astc=true`; `export_presets.cfg` (iOS, bundle `com.lixing.compileerrorsbitloom`, team `98KA35Y747`, minimum iOS 16.0, targeted device family 0, project-only export, launch color matching plum ink); `.github/workflows/ci.yml` (`bitloom-ci`, artifact `bitloom-shots`) invokes every tool it calls and checks icon, fonts, preset and ASCII guards.
- Checks: `python tools/check_pages.py` printed `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`. Shared quality gate printed `SUMMARY fails=0 warns=0`; saved report `docs/quality_gate.json`. All three pages also rendered cleanly in local headless Edge over a temporary free localhost port with 200 for pages and local assets, and now declare the local icon as favicon. Full raw M2 outputs are in `docs/M2_VERIFY.txt`.
- Not yet done at M2: GitHub repository and remote CI, published Pages, review recording, App Store Connect app record, metadata and privacy questionnaire, build archive and upload, submission. No build or upload has been attempted at M2 close.

## Next gates

- M3: create public repository `lm203688/bitloom`, push, enable Pages, and verify index, privacy and support HTTP 200 plus remote CI and artifact.
- M3: record and trim review-lab review recording; verify driver log semantically and inspect contact sheet; upload as review attachment.
- M3: register bundle, create ASC app record, fill metadata, price, categories, age rating, screenshots, privacy questionnaire and availability; archive with Xcode 27 / iOS 27 SDK, upload Build 1, bind, submit, and read back WAITING_FOR_REVIEW.
- While WAITING_FOR_REVIEW: freeze binary and ASC metadata; notify only on a state change or page problem.
- On READY_FOR_SALE: notify the user with the App Store share link, back up source, 42 captures, 14 store frames, metadata, pages and releases to the BitLoom folder under the existing Windows iOS game backup root as zip plus extracted tree excluding `.git`, `.godot`, build caches and all secrets/tokens/credentials, and update backup manifest and checksum JSON. Calibrate any retrospective only with real App Store Connect data.
- On rejection: read appStoreReviewDetail, submission items, messages and reviewer feedback, explain the cited issue in Chinese, fix and resubmit.

## Constraints

- English only across UI, comments, metadata and pages; ASCII only in guarded production files.
- Zero cost, offline, no ads, no in-app purchases, no accounts, no third-party SDK.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- Never print or store tokens, cookies or private keys in any file, log or report.
