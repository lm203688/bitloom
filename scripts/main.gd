extends Control
## Compile Errors: The Bit Loom (Book 19) - a calm Binairo binary parity puzzle.
## All artwork is drawn in code and all audio is synthesized at runtime.

const E = preload("res://scripts/engine.gd")
const LEVELS_PATH := "res://data/levels.json"
const SAVE_PATH := "user://bit_loom_save.json"
const COACH_RULE := "Tap a blank cell to cycle 0 and 1. Each row and column needs equal zeros and ones, with no three equal in a row."
const NOTE_PATTERNS := [1, 12, 26, 40, 54, 68, 80, 90]
const ROMANS := ["I", "II", "III", "IV", "V", "VI"]
const DEMO4 := [0, 0, 1, 1, 1, 1, 0, 0, 0, 1, 1, 0, 1, 0, 0, 1]
const DEMO4_GIVEN := [true, false, true, false, false, true, false, true, true, false, true, false, false, true, false, true]

const BG := Color("231b2b")
const BG2 := Color("2b2033")
const PANEL := Color("342840")
const PANEL_HI := Color("46365a")
const PANEL_DK := Color("1c1524")
const LINE := Color("6d587c")
const GOLD := Color("d7a246")
const GOLD_DK := Color("805f24")
const BLUE := Color("4f78a8")
const BLUE_HI := Color("8ec3f0")
const RED := Color("c75b4a")
const RED_HI := Color("f08a78")
const PAPER := Color("f1e6d0")
const PAPER_HI := Color("fbf2dc")
const INK := Color("1e1724")
const INK_SOFT := Color("3a2d45")
const TEXT := Color("f1e6d0")
const MUTED := Color("cdbfd0")
const DIM := Color("b3a4bd")
const SUCCESS := Color("b7d9b0")
const WARNING := Color("ffd0b8")

var data: Dictionary = {}
var notes: Array = []
var chapters: Array = []
var levels: Array = []
var daily: Array = []
var daily_by_key: Dictionary = {}

var font_display: Font
var font_bold: Font
var font_body: Font
var font_mono: Font

var screen := "title"
var level_index := 0
var level: Dictionary = {}
var chapter_view := 0
var is_daily := false
var daily_date := ""
var eng: E = null
var solved := false
var failed := false
var run_rating := ""
var stored_rating := ""
var message := ""
var message_kind := "hint"
var hint_idx := -1
var notes_page := 0
var note_detail := -1
var manual_from := "title"
var progress: Dictionary = {}
var today_override := ""
var buttons: Dictionary = {}
var cell_hits: Array = []
var board_rect := Rect2()
var board_origin := Vector2.ZERO
var board_cell := 0.0
var tap_pulse_t := 0.0
var tap_pulse_idx := -1
var solved_pulse_t := 0.0
var reset_armed_t := 0.0
var clock_t := 0.0

var audio_player: AudioStreamPlayer
var streams: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_fonts()
	_load_levels()
	_load_save()
	_setup_audio()
	resized.connect(queue_redraw)
	set_process(true)
	if not bool(progress.get("coach_seen", false)):
		_go_coach()
	else:
		_go_title()


func _load_fonts() -> void:
	font_display = ThemeDB.fallback_font
	font_bold = ThemeDB.fallback_font
	font_body = ThemeDB.fallback_font
	font_mono = ThemeDB.fallback_font
	var a = load("res://assets/fonts/Lato-Black.ttf")
	if a is Font:
		font_display = a
	var b = load("res://assets/fonts/Lato-Bold.ttf")
	if b is Font:
		font_bold = b
	var c = load("res://assets/fonts/Lato-Regular.ttf")
	if c is Font:
		font_body = c
	var d = load("res://assets/fonts/ShareTechMono-Regular.ttf")
	if d is Font:
		font_mono = d


func _load_levels() -> void:
	var f: FileAccess = FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("levels.json missing")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		data = parsed
		notes = data.get("notes", [])
		chapters = data.get("chapters", [])
		levels = data.get("campaign", [])
		daily = data.get("daily", [])
		for d in daily:
			var dd: Dictionary = d
			daily_by_key[str(dd.get("date", ""))] = dd


func _normalize_progress() -> void:
	if typeof(progress) != TYPE_DICTIONARY:
		progress = {}
	for k in ["solved", "ratings", "taps", "daily", "seen"]:
		if typeof(progress.get(k)) != TYPE_DICTIONARY:
			progress[k] = {}
	var st = progress.get("settings")
	if typeof(st) != TYPE_DICTIONARY:
		st = {}
		progress["settings"] = st
	var std: Dictionary = st
	if typeof(std.get("sound")) != TYPE_BOOL:
		std["sound"] = true
	if typeof(progress.get("current")) != TYPE_FLOAT and typeof(progress.get("current")) != TYPE_INT:
		progress["current"] = 0
	if typeof(progress.get("coach_seen")) != TYPE_BOOL:
		progress["coach_seen"] = false


func _load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				progress = parsed
	_normalize_progress()


func _write_save() -> void:
	_normalize_progress()
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(progress))


func _sound_on() -> bool:
	var st: Dictionary = progress.get("settings", {})
	return bool(st.get("sound", true))


func _setup_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "LoomTones"
	add_child(audio_player)
	streams["tick0"] = _make_wav([587.33, 659.25], 0.035, 0.11, "soft")
	streams["clack1"] = _make_wav([196.0, 164.81], 0.060, 0.19, "reed")
	streams["snag"] = _make_wav([123.47, 110.0], 0.090, 0.15, "soft")
	streams["chime"] = _make_wav([392.0, 493.88, 587.33], 0.11, 0.20, "bell")


