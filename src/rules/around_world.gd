extends RefCounted
## One symbol per settled throw, including gutters (A = ten standing).
## The record replays independently of bowling scores and the Career.
const ID := "puzzle.world.classic"
const FILE := "around-world-v1.dat"
const COUNTS := "0123456789A"
var target := 1
var pending_pins := 0 # Standing count carried into the second roll, zero on fresh racks.
var legacy_throws := 0 # Old saves played targets 1–9 on single rolls.
var trace := ""
var best := 0
var feedback := ""
var rack := {}
var path := ""
var streak := 0
var longest := 0
var conversions := 0
var closing_attempts := 0

func finished() -> bool:
	return target == 23

func label() -> String:
	if finished(): return "Board closed"
	if target == 21: return "Outer bull"
	if target == 22: return "Inner bull"
	return "Target %d" % target

func objective() -> String:
	if finished(): return medal()
	if pending_pins and target > 10:
		return "Clear all %d" % (20 - target) if target != 19 else "Clear the last pin"
	if target == 10 or target >= 20: return "Bowl a strike"
	var n := target if target < 10 else 20 - target
	return "Leave %d pin%s" % [n, "" if n == 1 else "s"]

func medal() -> String:
	if not finished(): return ""
	var throws := trace.length()
	if throws == 31: return "The Perfect 31"
	if throws <= 45: return "Diamond"
	if throws <= 60: return "Platinum"
	if throws <= 85: return "Gold"
	if throws <= 125: return "Silver"
	return "Bronze"

func settle(after: Dictionary) -> void:
	if finished(): return
	var count: int = after.standing.size()
	_record(count)
	rack = after.duplicate(true) if pending_pins else {}
	save()

func _record(count: int) -> void:
	trace += COUNTS[count]
	var was_second := pending_pins > 0
	pending_pins = 0
	var hit := false
	if target < 10:
		hit = count == target
		if not was_second and count > target and trace.length() > legacy_throws:
			pending_pins = count
			var needed := count - target
			feedback = "Knock down %d more" % needed
			return
	elif was_second:
		hit = count == 0
	elif target == 10 or target >= 20:
		hit = count == 0
		if target == 21: closing_attempts += 1
	elif count == 20 - target:
		pending_pins = count
		conversions += 1
		feedback = "Right leave · Convert now"
		return
	if hit:
		feedback = label() + " cleared"
		target += 1
		streak += 1
		longest = maxi(longest, streak)
		if finished() and (best == 0 or trace.length() < best):
			best = trace.length()
	else:
		streak = 0
		feedback = "Spare missed · Rebuild the leave" if was_second and target > 10 else "%d standing · Try again" % count
		if target >= 21:
			target = 21
			feedback = "Miss · Bulls reset"

func save() -> void:
	if path.is_empty(): return
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file:
		file.store_var([trace, rack, best, legacy_throws])
		file.flush()
		var ok := file.get_error() == OK
		file.close()
		if ok and DirAccess.rename_absolute(path + ".tmp", path) == OK: return
	push_warning("Could not save Around The World")
	feedback = "Save unavailable"

func restore(location: String) -> void:
	path = location
	if not FileAccess.file_exists(path): return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return
	var data = file.get_var(false)
	if not data is Array or data.size() not in [3, 4] or not data[0] is String or not data[1] is Dictionary or not data[2] is int: return
	if data[2] >= 31: best = data[2]
	var replay = get_script().new()
	if data.size() == 4 and not data[3] is int: return
	replay.legacy_throws = data[0].length() if data.size() == 3 else data[3]
	if replay.legacy_throws < 0 or replay.legacy_throws > data[0].length(): return
	for symbol in data[0]:
		var count := COUNTS.find(symbol)
		if count < 0 or replay.finished() or (replay.pending_pins and count > replay.pending_pins): return
		replay._record(count)
	if replay.pending_pins:
		var pins = data[1].get("standing")
		if not pins is Array or pins.size() != replay.pending_pins: return
		var seen := []
		for pin in pins:
			if not pin is Dictionary or not pin.get("position") is int or pin.position < 1 or pin.position > 10 or pin.position in seen: return
			if not pin.get("x") is float or not pin.get("f") is float or not is_finite(pin.x) or not is_finite(pin.f): return
			seen.append(pin.position)
		rack = data[1]
	target = replay.target
	pending_pins = replay.pending_pins
	legacy_throws = replay.legacy_throws
	trace = replay.trace
	streak = replay.streak
	longest = replay.longest
	conversions = replay.conversions
	closing_attempts = replay.closing_attempts
	feedback = replay.feedback
