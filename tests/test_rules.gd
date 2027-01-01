extends SceneTree
## Rule regression for Compile Errors: The Bit Loom (Book 19).

var checks := 0
var failures := 0
var shown := 0


func ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		if shown < 40:
			shown += 1
			push_error("FAIL: " + msg)


func load_data() -> Dictionary:
	var f := FileAccess.open("res://data/levels.json", FileAccess.READ)
	if f == null:
		push_error("cannot open levels.json")
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed as Dictionary


func test_dataset(data: Dictionary) -> void:
	var meta: Dictionary = data["meta"]
	ok(str(meta["title"]) == "Compile Errors: The Bit Loom", "title")
	ok(int(meta["book"]) == 19, "book 19")
	ok(int(meta["campaign_count"]) == 90, "campaign count 90")
	ok(int(meta["daily_count"]) == 366, "daily count 366")
	ok(str(meta["daily_start"]) == "2027-01-01", "daily start")
	ok(str(meta["daily_end"]) == "2028-01-01", "daily end")
	ok((data["chapters"] as Array).size() == 6, "six chapters")
	ok((data["notes"] as Array).size() == 8, "eight notes")
	ok((data["campaign"] as Array).size() == 90, "campaign array size")
	ok((data["daily"] as Array).size() == 366, "daily array size")
	ok((meta["chapter_titles"] as Array).size() == 6, "chapter titles")
	ok((data["campaign"][0]["rows"] as float) == 6.0, "tier one is 6x6")
	ok(int(data["campaign"][89]["rows"]) == 8 and int(data["campaign"][89]["cols"]) == 8, "final tier 8x8")
	for i in range(1, 367):
		var dm: Dictionary = data["daily"][i - 1]
		ok(int(dm["day"]) == i, "daily day index")
		ok(str(dm["id"]) == "daily_" + str(dm["date"]), "daily id/date")
		ok(int(dm["tier"]) == ((i - 1) % 3) + 1, "daily tier cycle")


func expected_par(p: Dictionary) -> int:
	var total := 0
	for i in range((p["givens"] as Array).size()):
		if int(p["givens"][i]) == -1:
			if int(p["solution"][i]) == 0:
				total += 1
			else:
				total += 2
	return total


