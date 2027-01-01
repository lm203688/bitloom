# Compile Errors: The Bit Loom (Book 19)

Binairo (binary parity) logic puzzle for iPhone and iPad. Godot 4.8 / Xcode 27 iOS 27 SDK. English only, ASCII production files, fully offline, USD 2.99 premium, no ads, no in-app purchases, no accounts, no third-party SDK.

Status: M0, M1, M2 and M3 complete; version 1.0 is WAITING_FOR_REVIEW on the App Store with App Apple ID 6855079572 since 2027-01-01T11:24:59.324Z. Public repo `lm203688/bitloom`, Pages `https://lm203688.github.io/bitloom/` (index, privacy, support HTTP 200), remote CI run 53129120851 success, review recording attached and COMPLETE, Xcode 27.3 archive uploaded as Build 1 VALID and bound, submission 6b29ef1b-6546-4718-bea8-262a6246d60d. No approval or launch is claimed. See `docs/GDD.md` for design, formal rules, retrospective readback, M3 verification and Book 20 gates, plus `docs/M0_VERIFY.txt`, `docs/M1_VERIFY.txt`, `docs/M2_VERIFY.txt`, `RELEASE_STATUS.md` and `docs/APP_STORE_METADATA_DRAFT.md`.

## Files

- `tools/gen_levels.py`: deterministic generator, seeds 20270131 campaign and 20270132 daily; writes `data/levels.json` (456 puzzles).
- `tools/verify_levels.py`: independent verifier; naive brute-force selftest on 40 tiny boards, then audits 90 campaign + 366 daily puzzles.
- `scripts/engine.gd`: pure rules engine.
- `tests/test_rules.gd`: dataset and synthetic rule regression.
- `scenes/Main.tscn` and `scripts/main.gd`: complete playable UI drawn in code, runtime-synthesized audio, local save `user://bit_loom_save.json`.
- `scripts/capture_shots.gd`: deterministic 14-screen capture driver; honors `BL_SHOT_DIR` and `BL_SHOT_TAG`.
- `tests/smoke_ui.gd`: headless full-flow UI smoke using real pointer taps.
- `assets/fonts/`: bundled Lato (Regular, Bold, Black) and ShareTechMono fonts with OFL licence text.
- `assets/icon.png` and `web/icon.png`: opaque 1024x1024 RGB loom-plate icon and byte-identical web copy.
- `tools/make_icon.py`: draws the icon with Pillow.
- `tools/make_store_shots.py`: composites 8 iPhone 1320x2868 + 6 iPad 2064x2752 store frames from source captures and facts.
- `tools/make_contact_sheet.py`: builds the five inspection contact sheets.
- `tools/make_web_shots.py`: selects and converts 12 gallery JPEGs at 360x640.
- `tools/make_web_facts.py`: derives `docs/web_facts.json` from `data/levels.json`.
- `tools/check_pages.py`: validates pages, ASCII guard, gallery and store uniqueness, icon, export preset and docs.
- `shots/`, `shots_tall/`, `shots_wide/`: 14 PNG per tier at 360x640, 360x780 and 480x640.
- `store/`: `iphone-01..08.png` at 1320x2868 and `ipad-01..06.png` at 2064x2752.
- `web/`: `shots/shot-01..12.jpg`, local `fonts/`, and local `icon.png` used by the static pages.
- `index.html`, `privacy.html`, `support.html`: static English ASCII pages, no script and no external URL.
- `docs/`: `GDD.md`, `M0_VERIFY.txt`, `M1_VERIFY.txt`, `M2_VERIFY.txt`, `APP_STORE_METADATA_DRAFT.md`, `web_facts.json`, `quality_gate.json`, three capture-tier contact sheets and two store-frame contact sheets.
- `project.godot`: Godot 4.8 project, main scene, app icon and `import_etc2_astc=true`.
- `export_presets.cfg`: iOS project-only preset, bundle `com.lixing.compileerrorsbitloom`, team 98KA35Y747, minimum iOS 16.0, device family 0.
- `.github/workflows/ci.yml`: import, config and icon guards, headless boot, rule test, UI smoke, three capture tiers, store frames, web shots, contact sheets, facts and page check; uploads `bitloom-shots`.
- `.gitignore`: excludes `.godot/`, build outputs, logs and local preview scratch.

## Reproduce checks

```
python tools/gen_levels.py
python tools/verify_levels.py
godot --headless --path . -s res://tests/test_rules.gd
godot --headless --path . --quit-after 300000 -s res://tests/smoke_ui.gd
BL_SHOT_DIR=shots BL_SHOT_TAG=std godot --path . --resolution 360x640 --audio-driver Dummy --script res://scripts/capture_shots.gd
BL_SHOT_DIR=shots_tall BL_SHOT_TAG=tall godot --path . --resolution 360x780 --audio-driver Dummy --script res://scripts/capture_shots.gd
BL_SHOT_DIR=shots_wide BL_SHOT_TAG=wide godot --path . --resolution 480x640 --audio-driver Dummy --script res://scripts/capture_shots.gd
python tools/make_icon.py
python tools/make_store_shots.py
python tools/make_contact_sheet.py
python tools/make_web_shots.py
python tools/make_web_facts.py
python tools/check_pages.py
python <path-to>/godot_quality_gate.py . --json docs/quality_gate.json
```

Expected results: `GEN OK`, `SELFTEST OK`, `VERIFY OK`, `RULE CHECKS: 280500 assertions, 0 failures`, `RULE TEST PASS`, `UI CHECKS: 35918 assertions, 0 failures`, `UI TEST PASS`, `CAPTURE DONE std`, `CAPTURE DONE tall`, `CAPTURE DONE wide`, `PAGES PASS: 3 pages, 12 gallery shots, ASCII guard, icon, 14 store frames, 42 captures (std/tall/wide), export preset, docs`, and quality gate `SUMMARY fails=0 warns=0`.

## M3 submission state

- Release repo commit `cadc7c0fd0ecdeaa7dc971c58e1a82a1a11303b0`; later docs-only commits update this record. Pages index, privacy, support and icon return HTTP 200. Remote CI run `53129120851` success with artifact `bitloom-shots` (10,516,507 bytes).
- Review-lab run `53130849035` success; final `review-recording/bitloom-1.0-review-recording.mp4` is 135.1 s, 720x1280, 20 fps, 2702 frames, silent H.264, 1,955,888 bytes, MD5 `a0d9f01f44cb6d843890a39787f8115f`; ASC attachment `270fb0bf-4997-495b-a207-1094cdf1d63d` COMPLETE.
- Xcode 27.3 archive/upload run `53130403105` success; Build `4cea102e-77cc-4eb2-a24a-b1ea71b25f83` version 1 VALID with MinimumOSVersion 16.0 in the IPA plist and usesNonExemptEncryption false, bound to version 1.0.
- Version `ebaa9019-e7c9-49ae-9ee7-feacc6d31a37` and submission `6b29ef1b-6546-4718-bea8-262a6246d60d` read back WAITING_FOR_REVIEW. In-review binary and ASC metadata are frozen; local docs updates do not touch App Store Connect.