func _make_wav(freqs: Array, step: float, vol: float, timbre: String = "soft") -> AudioStreamWAV:
	var rate := 22050
	var total := int(float(freqs.size()) * step * rate)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(total * 2)
	for i in range(total):
		var t: float = float(i) / float(rate)
		var idx: int = min(int(t / step), freqs.size() - 1)
		var f: float = float(freqs[idx])
		var local: float = fmod(t, step) / step
		var env: float = (1.0 - local) * 0.8 + 0.06
		var s: float = sin(TAU * f * t)
		if timbre == "bell":
			s = s * 0.70 + sin(TAU * f * 2.0 * t) * 0.20 + sin(TAU * f * 3.0 * t) * 0.08
		elif timbre == "reed":
			s = s * 0.80 + sin(TAU * f * 2.0 * t) * 0.16
		else:
			s = s * 0.86 + sin(TAU * f * 2.0 * t) * 0.09
		var v: int = int(clamp(s * vol * env, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, v)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav


func _play(kind: String) -> void:
	if not _sound_on() or audio_player == null:
		return
	var s = streams.get(kind)
	if s is AudioStreamWAV:
		audio_player.stream = s
		audio_player.play()


func _today() -> String:
	if today_override != "":
		return today_override
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func _pretty_date(t: String) -> String:
	if t.length() < 10:
		return t
	var months: Array = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi: int = int(t.substr(5, 2)) - 1
	if mi < 0 or mi > 11:
		mi = 0
	return "%s %s %s" % [t.substr(8, 2), months[mi], t.substr(0, 4)]


func _today_pretty() -> String:
	return _pretty_date(daily_date if is_daily and daily_date != "" else _today())


func _process(delta: float) -> void:
	clock_t += delta
	tap_pulse_t = maxf(0.0, tap_pulse_t - delta)
	solved_pulse_t = maxf(0.0, solved_pulse_t - delta)
	if reset_armed_t > 0.0:
		reset_armed_t = maxf(0.0, reset_armed_t - delta)
	queue_redraw()


func _go_coach() -> void:
	screen = "coach"
	message = ""
	queue_redraw()


func _go_title() -> void:
	screen = "title"
	message = ""
	queue_redraw()


func _go_manual(from_screen: String = "title") -> void:
	manual_from = from_screen
	screen = "manual"
	message = ""
	queue_redraw()


func _go_index(chapter: int = -1) -> void:
	if chapter >= 0:
		chapter_view = clampi(chapter, 0, chapters.size() - 1)
	elif not level.is_empty():
		chapter_view = clampi(int(level.get("chapter", level_index / 15)), 0, maxi(0, chapters.size() - 1))
	else:
		chapter_view = clampi(int(progress.get("current", 0)) / 15, 0, maxi(0, chapters.size() - 1))
	screen = "index"
	message = ""
	queue_redraw()


func _go_notes(page: int = 0) -> void:
	notes_page = clampi(page, 0, 1)
	screen = "notes"
	message = ""
	queue_redraw()


func _go_detail(idx: int) -> void:
	note_detail = idx
	screen = "detail"
	message = ""
	queue_redraw()


func _go_settings() -> void:
	screen = "settings"
	message = ""
	queue_redraw()


func _first_unsolved() -> int:
	for i in range(levels.size()):
		var k: String = str(levels[i].get("id", "pattern_%02d" % (i + 1)))
		if not bool(progress["solved"].get(k, false)):
			return i
	return 0


func _open_first() -> void:
	progress["coach_seen"] = true
	_write_save()
	_start_level(_first_unsolved(), true)


func _clear_ui_state() -> void:
	hint_idx = -1
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	solved_pulse_t = 0.0


func _set_fresh() -> void:
	eng = E.new(level)
	solved = false
	failed = false
	run_rating = ""
	message = ""
	message_kind = "hint"
	_clear_ui_state()


func _stored_taps_for(key: String, par_v: int, r: String) -> int:
	var best_t: int = int(progress["taps"].get(key, -1))
	if best_t >= 0:
		return best_t
	if r == E.TRUE_RATING:
		return par_v
	if r == E.STEADY_RATING:
		return par_v + 2
	if r == E.STRAINED_RATING:
		return par_v + 5
	return par_v


func _load_solved_view() -> void:
	eng = E.new(level)
	eng.values = eng.solution.duplicate()
	var par_v: int = int(level.get("par", eng.par))
	if is_daily:
		eng.taps = _stored_taps_for("", par_v, stored_rating)
	else:
		var key: String = str(level.get("id", "pattern_%02d" % (level_index + 1)))
		eng.taps = _stored_taps_for(key, par_v, stored_rating)
	eng.locked = false
	eng.event_message = E.MSG_SOLVED
	solved = true
	failed = false
	run_rating = stored_rating
	message = ""
	message_kind = "success"
	_clear_ui_state()


func _start_level(idx: int, fresh: bool = false) -> void:
	if idx < 0 or idx >= levels.size():
		return
	level_index = idx
	level = levels[idx]
	is_daily = false
	daily_date = ""
	chapter_view = clampi(int(level.get("chapter", 0)), 0, maxi(0, chapters.size() - 1))
	stored_rating = ""
	_set_fresh()
	if not fresh:
		var key: String = str(level.get("id", "pattern_%02d" % (level_index + 1)))
		if bool(progress["solved"].get(key, false)):
			stored_rating = str(progress["ratings"].get(key, ""))
			_load_solved_view()
	if not solved:
		message = eng.status_message()
		message_kind = "hint"
	progress["current"] = level_index
	_write_save()
	screen = "game"
	_play("tick0")
	queue_redraw()


func _start_daily(fresh: bool = false) -> void:
	var wanted: String = _today()
	if daily_by_key.has(wanted):
		daily_date = wanted
	elif daily.size() > 0:
		var d0: Dictionary = daily[0]
		daily_date = str(d0.get("date", "2027-01-01"))
	else:
		return
	var src: Dictionary = daily_by_key[daily_date]
	level = src.duplicate(true)
	level["name"] = "Daily Weave"
	level["chapter"] = 0
	is_daily = true
	level_index = -1
	stored_rating = ""
	_set_fresh()
	if not fresh and str(progress["daily"].get(daily_date, "")) != "":
		stored_rating = str(progress["daily"].get(daily_date, ""))
		_load_solved_view()
	if not solved:
		message = "TODAY'S WEAVE. SET EVERY THREAD."
		message_kind = "hint"
	screen = "game"
	_play("tick0")
	queue_redraw()


func _message_kind_for(text: String, fallback: String = "info") -> String:
	if text.begins_with("TAPS SPENT") or text.begins_with("THREE ") or text.contains(" TOO MANY"):
		return "warn"
	if text.begins_with("WEAVE COMPLETE"):
		return "success"
	if text.begins_with("GIVEN THREAD") or text.begins_with("NOTHING TO UNDO") or text.begins_with("FRAME RESET"):
		return "hint"
	return fallback


func _tap_cell(idx: int) -> void:
	if eng == null or solved or failed:
		return
	var ok: bool = eng.tap_cell(idx)
	tap_pulse_idx = idx
	tap_pulse_t = 0.28
	hint_idx = -1
	if ok:
		if eng.is_solved():
			_on_solved()
			return
		message = eng.status_message()
		message_kind = _message_kind_for(message, "info")
		var val: int = int(eng.values[idx])
		if val == 0:
			_play("tick0")
		elif val == 1:
			_play("clack1")
		else:
			_play("snag")
	else:
		if eng.locked:
			failed = true
			message = E.MSG_LOCKED
			message_kind = "warn"
			_play("snag")
		else:
			message = eng.status_message()
			message_kind = _message_kind_for(message, "info")
			_play("snag")
	queue_redraw()


func _on_solved() -> void:
	solved = true
	failed = false
	hint_idx = -1
	var r: String = eng.rating()
	run_rating = r
	if is_daily:
		var old_d: String = str(progress["daily"].get(daily_date, ""))
		if _rating_rank(r) >= _rating_rank(old_d):
			progress["daily"][daily_date] = r
			stored_rating = r
		else:
			stored_rating = old_d
	else:
		var key: String = str(level.get("id", "pattern_%02d" % (level_index + 1)))
		progress["solved"][key] = true
		var old: String = str(progress["ratings"].get(key, ""))
		if _rating_rank(r) >= _rating_rank(old):
			progress["ratings"][key] = r
			stored_rating = r
		else:
			stored_rating = old
		var oldt: int = int(progress["taps"].get(key, 99999))
		if eng.taps < oldt:
			progress["taps"][key] = eng.taps
		var lid: String = str(level.get("note", ""))
		if lid != "":
			progress["seen"][lid] = true
	_write_save()
	message = E.MSG_SOLVED
	message_kind = "success"
	solved_pulse_t = 0.9
	_play("chime")
	queue_redraw()


func _rating_rank(r: String) -> int:
	if r == E.TRUE_RATING:
		return 3
	if r == E.STEADY_RATING:
		return 2
	if r == E.STRAINED_RATING:
		return 1
	if r == E.SNAGGED_RATING:
		return 0
	return -1


func _undo() -> void:
	if eng == null or solved:
		return
	if not eng.undo():
		message = "NOTHING TO UNDO."
		message_kind = "hint"
		_play("snag")
		queue_redraw()
		return
	failed = eng.locked
	hint_idx = -1
	run_rating = ""
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	message = eng.status_message()
	message_kind = _message_kind_for(message, "hint")
	_play("tick0")
	queue_redraw()


func _restart() -> void:
	if eng == null or solved:
		return
	eng.restart()
	failed = false
	run_rating = ""
	hint_idx = -1
	tap_pulse_t = 0.0
	tap_pulse_idx = -1
	message = eng.status_message()
	message_kind = "hint"
	_play("snag")
	queue_redraw()


func _hint_cell_calc() -> int:
	if eng == null:
		return -1
	for i in range(eng.n):
		var v: int = int(eng.values[i])
		if v != -1 and v != int(eng.solution[i]):
			return i
	for i in range(eng.n):
		if int(eng.values[i]) == -1:
			return i
	return -1


func _hint() -> void:
	if eng == null or solved or failed:
		return
	hint_idx = _hint_cell_calc()
	message = eng.hint()
	message_kind = "hint"
	_play("tick0")
	queue_redraw()


func _conflict_cells() -> Dictionary:
	var out: Dictionary = {}
	if eng == null:
		return out
	var vals: Array = eng.values
	var rows: int = eng.rows
	var cols: int = eng.cols
	for r in range(rows):
		var base: int = r * cols
		for c in range(cols - 2):
			var a: int = int(vals[base + c])
			if a != -1 and a == int(vals[base + c + 1]) and a == int(vals[base + c + 2]):
				out[base + c] = true
				out[base + c + 1] = true
				out[base + c + 2] = true
	for c in range(cols):
		for r in range(rows - 2):
			var a2: int = int(vals[r * cols + c])
			if a2 != -1 and a2 == int(vals[(r + 1) * cols + c]) and a2 == int(vals[(r + 2) * cols + c]):
				out[r * cols + c] = true
				out[(r + 1) * cols + c] = true
				out[(r + 2) * cols + c] = true
	var half_cols: int = cols / 2
	var half_rows: int = rows / 2
	for r in range(rows):
		var z: Array = []
		var o: Array = []
		for c in range(cols):
			var idx: int = r * cols + c
			var v: int = int(vals[idx])
			if v == 0:
				z.append(idx)
			elif v == 1:
				o.append(idx)
		if z.size() > half_cols:
			for idx2 in z:
				out[int(idx2)] = true
		if o.size() > half_cols:
			for idx3 in o:
				out[int(idx3)] = true
	for c in range(cols):
		var z2: Array = []
		var o2: Array = []
		for r in range(rows):
			var idx4: int = r * cols + c
			var v2: int = int(vals[idx4])
			if v2 == 0:
				z2.append(idx4)
			elif v2 == 1:
				o2.append(idx4)
		if z2.size() > half_rows:
			for idx5 in z2:
				out[int(idx5)] = true
		if o2.size() > half_rows:
			for idx6 in o2:
				out[int(idx6)] = true
	return out


func _on_button(id: String) -> void:
	if id == "coach_start" or id == "begin" or id == "manual_start":
		_open_first()
	elif id == "daily":
		_start_daily()
	elif id == "index" or id == "to_index" or id == "pages":
		_go_index()
	elif id == "notes":
		_go_notes(0)
	elif id == "manual":
		_go_manual("title")
	elif id == "manual_game":
		_go_manual("game")
	elif id == "manual_back":
		if manual_from == "game" and not level.is_empty():
			screen = "game"
			message = ""
		else:
			_go_title()
	elif id == "settings":
		_go_settings()
	elif id == "ch_prev" or id == "index_prev":
		chapter_view = clampi(chapter_view - 1, 0, chapters.size() - 1)
		_play("tick0")
	elif id == "ch_next" or id == "index_next":
		chapter_view = clampi(chapter_view + 1, 0, chapters.size() - 1)
		_play("tick0")
	elif id.begins_with("ch:"):
		chapter_view = clampi(int(id.substr(3)), 0, chapters.size() - 1)
		_play("tick0")
	elif id.begins_with("lvl:"):
		_start_level(int(id.substr(4)))
	elif id.begins_with("cell:"):
		_tap_cell(int(id.substr(5)))
	elif id == "undo":
		_undo()
	elif id == "restart":
		_restart()
	elif id == "hint":
		_hint()
	elif id == "replay":
		if is_daily:
			_start_daily(true)
		else:
			_start_level(level_index, true)
	elif id == "next":
		if is_daily:
			_go_title()
		elif level_index + 1 < levels.size():
			_start_level(level_index + 1)
		else:
			_go_index()
	elif id == "notes_prev":
		notes_page = clampi(notes_page - 1, 0, 1)
		_play("tick0")
	elif id == "notes_next":
		notes_page = clampi(notes_page + 1, 0, 1)
		_play("tick0")
	elif id == "notes_back":
		_go_title()
	elif id.begins_with("note:"):
		var ni: int = int(id.substr(5))
		if ni >= 0 and ni < notes.size():
			var nd: Dictionary = notes[ni]
			var lid: String = str(nd.get("id", ""))
			if bool(progress["seen"].get(lid, false)):
				_go_detail(ni)
			else:
				var fl: int = int(NOTE_PATTERNS[clampi(ni, 0, NOTE_PATTERNS.size() - 1)])
				message = "SEALED. WEAVE PATTERN %02d TO OPEN." % fl
				message_kind = "warn"
				_play("snag")
	elif id == "detail_back" or id == "detail_pages":
		_go_notes(notes_page)
	elif id == "back_title" or id == "back_settings" or id == "index_back":
		_go_title()
	elif id == "sound":
		progress["settings"]["sound"] = not _sound_on()
		_write_save()
		_play("tick0")
	elif id == "erase":
		if reset_armed_t > 0.0:
			var keep_sound: bool = _sound_on()
			progress = {"solved": {}, "ratings": {}, "taps": {}, "daily": {}, "seen": {}, "settings": {"sound": keep_sound}, "current": 0, "coach_seen": true}
			_write_save()
			reset_armed_t = 0.0
			message = "PROGRESS ERASED."
			message_kind = "hint"
			_play("tick0")
		else:
			reset_armed_t = 3.0
			message = "TAP AGAIN WITHIN 3 SECONDS TO ERASE ALL PROGRESS."
			message_kind = "warn"
			_play("snag")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer_down(event.position)
		accept_event()
	elif event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
		accept_event()


func _pointer_down(pos: Vector2) -> void:
	for id in buttons.keys():
		var r: Rect2 = buttons[id]
		if r.has_point(pos):
			_on_button(str(id))
			return
	for hitv in cell_hits:
		var h: Dictionary = hitv
		var hr: Rect2 = h.get("rect", Rect2())
		if hr.has_point(pos):
			_on_button("cell:%d" % int(h.get("idx", -1)))
			return


func _panel(rect: Rect2, fill: Color = PANEL, border: Color = LINE, border_w: float = 1.0) -> void:
	draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 3.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.30), true)
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, border_w)