func test_puzzle(p: Dictionary, eng_script, label: String, is_campaign: bool) -> void:
	var eng = eng_script.new(p)
	var rows := int(p["rows"])
	var cols := int(p["cols"])
	var n := rows * cols
	ok(int(eng.rows) == rows, label + " rows")
	ok(int(eng.cols) == cols, label + " cols")
	ok(int(eng.n) == n, label + " cell count")
	ok((eng.givens as Array).size() == n, label + " givens shape")
	ok((eng.values as Array).size() == n, label + " values shape")
	ok((eng.solution as Array).size() == n, label + " solution shape")
	ok(rows % 2 == 0 and cols % 2 == 0, label + " even dimensions")
	ok(int(eng.par) == expected_par(p), label + " par formula")
	ok(int(eng.par) == int(p["par"]), label + " par stored")
	ok(int(eng.budget) == int(eng.par) + 10, label + " budget par+10")
	ok(int(eng.taps) == 0 and not eng.locked and (eng.history as Array).is_empty(), label + " fresh transient state")
	# Cell-level invariants.
	var blank_count := 0
	var given_count := 0
	for i in range(n):
		var g := int(p["givens"][i])
		var s := int(p["solution"][i])
		ok(g == -1 or g == 0 or g == 1, label + " given symbol")
		ok(s == 0 or s == 1, label + " solution symbol")
		ok(g == -1 or g == s, label + " given matches solution")
		ok(int(eng.values[i]) == g, label + " initial value equals given")
		ok(int(eng.givens[i]) == g, label + " engine givens copy")
		ok(int(eng.solution[i]) == s, label + " engine solution copy")
		if g == -1:
			blank_count += 1
		else:
			given_count += 1
	ok(blank_count == int(p["blanks"]), label + " blanks count")
	ok(given_count == int(p["clues"]), label + " clues count")
	ok(given_count > 0 and blank_count > 0, label + " givens and blanks present")
	ok(not eng.is_solved(), label + " fresh board unsolved")
	ok(str(eng.status_message()) == str(eng.MSG_IDLE), label + " fresh status idle")
	ok(str(eng.rating()) == "", label + " fresh rating empty")
	# Hint is free and names the first blank's solution symbol.
	var state_before := str(eng.values) + str(eng.taps)
	var first_blank := -1
	for i in range(n):
		if int(eng.values[i]) == -1:
			first_blank = i
			break
	var h0 := str(eng.hint())
	var expect_h := "ROW %d COL %d: SET %d." % [first_blank / cols + 1, first_blank % cols + 1, int(p["solution"][first_blank])]
	ok(h0 == expect_h, label + " first hint " + h0)
	ok(str(eng.values) + str(eng.taps) == state_before, label + " hint is free")
	# Given tap is a free no-op; out-of-range taps are ignored.
	var first_given := -1
	for i in range(n):
		if int(eng.givens[i]) != -1:
			first_given = i
			break
	ok(not eng.tap_cell(first_given), label + " given tap refused")
	ok(int(eng.taps) == 0 and int(eng.values[first_given]) == int(eng.givens[first_given]), label + " given tap free")
	ok(str(eng.event_message) == str(eng.MSG_GIVEN), label + " given tap message")
	ok(str(eng.status_message()) == str(eng.MSG_GIVEN), label + " given status message")
	ok(not eng.tap_cell(-1) and not eng.tap_cell(n) and not eng.tap_cell(9999), label + " out of range refused")
	ok(int(eng.taps) == 0, label + " out of range free")
	ok(not eng.undo(), label + " fresh undo refused")
	ok(str(eng.event_message) == str(eng.MSG_EMPTY_UNDO), label + " empty undo message")
	# Clean solve through real taps only.
	var last_blank_idx := -1
	for i in range(n):
		if int(p["givens"][i]) == -1:
			last_blank_idx = i
	for i in range(n):
		if int(p["givens"][i]) != -1:
			ok(int(eng.values[i]) == int(eng.givens[i]), label + " given stays fixed")
			continue
		var target := int(p["solution"][i])
		var before_taps := int(eng.taps)
		if target == 0:
			ok(eng.tap_cell(i), label + " tap to zero accepted")
			ok(int(eng.values[i]) == 0, label + " blank to zero")
			ok(int(eng.taps) == before_taps + 1, label + " zero costs one tap")
		else:
			ok(eng.tap_cell(i), label + " first tap to one accepted")
			ok(int(eng.values[i]) == 0, label + " blank to zero on the way to one")
			ok(int(eng.taps) == before_taps + 1, label + " first step costs one tap")
			ok(eng.tap_cell(i), label + " second tap to one accepted")
			ok(int(eng.values[i]) == 1, label + " zero to one")
			ok(int(eng.taps) == before_taps + 2, label + " one costs two taps")
		ok(not eng.locked, label + " clean solve never locks")
		if i < last_blank_idx:
			ok(not eng.is_solved(), label + " not solved before final cell")
	ok(eng.is_solved(), label + " solved after clean taps")
	ok(int(eng.taps) == int(eng.par), label + " clean taps equal par")
	ok((eng.history as Array).size() == int(eng.par), label + " history length equals par")
	ok(str(eng.status_message()) == str(eng.MSG_SOLVED), label + " solved status")
	ok(str(eng.hint()) == str(eng.MSG_SOLVED), label + " solved hint")
	ok(str(eng.rating()) == str(eng.TRUE_RATING), label + " clean rating true weave")
	ok(eng.triple_violation(eng.values) == "" and eng.count_violation(eng.values) == "", label + " solved has no conflicts")
	# Rating thresholds on solved board.
	var saved_taps := int(eng.taps)
	eng.taps = int(eng.par) + 1
	ok(str(eng.rating()) == str(eng.STEADY_RATING), label + " par+1 steady")
	eng.taps = int(eng.par) + 6
	ok(str(eng.rating()) == str(eng.STEADY_RATING), label + " par+6 steady")
	eng.taps = int(eng.par) + 7
	ok(str(eng.rating()) == str(eng.STRAINED_RATING), label + " par+7 strained")
	eng.taps = int(eng.budget)
	ok(str(eng.rating()) == str(eng.STRAINED_RATING), label + " budget strained")
	eng.taps = int(eng.budget) + 1
	ok(str(eng.rating()) == str(eng.SNAGGED_RATING), label + " above budget snagged defensive")
	eng.taps = saved_taps
	# Undo the final tap, then redo it to return to solved.
	var last_idx := -1
	for i in range(n - 1, -1, -1):
		if int(eng.history[(eng.history as Array).size() - 1]["idx"]) == i:
			last_idx = i
			break
	var last_old := int(eng.history[(eng.history as Array).size() - 1]["old"])
	ok(eng.undo(), label + " undo after solve")
	ok(int(eng.taps) == int(eng.par) - 1, label + " undo restores taps")
	ok(int(eng.values[last_idx]) == last_old, label + " undo restores value")
	ok(not eng.is_solved(), label + " not solved after undo")
	ok(str(eng.rating()) == "", label + " rating empty after undo")
	ok(str(eng.hint()) == "ROW %d COL %d: SET %d." % [last_idx / cols + 1, last_idx % cols + 1, int(p["solution"][last_idx])] or int(eng.values[last_idx]) != -1, label + " hint after undo points to remaining work")
	# Redo the undone clean steps.
	if last_old == -1 and int(p["solution"][last_idx]) == 0:
		ok(eng.tap_cell(last_idx) and int(eng.values[last_idx]) == 0, label + " redo zero")
	elif last_old == 0 and int(p["solution"][last_idx]) == 1:
		ok(eng.tap_cell(last_idx) and int(eng.values[last_idx]) == 1, label + " redo one")
	ok(eng.is_solved(), label + " resynced after redo")
	if is_campaign:
		ok(str(p["id"]).begins_with("pattern_"), label + " campaign id prefix")
		ok((p["note"] as String).length() >= 0 if p.has("note") else true, label + " note field optional")
	# Restart fully resets.
	eng.restart()
	ok(int(eng.taps) == 0 and not eng.locked and (eng.history as Array).is_empty(), label + " restart clears transient state")
	ok(eng.values == eng.givens, label + " restart restores givens")
	ok(not eng.is_solved(), label + " restart unsolved")
	ok(str(eng.event_message) == str(eng.MSG_RESTART), label + " restart message")
	ok(str(eng.status_message()) == str(eng.MSG_RESTART), label + " restart status")


