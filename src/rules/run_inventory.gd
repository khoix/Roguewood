extends RefCounted
## What a League attempt owns (E08): a run-scoped wallet and ledger, the rack (ten
## positions) and two reserves, five ordered Charm slots, the equipment deck's card
## collection, and modifications attached to pins and ball cards. Pure and
## JSON-serializable for saves (E10). Never Career-scoped: a new attempt starts a
## new inventory.
##
## Every owned thing is an entry {item_id, paid, mod, mod_paid, growth} (and, on a rack
## pin, `charge`: the Value it has stored, E18-C42; W21-9's own counts below; each present
## only while above 0): paid is the
## price actually paid (0 for the starting kit), so sale values can never exceed it;
## growth is the entry's run-persistent counter (a Grower pin's knockdowns, Patient
## Investor's completed matches; ADR 008). It travels with the entry and is lost
## when the entry is sold. strike_streak counts consecutive strikes across the run.
## Places are refs: "rack:3", "reserve:1", "charm:2", "card:card-4", "upgrade:1".
## E18-C07: shop upgrades are owned for the rest of the attempt and never sold; Pin
## Caddy adds a reserve slot (the reserves array's size is the run's capacity).
const Economy = preload("res://src/rules/economy.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const SCHEMA_VERSION := 1
const RACK_SIZE := 10
const RESERVE_SLOTS := 2
const CHARM_SLOTS := 5
const WOOD := "pin.wood" # E18-C41: what Brittle Rack cracks a pin into
const DECK_CAP := 16
const CARD_COPIES := 2 # per reusable card identity, initially (design §15)
## Ledger kinds that count as earned income, and as spending.
const INCOME := ["payout", "interest", "item_income"]
const SPEND := ["purchase", "reroll", "removal", "tactic"] # "removal": saves from before W19-12b retired the service (G17); W20-9: "tactic", Blowdown's $2

var money := 0
var match_number := 1
var rack: Dictionary = {} # position (int) -> entry
var reserves: Array = [] # RESERVE_SLOTS (or more, with Pin Caddy) entries or null
var charms: Array = [] # ordered entries, at most CHARM_SLOTS
var cards: Dictionary = {} # uid -> entry
var upgrades: Array = [] # E18-C07: owned shop upgrades, in purchase order
var next_card := 1
var ledger: Array = [] # {match, kind, amount, item_id}
var strike_streak := 0
## E18-C21 / PROX-1 (owner, 2026-11-23): Spread's chosen neighbour, by rack spot
## (position -> neighbouring position). The link belongs to the spot, not the pin, so
## it stays when the pin there is replaced or moved; it applies only while that spot's
## modification reaches (`reach: "chosen_neighbour"`).
var mod_links: Dictionary = {}
## E18-C27: a sale ref for a host's modification alone ("mod-rack:3", "mod-card:card-2").
const MOD_REF := "mod-"
## E18-C27: the rack spot a Repair Bench mends (0: none). Like a link, it belongs to the
## spot: whatever modification sits there works through Rust.
var mended_spot := 0
## E18-C42 (W20-5): the run's rolls in a row thrown with a heat item (Hot Iron), as
## FrameBuilder counts them; a roll without one, or an overheat, starts it again.
var heat := 0
## W20-10 (E18-C47): the run's blast store (Powder Room): each blast adds one, at most
## FrameRules.POWDER_MAX, and a frame without a blast takes one away (powder_after).
var powder := 0
## E18-C42: a bank floor (Safety Valve) has raised a frame this match; cleared at its end.
var floor_used := false
## E18-C49 (Migration): how many spots along every rack pin stands from the player's own
## order, until the match ends (restore_rack()).
var shifted := 0
## W21-9 (E18-C50, Nature's item rules): what a run keeps for them.
## - season_shift: how far Leap Years have moved the year on (0..3);
## - harvest: what the last Autumn frame banked, kept while a Charm stores it (Winter Store)
##   until a Winter frame is bowled.
## An entry's own counts, each only while an item there uses it:
## - `rooted` and `root_spot` (a rack pin whose modification counts them, Ivy): the frames in
##   a row it has stood on that spot; another spot starts the count again;
## - `honey` (a rack pin): the Value its lasting honey pays, while a Charm keeps honey;
## - `strikes` (a ball card with `strike_mass`, the Acorn Ball): the strikes it has thrown;
## - `age` (a ball card that counts years, the Heartwood Ball): the matches finished with it.
const COUNTS := ["charge", "rooted", "root_spot", "honey", "strikes", "age"]
var season_shift := 0
var harvest := 0
var _catalogue: Dictionary = {}
var _items: Dictionary = {}

## E18-C02: the attempt's effects stream (RandomStreams' Lehmer generator), used only
## for after-bank chances such as Glass breaking. Saved with the run, so a reload
## never rerolls; 0 means not seeded (fixtures without chance effects).
const Streams = preload("res://src/procedural/random_streams.gd")
var effects_state := 0
## Pins changed after the last frame banked: [{position, from, into, roll}] (and `rule`, E18-C41).
var transformed: Array = []

## Seeds the effects stream from the attempt seed (or a campaign's saved state).
func seed_effects(seed_value: int, state: int = 0) -> void:
	effects_state = state if state > 0 else int(Streams.create(seed_value).states.effects)

func _draw_effect(bound: int) -> int:
	if effects_state <= 0:
		seed_effects(1)
	var streams = Streams.new()
	streams.states = {"effects": effects_state}
	var value: int = streams.draw("effects", bound)
	effects_state = int(streams.states.effects)
	return value

static func create(catalogue: Dictionary, pins: Array, deck: Array, starting_money: int = Economy.STARTING_MONEY) -> RefCounted:
	var inventory = load("res://src/rules/run_inventory.gd").new()
	inventory._index(catalogue)
	for position in range(1, RACK_SIZE + 1):
		inventory.rack[position] = _entry(pins[position - 1], 0)
	inventory.reserves = []
	inventory.reserves.resize(RESERVE_SLOTS)
	for item_id in deck:
		inventory._add_card(item_id, 0)
	inventory.money = starting_money
	inventory.ledger.append({"match": 1, "kind": "start", "amount": starting_money, "item_id": ""})
	return inventory

static func _entry(item_id: String, paid: int) -> Dictionary:
	return {"item_id": item_id, "paid": paid, "mod": "", "mod_paid": 0, "growth": 0}

func _index(catalogue: Dictionary) -> void:
	_catalogue = catalogue
	_items = {}
	for entry in catalogue.get("items", []):
		_items[entry.id] = entry

func item(item_id: String) -> Dictionary:
	return _items.get(item_id, {})

func name_of(item_id: String) -> String:
	return item(item_id).get("name", item_id)

func _add_card(item_id: String, paid: int) -> String:
	var uid := "card-%d" % next_card
	next_card += 1
	cards[uid] = _entry(item_id, paid)
	return uid

# --- Queries ---------------------------------------------------------------

## Every owned entry with its ref, in a stable order.
func entries() -> Array:
	var out: Array = []
	for position in range(1, RACK_SIZE + 1):
		out.append({"ref": "rack:%d" % position, "entry": rack[position]})
	for i in reserves.size():
		if reserves[i] != null:
			out.append({"ref": "reserve:%d" % (i + 1), "entry": reserves[i]})
	for i in charms.size():
		out.append({"ref": "charm:%d" % (i + 1), "entry": charms[i]})
	for i in upgrades.size():
		out.append({"ref": "upgrade:%d" % (i + 1), "entry": upgrades[i]})
	var uids: Array = cards.keys()
	uids.sort_custom(func(a, b): return int(a.trim_prefix("card-")) < int(b.trim_prefix("card-")))
	for uid in uids:
		out.append({"ref": "card:" + uid, "entry": cards[uid]})
	return out

func entry_at(ref: String) -> Variant:
	var parts := ref.split(":")
	match parts[0]:
		"rack": return rack.get(int(parts[1]))
		"reserve":
			var i := int(parts[1]) - 1
			return reserves[i] if i >= 0 and i < reserves.size() else null
		"charm":
			var i := int(parts[1]) - 1
			return charms[i] if i >= 0 and i < charms.size() else null
		"card": return cards.get(parts[1])
		"upgrade":
			var i := int(parts[1]) - 1
			return upgrades[i] if i >= 0 and i < upgrades.size() else null
	return null

## Copies owned, counting attached modifications.
func owned_count(item_id: String) -> int:
	var count := 0
	for owned in entries():
		if owned.entry.item_id == item_id: count += 1
		if owned.entry.mod == item_id: count += 1
	return count

## Where an item goes: deck cards, pins, Charms, or a modification on a host.
static func slot_kind(category: String) -> String:
	match category:
		"ball", "consumable": return "card"
		"pin": return "pin"
		"charm": return "charm"
		"pin_mod", "ball_mod": return "mod"
		"shop_upgrade": return "upgrade"
	return ""

func copy_limit(item_id: String) -> int:
	var limit: int = int(item(item_id).get("limits", {}).get("max_owned", 1))
	return mini(limit, CARD_COPIES) if slot_kind(item(item_id).get("category", "")) == "card" else limit

## True when this item and an owned item exclude each other. Modifications are
## checked against their host instead (mod_hosts), so a Gilded pin elsewhere does
## not stop a Gold pin being bought.
func incompatible(item_id: String) -> bool:
	var listed: Array = item(item_id).get("incompatibilities", [])
	for owned in entries():
		var owned_id: String = owned.entry.item_id
		if owned_id in listed or item_id in item(owned_id).get("incompatibilities", []):
			return true
	return false

## A modification fits a host of the right kind with no modification yet, whose own
## item does not exclude it.
func mod_hosts(mod_id: String) -> Array:
	var category: String = item(mod_id).get("category", "")
	var hosts: Array = []
	for owned in entries():
		var host_category: String = item(owned.entry.item_id).get("category", "")
		var fits: bool = (category == "pin_mod" and host_category == "pin") or (category == "ball_mod" and host_category == "ball")
		if not fits or not owned.entry.mod.is_empty():
			continue
		var host_id: String = owned.entry.item_id
		if host_id in item(mod_id).get("incompatibilities", []) or mod_id in item(host_id).get("incompatibilities", []):
			continue
		hosts.append(owned.ref)
	return hosts

## UI-30 (owner, 2026-11-20): a new pin placed where a modified pin stands takes
## over its modification, unless the two exclude each other (then the modification
## stays with the old pin). Returns the modification that would carry, or "".
func carried_mod(item_id: String, target: String) -> String:
	if slot_kind(item(item_id).get("category", "")) != "pin":
		return ""
	if not (target.begins_with("rack:") or target.begins_with("reserve:")):
		return ""
	var old = entry_at(target)
	if old == null or String(old.mod).is_empty():
		return ""
	var mod_id: String = old.mod
	if item_id in item(mod_id).get("incompatibilities", []) or mod_id in item(item_id).get("incompatibilities", []):
		return ""
	return mod_id

## PIN-KEEP (owner, 2026-12-22): a Wood Pin with no modification of its own to keep
## (`hands_on`: its modification goes to the pin that replaces it). Plain Wood is the
## lane's, in endless supply: it fills any rack spot left empty, never holds a reserve
## slot, and is neither kept nor sold when a pin takes its spot.
static func plain_wood(entry: Variant, hands_on: bool = false) -> bool:
	return entry != null and entry.item_id == WOOD and (hands_on or String(entry.mod).is_empty())

## Clears plain Wood out of the reserves (a run saved before PIN-KEEP, or a Wood that
## lost its modification there). Never called while a Reserve Call is out: its slot
## holds the rack's own pin for the frame.
func tidy_reserves() -> void:
	for i in reserves.size():
		if plain_wood(reserves[i]):
			reserves[i] = null

## Ways to take a new item: [{target, replaces (ref or ""), sale, moves_to,
## keeps_mod}]. A full slot is offered only as an explicit replacement that sells
## what it replaces; nothing is ever dropped silently. keeps_mod names a
## modification the new pin takes over (UI-30); the replaced pin then sells or
## moves without it. PIN-KEEP: a plain Wood on the rack just makes way. Any other
## replaced rack pin goes to a free reserve; with none free, `gives_up` lists the
## reserve pins that could be sold for its slot instead of the replaced pin itself
## (place()'s give_up), and the player is asked.
func placements(item_id: String) -> Array:
	var out: Array = []
	match slot_kind(item(item_id).get("category", "")):
		"card":
			if cards.size() < DECK_CAP:
				out.append({"target": "card:new", "replaces": "", "sale": 0, "moves_to": ""})
			else:
				for owned in entries():
					if owned.ref.begins_with("card:"):
						out.append({"target": owned.ref, "replaces": owned.ref, "sale": sale_value(owned.ref), "moves_to": ""})
		"charm":
			if charms.size() < CHARM_SLOTS:
				out.append({"target": "charm:new", "replaces": "", "sale": 0, "moves_to": ""})
			else:
				for i in charms.size():
					var ref := "charm:%d" % (i + 1)
					out.append({"target": ref, "replaces": ref, "sale": sale_value(ref), "moves_to": ""})
		"pin":
			var free := reserves.find(null)
			for position in range(1, RACK_SIZE + 1):
				var ref := "rack:%d" % position
				var keeps := carried_mod(item_id, ref)
				if plain_wood(rack[position], not keeps.is_empty()):
					out.append({"target": ref, "replaces": "", "sale": 0, "moves_to": "", "keeps_mod": keeps})
				elif free >= 0:
					out.append({"target": ref, "replaces": "", "sale": 0, "moves_to": "reserve:%d" % (free + 1), "keeps_mod": keeps})
				else:
					out.append({"target": ref, "replaces": ref, "sale": sale_value(ref, keeps.is_empty()), "moves_to": "", "keeps_mod": keeps,
						"gives_up": range(1, reserves.size() + 1).map(func(n): return "reserve:%d" % n)})
			if item_id == WOOD:
				return out # plain Wood holds no reserve slot
			for i in reserves.size():
				var ref := "reserve:%d" % (i + 1)
				if reserves[i] == null:
					out.append({"target": ref, "replaces": "", "sale": 0, "moves_to": ""})
				else:
					var keeps := carried_mod(item_id, ref)
					out.append({"target": ref, "replaces": ref, "sale": sale_value(ref, keeps.is_empty()), "moves_to": "", "keeps_mod": keeps})
		"mod":
			for ref in mod_hosts(item_id):
				out.append({"target": ref, "replaces": "", "sale": 0, "moves_to": ""})
		"upgrade":
			out.append({"target": "upgrade:new", "replaces": "", "sale": 0, "moves_to": ""})
	return out

## Sale value of an owned entry, including its modification unless with_mod is
## false (the modification carries to a new pin, UI-30). The House ball is never
## owned here, so it can never be sold.
func sale_value(ref: String, with_mod: bool = true) -> int:
	if ref.begins_with(MOD_REF):
		var host = entry_at(ref.trim_prefix(MOD_REF))
		if host == null or String(host.mod).is_empty():
			return 0
		return Upgrades.sale(Economy.sale_value(int(host.mod_paid), int(item(host.mod).get("resale_price", 0))), int(host.mod_paid), self)
	var entry = entry_at(ref)
	if entry == null:
		return 0
	var value := Economy.sale_value(int(entry.paid), int(item(entry.item_id).get("resale_price", 0)))
	var paid := int(entry.paid)
	if with_mod and not String(entry.mod).is_empty():
		value += Economy.sale_value(int(entry.mod_paid), int(item(entry.mod).get("resale_price", 0)))
		paid += int(entry.get("mod_paid", 0))
	return Upgrades.sale(value, paid, self) # Trade-In (E18-C18)

## Rack pins hold the lineup, so they are replaced or swapped, never sold empty.
## Shop upgrades are kept for the attempt.
func can_sell(ref: String) -> bool:
	if ref.begins_with(MOD_REF): # E18-C27: with a Scrap Stall, a modification on its own
		var host = entry_at(ref.trim_prefix(MOD_REF))
		return host != null and not String(host.mod).is_empty() and Upgrades.owned(self, "sell_mods") and not ref.trim_prefix(MOD_REF).begins_with("upgrade:")
	return entry_at(ref) != null and not ref.begins_with("rack:") and not ref.begins_with("upgrade:")

# --- Money -----------------------------------------------------------------

func _record(kind: String, amount: int, item_id: String = "") -> void:
	ledger.append({"match": match_number, "kind": kind, "amount": amount, "item_id": item_id})

## Spending never takes the balance below zero; the call is refused instead.
func pay(amount: int, kind: String, item_id: String = "") -> Array[String]:
	var errors: Array[String] = []
	if amount < 0:
		errors.append("negative price")
	elif amount > money:
		errors.append("insufficient funds: Need $%d, have $%d" % [amount, money])
	if errors.is_empty():
		money -= amount
		_record(kind, amount, item_id)
	return errors

func credit(amount: int, kind: String, item_id: String = "") -> void:
	if amount <= 0:
		return
	money += amount
	_record(kind, amount, item_id)

## Item payouts from one resolved frame. FrameRules defers payouts to after the
## bank and never retriggers them, so each activation pays exactly once.
func credit_frame(result: Dictionary, frame: Dictionary) -> int:
	var total := 0
	var owners := {}
	for pin in frame.pins:
		owners["pin:%d" % int(pin.position)] = pin.item_id
	for roll in frame.rolls:
		owners["roll:%d" % int(roll.roll_index)] = roll.ball_id
	for i in frame.charms.size():
		owners["charm:%d" % (i + 1)] = frame.charms[i].item_id
	for event in result.get("future_effects", []):
		if event.op != "payout":
			continue
		var amount := int(event.amount)
		credit(amount, "item_income", owners.get(event.source, ""))
		total += amount
	return total

## After a frame resolves: growth effects add to their owners' counters (deferred,
## never retriggered) and the run's strike streak follows the frame. Returns the
## growth applied as [{ref, item_id, amount}].
## E18-C41: `crack` is Brittle Rack's percent (RivalRules.crack_chance): after the
## transforms, every pin the frame knocked down that is not Wood draws once on the
## effects stream, in rack order, and cracks into Wood (keeping its slot and
## modification, like a broken Glass pin) when the draw is under it. A crack is listed
## in `transformed` with `rule` Brittle Rack. 0 draws nothing, so the stream is unchanged.
## E18-C42: before Brittle Rack, each `crack` effect (Hairline Crack) draws once, in the
## resolver's order, and cracks its pin into Wood with its modification lost (listed with
## `crack` and `lost`). An `uncrackable` pin (the Tempered Pin) draws for neither. Then
## every pin that fell releases its store and each `charge` adds to its standing pin's;
## the run's heat follows the frame's rolls, and a floored frame uses the match's floor.
## W20-9 (E18-C46): `quenched` (a Quench this match): no pin cracks or breaks into Wood,
## so neither Brittle Rack, a `crack` effect nor a transform into Wood draws at all.
func apply_frame(result: Dictionary, frame: Dictionary, crack: int = 0, quenched: bool = false) -> Array:
	var grown: Array = []
	for event in result.get("future_effects", []):
		if event.op != "grow_value":
			continue
		var parts: PackedStringArray = String(event.source).split(":")
		var ref := ""
		match parts[0]:
			"pin": ref = "rack:" + parts[1]
			"charm": ref = "charm:" + parts[1]
		var entry = entry_at(ref) if not ref.is_empty() else null
		if entry == null:
			continue
		entry.growth = int(entry.get("growth", 0)) + int(event.amount)
		grown.append({"ref": ref, "item_id": entry.item_id, "amount": int(event.amount)})
	# Transforms (Glass breaking): one draw per event, in the resolver's stable order.
	# The pin keeps its rack slot and modification; its growth and paid price reset.
	transformed = []
	for event in result.get("future_effects", []):
		if event.op != "transform" or (quenched and String(event.get("into", "")) == WOOD):
			continue
		var position := int(String(event.source).get_slice(":", 1))
		if transformed.any(func(t): return int(t.position) == position):
			continue # W21-2: a pin that fell twice breaks once
		var roll := _draw_effect(100)
		if roll < int(event.amount) and rack.has(position):
			var before: Dictionary = rack[position]
			var after := _entry(String(event.into), 0)
			after.mod = before.mod
			after.mod_paid = before.mod_paid
			rack[position] = after
			transformed.append({"position": position, "from": before.item_id, "into": after.item_id, "roll": roll})
	for event in result.get("future_effects", []):
		if event.op != "crack" or quenched:
			continue
		var position := int(String(event.source).get_slice(":", 1))
		if not rack.has(position) or uncrackable(String(rack[position].item_id)):
			continue
		if transformed.any(func(t): return int(t.position) == position and t.has("crack")):
			continue # W21-2: a pin that fell twice cracks once
		var roll := _draw_effect(100)
		if roll < int(event.amount):
			var before: Dictionary = rack[position]
			rack[position] = _entry(WOOD, 0)
			transformed.append({"position": position, "from": before.item_id, "into": WOOD, "roll": roll, "crack": true, "lost": String(before.mod)})
	var down := {}
	for frame_roll in frame.get("rolls", []):
		for p in frame_roll.get("fallen_positions", []):
			down[int(p)] = true
	if crack > 0 and not quenched:
		var spots: Array = down.keys()
		spots.sort()
		for position in spots:
			if not rack.has(position) or String(rack[position].item_id) == WOOD or uncrackable(String(rack[position].item_id)):
				continue
			var roll := _draw_effect(100)
			if roll < crack:
				var before: Dictionary = rack[position]
				var after := _entry(WOOD, 0)
				after.mod = before.mod
				after.mod_paid = before.mod_paid
				rack[position] = after
				transformed.append({"position": position, "from": before.item_id, "into": WOOD, "roll": roll, "rule": "boss_rule.brittle_rack"})
	for position in down: # E18-C42: a pin that fell releases its store
		if rack.has(position):
			rack[position].erase("charge")
	for event in result.get("future_effects", []):
		if event.op == "charge":
			var position := int(String(event.source).get_slice(":", 1))
			if rack.has(position):
				rack[position]["charge"] = int(rack[position].get("charge", 0)) + int(event.amount)
	var rolls: Array = frame.get("rolls", []).duplicate()
	rolls.sort_custom(func(a, b): return int(a.roll_index) < int(b.roll_index))
	var blasts := 0
	for frame_roll in rolls: # E18-C42: as FrameBuilder counted it
		heat = 0 if bool(frame_roll.get("overheat", false)) else int(frame_roll.get("heat", 0))
		blasts += int(frame_roll.get("blasts", 0))
	powder = Rules.powder_after(powder, blasts) # W20-10: as FrameRules reads it
	if bool(result.get("floored", false)):
		floor_used = true
	strike_streak = int(result.get("strike_streak", 0))
	return grown

## E18-C42: a pin that never cracks (Brittle Rack, Hairline Crack).
func uncrackable(item_id: String) -> bool:
	return bool(item(item_id).get("uncrackable", false))

## Completed-match growth: every owned Charm with a match_end grow_value effect.
## Under Charm Freeze (`frozen`, E18-C34) the leftmost Charm did nothing in the match,
## so it does not grow either.
func grow_after_match(frozen: bool = false) -> Array:
	var grown: Array = []
	for i in charms.size():
		if frozen and i == 0:
			continue
		for effect in item(charms[i].item_id).get("effects", []):
			if effect.trigger == "match_end" and effect.op == "grow_value":
				charms[i].growth = int(charms[i].get("growth", 0)) + int(effect.amount)
				grown.append({"ref": "charm:%d" % (i + 1), "item_id": charms[i].item_id, "amount": int(effect.amount)})
	return grown

## Match end: growth for the completed match, interest on the balance held, then
## the match payout. Returns the summary.
func settle_match(frames_used: int, frozen: bool = false, route_bonus: int = 0) -> Dictionary:
	var earned := 0
	for row in ledger:
		if row.match == match_number and row.kind == "item_income":
			earned += int(row.amount)
	var summary := {"match": match_number, "balance_before": money, "interest": Upgrades.interest(money, self),
		"payout": Economy.match_payout(frames_used) + route_bonus, "item_income": earned, "grown": grow_after_match(frozen)}
	if route_bonus > 0:
		summary.route_bonus = route_bonus
	credit(summary.interest, "interest")
	credit(summary.payout, "payout")
	summary.balance = money
	match_number += 1
	# E18-C42: a store still standing at the match's end is lost; the bank floor is the match's.
	for entry in rack.values() + reserves:
		if entry != null:
			entry.erase("charge")
	for entry in cards.values(): # E18-C50: a year older every second match
		if counts(String(entry.item_id), "years"):
			entry["age"] = int(entry.get("age", 0)) + 1
	floor_used = false
	tidy_reserves()
	return summary

## Gross income, sales, spend, net and savings, for the run or one match.
func stats(for_match: int = 0) -> Dictionary:
	var out := {"gross_income": 0, "sales": 0, "spend": 0, "rerolls": 0, "purchases": 0}
	for row in ledger:
		if for_match > 0 and row.match != for_match:
			continue
		if row.kind in INCOME: out.gross_income += int(row.amount)
		if row.kind == "sale": out.sales += int(row.amount)
		if row.kind in SPEND: out.spend += int(row.amount)
		if row.kind == "reroll": out.rerolls += 1
		if row.kind == "purchase": out.purchases += 1
	out.net = out.gross_income + out.sales - out.spend
	out.savings = money
	return out

# --- Changes -----------------------------------------------------------------

## True when a modification works on a neighbour the player picks (Spread).
func reaches(mod_id: String) -> bool:
	return String(item(mod_id).get("reach", "")) == "chosen_neighbour"

## The spots a reaching modification at rack `position` can link to (its neighbours).
func link_choices(position: int) -> Array:
	if not rack.has(position):
		return []
	return reach_choices(position, String(rack[position].mod))

## The spots `mod_id` would reach from rack `position` before it is fitted there (PLAY-
## SPREAD: the neighbour is picked before a Spread is bought). [] if it does not reach.
func reach_choices(position: int, mod_id: String) -> Array:
	if not reaches(mod_id):
		return []
	return Rules.NEIGHBOURS.get(position, []).duplicate()

## Links the reaching modification at rack `position` to a neighbouring spot.
func link_mod(position: int, neighbour: int) -> Array[String]:
	var errors: Array[String] = []
	if not rack.has(position) or not reaches(String(rack[position].mod)):
		errors.append("no reaching modification at the %d-pin" % position)
	elif neighbour not in Rules.NEIGHBOURS.get(position, []):
		errors.append("the %d-pin is not next to the %d-pin" % [neighbour, position])
	else:
		mod_links[position] = neighbour
	return errors

## Puts a newly bought item at a target from placements(); the caller has already
## paid. A replaced item is sold for its sale value. `give_up` (PIN-KEEP) is a reserve
## from the placement's `gives_up`: its pin is sold and the replaced one takes its slot.
## Returns [] or errors (no change).
func place(item_id: String, paid: int, target: String, give_up: String = "") -> Array[String]:
	var errors: Array[String] = []
	var plan := {}
	for option in placements(item_id):
		if option.target == target:
			plan = option
	if plan.is_empty():
		errors.append("cannot place %s at %s" % [item_id, target])
		return errors
	if not give_up.is_empty():
		if give_up not in plan.get("gives_up", []):
			errors.append("cannot give up " + give_up)
			return errors
		plan.replaces = give_up
		plan.sale = sale_value(give_up)
		plan.moves_to = give_up
	if slot_kind(item(item_id).get("category", "")) == "mod":
		var host: Dictionary = entry_at(target)
		host.mod = item_id
		host.mod_paid = paid
		# E18-C22: a ball card remembers every modification it has carried (its growth),
		# for balls that score by it; Rust taking the modification off leaves the count.
		if target.begins_with("card:"):
			host.growth = int(host.get("growth", 0)) + 1
		return errors
	var keeps: String = plan.get("keeps_mod", "")
	var replaced := ""
	if not plan.replaces.is_empty():
		replaced = entry_at(plan.replaces).item_id
		credit(int(plan.sale), "sale", replaced)
	var placed := _entry(item_id, paid)
	if not keeps.is_empty(): # UI-30: the modification stays in its place, on the new pin
		var old: Dictionary = entry_at(target)
		placed.mod = old.mod
		placed.mod_paid = old.mod_paid
		old.mod = ""
		old.mod_paid = 0
	var parts := target.split(":")
	match parts[0]:
		"card":
			if parts[1] == "new":
				_add_card(item_id, paid)
			else:
				cards.erase(parts[1])
				_add_card(item_id, paid)
		"charm":
			if parts[1] == "new":
				charms.append(_entry(item_id, paid))
			else:
				charms[int(parts[1]) - 1] = _entry(item_id, paid)
		"rack":
			if not plan.moves_to.is_empty():
				reserves[int(plan.moves_to.split(":")[1]) - 1] = rack[int(parts[1])]
			rack[int(parts[1])] = placed
		"reserve":
			reserves[int(parts[1]) - 1] = placed
		"upgrade":
			upgrades.append(_entry(item_id, paid))
			if Upgrades.kind(item_id) == "reserve_slot":
				for _i in Upgrades.RESERVE_BONUS:
					reserves.append(null)
	if not replaced.is_empty():
		_on_sold(replaced)
	return errors

func sell(ref: String) -> Array[String]:
	var errors: Array[String] = []
	if not can_sell(ref):
		errors.append("cannot sell " + ref)
		return errors
	if ref.begins_with(MOD_REF):
		var host_ref := ref.trim_prefix(MOD_REF)
		var host: Dictionary = entry_at(host_ref)
		var mod_id: String = host.mod
		credit(sale_value(ref), "sale", mod_id)
		host.mod = ""
		host.mod_paid = 0
		if host_ref.begins_with("rack:"):
			mod_links.erase(int(host_ref.get_slice(":", 1)))
		_on_sold(mod_id)
		tidy_reserves()
		return errors
	var entry: Dictionary = entry_at(ref)
	credit(sale_value(ref), "sale", entry.item_id)
	_drop(ref)
	_on_sold(entry.item_id)
	return errors

## E18-C27: moves the pin modification at rack `from` to the pin at `to` (which has
## none), with what was paid for it. A link moves along when `to` is next to its
## neighbour; otherwise it is dropped, and the next shop asks again. The Repair Bench's
## spot stays where it is.
func refit(from: int, to: int) -> Array[String]:
	var errors: Array[String] = []
	if not rack.has(from) or String(rack[from].mod).is_empty():
		errors.append("no modification on the %d-pin" % from)
	elif not rack.has(to) or to == from or not String(rack[to].mod).is_empty():
		errors.append("the %d-pin cannot take it" % to)
	if not errors.is_empty():
		return errors
	rack[to].mod = rack[from].mod
	rack[to].mod_paid = rack[from].mod_paid
	rack[from].mod = ""
	rack[from].mod_paid = 0
	if mod_links.has(from):
		var link := int(mod_links[from])
		mod_links.erase(from)
		if link != to and link in Rules.NEIGHBOURS.get(to, []):
			mod_links[to] = link
	return errors

## W20-9 (E18-C46, the Smelter): takes an owned item out of the run for nothing (ledger
## `melt`, no sale: nothing pays for it and it never rises again). A rack pin leaves a
## Wood Pin in its spot, keeping the spot's modification and link, as a crack does; a
## reserve pin leaves its slot empty; a modification (`mod-` + its host's ref) leaves its
## host bare and drops its link. Returns the item melted ("" when there is none).
func melt(ref: String) -> String:
	if ref.begins_with(MOD_REF):
		var host_ref := ref.trim_prefix(MOD_REF)
		var host = entry_at(host_ref)
		if host == null or String(host.mod).is_empty():
			return ""
		var mod_id: String = host.mod
		host.mod = ""
		host.mod_paid = 0
		if host_ref.begins_with("rack:"):
			mod_links.erase(int(host_ref.get_slice(":", 1)))
		_record("melt", 0, mod_id)
		return mod_id
	var entry = entry_at(ref)
	if entry == null or ref.begins_with("upgrade:"):
		return ""
	var id: String = entry.item_id
	if ref.begins_with("rack:"):
		var wood := _entry(WOOD, 0)
		wood.mod = entry.mod
		wood.mod_paid = entry.mod_paid
		rack[int(ref.get_slice(":", 1))] = wood
	else:
		_drop(ref)
	_record("melt", 0, id)
	return id

## W20-9 (the Smelter): puts `item_id` (paid nothing) where a melted item was: a Charm at
## Charm slot `ref`'s index (or the end), a card into the deck, a pin into a rack spot
## (taking over the spot's modification) or an empty reserve slot, a modification onto
## the host `mod-` + ref names. Returns [] or errors (no change).
func put(item_id: String, ref: String) -> Array[String]:
	var errors: Array[String] = []
	var kind := slot_kind(item(item_id).get("category", ""))
	var parts := ref.trim_prefix(MOD_REF).split(":")
	match kind:
		"charm":
			if charms.size() >= CHARM_SLOTS:
				errors.append("no room for a Charm")
			else:
				charms.insert(clampi(int(parts[1]) - 1, 0, charms.size()) if parts[0] == "charm" else charms.size(), _entry(item_id, 0))
		"card":
			if cards.size() >= DECK_CAP:
				errors.append("the deck is full")
			else:
				_add_card(item_id, 0)
		"pin":
			if parts[0] == "rack" and rack.has(int(parts[1])):
				var placed := _entry(item_id, 0)
				placed.mod = rack[int(parts[1])].mod
				placed.mod_paid = rack[int(parts[1])].mod_paid
				rack[int(parts[1])] = placed
			elif parts[0] == "reserve" and int(parts[1]) - 1 < reserves.size() and reserves[int(parts[1]) - 1] == null:
				reserves[int(parts[1]) - 1] = _entry(item_id, 0)
			else:
				errors.append("cannot put a pin at " + ref)
		"mod":
			var host_ref := ref.trim_prefix(MOD_REF)
			if host_ref not in mod_hosts(item_id):
				errors.append("%s cannot go on %s" % [item_id, host_ref])
			else:
				var host: Dictionary = entry_at(host_ref)
				host.mod = item_id
				host.mod_paid = 0
				if host_ref.begins_with("card:"):
					host.growth = int(host.get("growth", 0)) + 1
		_:
			errors.append("cannot put " + item_id)
	return errors

## E18-C25: each owned Charm with a `sold` payout (Scrap Dealer) pays when an item is
## sold or replaced (not for itself). Returns the money paid.
func _on_sold(item_id: String) -> int:
	var paid := 0
	for charm in charms:
		if charm.item_id == item_id:
			continue
		for effect in item(charm.item_id).get("effects", []):
			if effect.get("trigger") == "sold" and effect.get("op") == "payout":
				credit(int(effect.amount), "item_income", charm.item_id)
				paid += int(effect.amount)
	return paid

func _drop(ref: String) -> void:
	var parts := ref.split(":")
	match parts[0]:
		"card": cards.erase(parts[1])
		"charm": charms.remove_at(int(parts[1]) - 1)
		"reserve": reserves[int(parts[1]) - 1] = null

## The removal service takes a deck card out without paying for it.
func remove_card(uid: String) -> Array[String]:
	var errors: Array[String] = []
	if not cards.has(uid):
		errors.append("not a deck card: " + uid)
	else:
		cards.erase(uid)
	return errors

## Played tactical cards leave the run deck (design §15) and cannot be sold.
func drop_consumed(uids: Array) -> void:
	for uid in uids:
		cards.erase(uid)

## Rack editing between matches: swap two pin places (rack or reserve). PIN-KEEP: a pin
## moved from the rack to an empty reserve leaves a Wood Pin in its spot, and a plain
## Wood swapped off the rack is not kept.
func swap_pins(a: String, b: String) -> Array[String]:
	var errors: Array[String] = []
	for ref in [a, b]:
		var at := int(ref.get_slice(":", 1))
		if not ((ref.begins_with("rack:") and at >= 1 and at <= RACK_SIZE) or (ref.begins_with("reserve:") and at >= 1 and at <= reserves.size())):
			errors.append("not a pin place: " + ref)
	if not errors.is_empty():
		return errors
	var first = entry_at(a)
	var second = entry_at(b)
	if a == b:
		return errors
	if (first == null and plain_wood(second)) or (second == null and plain_wood(first)):
		errors.append("a Wood Pin needs no reserve slot")
		return errors
	if a.begins_with("rack:") and second == null:
		second = _entry(WOOD, 0)
	if b.begins_with("rack:") and first == null:
		first = _entry(WOOD, 0)
	# A reaching modification (Spread) keeps its neighbour when the pin moves to a
	# rack spot that still borders it; otherwise the link drops and the next shop
	# asks again (as refit does). A pin moved to the reserves takes no link.
	var links := {}
	for pair in [[a, b], [b, a]]:
		if String(pair[0]).begins_with("rack:") and mod_links.has(int(String(pair[0]).get_slice(":", 1))):
			links[pair[1]] = int(mod_links[int(String(pair[0]).get_slice(":", 1))])
	for ref in [a, b]:
		if ref.begins_with("rack:"): mod_links.erase(int(ref.get_slice(":", 1)))
	for ref in links:
		var to := int(String(ref).get_slice(":", 1))
		if String(ref).begins_with("rack:") and int(links[ref]) != to and int(links[ref]) in Rules.NEIGHBOURS.get(to, []):
			mod_links[to] = int(links[ref])
	_set_pin(a, second)
	_set_pin(b, first)
	tidy_reserves()
	return errors

## Charm order between matches (design §4): Charm `slot` (1-based) moves one place
## left. Order matters: additions before multipliers score more.
func move_charm_left(slot: int) -> Array[String]:
	var errors: Array[String] = []
	if slot < 2 or slot > charms.size():
		errors.append("no Charm to move at slot %d" % slot)
		return errors
	var moved = charms[slot - 1]
	charms[slot - 1] = charms[slot - 2]
	charms[slot - 2] = moved
	return errors

## UI-32 (owner, 2026-11-20): the Inventory's Charm row is reordered by drag and
## drop: the Charm at `from` (1-based) moves to slot `to`, the others closing up
## around it. Moving to its own slot changes nothing.
func move_charm(from: int, to: int) -> Array[String]:
	var errors: Array[String] = []
	if from < 1 or from > charms.size():
		errors.append("no Charm to move at slot %d" % from)
	elif to < 1 or to > charms.size():
		errors.append("no Charm slot %d" % to)
	if errors.is_empty() and from != to:
		var moved = charms[from - 1]
		charms.remove_at(from - 1)
		charms.insert(to - 1, moved)
	return errors

# --- E18-C50: Nature's item rules ------------------------------------------------

## The season of a frame (from 1) of the run's current match.
func season(match_frame: int) -> String:
	return Seasons.at(match_number - 1, match_frame, season_shift)

## Leap Year: the year moves on by one season for the rest of the run.
func turn_season() -> void:
	season_shift = (season_shift + 1) % Seasons.ORDER.size()

## Whether an owned item reads the season (the player is then shown it), or a card turns it.
func reads_season() -> bool:
	return entries().any(func(owned): return Tactics.kind(String(owned.entry.item_id)) == "turn_season" or Seasons.reads(item(owned.entry.item_id)) or Seasons.reads(item(owned.entry.mod)))

## Whether an item has an effect that scales by `per`.
func counts(item_id: String, per: String) -> bool:
	return item(item_id).get("effects", []).any(func(e): return String(e.get("per", "")) == per)

## The draws (0..99) for the pins a roll knocked down whose item asks for luck (`chance`,
## the Clover Pin), added to the frame's `luck` (spot -> a draw for each fall): one a fall,
## in rack order, on the effects stream. They are drawn as the roll ends, so what a pin that
## is down pays is settled.
func draw_luck(fallen: Array, luck: Dictionary) -> Dictionary:
	var out := luck.duplicate(true)
	var spots: Array = fallen.map(func(p): return int(p))
	spots.sort()
	for position in spots:
		if rack.has(position) and item(rack[position].item_id).get("effects", []).any(func(e): return e.get("condition", {}).has("chance")):
			out[position] = out.get(position, []) + [_draw_effect(100)]
	return out

## The honey the frame begins with: spot -> Value, of the rack pins still sticky.
func kept_honey() -> Dictionary:
	var out := {}
	for position in range(1, RACK_SIZE + 1):
		if int(rack[position].get("honey", 0)) > 0:
			out[position] = int(rack[position].honey)
	return out

## After a frame banks (its rolls and the honey it was scored with): the pins of the rack
## that have now stood on their spot a frame longer; honey, which stays on a pin that never
## fell and gains `keeps` (0: it washes off every pin).
func settle_pins(rolls: Array, honey: Dictionary, keeps: int) -> void:
	var down := {}
	for roll in rolls:
		for p in roll.get("fallen_positions", []):
			down[int(p)] = true
	for position in range(1, RACK_SIZE + 1):
		var entry: Dictionary = rack[position]
		if counts(String(entry.mod), "rooted"):
			entry["rooted"] = int(entry.get("rooted", 0)) + 1 if int(entry.get("root_spot", 0)) == position else 1
			entry["root_spot"] = position
		else:
			entry.erase("rooted")
			entry.erase("root_spot")
		entry.erase("honey")
		if keeps > 0 and honey.has(position) and not down.has(position):
			entry["honey"] = mini(int(honey[position]) + keeps, Rules.HONEY_MAX)
	for held in reserves: # a pin off the rack for the frame has left its spot
		if held != null:
			held.erase("rooted")
			held.erase("root_spot")

## What the frame banked, for a Charm that stores the Autumn's (Winter Store): the store is
## the last Autumn frame's, and the next Winter frame bowled spends it.
func store_harvest(in_season: String, banked: int) -> void:
	if not charms.any(func(e): return item(e.item_id).get("effects", []).any(func(effect): return effect.op == "bank_share")):
		harvest = 0
	elif in_season == "autumn":
		harvest = maxi(banked, 0)
	elif in_season == "winter":
		harvest = 0

## A strike thrown with a ball card: one more on it when its weight grows with them.
func card_struck(uid: String) -> void:
	if cards.has(uid) and item(cards[uid].item_id).get("physics", {}).has("strike_mass"):
		cards[uid]["strikes"] = int(cards[uid].get("strikes", 0)) + 1

## The strikes and the whole years on a ball card (0 for the House Ball).
func card_strikes(uid: String) -> int:
	return int(cards[uid].get("strikes", 0)) if cards.has(uid) else 0

func card_years(uid: String) -> int:
	return Seasons.years(int(cards[uid].get("age", 0))) if cards.has(uid) else 0

## Every wandering pin (the Goose Pin) moves one spot along, 10 around to 1, changing places
## with the pin there; its modification, growth and honey go with it. One behind another
## waits for it, so both move one spot. Returns [{from, to}] in the order they moved.
func wander() -> Array:
	var moves := _wander_moves(range(1, RACK_SIZE + 1).filter(func(p): return wanders(p)))
	for move in moves:
		swap_pins("rack:%d" % move.from, "rack:%d" % move.to)
	return moves

static func _wander_moves(waiting: Array) -> Array:
	var moves: Array = []
	while not waiting.is_empty() and waiting.size() < RACK_SIZE:
		for i in range(waiting.size() - 1, -1, -1):
			var to: int = int(waiting[i]) % RACK_SIZE + 1
			if to not in waiting:
				moves.append({"from": int(waiting[i]), "to": to})
				waiting.remove_at(i)
	return moves

## The spot now of the pin that will stand at `position` once the rack has moved `by` spots
## along (Migration) and its wandering pins have moved.
func spot_before(position: int, by: int) -> int:
	var order: Array = range(1, RACK_SIZE + 1).map(func(p): return (p - 1 - by + RACK_SIZE) % RACK_SIZE + 1)
	for move in _wander_moves(range(1, RACK_SIZE + 1).filter(func(p): return wanders(order[p - 1]))):
		var held: int = order[move.from - 1]
		order[move.from - 1] = order[move.to - 1]
		order[move.to - 1] = held
	return order[position - 1]

func wanders(position: int) -> bool:
	return bool(item(rack[position].item_id).get("wanders", false))

func _set_pin(ref: String, entry: Variant) -> void:
	if ref.begins_with("rack:"):
		rack[int(ref.split(":")[1])] = entry
	else:
		reserves[int(ref.split(":")[1]) - 1] = entry

## E18-C49 (Migration): every rack pin moves one spot along, with its modification, its
## growth and its store, and the last wraps to the first. A link between neighbours moves
## with its two pins; loadout() plays it only while they are still neighbours.
func shift_rack() -> void:
	_rotate_rack(1)
	shifted = (shifted + 1) % RACK_SIZE

## The rack back in the player's own order (the match is over).
func restore_rack() -> void:
	if shifted == 0:
		return
	_rotate_rack(RACK_SIZE - shifted)
	shifted = 0
	for position in mod_links.keys(): # one made on a moved rack (Strip and Refit) may not reach at home
		if mod_links[position] not in Rules.NEIGHBOURS[position]:
			mod_links.erase(position)

func _rotate_rack(by: int) -> void:
	var along := func(spot: int) -> int: return (spot - 1 + by) % RACK_SIZE + 1
	var moved := {}
	for position in range(1, RACK_SIZE + 1): # in spot order, as the rack is read
		moved[position] = rack[(position - 1 - by + RACK_SIZE) % RACK_SIZE + 1]
	rack = moved
	var links := {}
	for position in mod_links:
		links[along.call(position)] = along.call(int(mod_links[position]))
	mod_links = links

# --- Play views ----------------------------------------------------------------

## FrameBuilder loadout: rack pins, their modifications and Charms in slot order.
func loadout() -> Dictionary:
	var pins := {}
	var pin_mods := {}
	for position in range(1, RACK_SIZE + 1):
		pins[position] = rack[position].item_id
		if not String(rack[position].mod).is_empty():
			pin_mods[position] = rack[position].mod
	var pin_growth := {}
	for position in range(1, RACK_SIZE + 1):
		pin_growth[position] = int(rack[position].get("growth", 0))
	var out := {"pins": pins, "charms": charms.map(func(e): return e.item_id), "pin_mods": pin_mods,
		"pin_growth": pin_growth, "charm_growth": charms.map(func(e): return int(e.get("growth", 0)))}
	var links := {}
	for position in mod_links:
		if pin_mods.has(position) and reaches(pin_mods[position]) and int(mod_links[position]) in Rules.NEIGHBOURS[position]: # E18-C49: Migration may have parted them
			links[position] = int(mod_links[position])
	if not links.is_empty():
		out["pin_mod_links"] = links
	if mended_spot > 0 and pin_mods.has(mended_spot):
		out["mended_spots"] = [mended_spot] # E18-C27: the Repair Bench's spot
	var stores := {} # E18-C42: the Boiler Pin's store, by spot
	for position in range(1, RACK_SIZE + 1):
		if int(rack[position].get("charge", 0)) > 0:
			stores[position] = int(rack[position].charge)
	if not stores.is_empty():
		out["pin_charge"] = stores
	if heat > 0:
		out["heat"] = heat
	if powder > 0:
		out["powder"] = powder # W20-10: the run's blast store
	var rooted := {} # E18-C50: Ivy's frames on its spot
	for position in range(1, RACK_SIZE + 1):
		if int(rack[position].get("rooted", 0)) > 0 and int(rack[position].get("root_spot", 0)) == position and counts(String(rack[position].mod), "rooted"):
			rooted[position] = int(rack[position].rooted)
	if not rooted.is_empty():
		out["pin_rooted"] = rooted
	return out

## The deck's cards as uid -> item id.
func deck_cards() -> Dictionary:
	var out := {}
	for uid in cards:
		out[uid] = cards[uid].item_id
	return out

func card_mod(uid: String) -> String:
	return cards[uid].mod if cards.has(uid) else ""

func to_dict() -> Dictionary:
	var rack_out := {}
	for position in rack:
		rack_out[str(position)] = rack[position].duplicate()
	var out := {"schema_version": SCHEMA_VERSION, "money": money, "match_number": match_number, "rack": rack_out,
		"reserves": reserves.duplicate(true), "charms": charms.duplicate(true), "cards": cards.duplicate(true),
		"next_card": next_card, "ledger": ledger.duplicate(true), "strike_streak": strike_streak}
	if effects_state > 0:
		out["effects_state"] = effects_state # additive (E18-C02); absent in older saves
	if not upgrades.is_empty():
		out["upgrades"] = upgrades.duplicate(true) # additive (E18-C07)
	if not mod_links.is_empty():
		var links := {}
		for position in mod_links:
			links[str(position)] = int(mod_links[position])
		out["mod_links"] = links # additive (E18-C21)
	if mended_spot > 0:
		out["mended_spot"] = mended_spot # additive (E18-C27)
	if heat > 0:
		out["heat"] = heat # additive (E18-C42)
	if powder > 0:
		out["powder"] = powder # additive (W20-10)
	if floor_used:
		out["floor_used"] = true # additive (E18-C42)
	if shifted > 0:
		out["shifted"] = shifted # additive (E18-C49)
	if season_shift > 0:
		out["season_shift"] = season_shift # additive (E18-C50)
	if harvest > 0:
		out["harvest"] = harvest
	return out

static func from_dict(data: Dictionary, catalogue: Dictionary) -> RefCounted:
	var inventory = load("res://src/rules/run_inventory.gd").new()
	inventory._index(catalogue)
	inventory.money = int(data.money)
	inventory.match_number = int(data.match_number)
	for key in data.rack:
		inventory.rack[int(key)] = _ints(data.rack[key])
	inventory.reserves = data.reserves.map(func(e): return null if e == null else _ints(e))
	inventory.charms = data.charms.map(func(e): return _ints(e))
	for uid in data.cards:
		inventory.cards[uid] = _ints(data.cards[uid])
	inventory.next_card = int(data.next_card)
	inventory.ledger = data.ledger.map(func(row): return {"match": int(row.match), "kind": row.kind, "amount": int(row.amount), "item_id": row.item_id})
	inventory.strike_streak = int(data.get("strike_streak", 0))
	inventory.effects_state = int(data.get("effects_state", 0))
	inventory.upgrades = data.get("upgrades", []).map(func(e): return _ints(e))
	var links: Dictionary = data.get("mod_links", {})
	for key in links:
		inventory.mod_links[int(key)] = int(links[key])
	inventory.mended_spot = int(data.get("mended_spot", 0))
	inventory.heat = int(data.get("heat", 0))
	inventory.powder = clampi(int(data.get("powder", 0)), 0, Rules.POWDER_MAX)
	inventory.floor_used = bool(data.get("floor_used", false))
	inventory.shifted = int(data.get("shifted", 0))
	inventory.season_shift = posmod(int(data.get("season_shift", 0)), Seasons.ORDER.size())
	inventory.harvest = maxi(int(data.get("harvest", 0)), 0)
	return inventory

static func _ints(entry: Dictionary) -> Dictionary:
	var out := {"item_id": entry.item_id, "paid": int(entry.paid), "mod": entry.mod, "mod_paid": int(entry.mod_paid), "growth": int(entry.get("growth", 0))}
	for key in COUNTS: # E18-C42, E18-C50: additive, each only while it counts something
		if int(entry.get(key, 0)) > 0:
			out[key] = int(entry[key])
	return out