func _button(id: String, rect: Rect2, label: String, style: String = "secondary", fsize: int = 10) -> void:
	buttons[id] = rect
	var fill: Color = PANEL_HI
	var border: Color = LINE
	var fg: Color = TEXT
	if style == "primary":
		fill = GOLD
		border = PAPER_HI
		fg = INK
	elif style == "secondary":
		fill = PANEL_HI
		border = LINE
		fg = TEXT
	elif style == "ghost":
		fill = PANEL
		border = LINE
		fg = MUTED
	elif style == "danger":
		fill = GOLD_DK
		border = GOLD
		fg = PAPER_HI
	elif style == "tab":
		fill = PANEL
		border = LINE
		fg = MUTED
	draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 3.0, rect.size.x, rect.size.y), Color(0, 0, 0, 0.28), true)
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 1.2)
	if label != "":
		draw_string(font_mono, Vector2(rect.position.x, rect.position.y + rect.size.y * 0.5 + float(fsize) * 0.34), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, fsize, fg)


func _draw_bg(w: float, h: float) -> void:
	draw_rect(Rect2(0, 0, w, h), BG, true)
	var y: float = 20.0
	while y < h:
		draw_line(Vector2(0, y), Vector2(w, y), Color(BG2, 0.90), 1.0)
		y += 30.0
	var x: float = 14.0
	while x < w:
		draw_line(Vector2(x, 0), Vector2(x, y - 10.0), Color(PANEL, 0.36), 1.0)
		x += 34.0
	var y2: float = 20.0
	while y2 < h:
		var x2: float = 14.0
		while x2 < w:
			draw_circle(Vector2(x2, y2), 1.1, Color(GOLD, 0.16))
			x2 += 68.0
		y2 += 60.0
	draw_circle(Vector2(w * 0.5, h * 0.40), minf(w, h) * 0.54, Color(BLUE, 0.055))
	draw_arc(Vector2(w * 0.5, h * 0.40), minf(w, h) * 0.47, 0.0, TAU, 64, Color(GOLD, 0.09), 1.2, true)


