extends SceneTree
## Headless full-flow UI smoke test for Compile Errors: The Bit Loom (Book 19).
## Run: godot --headless --path . --quit-after 300000 --script tests/smoke_ui.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var fails := 0
var checks := 0


func _ck(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		if fails <= 100:
			print("FAIL ", msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _initialize() -> void:
	_run.call_deferred()


func _reset(sound: bool = false, coach_seen: bool = true) -> void:
	main.progress = {"solved": {}, "ratings": {}, "taps": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound}, "current": 0, "coach_seen": coach_seen}
	main._normalize_progress()


func _buttons_ok(label: String) -> void:
	_ck(main.buttons.size() > 0, label + " has registered buttons")
	var w: float = main.size.x
	var h: float = main.size.y
	var ids: Array = main.buttons.keys()
	for id in ids:
		var r: Rect2 = main.buttons[id]
		_ck(r.size.y >= 43.95, "%s button %s height %.1f >= 44" % [label, str(id), r.size.y])
		_ck(r.size.x >= 43.95, "%s button %s width %.1f >= 44" % [label, str(id), r.size.x])
		_ck(r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= w + 0.5 and r.end.y <= h + 0.5,
			"%s button %s inside viewport %s: %s" % [label, str(id), str(main.size), str(r)])
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: Rect2 = main.buttons[ids[i]]
			var b: Rect2 = main.buttons[ids[j]]
			_ck(not a.grow(-0.5).intersects(b.grow(-0.5)),
				"%s buttons %s and %s do not overlap" % [label, str(ids[i]), str(ids[j])])
	for hit in main.cell_hits:
		var cr: Rect2 = hit["rect"]
		_ck(cr.size.x >= 43.95 and cr.size.y >= 43.95, "%s cell %d >= 44 (%.1f x %.1f)" % [label, int(hit["idx"]), cr.size.x, cr.size.y])
		_ck(cr.position.x >= 0.0 and cr.end.x <= w + 0.5 and cr.position.y >= 0.0 and cr.end.y <= h + 0.5, "%s cell %d inside viewport %s" % [label, int(hit["idx"]), str(main.size)])
	for i in range(main.cell_hits.size()):
		for j in range(i + 1, main.cell_hits.size()):
			var ca: Rect2 = main.cell_hits[i]["rect"]
			var cb: Rect2 = main.cell_hits[j]["rect"]
			_ck(not ca.grow(-0.5).intersects(cb.grow(-0.5)), "%s cells %d and %d do not overlap" % [label, int(main.cell_hits[i]["idx"]), int(main.cell_hits[j]["idx"])])


func _tap_button(id: String) -> void:
	_ck(main.buttons.has(id), "button exists: " + id)
	if main.buttons.has(id):
		main._pointer_down((main.buttons[id] as Rect2).get_center())


func _tap_cell_ptr(idx: int) -> void:
	for hit in main.cell_hits:
		var h: Dictionary = hit
		if int(h["idx"]) == idx:
			var r: Rect2 = h["rect"]
			main._pointer_down(r.get_center())
			return
	_ck(false, "cell hit exists: %d" % idx)


func _first_blank(e: E) -> int:
	for i in range(e.n):
		if int(e.givens[i]) == -1:
			return i
	return -1


func _first_given(e: E) -> int:
	for i in range(e.n):
		if int(e.givens[i]) != -1:
			return i
	return -1


func _solve_pointer() -> void:
	var e: E = main.eng
	var sol: Array = e.solution.duplicate()
	var giv: Array = e.givens.duplicate()
	var n: int = e.n
	for idx in range(n):
		if int(giv[idx]) != -1:
			continue
		var want: int = int(sol[idx])
		if want == 0:
			_tap_cell_ptr(idx)
		else:
			_tap_cell_ptr(idx)
			_tap_cell_ptr(idx)
	_ck(e.is_solved(), "engine solved after pointer walk")
	var same: bool = true
	for i in range(n):
		if int(e.values[i]) != int(sol[i]):
			same = false
	_ck(same, "pointer solve matches stored solution")


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2027-01-01"

	_ck(main.font_display != null and main.font_bold != null and main.font_body != null and main.font_mono != null, "fonts loaded")
	_ck(main.font_display.resource_path.ends_with("Lato-Black.ttf") and main.font_bold.resource_path.ends_with("Lato-Bold.ttf") and main.font_body.resource_path.ends_with("Lato-Regular.ttf") and main.font_mono.resource_path.ends_with("ShareTechMono-Regular.ttf"), "bundled OFL fonts active")
	_ck(main.levels.size() == 90 and main.daily.size() == 366 and main.daily_by_key.size() == 366, "data loaded")
	_ck(main.notes.size() == 8 and main.chapters.size() == 6, "notes and chapters loaded")
	_ck(str(main.COACH_RULE).length() <= 120, "coach rule <= 120 characters")
	print("viewport size: ", main.size)

	# First-run coach.
	_reset(false, false)
	main._go_coach()
	await _frames(2)
	_ck(main.screen == "coach", "coach screen shown")
	_buttons_ok("coach")
	_tap_button("coach_start")
	await _frames(3)
	_ck(main.screen == "game" and not main.is_daily and main.level_index == 0, "coach opens first pattern")
	_ck(bool(main.progress["coach_seen"]), "coach seen flag saved")
	_ck(not main.solved and main.eng.taps == 0, "pattern 1 starts fresh")
	_buttons_ok("game pattern 1")
	_ck(main.cell_hits.size() == main.eng.n, "pattern 1 exposes every cell hit zone")
	_ck(main.board_cell >= 44.0, "pattern 1 cells >= 44 logical pixels")
	_ck(main.message == E.MSG_IDLE, "fresh board shows idle instruction")

	# Tap cycle on a blank cell: -1 -> 0 -> 1 -> -1, then undo and restart.
	var b0: int = _first_blank(main.eng)
	_ck(b0 >= 0, "found a blank cell")
	var r0: int = b0 / main.eng.cols + 1
	var c0: int = b0 % main.eng.cols + 1
	_tap_cell_ptr(b0)
	await _frames(1)
	_ck(int(main.eng.values[b0]) == 0 and main.eng.taps == 1, "first tap cycles blank to zero")
	_ck(main.message == "ROW %d COL %d SET TO 0." % [r0, c0], "zero event message names row and column")
	_tap_cell_ptr(b0)
	await _frames(1)
	_ck(int(main.eng.values[b0]) == 1 and main.eng.taps == 2, "second tap cycles zero to one")
	_ck(main.message == "ROW %d COL %d SET TO 1." % [r0, c0], "one event message names row and column")
	_tap_cell_ptr(b0)
	await _frames(1)
	_ck(int(main.eng.values[b0]) == -1 and main.eng.taps == 3, "third tap clears back to blank")
	_ck(main.message == "ROW %d COL %d CLEARED." % [r0, c0], "clear event message names row and column")
	_tap_button("undo")
	await _frames(1)
	_ck(int(main.eng.values[b0]) == 1 and main.eng.taps == 2, "undo restores the previous tile value and taps")
	_ck(main.message == "ROW %d COL %d UNDONE." % [r0, c0], "undo message names row and column")

	# Given refusal costs no tap.
	var g0: int = _first_given(main.eng)
	var g_val: int = int(main.eng.values[g0])
	var taps_before: int = main.eng.taps
	_tap_cell_ptr(g0)
	await _frames(1)
	_ck(int(main.eng.values[g0]) == g_val and main.eng.taps == taps_before, "given tap costs no tap and changes nothing")
	_ck(main.message == E.MSG_GIVEN, "given refusal message shown")
	_tap_button("restart")
	await _frames(1)
	_ck(main.eng.taps == 0 and main.eng.values == main.eng.givens, "restart restores givens and zero taps")
	_ck(main.message == E.MSG_RESTART, "restart message shown")
	_tap_button("undo")
	await _frames(1)
	_ck(main.message == "NOTHING TO UNDO." and main.eng.taps == 0, "empty undo refuses cleanly")

	# Row triple conflict and highlight.
	_tap_button("restart")
	await _frames(1)
	_tap_cell_ptr(1)
	_tap_cell_ptr(3)
	await _frames(1)
	_ck(main.message == "THREE ZEROS IN ROW 1." and main.message_kind == "warn", "row triple warning shown")
	var conf: Dictionary = main._conflict_cells()
	_ck(conf.has(1) and conf.has(2) and conf.has(3), "row triple cells highlighted")
	_ck(not main.solved and not main.failed, "conflict board remains editable")
	_buttons_ok("row triple conflict")
	_tap_button("restart")
	await _frames(1)
	_ck(main.eng.taps == 0 and main._conflict_cells().is_empty(), "restart clears conflicts")

	# Column triple conflict.
	_tap_cell_ptr(0)
	_tap_cell_ptr(6)
	_tap_cell_ptr(12)
	await _frames(1)
	_ck(main.message == "THREE ZEROS IN COLUMN 1." and main.message_kind == "warn", "column triple warning shown")
	var conf2: Dictionary = main._conflict_cells()
	_ck(conf2.has(0) and conf2.has(6) and conf2.has(12), "column triple cells highlighted")
	_tap_button("restart")
	await _frames(1)

	# Row overflow without a triple.
	_tap_cell_ptr(0)
	_tap_cell_ptr(4)
	await _frames(1)
	_ck(main.message == "ROW 1 HAS TOO MANY ZEROS." and main.message_kind == "warn", "row overflow warning shown")
	var conf3: Dictionary = main._conflict_cells()
	_ck(conf3.has(0) and conf3.has(2) and conf3.has(4) and conf3.has(5), "overflow row cells highlighted")
	_tap_button("restart")
	await _frames(1)

	# Hint is free, names a cell, and prefers clearing a wrong tile.
	_tap_button("hint")
	await _frames(1)
	_ck(main.hint_idx >= 0 and main.hint_idx < main.eng.n, "hint highlights a cell")
	_ck(main.message.begins_with("ROW ") and main.message.contains(": SET "), "fresh hint names a cell and symbol")
	_ck(main.eng.taps == 0 and main.eng.values == main.eng.givens, "hint never changes taps or state")
	var sol_b0: int = int(main.eng.solution[b0])
	if sol_b0 == 0:
		_tap_cell_ptr(b0)
		_tap_cell_ptr(b0)
	else:
		_tap_cell_ptr(b0)
	await _frames(1)
	_ck(int(main.eng.values[b0]) == 1 - sol_b0, "placed an intentional wrong tile")
	var taps_hint_before: int = main.eng.taps
	_tap_button("hint")
	await _frames(1)
	_ck(main.hint_idx == b0, "hint points at the wrong tile")
	_ck(main.message.contains("CLEAR THE TILE."), "wrong tile hint says to clear")
	_ck(main.eng.taps == taps_hint_before and int(main.eng.values[b0]) == 1 - sol_b0, "clear hint leaves board and taps untouched")
	_tap_button("restart")
	await _frames(1)

	# Exact-budget lock, undo rescue and restart.
	var budget: int = int(main.level["budget"])
	while main.eng.taps < budget and not main.failed:
		_tap_cell_ptr(b0)
	await _frames(2)
	_ck(main.eng.taps == budget and not main.failed, "taps reach the exact budget while still editable")
	_tap_cell_ptr(b0)
	await _frames(2)
	_ck(main.failed and main.eng.locked and not main.solved, "tap beyond budget locks the frame")
	_ck(main.message == E.MSG_LOCKED, "budget lock message shown")
	_buttons_ok("budget locked")
	var taps_locked: int = main.eng.taps
	var val_locked: int = int(main.eng.values[b0])
	main._tap_cell(0)
	await _frames(1)
	_ck(main.eng.taps == taps_locked and int(main.eng.values[b0]) == val_locked, "locked board refuses cell taps")
	_tap_button("undo")
	await _frames(2)
	_ck(not main.failed and main.eng.taps == budget - 1, "undo rescues the frame and restores prior taps")
	_tap_button("restart")
	await _frames(1)
	_ck(main.eng.taps == 0 and not main.failed and main.eng.values == main.eng.givens, "restart clears the lock and board")

	# Solve pattern 1 by real pointer taps at par.
	main._start_level(0, true)
	await _frames(2)
	_solve_pointer()
	await _frames(3)
	_ck(main.solved, "pattern 1 solved by pointer taps")
	_ck(main.eng.taps == int(main.level["par"]), "pattern 1 clean at par")
	_ck(main.run_rating == E.TRUE_RATING, "pattern 1 TRUE WEAVE")
	_ck(main.eng.is_solved(), "rule engine agrees the weave is complete")
	_ck(bool(main.progress["solved"].get("pattern_01", false)), "pattern 1 progress saved")
	_ck(int(main.progress["taps"].get("pattern_01", -1)) == int(main.level["par"]), "best taps saved")
	_buttons_ok("pattern 1 solved")
	_ck(bool(main.progress["seen"].get("n01", false)), "pattern 1 opens press note 1")
	main._start_level(0, false)
	await _frames(2)
	_ck(main.solved and main.run_rating == E.TRUE_RATING and main.eng.taps == int(main.level["par"]), "reopening solved pattern restores overlay")
	_tap_button("replay")
	await _frames(2)
	_ck(main.screen == "game" and not main.solved and main.eng.taps == 0 and main.level_index == 0, "replay resets the current pattern")
	_solve_pointer()
	await _frames(2)
	_tap_button("next")
	await _frames(2)
	_ck(main.screen == "game" and main.level_index == 1 and not main.solved, "next advances to pattern 2")

	# Title, index, manual, press notes, detail and settings.
	main._go_title()
	await _frames(2)
	_buttons_ok("title")
	_tap_button("index")
	await _frames(2)
	_ck(main.screen == "index", "pattern index opens")
	_buttons_ok("index")
	_tap_button("ch:1")
	await _frames(2)
	_ck(main.chapter_view == 1, "chapter tab switches")
	_buttons_ok("index chapter 2")
	_tap_button("index_prev")
	await _frames(2)
	_ck(main.chapter_view == 0, "index prev works")
	_tap_button("index_next")
	await _frames(2)
	_ck(main.chapter_view == 1, "index next works")
	_tap_button("index_back")
	await _frames(2)
	_ck(main.screen == "title", "index back returns title")
	_tap_button("manual")
	await _frames(2)
	_ck(main.screen == "manual", "manual opens")
	_buttons_ok("manual")
	_tap_button("manual_back")
	await _frames(2)
	_ck(main.screen == "title", "manual back returns title")
	_tap_button("notes")
	await _frames(2)
	_ck(main.screen == "notes", "press notes open")
	_buttons_ok("notes page 1")
	_tap_button("note:1")
	await _frames(2)
	_ck(main.screen == "notes" and main.message.contains("SEALED"), "sealed note refuses open")
	_tap_button("note:0")
	await _frames(2)
	_ck(main.screen == "detail", "open note opens detail")
	_buttons_ok("note detail")
	_tap_button("detail_back")
	await _frames(2)
	_ck(main.screen == "notes", "detail back returns notes")
	_tap_button("notes_next")
	await _frames(2)
	_ck(main.notes_page == 1, "notes next page")
	_buttons_ok("notes page 2")
	_tap_button("notes_back")
	await _frames(2)
	_ck(main.screen == "title", "notes back returns title")
	_tap_button("settings")
	await _frames(2)
	_ck(main.screen == "settings", "settings open")
	_buttons_ok("settings")
	var old_sound: bool = main._sound_on()
	_tap_button("sound")
	await _frames(2)
	_ck(main._sound_on() != old_sound, "sound toggle flips")
	_tap_button("back_settings")
	await _frames(2)
	_ck(main.screen == "title", "settings back returns title")

	# Daily weave: today, solve, range fallback and end date.
	_tap_button("daily")
	await _frames(2)
	_ck(main.screen == "game" and main.is_daily, "daily weave opens")
	_buttons_ok("daily weave")
	_ck(main.daily_date == "2027-01-01", "daily uses today's date")
	_ck(main.cell_hits.size() == main.eng.n, "daily exposes every cell")
	_solve_pointer()
	await _frames(3)
	_ck(main.solved, "daily solved by pointer")
	_ck(str(main.progress["daily"].get("2027-01-01", "")) != "", "daily rating saved")
	_buttons_ok("daily solved")
	_tap_button("next")
	await _frames(2)
	_ck(main.screen == "title", "daily done returns title")
	main.today_override = "2030-01-01"
	main._start_daily(true)
	await _frames(2)
	_ck(main.daily_date == "2027-01-01", "out-of-range date falls back to first daily")
	_ck(not main.eng.is_solved() and main.eng.n == int(main.daily_by_key["2027-01-01"]["rows"]) * int(main.daily_by_key["2027-01-01"]["cols"]), "fallback daily board loaded unsolved")
	main.today_override = "2028-01-01"
	main._start_daily(true)
	await _frames(2)
	_ck(main.daily_date == "2028-01-01", "end date daily is reachable")
	_ck(not main.eng.is_solved() and main.eng.n == int(main.daily_by_key["2028-01-01"]["rows"]) * int(main.daily_by_key["2028-01-01"]["cols"]), "end-date board loaded unsolved")
	_ck(main.board_cell >= 44.0, "end-date board cells >= 44 logical pixels")
	main.today_override = "2027-01-01"
	main._go_title()
	await _frames(2)

	# Responsive geometry across three viewports.
	for sz in [Vector2i(360, 640), Vector2i(360, 780), Vector2i(480, 640)]:
		get_root().size = sz
		await _frames(3)
		main.today_override = "2027-01-01"
		main._go_coach()
		await _frames(2)
		_buttons_ok("layout %s screen coach" % str(sz))
		for idx in [0, 15, 45, 89]:
			main._start_level(idx, true)
			await _frames(2)
			_buttons_ok("layout %s pattern %d" % [str(sz), idx + 1])
			_ck(main.buttons.size() >= 4 and main.cell_hits.size() == main.eng.n, "layout %s pattern %d exposes all controls and cells" % [str(sz), idx + 1])
			_ck(main.board_cell >= 44.0, "layout %s pattern %d cell %.2f >= 44" % [str(sz), idx + 1, main.board_cell])
		for scr in ["title", "index", "notes", "settings", "manual", "detail"]:
			if scr == "title":
				main._go_title()
			elif scr == "index":
				main._go_index(0)
			elif scr == "notes":
				main._go_notes(0)
			elif scr == "settings":
				main._go_settings()
			elif scr == "detail":
				main._go_detail(0)
			else:
				main._go_manual("title")
			await _frames(2)
			_buttons_ok("layout %s screen %s" % [str(sz), scr])
		main._start_level(0, true)
		await _frames(2)
		_solve_pointer()
		await _frames(3)
		_ck(main.solved, "layout %s pattern 1 pointer solved" % str(sz))
		_buttons_ok("layout %s solved overlay" % str(sz))
		main._start_level(1, true)
		await _frames(2)
		main.failed = true
		await _frames(2)
		_buttons_ok("layout %s failed overlay" % str(sz))
	get_root().size = Vector2i(360, 640)
	await _frames(3)
	print("after resize: ", main.size)

	# Entire campaign: every pattern opens, lays out and is pointer-solvable at par.
	for idx in range(90):
		main._start_level(idx, true)
		await _frames(2)
		if idx in [0, 15, 30, 45, 60, 75, 89]:
			_buttons_ok("campaign layout %d" % (idx + 1))
		_ck(main.board_cell >= 44.0, "campaign pattern %d cell %.2f >= 44" % [idx + 1, main.board_cell])
		_solve_pointer()
		await _frames(1)
		_ck(main.solved, "campaign pattern %d solved by pointer" % (idx + 1))
		_ck(main.run_rating == E.TRUE_RATING, "campaign pattern %d clean at par" % (idx + 1))
		_ck(main.eng.taps == int(main.level["par"]), "campaign pattern %d taps equal par" % (idx + 1))
	_ck(main.progress["solved"].size() == 90, "all 90 campaign patterns recorded")
	_ck(main.progress["seen"].size() == 8, "all 8 press notes unlocked by the campaign")
	var save_ok: bool = FileAccess.file_exists(main.SAVE_PATH)
	_ck(save_ok, "local save file exists")
	if save_ok:
		var sf: FileAccess = FileAccess.open(main.SAVE_PATH, FileAccess.READ)
		if sf != null:
			var parsed = JSON.parse_string(sf.get_as_text())
			_ck(typeof(parsed) == TYPE_DICTIONARY and int((parsed as Dictionary).get("solved", {}).size()) == 90, "local save contains all 90 solved patterns")

	# Erase progress requires a second tap within three seconds.
	main._go_title()
	await _frames(2)
	_tap_button("settings")
	await _frames(2)
	_tap_button("erase")
	await _frames(1)
	_ck(int(main.progress["solved"].size()) == 90 and main.reset_armed_t > 0.0, "first erase tap only arms")
	_tap_button("erase")
	await _frames(2)
	_ck(int(main.progress["solved"].size()) == 0 and int(main.progress["ratings"].size()) == 0 and int(main.progress["taps"].size()) == 0 and int(main.progress["daily"].size()) == 0 and int(main.progress["seen"].size()) == 0, "second erase tap clears progress")
	_ck(main.message == "PROGRESS ERASED.", "erase confirmation message")

	main.queue_free()
	await _frames(1)
	print("UI CHECKS: %d assertions, %d failures" % [checks, fails])
	if fails > 0:
		print("UI TEST FAIL")
		quit(1)
	else:
		print("UI TEST PASS")
		quit(0)
