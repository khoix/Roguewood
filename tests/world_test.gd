extends RefCounted
const Circuit = preload("res://src/rules/around_world.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")

static func roll(game, count: int) -> void:
	var rack := Lane.fresh_rack()
	rack.standing.resize(count)
	game.settle(rack)

static func run() -> Array[String]:
	var errors: Array[String] = []
	var game := Circuit.new()
	roll(game,10)
	roll(game,0)
	if game.target != 1 or game.trace != "A0": errors.append("Wrong leaves count without advancing")
	for n in range(1,10): roll(game,n)
	roll(game,1)
	if game.target != 10: errors.append("10 requires a strike")
	roll(game,0)
	roll(game,0)
	if game.target != 11 or game.converting: errors.append("Strike cannot replace a conversion")
	roll(game,9)
	roll(game,1)
	if game.converting or game.target != 11 or not game.rack.is_empty(): errors.append("Missed spare must recreate the leave")
	for n in range(9,0,-1):
		roll(game,n)
		if not game.converting or game.target != 20-n: errors.append("Wrong second roll for %d" % n)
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
	return errors