func _wrap_lines(text: String, font: Font, fsize: int, max_w: float) -> Array:
	var out: Array = []
	var words: PackedStringArray = text.split(" ")
	var line := ""
	for word in words:
		var trial: String = word if line == "" else line + " " + word
		if font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > max_w and line != "":
			out.append(line)
			line = word
		else:
			line = trial
	if line != "":
		out.append(line)
	return out


func _draw_wrapped(text: String, pos: Vector2, font: Font, fsize: int, color: Color, max_w: float, line_h: float) -> float:
	var lines: Array = _wrap_lines(text, font, fsize, max_w)
	var y: float = pos.y
	for line in lines:
		draw_string(font, Vector2(pos.x, y), str(line), HORIZONTAL_ALIGNMENT_LEFT, max_w, fsize, color)
		y += line_h
	return y - pos.y


func _draw_header(w: float, title: String, sub: String = "", fsize: int = 21) -> void:
	draw_string(font_display, Vector2(0, 38.0), title, HORIZONTAL_ALIGNMENT_CENTER, w, fsize, GOLD)
	if sub != "":
		draw_string(font_mono, Vector2(0, 56.0), sub, HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)


func _rating_short(r: String) -> String:
	if r == E.TRUE_RATING:
		return "T"
	if r == E.STEADY_RATING:
		return "S"
	if r == E.STRAINED_RATING:
		return "R"
	return ""


func _draw_tile(rect: Rect2, val: int, given: bool, conflict: bool = false, hinted: bool = false) -> void:
	var cell: float = rect.size.x
	var inset: float = clampf(cell * 0.035, 1.0, 2.0)
	var tile: Rect2 = rect.grow(-inset)
	draw_rect(Rect2(tile.position.x + 1.2, tile.position.y + 2.0, tile.size.x, tile.size.y), Color(0, 0, 0, 0.28), true)
	var c: Vector2 = rect.get_center()
	if given:
		draw_rect(tile, PAPER_HI, true)
		draw_rect(tile, GOLD_DK, false, maxf(1.0, cell * 0.03))
		var pin_r: float = maxf(1.3, cell * 0.05)
		draw_circle(tile.position + Vector2(cell * 0.17, cell * 0.17), pin_r, GOLD_DK)
		draw_circle(tile.position + Vector2(cell * 0.17, cell * 0.17), pin_r * 0.45, GOLD)
		var fs: int = maxi(11, int(cell * 0.50))
		draw_string(font_display, Vector2(tile.position.x, c.y + float(fs) * 0.36), str(val), HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, fs, INK)
	else:
		draw_rect(tile, PANEL_DK, true)
		draw_rect(tile, Color(LINE, 0.62), false, maxf(1.0, cell * 0.025))
		if val == -1:
			var arm: float = cell * 0.085
			draw_line(c + Vector2(-arm, 0), c + Vector2(arm, 0), Color(LINE, 0.62), 1.0)
			draw_line(c + Vector2(0, -arm), c + Vector2(0, arm), Color(LINE, 0.62), 1.0)
			draw_circle(c, maxf(1.0, cell * 0.028), Color(GOLD, 0.36))
		elif val == 0:
			var rr: float = cell * 0.34
			draw_circle(c, rr, Color(BLUE, 0.24))
			draw_arc(c, rr, 0.0, TAU, 32, BLUE_HI, maxf(2.4, cell * 0.075), true)
			var fs0: int = maxi(10, int(cell * 0.44))
			draw_string(font_display, Vector2(tile.position.x, c.y + float(fs0) * 0.36), "0", HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, fs0, PAPER_HI)
		else:
			var rr1: float = cell * 0.35
			draw_circle(c + Vector2(0.0, cell * 0.03), rr1, Color(0, 0, 0, 0.30))
			draw_circle(c, rr1, RED)
			draw_arc(c, rr1, 0.0, TAU, 32, RED_HI, maxf(1.8, cell * 0.055), true)
			draw_line(c + Vector2(0.0, -rr1), c + Vector2(0.0, -cell * 0.43), RED_HI, maxf(1.2, cell * 0.04))
			draw_line(c + Vector2(0.0, rr1), c + Vector2(0.0, cell * 0.43), RED_HI, maxf(1.2, cell * 0.04))
			var fs1: int = maxi(10, int(cell * 0.44))
			draw_string(font_display, Vector2(tile.position.x, c.y + float(fs1) * 0.36), "1", HORIZONTAL_ALIGNMENT_CENTER, tile.size.x, fs1, PAPER_HI)
	if conflict:
		draw_rect(rect.grow(-1.0), WARNING, false, maxf(2.4, cell * 0.065))
	if hinted:
		var pulse: float = 0.58 + 0.34 * sin(clock_t * 7.0)
		draw_rect(rect.grow(-1.0), Color(GOLD, pulse), false, maxf(2.2, cell * 0.055))
		draw_rect(rect.grow(-2.0), Color(PAPER_HI, 0.35), false, 1.0)


func _draw_mini_demo(cx: float, cy: float, cell: float) -> void:
	var total: float = cell * 4.0
	var px0: float = cx - total * 0.5
	var py0: float = cy - total * 0.5
	var frame: Rect2 = Rect2(px0 - 6.0, py0 - 6.0, total + 12.0, total + 12.0)
	draw_rect(Rect2(frame.position.x + 2.0, frame.position.y + 3.0, frame.size.x, frame.size.y), Color(0, 0, 0, 0.30), true)
	draw_rect(frame, PANEL, true)
	draw_rect(frame, GOLD, false, 1.4)
	for rr in range(4):
		for cc in range(4):
			var idx: int = rr * 4 + cc
			var r: Rect2 = Rect2(px0 + float(cc) * cell, py0 + float(rr) * cell, cell, cell)
			_draw_tile(r, int(DEMO4[idx]), bool(DEMO4_GIVEN[idx]))


