extends RefCounted
## W19-10 (AV-SP3): read-only projection of the Spectral items' resolver events, as
## AV-R4 did for Royal's. The resolver emits an event only when its condition holds, so
## a projected cue is always a real payment or a real repeat; nothing here rescores or
## reads the inventory.
## - A repeat (`repeat` > 0) cues the item that caused it (`cause`, `cause_effect`): the
##   Revenant, Spectre and Wraith Balls, Echo Call, Requiem and the Bell Pin; a roll's
##   second repeat of a pin cues Second Echo when the roll wears it.
## - A payment cues its own item: the Frost Pin's roll-2 bonus, the Phantom Pin, the
##   Echo Pin's echo (`echo_spot`), Reflection's copy (`copy_slot`) and the Charms.
## The phasing items, Still Air, Apparition and the Ouija Ball cue while the ball
## rolls (ability_director), Changeling when played (tactical_art), Clairvoyance and
## Wake the Dead in the shop (spectral_shop).
const REPEATERS = ["ball.revenant", "ball.spectre", "ball.wraith", "consumable.echo_call", "charm.requiem", "pin.bell"]
const PAID = ["pin.frost", "pin.phantom", "pin.echo", "charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight", "charm.vigil",
	"charm.choir", "charm.bell_tower", "charm.vow_of_silence", "charm.stillness", "charm.ember", "charm.wick"]
## Cued from scored events (the score header and its rack rings).
const IDS = ["ball.revenant", "ball.spectre", "ball.wraith", "consumable.echo_call", "charm.requiem", "pin.bell",
	"pin.frost", "pin.phantom", "pin.echo", "charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight", "charm.vigil",
	"charm.choir", "charm.bell_tower", "charm.vow_of_silence", "charm.stillness", "charm.ember", "charm.wick", "ball_mod.second_echo"] # REPEATERS + PAID + Second Echo
## Cued while the ball rolls.
const PHYSICAL = ["ball.ghost", "ball_mod.phase_coat", "consumable.ghost_step", "consumable.still_air", "consumable.apparition", "charm.ouija_ball"]
## Cued when played or in the shop.
const ELSEWHERE = ["consumable.changeling", "shop_upgrade.clairvoyance", "shop_upgrade.wake_the_dead"]
## A multi-effect pin cues its signature effect only: the Frost Pin's roll-2 bonus and
## the Echo Pin's echo (its own +10 is a Wood Pin's). The Bell Pin cues its repeat.
const SIGNATURE = {"pin.frost": 1, "pin.echo": 1, "pin.bell": -1}
const AbilityEvents = preload("res://src/presentation/ability_events.gd")

static func project(frame: Dictionary, event: Dictionary, owners: Dictionary) -> Array:
	var out: Array = []
	var source: String = event.get("source", "")
	var index := int(event.get("effect_index", -1))
	var repeat := int(event.get("repeat", 0))
	var position := int(source.get_slice(":", 1)) if source.begins_with("pin:") else 0
	var cause: String = event.get("cause", "")
	if repeat > 0 and not cause.is_empty():
		var by := cause_item(frame, cause, int(event.get("cause_effect", -1)), owners)
		if by in REPEATERS:
			out.append({"id": by, "key": "sp3:%s:%s:%s:%d" % [by, cause, source, repeat], "phase": "retrigger", "position": position,
				"positions": [position], "repeat": repeat, "amount": float(event.get("amount", 0)), "op": "", "caption": "AGAIN"})
		if repeat >= 2 and cause.begins_with("roll:") and "ball_mod.second_echo" in owners.get(cause, []):
			out.append({"id": "ball_mod.second_echo", "key": "sp3:second_echo:%s:%s:%d" % [cause, source, repeat], "phase": "retrigger",
				"position": position, "positions": [position], "repeat": repeat, "amount": float(event.get("amount", 0)), "op": "", "caption": "TWICE"})
		return out
	var id := ""
	if source.begins_with("charm:"):
		id = AbilityEvents.owner(frame, source)
	else:
		var ids: Array = owners.get(source, [])
		if index >= 0 and index < ids.size(): id = ids[index]
	if id not in PAID or float(event.get("amount", 0)) <= 0: return out
	if SIGNATURE.has(id) and index != int(SIGNATURE[id]): return out
	var cue := event.duplicate(true)
	cue.id = id
	cue.position = position
	cue.key = "sp3:%s:%s:%s:%d" % [id, source, event.get("phase", ""), index]
	cue.count = int(event.get("count", 0))
	cue.positions = positions(id, frame, event, position)
	if id in ["charm.vigil", "charm.vow_of_silence", "charm.wick"]:
		cue.rule = index == 1 # the second effect: the rule's own bonus (Fading, Silence)
	if id == "charm.reflection":
		cue.copied = AbilityEvents.owner(frame, "charm:%d" % int(event.get("copy_slot", 0)))
	out.append(cue)
	return out

## The item that granted a repeat: the effect `cause_effect` of the cause's owner (a
## roll's ball, modification or thrown card; a pin; a Charm).
static func cause_item(frame: Dictionary, cause: String, cause_effect: int, owners: Dictionary) -> String:
	if cause.begins_with("charm:"):
		return AbilityEvents.owner(frame, cause)
	var ids: Array = owners.get(cause, [])
	if cause_effect >= 0 and cause_effect < ids.size():
		return ids[cause_effect]
	return AbilityEvents.owner(frame, cause)

## The rack spots a cue counts, for the score rack's rings: always the resolver's
## facts (the frame's rolls), never the animation's.
static func positions(id: String, frame: Dictionary, event: Dictionary, position: int) -> Array:
	var rolls: Array = frame.get("rolls", [])
	match id:
		"pin.frost", "pin.phantom":
			return [position]
		"pin.echo":
			return [int(event.get("echo_spot", 0)), position] if int(event.get("echo_spot", 0)) > 0 else [position]
		"charm.last_rites":
			return [1]
		"charm.second_sight", "charm.ember":
			for roll in rolls:
				if int(roll.roll_index) == 2: return roll.fallen_positions.map(func(p): return int(p))
			return []
		"charm.vigil":
			var fallen := fallen_positions(frame)
			return range(1, 11).filter(func(p): return p not in fallen)
	return []

static func fallen_positions(frame: Dictionary) -> Array:
	var out: Array = []
	for roll in frame.get("rolls", []):
		for p in roll.get("fallen_positions", []):
			if int(p) not in out: out.append(int(p))
	return out
