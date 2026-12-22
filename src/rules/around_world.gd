extends RefCounted
## ASTRA-WORLD: Around The World, a fixed circuit on the practice lane.
## One symbol per settled throw, including gutters (A = ten standing).
## The record replays independently of bowling scores and the Career.
const ID := "puzzle.world.classic"
## Owner, 2026-12-21: "No roll cap. Just reset the rack when the player goes over."
## Version 2 replays traces by that rule; a version 1 file gives up only its best.
const FILE := "around-world-v2.dat"
const OLD_FILE := "around-world-v1.dat"
const COUNTS := "0123456789A"
var target := 1
var pending_pins := 0 # Standing count carried into the next roll, zero on fresh racks.
var converting := false # 11–19: the leave was exact; now clear the rack.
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
	if converting:
		return "Clear the last pin" if pending_pins == 1 else "Clear all %d" % pending_pins
	if target == 10 or target >= 20: return "Bowl a strike"
	var n := leave()
	return "Leave %d pin%s" % [n, "" if n == 1 else "s"]

## The standing count a leave target asks for (1–9, then 9 down to 1).
func leave() -> int:
	return target if target < 10 else 20 - target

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

## No roll cap: a leave target rolls on the same rack until exactly its count
## stands; one pin too many down sends the next roll to a fresh rack. At 11–19 the
## exact leave is then cleared with one roll (owner, 2026-12-21: "you should only
## get one roll for the spare conversion. Failure means re-rack."). 10, 20 and the
## bulls are strikes, one ball on a fresh rack.
func _record(count: int) -> void:
	trace += COUNTS[count]
	pending_pins = 0
	var hit := false
	var was_converting := converting
	if converting: # owner, 2026-12-21: "only get one roll for the spare conversion"
		hit = count == 0
	elif target == 10 or target >= 20:
		hit = count == 0
		if target == 21: closing_attempts += 1
	elif count > leave():
		pending_pins = count
		feedback = "Knock down %d more" % (count - leave())
		return
	elif count == leave():
		if target < 10:
			hit = true
		else:
			converting = true
			pending_pins = count
			conversions += 1
			feedback = "Right leave · One roll to clear"
			return
	converting = false
	if hit:
		feedback = label() + " cleared"
		target += 1
		streak += 1
		longest = maxi(longest, streak)
		if finished() and (best == 0 or trace.length() < best):
			best = trace.length()
	else:
		streak = 0
		var strike := target == 10 or target >= 20
		feedback = "%d standing · Try again" % count if strike else "Too many down · Fresh rack"
		if was_converting: feedback = "Spare missed · Fresh rack"
		if target >= 21:
			target = 21
			feedback = "Miss · Bulls reset"

## Owner, 2026-12-22: "After returning from a win, the selection menu should behave
## like it's a new game." A fresh circuit on the same save, keeping the best.
func restart() -> void:
	target = 1
	pending_pins = 0
	converting = false
	trace = ""
	feedback = ""
	rack = {}
	streak = 0
	longest = 0
	conversions = 0
	closing_attempts = 0
	save()

func save() -> void:
	if path.is_empty(): return
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file:
		file.store_var([trace, rack, best])
		file.flush()
		var ok := file.get_error() == OK
		file.close()
		if ok and DirAccess.rename_absolute(path + ".tmp", path) == OK: return
	push_warning("Could not save Around The World")
	feedback = "Save unavailable"

func restore(location: String) -> void:
	path = location
	var data = _read(path)
	if data == null:
		var old = _read(path.get_base_dir().path_join(OLD_FILE))
		if old != null and old[2] >= 31: best = old[2] # its trace followed the two-roll rule
		return
	if data[2] >= 31: best = data[2]
	var replay = get_script().new()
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
	converting = replay.converting
	trace = replay.trace
	streak = replay.streak
	longest = replay.longest
	conversions = replay.conversions
	closing_attempts = replay.closing_attempts
	feedback = replay.feedback

static func _read(file_path: String):
	if not FileAccess.file_exists(file_path): return null
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null: return null
	var data = file.get_var(false)
	if not data is Array or data.size() != 3 or not data[0] is String or not data[1] is Dictionary or not data[2] is int: return null
	return data
