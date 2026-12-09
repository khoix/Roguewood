extends RefCounted
## W18-8 (AV-R4): read-only projection of the Royal items' paid resolver events, as
## W17-2 did for Salvage's mastery items. The resolver emits an event only when its
## condition holds, so a projected cue is always a real payment; nothing here rescores
## or reads the inventory. Royal Decree's cue comes from the doubled event itself
## (`decreed_from`), the Page Pin's from the spot it copied (`copy_spot`).
## Second Audience and Royal Decree also cue when played (tactical_art), and Royal
## Warrant and Treasury in the shop (royal_shop).
const IDS = ["pin.page", "pin.throne", "consumable.heralds_call", "ball.regent", "pin_mod.sash", "charm.bookends",
	"pin.marble", "pin.coffer", "ball.scepter", "charm.precedence", "charm.heirloom", "charm.coronation", "pin_mod.spearhead",
	"charm.rear_guard", "charm.sentries", "charm.rank_and_file", "consumable.royal_decree",
	"ball.orb", "charm.chamberlain", "charm.single_combat", "charm.grace", "pin.signet", "charm.regalia", "charm.royal_mint"]
## Cued when played or in the shop, never from a scored event.
const ELSEWHERE = ["consumable.second_audience", "consumable.royal_decree", "shop_upgrade.royal_warrant", "shop_upgrade.treasury"]
## Each multi-effect item's cue follows its signature effect (by effect index): the
## Throne's head-spot bonus, the Coffer's purse, the Signet's ring of neighbours and
## Heirloom's Value (its −2 Mult is drawn with it). Bookends and Coronation cue each.
const SIGNATURE = {"pin.throne": 1, "pin.coffer": 1, "pin.signet": 1, "charm.heirloom": 0}
const ROWS = [[1], [2, 3], [4, 5, 6], [7, 8, 9, 10]]
const FrameRules = preload("res://src/rules/frame_rules.gd")

static func project(frame: Dictionary, event: Dictionary, owners: Dictionary) -> Array:
	var out: Array = []
	var source: String = event.get("source", "")
	var index := int(event.get("effect_index", -1))
	var ids: Array = owners.get(source, [])
	var id := ""
	if source.begins_with("charm:"):
		id = preload("res://src/presentation/ability_events.gd").owner(frame, source)
	elif index >= 0 and index < ids.size(): id = ids[index]
	var position := int(source.get_slice(":", 1)) if source.begins_with("pin:") else 0
	# Royal Decree doubled this payment: its own cue, on the decreed pin.
	if float(event.get("decreed_from", 0)) > 0 and position > 0:
		out.append({"id": "consumable.royal_decree", "key": "r4:decree:%s:%s:%d:%d" % [source, event.get("phase", ""), index, int(event.get("repeat", 0))],
			"phase": event.get("phase", ""), "op": event.get("op", ""), "amount": float(event.amount), "decreed_from": float(event.decreed_from),
			"position": position, "positions": [position], "count": 0})
	if id not in IDS or float(event.get("amount", 0)) <= 0: return out
	if SIGNATURE.has(id) and index != int(SIGNATURE[id]): return out
	var cue := event.duplicate(true)
	cue.id = id
	cue.position = position
	cue.key = "r4:%s:%s:%s:%d:%d" % [id, source, event.get("phase", ""), index, int(event.get("repeat", 0))]
	cue.count = int(event.get("count", 0))
	cue.positions = positions(id, frame, event, position)
	if id == "charm.heirloom":
		cue.lose = 2 # drawn beside the +60: the cost the resolver takes next (effect 1)
	if id == "charm.coronation":
		cue.court = index == 1 # the One and Done doubling
	if id == "charm.bookends":
		cue.side = "right" if event.get("op", "") == "multiply_mult" else "left"
	out.append(cue)
	return out

## The rack spots a cue counts, for the score rack's rings: always the resolver's
## facts (the frame's rolls), never the animation's.
static func positions(id: String, frame: Dictionary, event: Dictionary, position: int) -> Array:
	var fallen: Array = fallen_positions(frame)
	match id:
		"ball.scepter", "ball.orb", "charm.precedence", "charm.chamberlain", "consumable.heralds_call":
			return [1]
		"pin.page":
			return [int(event.get("copy_spot", 0))] if int(event.get("copy_spot", 0)) > 0 else []
		"pin.signet":
			return FrameRules.NEIGHBOURS.get(position, []).map(func(q): return int(q))
		"charm.rear_guard":
			return [7, 8, 9, 10].filter(func(p): return p in fallen)
		"charm.sentries":
			return [7, 10].filter(func(p): return p in fallen)
		"charm.rank_and_file":
			var cleared: Array = []
			for row in ROWS:
				if row.all(func(p): return p in fallen): cleared.append_array(row)
			return cleared
		"pin_mod.sash", "pin_mod.spearhead", "pin.throne":
			return [position]
	return []

static func fallen_positions(frame: Dictionary) -> Array:
	var out: Array = []
	for roll in frame.get("rolls", []):
		for p in roll.get("fallen_positions", []):
			if int(p) not in out: out.append(int(p))
	return out