# ------------------------------------------------------------------ coach
func _draw_coach(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.26)
	var cw: float = minf(332.0, w - 28.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 36.0 + oy
	var ch: float = 492.0
	_panel(Rect2(cx, cy, cw, ch), PANEL, GOLD, 1.6)
	draw_rect(Rect2(cx + 7.0, cy + 7.0, cw - 14.0, ch - 14.0), Color(LINE, 0.9), false, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 28.0), "FIRST SHIFT  /  KESTREL LOOMS PATTERN ROOM", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, GOLD)
	draw_string(font_display, Vector2(cx, cy + 68.0), "TWO RULES.", HORIZONTAL_ALIGNMENT_CENTER, cw, 26, TEXT)
	draw_string(font_display, Vector2(cx, cy + 98.0), "ONE TRUE WEAVE.", HORIZONTAL_ALIGNMENT_CENTER, cw, 21, BLUE_HI)
	_draw_mini_demo(w * 0.5, cy + 168.0, 26.0)
	draw_string(font_mono, Vector2(cx, cy + 244.0), "A 4x4 TRUE WEAVE: TWO OF EACH, NO THREE.", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	_draw_wrapped(COACH_RULE, Vector2(cx + 24.0, cy + 276.0), font_body, 12, TEXT, cw - 48.0, 17.5)
	draw_string(font_mono, Vector2(cx, cy + 382.0), "EQUAL: HALF ZEROS, HALF ONES PER LINE", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, BLUE_HI)
	draw_string(font_mono, Vector2(cx, cy + 400.0), "NO THREE: NEVER THREE MATCHING IN A ROW", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, GOLD)
	draw_string(font_mono, Vector2(cx, cy + 452.0), "UNDO ANY TAP.  NO TIMER.  NO GUESSING.", HORIZONTAL_ALIGNMENT_CENTER, cw, 8, SUCCESS)
	_button("coach_start", Rect2((w - 272.0) * 0.5, cy + ch + 12.0, 272.0, 50.0), "OPEN THE FIRST WARP", "primary", 10)


# ------------------------------------------------------------------ title
func _draw_title_emblem(cx: float, cy: float, s: float) -> void:
	draw_circle(Vector2(cx, cy), 72.0 * s, Color(BLUE, 0.08))
	draw_circle(Vector2(cx, cy), 60.0 * s, Color(GOLD, 0.07))
	_draw_mini_demo(cx, cy, 29.0 * s)


func _draw_title(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.30)
	var solved_n: int = progress["solved"].size()
	var seen_n: int = progress["seen"].size()
	draw_string(font_mono, Vector2(0, 27.0), "COMPILE ERRORS  /  VOLUME II", HORIZONTAL_ALIGNMENT_CENTER, w, 8, GOLD)
	draw_string(font_display, Vector2(0, 92.0), "THE BIT", HORIZONTAL_ALIGNMENT_CENTER, w, 46, TEXT)
	draw_string(font_display, Vector2(0, 140.0), "LOOM", HORIZONTAL_ALIGNMENT_CENTER, w, 52, GOLD)
	draw_line(Vector2(w * 0.34, 153.0), Vector2(w * 0.66, 153.0), GOLD, 1.5)
	draw_circle(Vector2(w * 0.5, 153.0), 3.0, PAPER_HI)
	draw_string(font_mono, Vector2(0, 172.0), "BINARY PARITY LOGIC PUZZLE", HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	_draw_title_emblem(w * 0.5, 232.0 + oy, 0.86)
	var cw: float = minf(304.0, w - 40.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 298.0 + oy
	_panel(Rect2(cx, cy, cw, 50.0), PANEL, LINE, 1.0)
	draw_line(Vector2(cx + cw * 0.5, cy + 7.0), Vector2(cx + cw * 0.5, cy + 43.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx, cy + 23.0), "PATTERNS %d / 90" % solved_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 9, GOLD)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 23.0), "NOTES %d / 8" % seen_n, HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 9, BLUE_HI)
	draw_string(font_mono, Vector2(cx, cy + 39.0), "PATTERNS WOVEN", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	draw_string(font_mono, Vector2(cx + cw * 0.5, cy + 39.0), "PRESS NOTES OPENED", HORIZONTAL_ALIGNMENT_CENTER, cw * 0.5, 6, MUTED)
	var bx: float = (w - 276.0) * 0.5
	var by: float = 360.0 + oy
	var done_today: bool = str(progress["daily"].get(_today(), "")) != ""
	_button("begin", Rect2(bx, by, 276.0, 50.0), "BEGIN AT PATTERN 01", "primary", 10)
	_button("daily", Rect2(bx, by + 58.0, 276.0, 48.0), "DAILY WEAVE" + ("  /  DONE" if done_today else ""), "secondary", 10)
	var hw: float = 124.0
	var gap: float = 12.0
	var rx: float = (w - (hw * 2.0 + gap)) * 0.5
	_button("index", Rect2(rx, by + 114.0, hw, 46.0), "PATTERN INDEX", "secondary", 9)
	_button("notes", Rect2(rx + hw + gap, by + 114.0, hw, 46.0), "PRESS NOTES", "secondary", 9)
	_button("manual", Rect2(rx, by + 168.0, hw, 46.0), "HOW TO PLAY", "secondary", 9)
	_button("settings", Rect2(rx + hw + gap, by + 168.0, hw, 46.0), "SETTINGS", "secondary", 9)
	draw_string(font_mono, Vector2(0, minf(h - 14.0, 600.0 + oy)), "OFFLINE  /  NO ADS  /  NO ACCOUNTS  /  NO IAP", HORIZONTAL_ALIGNMENT_CENTER, w, 7, DIM)


# ------------------------------------------------------------------ manual
func _draw_manual(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.25)
	_draw_header(w, "HOW TO PLAY THE BIT LOOM", "FIVE THINGS TO KNOW", 17)
	var cw: float = minf(328.0, w - 32.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 74.0 + oy
	var ch: float = 486.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.32), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), GOLD_DK, false, 1.4)
	draw_line(Vector2(cx + 34.0, cy + 10.0), Vector2(cx + 34.0, cy + ch - 10.0), Color(GOLD_DK, 0.65), 1.0)
	var tx: float = cx + 46.0
	var tw: float = cw - 62.0
	var y: float = cy + 26.0
	var items: Array = [
		["1  TAP A BLANK CELL", "Tap any blank well to cycle 0, then 1, then blank. Each step costs one tap. Given threads on silk tiles never change."],
		["2  EQUAL THREADS", "Every row and column must hold the same number of zeros and ones: exactly half of each when the line is full."],
		["3  NEVER THREE", "No row or column may show three equal tokens in a row, even before the frame is finished."],
		["4  CONFLICTS AND HINTS", "A pale edge marks each broken line. HINT names a cell to clear or set and never costs a tap."],
		["5  PAR, BUDGET, RATINGS", "Par is the clean tap count. Ten spare taps are allowed. True Weave meets par, Steady is within par + 6; at the limit UNDO or RESTART."],
	]
	for it in items:
		var pair: Array = it
		draw_string(font_mono, Vector2(tx, y), str(pair[0]), HORIZONTAL_ALIGNMENT_LEFT, tw, 9, GOLD_DK)
		y += 16.0
		var used: float = _draw_wrapped(str(pair[1]), Vector2(tx, y), font_body, 10, INK, tw, 13.2)
		y += used + 8.0
	draw_string(font_mono, Vector2(tx, cy + ch - 15.0), "ONE UNIQUE WEAVE PER PATTERN.  NO TIMER.", HORIZONTAL_ALIGNMENT_LEFT, tw, 7, INK_SOFT)
	_button("manual_back", Rect2(18.0, cy + ch + 12.0, 116.0, 46.0), "BACK", "secondary", 10)
	_button("manual_start", Rect2(w - 190.0, cy + ch + 12.0, 172.0, 46.0), "START AT 01", "primary", 9)


