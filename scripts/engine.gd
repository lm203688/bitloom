extends RefCounted
## Pure rules for Compile Errors: The Bit Loom (Book 19).
## Puzzle family: Binairo / Takuzu binary parity grids. Every row and every
## column holds the same number of 0 and 1 symbols, and no row or column
## contains three equal symbols in a row. Givens are fixed. Tapping a blank
## cell cycles blank -> 0 -> 1 -> blank; every cycle step costs one tap.

const TRUE_RATING := "TRUE WEAVE"
const STEADY_RATING := "STEADY WEAVE"
const STRAINED_RATING := "STRAINED WEAVE"
const SNAGGED_RATING := "SNAGGED WEAVE"

const MSG_SOLVED := "WEAVE COMPLETE."
const MSG_LOCKED := "TAPS SPENT. UNDO A TAP OR RESTART."
const MSG_GIVEN := "GIVEN THREAD. TAP A BLANK CELL."
const MSG_IDLE := "TAP A BLANK CELL TO CYCLE 0 AND 1."
const MSG_EMPTY_UNDO := "NOTHING TO UNDO."
const MSG_RESTART := "FRAME RESET. START AGAIN."

var rows := 0
var cols := 0
var n := 0
var givens: Array = []
var solution: Array = []
var values: Array = []
var par := 0
var budget := 0
var taps := 0
var locked := false
var history: Array = []
var event_message := ""


func _init(p: Dictionary = {}) -> void:
	if not p.is_empty():
		load_puzzle(p)


func load_puzzle(p: Dictionary) -> void:
	rows = int(p["rows"])
	cols = int(p["cols"])
	n = rows * cols
	givens = []
	for x in p["givens"]:
		givens.append(int(x))
	solution = []
	for x in p["solution"]:
		solution.append(int(x))
	par = int(p.get("par", 0))
	budget = int(p.get("budget", par + 10))
	values = givens.duplicate()
	taps = 0
	locked = false
	history = []
	event_message = ""


func cell_index(r: int, c: int) -> int:
	if r < 0 or r >= rows or c < 0 or c >= cols:
		return -1
	return r * cols + c


func is_given(idx: int) -> bool:
	return idx >= 0 and idx < n and int(givens[idx]) != -1


func is_blank(idx: int) -> bool:
	return idx >= 0 and idx < n and int(values[idx]) == -1


func tap_cell(idx: int) -> bool:
	if idx < 0 or idx >= n:
		return false
	if locked:
		return false
	if int(givens[idx]) != -1:
		event_message = MSG_GIVEN
		return false
	if taps + 1 > budget:
		locked = true
		return false
	var old := int(values[idx])
	var nv := -1
	if old == -1:
		nv = 0
	elif old == 0:
		nv = 1
	else:
		nv = -1
	history.append({"idx": idx, "old": old})
	values[idx] = nv
	taps += 1
	var r := idx / cols + 1
	var c := idx % cols + 1
	if nv == -1:
		event_message = "ROW %d COL %d CLEARED." % [r, c]
	elif nv == 0:
		event_message = "ROW %d COL %d SET TO 0." % [r, c]
	else:
		event_message = "ROW %d COL %d SET TO 1." % [r, c]
	return true


func undo() -> bool:
	if history.is_empty():
		event_message = MSG_EMPTY_UNDO
		return false
	var item: Dictionary = history.pop_back()
	var idx := int(item["idx"])
	values[idx] = int(item["old"])
	taps -= 1
	locked = false
	var r := idx / cols + 1
	var c := idx % cols + 1
	event_message = "ROW %d COL %d UNDONE." % [r, c]
	return true


func restart() -> void:
	values = givens.duplicate()
	taps = 0
	locked = false
	history = []
	event_message = MSG_RESTART


func _symbol_word(sym: int) -> String:
	if sym == 0:
		return "ZEROS"
	return "ONES"


func triple_violation(vals: Array) -> String:
	for r in range(rows):
		var base := r * cols
		for c in range(cols - 2):
			var a := int(vals[base + c])
			if a != -1 and a == int(vals[base + c + 1]) and a == int(vals[base + c + 2]):
				return "THREE %s IN ROW %d." % [_symbol_word(a), r + 1]
	for c in range(cols):
		for r in range(rows - 2):
			var a := int(vals[r * cols + c])
			if a != -1 and a == int(vals[(r + 1) * cols + c]) and a == int(vals[(r + 2) * cols + c]):
				return "THREE %s IN COLUMN %d." % [_symbol_word(a), c + 1]
	return ""


func count_violation(vals: Array) -> String:
	var half_cols := cols / 2
	var half_rows := rows / 2
	for r in range(rows):
		var z := 0
		var o := 0
		for c in range(cols):
			var v := int(vals[r * cols + c])
			if v == 0:
				z += 1
			elif v == 1:
				o += 1
		if z > half_cols:
			return "ROW %d HAS TOO MANY ZEROS." % (r + 1)
		if o > half_cols:
			return "ROW %d HAS TOO MANY ONES." % (r + 1)
	for c in range(cols):
		var z := 0
		var o := 0
		for r in range(rows):
			var v := int(vals[r * cols + c])
			if v == 0:
				z += 1
			elif v == 1:
				o += 1
		if z > half_rows:
			return "COLUMN %d HAS TOO MANY ZEROS." % (c + 1)
		if o > half_rows:
			return "COLUMN %d HAS TOO MANY ONES." % (c + 1)
	return ""


func is_solved() -> bool:
	for i in range(n):
		if int(values[i]) == -1:
			return false
	if triple_violation(values) != "":
		return false
	if count_violation(values) != "":
		return false
	return true


func status_message() -> String:
	if is_solved():
		return MSG_SOLVED
	if locked:
		return MSG_LOCKED
	var tm := triple_violation(values)
	if tm != "":
		return tm
	var cm := count_violation(values)
	if cm != "":
		return cm
	if event_message != "":
		return event_message
	return MSG_IDLE


func rating() -> String:
	if not is_solved():
		return ""
	if taps <= par:
		return TRUE_RATING
	if taps <= par + 6:
		return STEADY_RATING
	if taps <= budget:
		return STRAINED_RATING
	return SNAGGED_RATING


func hint() -> String:
	if is_solved():
		return MSG_SOLVED
	for i in range(n):
		var v := int(values[i])
		if v != -1 and v != int(solution[i]):
			return "ROW %d COL %d: CLEAR THE TILE." % [i / cols + 1, i % cols + 1]
	for i in range(n):
		if int(values[i]) == -1:
			return "ROW %d COL %d: SET %d." % [i / cols + 1, i % cols + 1, int(solution[i])]
	return MSG_SOLVED