func synthetic_puzzle(rows: int, cols: int) -> Dictionary:
	var n := rows * cols
	var givens := []
	for i in range(n):
		givens.append(-1)
	return {"rows": rows, "cols": cols, "givens": givens, "solution": givens.duplicate(), "par": 1, "budget": 80}


func tap_sequence(eng, indices: Array) -> bool:
	for i in indices:
		if not eng.tap_cell(int(i)):
			return false
	return true


func test_synthetic(eng_script) -> void:
	# Cycle, events, undo and lock on a blank 6x6 frame with budget 80.
	var base := synthetic_puzzle(6, 6)
	var e = eng_script.new(base)
	ok(str(e.status_message()) == str(e.MSG_IDLE), "syn idle")
	ok(e.tap_cell(0), "syn tap blank to zero")
	ok(int(e.values[0]) == 0 and int(e.taps) == 1, "syn blank -> 0")
	ok(str(e.event_message) == "ROW 1 COL 1 SET TO 0.", "syn zero event")
	ok(str(e.status_message()) == "ROW 1 COL 1 SET TO 0.", "syn zero status")
	ok(e.tap_cell(0), "syn tap zero to one")
	ok(int(e.values[0]) == 1 and int(e.taps) == 2, "syn 0 -> 1")
	ok(str(e.event_message) == "ROW 1 COL 1 SET TO 1.", "syn one event")
	ok(e.tap_cell(0), "syn tap one to blank")
	ok(int(e.values[0]) == -1 and int(e.taps) == 3, "syn 1 -> blank")
	ok(str(e.event_message) == "ROW 1 COL 1 CLEARED.", "syn clear event")
	ok((e.history as Array).size() == 3, "syn history three")
	ok(e.undo(), "syn undo")
	ok(int(e.values[0]) == 1 and int(e.taps) == 2, "syn undo restores one")
	ok(str(e.event_message) == "ROW 1 COL 1 UNDONE.", "syn undo event")
	ok(e.undo() and e.undo(), "syn undo to start")
	ok(int(e.values[0]) == -1 and int(e.taps) == 0, "syn undo restores blank")
	ok(not e.undo(), "syn undo empty")
	ok(str(e.status_message()) == str(e.MSG_EMPTY_UNDO), "syn empty undo message")
	ok(e.tap_cell(0) and int(e.values[0]) == 0, "syn tap after empty undo")
	e.restart()
	ok(int(e.taps) == 0 and int(e.values[0]) == -1 and (e.history as Array).is_empty(), "syn restart")
	ok(str(e.status_message()) == str(e.MSG_RESTART), "syn restart status")
	# Triple violation in row, status priority over count, undo recovery.
	var tr = eng_script.new(base)
	ok(tap_sequence(tr, [0, 1, 2]), "syn triple row taps")
	ok(int(tr.values[0]) == 0 and int(tr.values[1]) == 0 and int(tr.values[2]) == 0, "syn row three zeros")
	ok(str(tr.triple_violation(tr.values)) == "THREE ZEROS IN ROW 1.", "syn row triple detection")
	ok(str(tr.count_violation(tr.values)) == "", "syn triple count clean")
	ok(str(tr.status_message()) == "THREE ZEROS IN ROW 1.", "syn triple status")
	ok(tr.tap_cell(3), "syn tap fourth zero")
	ok(int(tr.values[3]) == 0, "syn four zeros row")
	ok(str(tr.triple_violation(tr.values)) == "THREE ZEROS IN ROW 1.", "syn triple outranks overflow")
	ok(str(tr.status_message()) == "THREE ZEROS IN ROW 1.", "syn status priority triple")
	ok(tr.undo(), "syn undo overflow")
	ok(str(tr.triple_violation(tr.values)) == "THREE ZEROS IN ROW 1.", "syn back to triple")
	ok(tr.undo(), "syn undo triple")
	ok(str(tr.triple_violation(tr.values)) == "", "syn triple cleared")
	ok(str(tr.status_message()) == "ROW 1 COL 3 UNDONE.", "syn undo message shown")
	# Row triple of ones.
	var tr1 = eng_script.new(base)
	ok(tap_sequence(tr1, [0, 0, 1, 1, 2, 2]), "syn row ones taps")
	ok(int(tr1.values[0]) == 1 and int(tr1.values[1]) == 1 and int(tr1.values[2]) == 1, "syn row three ones")
	ok(str(tr1.triple_violation(tr1.values)) == "THREE ONES IN ROW 1.", "syn row ones detection")
	ok(str(tr1.status_message()) == "THREE ONES IN ROW 1.", "syn row ones status")
	# Column triple of zeros and ones.
	var tc = eng_script.new(base)
	ok(tap_sequence(tc, [0, 6, 12]), "syn col zero taps")
	ok(str(tc.triple_violation(tc.values)) == "THREE ZEROS IN COLUMN 1.", "syn col zero detection")
	ok(str(tc.status_message()) == "THREE ZEROS IN COLUMN 1.", "syn col zero status")
	var tc1 = eng_script.new(base)
	ok(tap_sequence(tc1, [0, 0, 6, 6, 12, 12]), "syn col ones taps")
	ok(str(tc1.triple_violation(tc1.values)) == "THREE ONES IN COLUMN 1.", "syn col ones detection")
	ok(str(tc1.status_message()) == "THREE ONES IN COLUMN 1.", "syn col ones status")
	# Row overflow without triple: 0 0 1 0 0 1 in row 1 (zeros 4 of 6).
	var ro = eng_script.new(base)
	ok(tap_sequence(ro, [0, 1, 2, 2, 3, 4, 5, 5]), "syn row overflow taps")
	ok(ro.values.slice(0, 6) == [0, 0, 1, 0, 0, 1], "syn row overflow pattern")
	ok(str(ro.triple_violation(ro.values)) == "", "syn row overflow no triple")
	ok(str(ro.count_violation(ro.values)) == "ROW 1 HAS TOO MANY ZEROS.", "syn row zeros overflow")
	ok(str(ro.status_message()) == "ROW 1 HAS TOO MANY ZEROS.", "syn row zeros overflow status")
	ok(ro.undo(), "syn undo row overflow first")
	ok(str(ro.count_violation(ro.values)) == "ROW 1 HAS TOO MANY ZEROS.", "syn row still overflow after one undo")
	ok(ro.undo(), "syn undo row overflow second")
	ok(str(ro.count_violation(ro.values)) == "ROW 1 HAS TOO MANY ZEROS.", "syn row still overflow after two undos")
	ok(ro.undo(), "syn undo row overflow third")
	ok(str(ro.count_violation(ro.values)) == "", "syn row overflow cleared after three undos")
	# Row overflow of ones: 1 1 0 1 1 0.
	var ro1 = eng_script.new(base)
	ok(tap_sequence(ro1, [0, 0, 1, 1, 2, 3, 3, 4, 4, 5]), "syn row ones overflow taps")
	ok(ro1.values.slice(0, 6) == [1, 1, 0, 1, 1, 0], "syn row ones overflow pattern")
	ok(str(ro1.triple_violation(ro1.values)) == "", "syn row ones overflow no triple")
	ok(str(ro1.count_violation(ro1.values)) == "ROW 1 HAS TOO MANY ONES.", "syn row ones overflow")
	ok(str(ro1.status_message()) == "ROW 1 HAS TOO MANY ONES.", "syn row ones overflow status")
	# Column overflow zeros without triple: col 1 = 0 0 1 0 0 1.
	var co = eng_script.new(base)
	ok(tap_sequence(co, [0, 6, 12, 12, 18, 24, 30, 30]), "syn col overflow taps")
	var colvals := []
	for r in range(6):
		colvals.append(int(co.values[r * 6]))
	ok(colvals == [0, 0, 1, 0, 0, 1], "syn col overflow pattern")
	ok(str(co.triple_violation(co.values)) == "", "syn col overflow no triple")
	ok(str(co.count_violation(co.values)) == "COLUMN 1 HAS TOO MANY ZEROS.", "syn col zeros overflow")
	ok(str(co.status_message()) == "COLUMN 1 HAS TOO MANY ZEROS.", "syn col zeros overflow status")
	# Column overflow ones: col 1 = 1 1 0 1 1 0.
	var co1 = eng_script.new(base)
	ok(tap_sequence(co1, [0, 0, 6, 6, 12, 18, 18, 24, 24, 30]), "syn col ones overflow taps")
	colvals = []
	for r in range(6):
		colvals.append(int(co1.values[r * 6]))
	ok(colvals == [1, 1, 0, 1, 1, 0], "syn col ones overflow pattern")
	ok(str(co1.triple_violation(co1.values)) == "", "syn col ones overflow no triple")
	ok(str(co1.count_violation(co1.values)) == "COLUMN 1 HAS TOO MANY ONES.", "syn col ones overflow")
	ok(str(co1.status_message()) == "COLUMN 1 HAS TOO MANY ONES.", "syn col ones overflow status")
	# Budget lock: par 5 -> budget 15. Fifteen taps allowed on one cell; sixteenth refused.
	var lp := synthetic_puzzle(6, 6)
	lp["par"] = 5
	lp["budget"] = 15
	var le = eng_script.new(lp)
	ok(int(le.budget) == 15, "syn lock budget setup")
	for k in range(15):
		ok(le.tap_cell(0), "syn lock tap accepted " + str(k))
	ok(int(le.taps) == 15 and not le.locked, "syn at budget not yet locked")
	ok(int(le.values[0]) == -1, "syn fifteen cycle steps return blank")
	ok(not le.tap_cell(0), "syn tap beyond budget refused")
	ok(le.locked and int(le.taps) == 15 and int(le.values[0]) == -1, "syn lock freezes state")
	ok(str(le.status_message()) == str(le.MSG_LOCKED), "syn lock status")
	ok(not le.tap_cell(5), "syn lock refuses other blank too")
	ok(int(le.taps) == 15 and int(le.values[5]) == -1, "syn locked other cell unchanged")
	ok(le.undo(), "syn undo unlocks")
	ok(not le.locked and int(le.taps) == 14, "syn undo clears lock and decrements")
	ok(int(le.values[0]) == 1, "syn undo restores previous symbol")
	ok(le.tap_cell(0), "syn tap allowed after unlock")
	ok(int(le.taps) == 15 and int(le.values[0]) == -1 and not le.locked, "syn cycle continues at budget")
	ok(not le.tap_cell(0) and le.locked, "syn relock at budget")
	le.restart()
	ok(int(le.taps) == 0 and not le.locked and (le.history as Array).is_empty(), "syn restart clears lock")
	ok(le.tap_cell(3), "syn tap works after restart unlock")
	# Hint precedence with wrong tile before blanks.
	var hp := {"rows": 6, "cols": 6, "par": 10, "budget": 20,
		"givens": [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
		"solution": [0, 1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]}
	# Simpler: use a dataset puzzle for hint precedence.
	var data := load_data()
	var p0: Dictionary = data["campaign"][0]
	var he = eng_script.new(p0)
	var first_blank := -1
	var sb := 0
	for i in range(int(he.n)):
		if int(he.givens[i]) == -1:
			first_blank = i
			sb = int(he.solution[i])
			break
	# Make the first blank wrong on purpose.
	ok(he.tap_cell(first_blank), "syn hint wrong first tap")
	if sb == 0:
		ok(he.tap_cell(first_blank), "syn hint wrong second tap")
		ok(int(he.values[first_blank]) == 1, "syn hint wrong tile is one")
		ok(str(he.hint()) == "ROW %d COL %d: CLEAR THE TILE." % [first_blank / 6 + 1, first_blank % 6 + 1], "syn hint clears wrong tile first")
		ok(he.tap_cell(first_blank), "syn hint cycle wrong tile to blank")
		ok(str(he.hint()) == "ROW %d COL %d: SET 0." % [first_blank / 6 + 1, first_blank % 6 + 1], "syn hint returns to first blank")
	else:
		ok(int(he.values[first_blank]) == 0, "syn hint wrong tile is zero")
		ok(str(he.hint()) == "ROW %d COL %d: CLEAR THE TILE." % [first_blank / 6 + 1, first_blank % 6 + 1], "syn hint clears wrong tile first")
		ok(he.tap_cell(first_blank), "syn hint cycle wrong zero to one")
		ok(he.tap_cell(first_blank), "syn hint cycle wrong one to blank")
		ok(str(he.hint()) == "ROW %d COL %d: SET 1." % [first_blank / 6 + 1, first_blank % 6 + 1], "syn hint returns to first blank")
	ok(he.undo(), "syn hint undo one")
	ok(he.undo(), "syn hint undo two")
	ok(he.undo(), "syn hint undo three")
	ok(int(he.taps) == 0 and int(he.values[first_blank]) == -1, "syn hint fully undone to blank")
	ok(str(he.hint()) == "ROW %d COL %d: SET %d." % [first_blank / 6 + 1, first_blank % 6 + 1, sb], "syn hint restored after undo")
	# Status priority: solved outranks a manually forced lock flag.
	var se = eng_script.new(p0)
	for i in range(int(se.n)):
		if int(se.givens[i]) == -1:
			var target := int(se.solution[i])
			se.tap_cell(i)
			if target == 1:
				se.tap_cell(i)
	ok(se.is_solved(), "syn solved board prepared")
	se.locked = true
	ok(str(se.status_message()) == str(se.MSG_SOLVED), "syn solved outranks locked")
	se.locked = false


func _init() -> void:
	var data := load_data()
	var eng_script = load("res://scripts/engine.gd")
	if data.is_empty() or eng_script == null:
		push_error("load failure")
		quit(1)
		return
	test_dataset(data)
	for pz in data["campaign"]:
		test_puzzle(pz, eng_script, str(pz["id"]), true)
	for pz in data["daily"]:
		test_puzzle(pz, eng_script, str(pz["id"]), false)
	test_synthetic(eng_script)
	print("RULE CHECKS: %d assertions, %d failures" % [checks, failures])
	if failures == 0:
		print("RULE TEST PASS")
		quit(0)
	else:
		quit(1)
