# Release Status - Compile Errors: The Bit Loom

## Current state

- Book 19 of Compile Errors: Volume II.
- Version: 1.0, submitted for App Store review.
- Bundle ID: com.lixing.compileerrorsbitloom (ASC bundle resource 5S2SD8637N).
- SKU: bitloom-ios-001.
- App Apple ID: 6855079572.
- State: M0, M1, M2 and M3 complete. Submission `6b29ef1b-6546-4718-bea8-262a6246d60d` and version `ebaa9019-e7c9-49ae-9ee7-feacc6d31a37` are WAITING_FOR_REVIEW since 2027-01-01T11:24:59.324Z. No approval or launch is claimed.
- Platform target: iPhone and iPad, iOS 16.0+, Godot 4.8; archived and uploaded with Xcode 27.3 (27C47), iOS SDK 27.3.
- Price: USD 2.99 premium; supply 175 territory rows, 174 available, only China mainland off.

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

## M3 release pipeline completed

- GitHub and Pages: public repo `lm203688/bitloom`, release commit `cadc7c0fd0ecdeaa7dc971c58e1a82a1a11303b0`; `https://lm203688.github.io/bitloom/` returns HTTP 200 for index, privacy, support and web icon. Remote `bitloom-ci` run `53129120851` success; artifact `bitloom-shots` id `18397281853`, 10,516,507 bytes, not expired.
- Review recording: review-lab `x11-demo` run `53130849035` success; artifact `x11-demo` id `18397779305`. Final `review-recording/bitloom-1.0-review-recording.mp4`: 135.1 s, 2702 frames at 20 fps, 720x1280, silent H.264 yuv420p, 1,955,888 bytes, MD5 `a0d9f01f44cb6d843890a39787f8115f`, blackdetect clean, first frame at the app coach card. Final 22-frame contact sheet and first frame inspected. ASC attachment `270fb0bf-4997-495b-a207-1094cdf1d63d` COMPLETE.
- Archive and upload: `bitloom-ios-archive.yml` in `lm203688/followdeck-ios` run `53130403105` success, job `164525387278`, Xcode 27.3 (27C47), iOS SDK 27.3, Godot 4.8; preflight icon/ETC2/bundle/min_iOS 16.0/project-only export passed; altool upload succeeded. Artifact `bitloom-ipa` id `18397942427`, 28,191,409 bytes. IPA plist: bundle `com.lixing.compileerrorsbitloom`, version 1.0, build 1, MinimumOSVersion 16.0. Build `4cea102e-77cc-4eb2-a24a-b1ea71b25f83` version 1 VALID, usesNonExemptEncryption false, uploaded 2027-01-01T03:21:34-08:00; bound to version 1.0 with PATCH 204.
- ASC record: App `6855079572`; bundle resource `5S2SD8637N`; version `ebaa9019-e7c9-49ae-9ee7-feacc6d31a37`; appInfo `3e358c57-9a64-4d5e-90cd-eb6e38bd3895`; version localization `e7437ff5-c057-44c3-bfcc-a1efb7ce2851`; appInfo localization `7e5f5b0b-c910-4e78-ac98-348b129c0005`; reviewDetail `01dee2e8-73b5-41d1-817d-8e788c4b34f6`. Subtitle 26, promotional text 128, keywords 86, description 1,966 ASCII chars; GAMES / GAMES_PUZZLE / GAMES_BOARD; FOUR_PLUS; copyright 2026 Xing Li; content rights DOES_NOT_USE_THIRD_PARTY_CONTENT; USD 2.99 schedule created; 14/14 screenshots COMPLETE; review notes 3,958 ASCII chars, demoAccountRequired false; Data Not Collected published; availability 175 rows with 174 on and only CHN off.
- Submission: `6b29ef1b-6546-4718-bea8-262a6246d60d`, item `NmIyOWVmMWItNjU0Ni00NzE4LWJlYTgtMjYyYTYyNDZkNjBkfDZ8ODk5NTI2MjY4`, submitted PATCH 200 with submittedDate `2027-01-01T11:24:59.324Z`. Readback: submission WAITING_FOR_REVIEW; version appStoreState and appVersionState both WAITING_FOR_REVIEW. Binary and ASC metadata frozen.

## Next gates

- While WAITING_FOR_REVIEW: freeze binary and ASC metadata; notify only on a state change or page problem.
- On READY_FOR_SALE: notify the user with `https://apps.apple.com/app/id6855079572`, back up source, 42 captures, 14 store frames, metadata, pages and releases to the `BitLoom` folder under the existing Windows iOS game backup root as zip plus extracted tree excluding `.git`, `.godot`, build caches and all secrets/tokens/credentials, and update backup manifest and checksum JSON. Calibrate any retrospective only with real App Store Connect data.
- On rejection: read appStoreReviewDetail, submission items, messages and reviewer feedback, explain the cited issue in Chinese, fix and resubmit. If the submission is already in review, do not change metadata without understanding the withdrawal consequence.

## Constraints

- English only across UI, comments, metadata and pages; ASCII only in guarded production files.
- Zero cost, offline, no ads, no in-app purchases, no accounts, no third-party SDK.
- Xcode 27 / iOS 27 SDK for new builds; Godot 4.8; iOS 16.0 deployment target.
- Never print or store tokens, cookies or private keys in any file, log or report.
