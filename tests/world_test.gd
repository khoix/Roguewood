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
	var leaves := Circuit.new()
	for n in range(1,10):
		roll(leaves,n-1)
		if leaves.pending_pins or leaves.target != n: errors.append("Too few standing should reset immediately")
		roll(leaves,n+1)
		roll(leaves,n+1)
		if leaves.pending_pins or leaves.target != n: errors.append("No third ball")
		roll(leaves,n+1)
		if leaves.pending_pins != n+1 or leaves.rack.standing.size() != n+1: errors.append("Keep the first leave")
		roll(leaves,n)
		if leaves.pending_pins or leaves.target != n+1: errors.append("Second roll should complete target %d" % n)
	var game := Circuit.new()
	roll(game,10)
	roll(game,0)
	if game.target != 1 or game.trace != "A0": errors.append("Wrong leaves count without advancing")
	for n in range(1,10): roll(game,n)
	roll(game,1)
	if game.target != 10: errors.append("10 requires a strike")
	roll(game,0)
	roll(game,0)
	if game.target != 11 or game.pending_pins: errors.append("Strike cannot replace a conversion")
	roll(game,9)
	roll(game,1)
	if game.pending_pins or game.target != 11 or not game.rack.is_empty(): errors.append("Missed spare must recreate the leave")
	for n in range(9,0,-1):
		roll(game,n)
		if not game.pending_pins or game.target != 20-n: errors.append("Wrong second roll for %d" % n)
		roll(game,0)
	roll(game,0)
	if game.target != 21: errors.append("20 is separate from bulls")
	roll(game,0)
	roll(game,3)
	if game.target != 21: errors.append("Missed inner bull resets just the bulls")
	roll(game,0)
	roll(game,0)
	if not game.finished() or game.best != 39 or game.medal()!="Diamond": errors.append("Closing score %s" % game.trace)
	roll(game,0)
	if game.trace.length() != 39: errors.append("Board already closed")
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
	if back.target != 11 or back.pending_pins != 9 or back.rack.standing.size() != 9 or back.best != 40 or back.trace != saved.trace: errors.append("Restore the pending spare")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(["12x", {}, 40])
	file.close()
	var bad := Circuit.new()
	bad.restore(path)
	if bad.target != 1 or not bad.trace.is_empty(): errors.append("A bad trace starts fresh")
	DirAccess.remove_absolute(path)
	return errors
