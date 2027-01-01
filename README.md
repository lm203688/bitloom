# Compile Errors: The Bit Loom (Book 19)

Binairo (binary parity) logic puzzle for iPhone and iPad. Godot 4.8 / Xcode 27 iOS 27 SDK. English only, ASCII production files, fully offline, USD 2.99 premium, no ads, no in-app purchases, no accounts, no third-party SDK.

Status: M1 complete and M2 complete (playable UI, save/load, UI smoke, three capture tiers, icon, 14 store frames, 12 gallery JPEGs, three static Pages-ready English pages, facts table, metadata draft, export preset, CI workflow, shared quality gate fails=0 warns=0). M3 is not started: no GitHub repository, Pages deployment, review recording, iOS archive, App Store Connect record or submission exists yet. See `docs/GDD.md` for design, formal rules, retrospective readback and milestone gates, plus `docs/M0_VERIFY.txt`, `docs/M1_VERIFY.txt` and `docs/M2_VERIFY.txt` for actual outputs.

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

## Not in M2

No public GitHub repository, remote CI artifact, GitHub Pages URL, review recording, App Store Connect record, archive, uploaded build or review submission. These are M3 work.
