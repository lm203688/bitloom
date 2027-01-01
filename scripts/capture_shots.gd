extends SceneTree
## Deterministic screenshot driver for Compile Errors: The Bit Loom (Book 19).
## Run: BL_SHOT_DIR=shots BL_SHOT_TAG=std godot --path . --resolution 360x640 --script scripts/capture_shots.gd

const E = preload("res://scripts/engine.gd")

var main: Control
var out_dir := ""
var tag := ""


func _initialize() -> void:
	out_dir = OS.get_environment("BL_SHOT_DIR")
	if out_dir == "":
		out_dir = "res://shots"
	tag = OS.get_environment("BL_SHOT_TAG")
	if tag == "":
		tag = "std"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(file_name: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path := out_dir.path_join(file_name)
	var err := img.save_png(path)
	print("SHOT ", tag, " ", file_name, " ", img.get_width(), "x", img.get_height(), " err=", err)


func _reset_progress(sound_on: bool = false, coach_seen: bool = true) -> void:
	main.progress = {"solved": {}, "ratings": {}, "taps": {}, "daily": {}, "seen": {},
		"settings": {"sound": sound_on}, "current": 0, "coach_seen": coach_seen}
	main._normalize_progress()


func _settle() -> void:
	main.tap_pulse_t = 0.0
	main.tap_pulse_idx = -1
	main.solved_pulse_t = 0.0
	await _frames(2)


func _tap_cell_ptr(idx: int) -> void:
	for hit in main.cell_hits:
		var h: Dictionary = hit
		if int(h["idx"]) == idx:
			var r: Rect2 = h["rect"]
			main._pointer_down(r.get_center())
			return
	print("CAPTURE TAP MISSING CELL ", idx)


func _set_cell(idx: int, want: int) -> void:
	var guard: int = 0
	while main.eng != null and int(main.eng.values[idx]) != want and guard < 4:
		_tap_cell_ptr(idx)
		guard += 1


func _fill_solution_blanks(count: int) -> int:
	var e: E = main.eng
	var sol: Array = e.solution.duplicate()
	var giv: Array = e.givens.duplicate()
	var n: int = e.n
	var placed: int = 0
	for idx in range(n):
		if placed >= count:
			break
		if int(giv[idx]) != -1:
			continue
		_set_cell(idx, int(sol[idx]))
		placed += 1
	return placed


func _solve_pointer() -> void:
	var e: E = main.eng
	var sol: Array = e.solution.duplicate()
	var giv: Array = e.givens.duplicate()
	var n: int = e.n
	for idx in range(n):
		if int(giv[idx]) != -1:
			continue
		_set_cell(idx, int(sol[idx]))


func _find_triple_plan() -> Dictionary:
	var e: E = main.eng
	var rows: int = e.rows
	var cols: int = e.cols
	for r in range(rows):
		for c in range(cols - 2):
			for s in [1, 0]:
				var ok: bool = true
				var cells: Array = []
				for k in range(3):
					var idx: int = r * cols + c + k
					cells.append(idx)
					if e.is_given(idx) and int(e.givens[idx]) != s:
						ok = false
				if ok:
					return {"cells": cells, "sym": s, "where": "ROW %d" % (r + 1)}
	for c in range(cols):
		for r in range(rows - 2):
			for s in [1, 0]:
				var ok2: bool = true
				var cells2: Array = []
				for k in range(3):
					var idx2: int = (r + k) * cols + c
					cells2.append(idx2)
					if e.is_given(idx2) and int(e.givens[idx2]) != s:
						ok2 = false
				if ok2:
					return {"cells": cells2, "sym": s, "where": "COLUMN %d" % (c + 1)}
	return {}


func _partial_plain(level_idx: int, blanks_want: int, file_name: String) -> void:
	main._start_level(level_idx, true)
	await _frames(3)
	var placed: int = _fill_solution_blanks(blanks_want)
	main.message = main.eng.status_message()
	main.message_kind = "info"
	print("SHOT PARTIAL ", tag, " ", file_name, " placed=", placed, " taps=", main.eng.taps, " msg=", main.message)
	await _settle()
	await _shot(file_name)


func _partial_conflict(level_idx: int, file_name: String) -> void:
	main._start_level(level_idx, true)
	await _frames(3)
	var placed: int = _fill_solution_blanks(9)
	var plan: Dictionary = _find_triple_plan()
	if plan.is_empty():
		print("SHOT CONFLICT SKIP no triple plan on pattern ", level_idx + 1)
		await _settle()
		await _shot(file_name)
		return
	var sym: int = int(plan["sym"])
	var cells: Array = plan["cells"]
	for idx in cells:
		_set_cell(int(idx), sym)
	main.message = main.eng.status_message()
	main.message_kind = "warn"
	print("SHOT CONFLICT ", tag, " placed_solution=", placed, " target=", plan["where"], " sym=", sym, " taps=", main.eng.taps, " msg=", main.message, " conflicts=", main._conflict_cells().size())
	await _settle()
	await _shot(file_name)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/Main.tscn")
	main = scene.instantiate()
	get_root().add_child(main)
	await _frames(3)
	main.today_override = "2027-01-01"

	_reset_progress(false, true)
	for i in range(42):
		if i % 5 == 4:
			continue
		var key: String = "pattern_%02d" % (i + 1)
		main.progress["solved"][key] = true
		if i % 7 == 2:
			main.progress["ratings"][key] = E.STRAINED_RATING
		elif i % 3 == 1:
			main.progress["ratings"][key] = E.STEADY_RATING
		else:
			main.progress["ratings"][key] = E.TRUE_RATING
	for nid in ["n01", "n02", "n03", "n04", "n05"]:
		main.progress["seen"][nid] = true
	main.progress["daily"]["2027-01-01"] = E.TRUE_RATING
	main._go_title()
	main.clock_t = 0.85
	await _frames(3)
	await _shot("01_title.png")

	_reset_progress(false, false)
	main._go_coach()
	main.clock_t = 0.85
	await _frames(3)
	await _shot("02_coach.png")

	_reset_progress(false, true)
	main._start_level(0, true)
	await _frames(3)
	await _settle()
	await _shot("03_pattern_01_fresh.png")

	_reset_progress(false, true)
	await _partial_conflict(1, "04_pattern_02_mid.png")

	_reset_progress(false, true)
	main._start_level(1, true)
	await _frames(3)
	_solve_pointer()
	await _settle()
	print("SHOT SOLVED ", tag, " pattern=2 taps=", main.eng.taps, " rating=", main.run_rating, " solved=", main.solved)
	await _shot("05_pattern_02_solved.png")

	_reset_progress(false, true)
	await _partial_plain(15, 12, "06_pattern_16_6x8.png")

	_reset_progress(false, true)
	await _partial_plain(45, 18, "07_pattern_46_8x8.png")

	_reset_progress(false, true)
	await _partial_plain(89, 24, "08_pattern_90_final.png")

	_reset_progress(false, true)
	for i in range(0, 76):
		if i % 4 == 3:
			continue
		var key2: String = "pattern_%02d" % (i + 1)
		main.progress["solved"][key2] = true
		if i % 7 == 2:
			main.progress["ratings"][key2] = E.STRAINED_RATING
		elif i % 3 == 1:
			main.progress["ratings"][key2] = E.STEADY_RATING
		else:
			main.progress["ratings"][key2] = E.TRUE_RATING
	main._go_index(4)
	await _frames(3)
	await _shot("09_pattern_index.png")

	_reset_progress(false, true)
	for nid2 in ["n01", "n02", "n03", "n04", "n05"]:
		main.progress["seen"][nid2] = true
	main._go_notes(0)
	await _frames(3)
	await _shot("10_notes_p1.png")

	main._go_detail(4)
	await _frames(3)
	await _shot("11_note_detail.png")

	_reset_progress(false, true)
	main._go_manual("title")
	await _frames(3)
	await _shot("12_manual.png")

	_reset_progress(false, true)
	main._start_daily(true)
	await _frames(3)
	var placed_d: int = _fill_solution_blanks(8)
	main.message = main.eng.status_message()
	main.message_kind = "info"
	print("SHOT DAILY ", tag, " date=", main.daily_date, " placed=", placed_d, " taps=", main.eng.taps)
	await _settle()
	await _shot("13_daily.png")

	_reset_progress(false, true)
	main._go_settings()
	await _frames(3)
	await _shot("14_settings.png")

	print("CAPTURE DONE ", tag)
	main.queue_free()
	await _frames(1)
	quit(0)
