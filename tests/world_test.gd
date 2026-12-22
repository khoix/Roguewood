extends RefCounted
## ASTRA-WORLD: the circuit's rules and its own save.
const Circuit = preload("res://src/rules/around_world.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")

static func roll(game, count: int) -> void:
	var rack := Lane.fresh_rack()
	rack.standing.resize(count)
	game.settle(rack)

static func run() -> Array[String]:
	var errors: Array[String] = []
	# Owner, 2026-12-21: no roll cap; too many down resets the rack.
	var leaves := Circuit.new()
	for n in range(1,10):
		roll(leaves,n-1)
		if leaves.pending_pins or leaves.target != n: errors.append("Too few standing should reset immediately")
		roll(leaves,10)
		roll(leaves,n-1)
		if leaves.pending_pins or leaves.target != n or not leaves.rack.is_empty(): errors.append("Going over on a carried rack resets it")
		roll(leaves,10)
		roll(leaves,n+1)
		if leaves.pending_pins != n+1 or leaves.rack.standing.size() != n+1 or leaves.target != n: errors.append("No roll cap: keep rolling on the rack at %d" % n)
		roll(leaves,n)
		if leaves.pending_pins or leaves.target != n+1: errors.append("A third roll can complete target %d" % n)
	var game := Circuit.new()
	roll(game,10)
	roll(game,0)
	if game.target != 1 or game.trace != "A0": errors.append("Wrong leaves count without advancing")
	for n in range(1,10): roll(game,n)
	roll(game,1)
	if game.target != 10 or game.pending_pins: errors.append("10 requires a strike, on a fresh rack")
	roll(game,0)
	roll(game,0)
	if game.target != 11 or game.pending_pins: errors.append("Strike cannot replace a conversion")
	# Owner, 2026-12-21: "for 11-19, you should only get one roll for the spare
	# conversion. Failure means re-rack."
	roll(game,9)
	roll(game,1)
	if game.converting or game.pending_pins or game.target != 11 or not game.rack.is_empty(): errors.append("One roll for the spare: a miss re-racks")
	roll(game,9)
	roll(game,0)
	for count in [10,9,8]: roll(game,count)
	if game.target != 12 or not game.converting or game.pending_pins != 8: errors.append("Target 12's leave in as many rolls as it takes")
	roll(game,5)
	if game.target != 12 or game.converting or game.pending_pins: errors.append("Target 12's spare: one roll")
	roll(game,8)
	roll(game,0)
	roll(game,9)
	roll(game,6)
	if game.target != 13 or game.converting or game.pending_pins or not game.rack.is_empty(): errors.append("Going over a leave at 13 resets the rack")
	for n in range(7,0,-1):
		roll(game,n)
		if not game.converting or game.target != 20-n: errors.append("Clear the leave for %d" % (20-n))
		roll(game,0)
	roll(game,0)
	if game.target != 21: errors.append("20 is separate from bulls")
	roll(game,0)
	roll(game,3)
	if game.target != 21: errors.append("Missed inner bull resets just the bulls")
	roll(game,0)
	roll(game,0)
	if not game.finished() or game.best != 45 or game.medal()!="Diamond": errors.append("Closing score %s" % game.trace)
	roll(game,0)
	if game.trace.length() != 45: errors.append("Board already closed")
	# The Perfect 31: every leave exact on the first roll, every spare picked up.
	var perfect := Circuit.new()
	for n in range(1,10): roll(perfect,n)
	roll(perfect,0)
	for n in range(9,0,-1):
		roll(perfect,n)
		roll(perfect,0)
	for i in 3: roll(perfect,0)
	if not perfect.finished() or perfect.trace.length() != 31 or perfect.medal() != "The Perfect 31": errors.append("Perfect circuit %s" % perfect.trace)
	# Its own save: the trace, a pending spare rack and the best come back; a bad file is ignored.
	var path := OS.get_user_data_dir().path_join("world_test.dat")
	var saved := Circuit.new()
	saved.path = path
	saved.best = 40
	for n in range(1,10): roll(saved,n)
	roll(saved,0)
	roll(saved,9)
	var back := Circuit.new()
	back.restore(path)
	if back.target != 11 or not back.converting or back.pending_pins != 9 or back.rack.standing.size() != 9 or back.best != 40 or back.trace != saved.trace: errors.append("Restore the pending spare")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(["12x", {}, 40])
	file.close()
	var bad := Circuit.new()
	bad.restore(path)
	if bad.target != 1 or not bad.trace.is_empty(): errors.append("A bad trace starts fresh")
	DirAccess.remove_absolute(path)
	# Owner, 2026-12-22: a closed board starts over as a new game, keeping its best.
	var closed = Circuit.new()
	closed.path = saved.path
	closed.best = 33
	closed.trace = "9A"
	closed.target = 23
	closed.restart()
	var reopened = Circuit.new()
	reopened.restore(saved.path)
	if closed.target != 1 or not closed.trace.is_empty() or closed.best != 33 or reopened.target != 1 or reopened.best != 33 or not reopened.trace.is_empty(): errors.append("Restart a closed board, keeping the best")
	DirAccess.remove_absolute(path)
	# A version 1 file (two-roll rule) gives the new circuit only its best.
	var dir := OS.get_user_data_dir().path_join("world_test_v1")
	DirAccess.make_dir_recursive_absolute(dir)
	var old := FileAccess.open(dir.path_join(Circuit.OLD_FILE), FileAccess.WRITE)
	old.store_var(["12", {}, 44])
	old.close()
	var moved := Circuit.new()
	moved.restore(dir.path_join(Circuit.FILE))
	if moved.best != 44 or moved.target != 1 or not moved.trace.is_empty(): errors.append("Carry only the best from version 1")
	DirAccess.remove_absolute(dir.path_join(Circuit.OLD_FILE))
	DirAccess.remove_absolute(dir)
	return errors