# ------------------------------------------------------------------ index
func _draw_index(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.28)
	var solved_n: int = progress["solved"].size()
	_draw_header(w, "PATTERN INDEX", "%d OF 90 PATTERNS WOVEN  /  SIX CHAPTERS" % solved_n, 21)
	var gap: float = 7.0
	var tw: float = minf(104.0, (w - 24.0 - gap * 2.0) / 3.0)
	var total_w: float = tw * 3.0 + gap * 2.0
	var tx0: float = (w - total_w) * 0.5
	var ty0: float = 72.0 + oy
	for i in range(6):
		var col: int = i % 3
		var row: int = int(i / 3)
		var selected: bool = i == chapter_view
		var label: String = str(ROMANS[clampi(i, 0, ROMANS.size() - 1)])
		var st: String = "primary" if selected else "tab"
		_button("ch:%d" % i, Rect2(tx0 + float(col) * (tw + gap), ty0 + float(row) * 52.0, tw, 46.0), label, st, 11)
	var chd: Dictionary = chapters[clampi(chapter_view, 0, maxi(0, chapters.size() - 1))]
	var head_y: float = ty0 + 124.0
	draw_string(font_bold, Vector2(0, head_y), str(chd.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 18, BLUE_HI)
	draw_string(font_mono, Vector2(0, head_y + 17.0), "CHAPTER %s  /  15 PATTERNS" % str(ROMANS[clampi(chapter_view, 0, ROMANS.size() - 1)]), HORIZONTAL_ALIGNMENT_CENTER, w, 8, MUTED)
	var grid_top: float = head_y + 30.0
	var gw: float = minf(100.0, (w - 24.0 - 12.0) / 3.0)
	var gh: float = 44.0
	var gx0: float = (w - (gw * 3.0 + 12.0)) * 0.5
	for slot in range(15):
		var idx: int = chapter_view * 15 + slot
		if idx >= levels.size():
			continue
		var lv: Dictionary = levels[idx]
		var key: String = str(lv.get("id", "pattern_%02d" % (idx + 1)))
		var is_s: bool = bool(progress["solved"].get(key, false))
		var rating: String = str(progress["ratings"].get(key, ""))
		var style: String = "primary" if is_s else "secondary"
		var col2: int = slot % 3
		var row2: int = int(slot / 3)
		var x: float = gx0 + float(col2) * (gw + 6.0)
		var y2: float = grid_top + float(row2) * (gh + 6.0)
		_button("lvl:%d" % idx, Rect2(x, y2, gw, gh), "PATTERN %02d" % (idx + 1), style, 8)
		if is_s:
			var rs: String = _rating_short(rating)
			if rs != "":
				draw_circle(Vector2(x + gw - 12.0, y2 + 22.0), 7.0, INK)
				draw_string(font_mono, Vector2(x + gw - 19.0, y2 + 26.0), rs, HORIZONTAL_ALIGNMENT_CENTER, 14.0, 8, GOLD)
	var by: float = maxf(grid_top + 5.0 * 50.0 + 10.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("index_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9)
	_button("index_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9)
	_button("index_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9)


# ------------------------------------------------------------------ press notes
func _draw_notes_screen(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.28)
	var seen_n: int = progress["seen"].size()
	_draw_header(w, "PRESS NOTES", "%d OF 8 NOTES FILED  /  PAGE %d OF 2" % [seen_n, notes_page + 1], 21)
	var margin: float = 16.0
	var gap: float = 12.0
	var cw: float = (w - margin * 2.0 - gap) * 0.5
	var ch: float = 142.0
	var top: float = 80.0 + oy
	for k in range(4):
		var idx: int = notes_page * 4 + k
		if idx >= notes.size():
			continue
		var nd: Dictionary = notes[idx]
		var lid: String = str(nd.get("id", ""))
		var opened: bool = bool(progress["seen"].get(lid, false))
		var col: int = k % 2
		var row: int = int(k / 2)
		var x: float = margin + float(col) * (cw + gap)
		var y: float = top + float(row) * (ch + gap)
		_button("note:%d" % idx, Rect2(x, y, cw, ch), "", "secondary" if opened else "ghost", 10)
		draw_rect(Rect2(x, y, cw, ch), GOLD if opened else LINE, false, 1.0)
		var ecx: float = x + cw * 0.5
		var ecy: float = y + 42.0
		if opened:
			draw_circle(Vector2(ecx, ecy), 18.0, Color(BLUE, 0.30))
			draw_arc(Vector2(ecx, ecy), 18.0, 0.0, TAU, 28, BLUE_HI, 1.5, true)
			draw_line(Vector2(ecx - 9.0, ecy + 8.0), Vector2(ecx + 8.0, ecy - 8.0), PAPER_HI, 3.0, true)
			draw_circle(Vector2(ecx - 9.0, ecy + 8.0), 2.4, PAPER_HI)
			draw_circle(Vector2(ecx + 8.0, ecy - 8.0), 2.4, PAPER_HI)
		else:
			draw_arc(Vector2(ecx, ecy + 3.0), 13.0, 0.0, TAU, 28, DIM, 1.4, true)
			draw_rect(Rect2(ecx - 9.0, ecy + 1.0, 18.0, 14.0), PANEL_HI, true)
			draw_rect(Rect2(ecx - 9.0, ecy + 1.0, 18.0, 14.0), DIM, false, 1.0)
			draw_arc(Vector2(ecx, ecy - 4.0), 6.0, PI, TAU, 16, DIM, 1.4, true)
		draw_string(font_mono, Vector2(x, y + 78.0), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, cw, 7, GOLD if opened else DIM)
		if opened:
			var lines: Array = _wrap_lines(str(nd.get("title", "")), font_bold, 11, cw - 18.0)
			for li in range(mini(2, lines.size())):
				draw_string(font_bold, Vector2(x, y + 98.0 + float(li) * 15.0), str(lines[li]), HORIZONTAL_ALIGNMENT_CENTER, cw, 11, TEXT)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "OPEN", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, PAPER_HI)
		else:
			draw_string(font_bold, Vector2(x, y + 100.0), "SEALED", HORIZONTAL_ALIGNMENT_CENTER, cw, 12, MUTED)
			draw_string(font_mono, Vector2(x, y + ch - 12.0), "WEAVE PATTERN %02d" % int(NOTE_PATTERNS[clampi(idx, 0, NOTE_PATTERNS.size() - 1)]), HORIZONTAL_ALIGNMENT_CENTER, cw, 6, DIM)
	if message != "":
		draw_string(font_mono, Vector2(0, top + ch * 2.0 + gap + 24.0), message, HORIZONTAL_ALIGNMENT_CENTER, w, 7, GOLD)
	var by: float = maxf(top + ch * 2.0 + gap + 44.0, h - 76.0 - oy)
	by = minf(by, h - 60.0)
	_button("notes_back", Rect2((w - 328.0) * 0.5, by, 92.0, 46.0), "TITLE", "secondary", 9)
	_button("notes_prev", Rect2((w - 328.0) * 0.5 + 98.0, by, 112.0, 46.0), "PREV", "secondary", 9)
	_button("notes_next", Rect2((w - 328.0) * 0.5 + 216.0, by, 112.0, 46.0), "NEXT", "secondary", 9)


func _draw_detail(w: float, h: float) -> void:
	_draw_bg(w, h)
	var nd: Dictionary = notes[clampi(note_detail, 0, notes.size() - 1)]
	var oy: float = maxf(0.0, (h - 640.0) * 0.22)
	draw_string(font_mono, Vector2(0, 24.0 + oy), str(nd.get("kicker", "NOTE")), HORIZONTAL_ALIGNMENT_CENTER, w, 8, GOLD)
	draw_string(font_display, Vector2(0, 50.0 + oy), str(nd.get("title", "")), HORIZONTAL_ALIGNMENT_CENTER, w, 20, BLUE_HI)
	draw_line(Vector2(w * 0.36, 63.0 + oy), Vector2(w * 0.64, 63.0 + oy), BLUE_HI, 1.2)
	var cw: float = minf(328.0, w - 32.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 78.0 + oy
	var ch: float = 446.0
	draw_rect(Rect2(cx + 3.0, cy + 4.0, cw, ch), Color(0, 0, 0, 0.34), true)
	draw_rect(Rect2(cx, cy, cw, ch), PAPER, true)
	draw_rect(Rect2(cx, cy, cw, ch), GOLD_DK, false, 1.4)
	draw_line(Vector2(cx + 30.0, cy + 10.0), Vector2(cx + 30.0, cy + ch - 10.0), Color(GOLD_DK, 0.62), 1.0)
	var tx: float = cx + 44.0
	var tw: float = cw - 62.0
	var ty: float = cy + 30.0
	var paras: PackedStringArray = str(nd.get("body", "")).split("\n\n")
	for para in paras:
		if ty > cy + ch - 24.0:
			break
		ty += _draw_wrapped(str(para), Vector2(tx, ty), font_body, 11, INK, tw, 17.0)
		ty += 10.0
	draw_string(font_mono, Vector2(tx, cy + ch - 14.0), "THE BIT LOOM  /  PRESS NOTES", HORIZONTAL_ALIGNMENT_LEFT, tw, 7, INK_SOFT)
	_button("detail_back", Rect2(18.0, cy + ch + 12.0, 126.0, 46.0), "ALL NOTES", "secondary", 9)
	_button("detail_pages", Rect2(w - 144.0, cy + ch + 12.0, 126.0, 46.0), "RETURN TO NOTES", "primary", 8)


# ------------------------------------------------------------------ settings
func _draw_settings(w: float, h: float) -> void:
	_draw_bg(w, h)
	var oy: float = maxf(0.0, (h - 640.0) * 0.30)
	_draw_header(w, "SETTINGS", "KESTREL LOOMS KEEPS ITS OWN HOURS", 22)
	var cw: float = minf(316.0, w - 40.0)
	var cx: float = (w - cw) * 0.5
	var cy: float = 90.0 + oy
	_panel(Rect2(cx, cy, cw, 286.0), PANEL, LINE, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 27.0), "WEAVE SOUND", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, GOLD)
	draw_string(font_body, Vector2(cx + 20.0, cy + 45.0), "Soft thread ticks and wooden bobs, synthesized on device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("sound", Rect2(cx + 20.0, cy + 58.0, cw - 40.0, 48.0), "SOUND: " + ("ON" if _sound_on() else "OFF"), "secondary", 11)
	draw_line(Vector2(cx + 18.0, cy + 122.0), Vector2(cx + cw - 18.0, cy + 122.0), LINE, 1.0)
	draw_string(font_mono, Vector2(cx + 20.0, cy + 146.0), "PROGRESS", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 8, GOLD)
	draw_string(font_body, Vector2(cx + 20.0, cy + 164.0), "Patterns, ratings, daily weaves and notes stay on this device.", HORIZONTAL_ALIGNMENT_LEFT, cw - 40.0, 9, MUTED)
	_button("erase", Rect2(cx + 20.0, cy + 178.0, cw - 40.0, 48.0), "ERASE PROGRESS", "danger", 10)
	if reset_armed_t > 0.0:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "TAP AGAIN WITHIN 3 SECONDS TO ERASE ALL PROGRESS.", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, PAPER_HI)
	elif message != "":
		draw_string(font_mono, Vector2(cx, cy + 246.0), message, HORIZONTAL_ALIGNMENT_CENTER, cw, 7, GOLD)
	else:
		draw_string(font_mono, Vector2(cx, cy + 246.0), "OFFLINE  /  NO ACCOUNT  /  NO TRACKING", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	draw_string(font_mono, Vector2(cx, cy + 266.0), "NO ADS  /  NO IN-APP PURCHASES", HORIZONTAL_ALIGNMENT_CENTER, cw, 7, MUTED)
	_button("back_settings", Rect2((w - 170.0) * 0.5, cy + 310.0, 170.0, 46.0), "BACK TO TITLE", "primary", 9)


# ------------------------------------------------------------------ game board
func _draw_board(w: float, h: float, card_top: float, card_bottom: float, interactive: bool) -> void:
	var card_x: float = 2.0
	var card_w: float = w - 4.0
	var card_right: float = card_x + card_w
	board_rect = Rect2(card_x, card_top, card_w, card_bottom - card_top)
	draw_rect(Rect2(card_x + 3.0, card_top + 5.0, card_w, card_bottom - card_top), Color(0, 0, 0, 0.36), true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), PANEL, true)
	draw_rect(Rect2(card_x, card_top, card_w, card_bottom - card_top), GOLD, false, 1.5)
	draw_rect(Rect2(card_x + 4.0, card_top + 4.0, card_w - 8.0, card_bottom - card_top - 8.0), Color(LINE, 0.65), false, 1.0)
	var par_v: int = int(level.get("par", eng.par if eng != null else 0))
	var budget_v: int = int(level.get("budget", eng.budget if eng != null else 0))
	var taps_v: int = eng.taps if eng != null else 0
	draw_string(font_mono, Vector2(card_x + 12.0, card_top + 22.0), "TAPS %02d  /  PAR %02d  /  BUDGET %02d" % [taps_v, par_v, budget_v], HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.78, 8, GOLD)
	if eng != null:
		draw_string(font_mono, Vector2(card_right - 66.0, card_top + 22.0), "%d x %d" % [eng.rows, eng.cols], HORIZONTAL_ALIGNMENT_RIGHT, 54.0, 8, TEXT)
	draw_line(Vector2(card_x + 10.0, card_top + 30.0), Vector2(card_right - 10.0, card_top + 30.0), Color(LINE, 0.8), 1.0)
	if eng == null:
		return
	var rows: int = eng.rows
	var cols: int = eng.cols
	var area_top: float = card_top + 40.0
	var area_bottom: float = card_bottom - 30.0
	var avail_h: float = maxf(10.0, area_bottom - area_top)
	var cell_w: float = (w - 8.0) / float(cols)
	var cell_h_lim: float = avail_h / float(rows)
	var cell: float = minf(54.0, minf(cell_w, cell_h_lim))
	var grid_w: float = float(cols) * cell
	var grid_h: float = float(rows) * cell
	var start_x: float = (w - grid_w) * 0.5
	var start_y: float = area_top + maxf(0.0, (avail_h - grid_h) * 0.45)
	board_origin = Vector2(start_x, start_y)
	board_cell = cell
	var conflicts: Dictionary = _conflict_cells()
	for rr in range(rows):
		for cc in range(cols):
			var idx: int = rr * cols + cc
			var r: Rect2 = Rect2(start_x + float(cc) * cell, start_y + float(rr) * cell, cell, cell)
			if interactive:
				cell_hits.append({"idx": idx, "rect": r})
			var val: int = int(eng.values[idx])
			var given: bool = eng.is_given(idx)
			var is_conf: bool = conflicts.has(idx)
			var is_hint: bool = interactive and idx == hint_idx
			_draw_tile(r, val, given, is_conf, is_hint)
			if interactive and idx == tap_pulse_idx and tap_pulse_t > 0.0:
				draw_rect(r.grow(-0.6), Color(PAPER_HI, (tap_pulse_t / 0.28) * 0.75), false, 2.0)
	var leg_y: float = card_bottom - 18.0
	draw_line(Vector2(card_x + 10.0, leg_y - 8.0), Vector2(card_right - 10.0, leg_y - 8.0), Color(LINE, 0.65), 1.0)
	draw_string(font_mono, Vector2(card_x + 12.0, leg_y + 4.0), "0 RING  /  1 SOLID BOB  /  GOLD PIN GIVEN", HORIZONTAL_ALIGNMENT_LEFT, card_w * 0.80, 6, MUTED)
	draw_string(font_mono, Vector2(card_right - 72.0, leg_y + 4.0), "TAP TO CYCLE", HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 6, MUTED)


func _draw_game(w: float, h: float) -> void:
	_draw_bg(w, h)
	var ctrl_y: float = h - 56.0
	var msg_y: float = ctrl_y - 34.0
	var card_top: float = 64.0
	var card_bottom: float = msg_y - 6.0
	if is_daily:
		_button("back_title", Rect2(12.0, 10.0, 82.0, 46.0), "TITLE", "secondary", 8)
		draw_string(font_mono, Vector2(100.0, 24.0), "DAILY WEAVE  /  %s" % _today_pretty(), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, GOLD)
		draw_string(font_bold, Vector2(100.0, 46.0), "TODAY'S WEAVE", HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 17, BLUE_HI)
	else:
		_button("to_index", Rect2(12.0, 10.0, 82.0, 46.0), "INDEX", "secondary", 8)
		var ci: int = clampi(int(level.get("chapter", 0)), 0, ROMANS.size() - 1)
		draw_string(font_mono, Vector2(100.0, 24.0), "CHAPTER %s  /  PATTERN %02d / 90" % [str(ROMANS[ci]), level_index + 1], HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 7, GOLD)
		draw_string(font_bold, Vector2(100.0, 46.0), str(level.get("name", "Pattern")), HORIZONTAL_ALIGNMENT_LEFT, w - 112.0, 17, BLUE_HI)
	var interactive: bool = not solved and not failed
	_draw_board(w, h, card_top, card_bottom, interactive)
	if message != "" and not solved and not failed:
		var mcol: Color = TEXT
		if message_kind == "warn":
			mcol = WARNING
		elif message_kind == "success":
			mcol = SUCCESS
		elif message_kind == "hint":
			mcol = GOLD
		draw_string(font_mono, Vector2(12.0, msg_y + 19.0), message, HORIZONTAL_ALIGNMENT_CENTER, w - 24.0, 7, mcol)
	if solved:
		buttons.clear()
		cell_hits.clear()
		draw_rect(Rect2(2.0, card_top, w - 4.0, card_bottom - card_top), Color(BG, 0.66), true)
		var pw: float = minf(304.0, w - 32.0)
		var px: float = (w - pw) * 0.5
		var ph: float = minf(360.0, card_bottom - card_top - 20.0)
		var py: float = card_top + maxf(10.0, (card_bottom - card_top - ph) * 0.5)
		draw_rect(Rect2(px + 4.0, py + 6.0, pw, ph), Color(0, 0, 0, 0.44), true)
		draw_rect(Rect2(px, py, pw, ph), PANEL, true)
		draw_rect(Rect2(px, py, pw, ph), GOLD, false, 1.8)
		draw_rect(Rect2(px + 7.0, py + 7.0, pw - 14.0, ph - 14.0), Color(LINE, 0.95), false, 1.0)
		var scx: float = w * 0.5
		var scy: float = py + 60.0
		draw_circle(Vector2(scx, scy), 31.0, Color(BLUE, 0.20))
		draw_arc(Vector2(scx, scy), 32.0, 0.0, TAU, 40, BLUE_HI, 1.8, true)
		draw_line(Vector2(scx - 15.0, scy + 14.0), Vector2(scx + 14.0, scy - 14.0), PAPER_HI, 4.4, true)
		draw_circle(Vector2(scx - 15.0, scy + 14.0), 3.2, PAPER_HI)
		draw_circle(Vector2(scx + 14.0, scy - 14.0), 3.2, PAPER_HI)
		draw_string(font_display, Vector2(px, py + 122.0), "WEAVE COMPLETE", HORIZONTAL_ALIGNMENT_CENTER, pw, 23, GOLD)
		draw_string(font_mono, Vector2(px, py + 145.0), "EVERY ROW AND COLUMN BALANCED", HORIZONTAL_ALIGNMENT_CENTER, pw, 8, TEXT)
		draw_string(font_mono, Vector2(px, py + 172.0), run_rating, HORIZONTAL_ALIGNMENT_CENTER, pw, 11, SUCCESS if run_rating == E.TRUE_RATING else GOLD)
		draw_string(font_mono, Vector2(px, py + 194.0), "TAPS %d  /  PAR %d" % [eng.taps, int(level.get("par", 1))], HORIZONTAL_ALIGNMENT_CENTER, pw, 8, MUTED)
		draw_string(font_body, Vector2(px + 18.0, py + 220.0), "The pattern holds from selvage to selvage.", HORIZONTAL_ALIGNMENT_CENTER, pw - 36.0, 9, MUTED)
		var by: float = py + ph - 64.0
		if is_daily:
			_button("next", Rect2(px + 22.0, by, 116.0, 46.0), "DONE", "primary", 10)
			_button("replay", Rect2(px + pw - 138.0, by, 116.0, 46.0), "AGAIN", "secondary", 10)
		else:
			_button("next", Rect2(px + 18.0, by, 82.0, 46.0), "NEXT", "primary", 9)
			_button("replay", Rect2(px + 109.0, by, 82.0, 46.0), "AGAIN", "secondary", 8)
			_button("pages", Rect2(px + 200.0, by, 82.0, 46.0), "INDEX", "secondary", 8)
		return
	if failed:
		buttons.clear()
		cell_hits.clear()
		draw_rect(Rect2(2.0, card_top, w - 4.0, card_bottom - card_top), Color(BG, 0.60), true)
		var fw: float = minf(300.0, w - 40.0)
		var fx: float = (w - fw) * 0.5
		var fh: float = 244.0
		var fy: float = card_top + maxf(30.0, (card_bottom - card_top - fh) * 0.5)
		draw_rect(Rect2(fx + 4.0, fy + 6.0, fw, fh), Color(0, 0, 0, 0.44), true)
		draw_rect(Rect2(fx, fy, fw, fh), PANEL, true)
		draw_rect(Rect2(fx, fy, fw, fh), WARNING, false, 1.8)
		draw_string(font_display, Vector2(fx, fy + 58.0), "TAPS SPENT", HORIZONTAL_ALIGNMENT_CENTER, fw, 26, GOLD)
		draw_string(font_mono, Vector2(fx, fy + 84.0), "THE LOOM WAITS FOR A CLEANER WEAVE", HORIZONTAL_ALIGNMENT_CENTER, fw, 8, MUTED)
		draw_string(font_body, Vector2(fx + 24.0, fy + 118.0), "UNDO restores the last thread and exact taps,", HORIZONTAL_ALIGNMENT_CENTER, fw - 48.0, 10, TEXT)
		draw_string(font_body, Vector2(fx + 24.0, fy + 134.0), "or RESTART clears the frame.", HORIZONTAL_ALIGNMENT_CENTER, fw - 48.0, 10, TEXT)
		_button("undo", Rect2(fx + 20.0, fy + 170.0, 120.0, 46.0), "UNDO", "primary", 10)
		_button("restart", Rect2(fx + fw - 140.0, fy + 170.0, 120.0, 46.0), "RESTART", "secondary", 10)
		return
	var bw: float = minf(102.0, (w - 36.0 - 18.0) / 3.0)
	var bgap: float = 9.0
	var bx: float = (w - (bw * 3.0 + bgap * 2.0)) * 0.5
	_button("undo", Rect2(bx, ctrl_y, bw, 46.0), "UNDO", "secondary", 10)
	_button("hint", Rect2(bx + bw + bgap, ctrl_y, bw, 46.0), "HINT", "secondary", 10)
	_button("restart", Rect2(bx + (bw + bgap) * 2.0, ctrl_y, bw, 46.0), "RESTART", "secondary", 10)


func _draw() -> void:
	buttons.clear()
	cell_hits.clear()
	var w: float = size.x
	var h: float = size.y
	if screen == "coach":
		_draw_coach(w, h)
	elif screen == "title":
		_draw_title(w, h)
	elif screen == "manual":
		_draw_manual(w, h)
	elif screen == "index":
		_draw_index(w, h)
	elif screen == "game":
		_draw_game(w, h)
	elif screen == "notes":
		_draw_notes_screen(w, h)
	elif screen == "detail":
		_draw_detail(w, h)
	elif screen == "settings":
		_draw_settings(w, h)
