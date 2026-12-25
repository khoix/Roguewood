extends RefCounted
## Between-match shop (E08, design §10/§15, ADR 005). Five slots: two Charms, one
## ball/pin card, one tactical card and one workshop modification. Each slot picks
## a category, rolls an eligible rarity, then picks an item by pool weight; offers
## that the run cannot use are removed before sampling and weights renormalized.
## Its RNG is a dedicated seeded stream: physics, the deck and animation never
## consume it, and its state saves with the run. Every pick is logged.
## E18-C07: when the content has shop upgrades, a License offer follows the slots.
## It is drawn once per Division (at that Division's first visit) and kept through
## rerolls and later visits, sold or not, until the next Division. Owned upgrades
## add the Extra Shelf slot, discount prices, free the first reroll and shift the
## rarity odds (Upgrades).
## W19-9a (Spectral): Wake the Dead's Risen shelf offers an item the run has sold, at
## half price, and Clairvoyance shows what the visit's first reroll would offer (vision).
## W20-9 (Foundry): the Smelter melts an owned item into one a rarity up (smelt), and the
## Pattern Shop casts another copy of an owned item (cast); each once a visit.
## W21-9 (Nature, E18-C50): a Greenhouse keeps one offer for the next visit (keep): the offer
## carries `kept` and the visits it has `waited`, and holds its own slot until it is bought
## or let go.
const Economy = preload("res://src/rules/economy.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const RunInventory = preload("res://src/rules/run_inventory.gd")
const SCHEMA_VERSION := 1
const SLOTS := [["charm"], ["charm"], ["ball", "pin"], ["consumable"], ["pin_mod", "ball_mod"]]
const EXTRA := 5 # Extra Shelf: any category the slots sell
const LICENSE := 6
const SPECIALIST := 7 # Specialist Shelf (E18-C18): any category, the League's specialist items only
const RISEN := 8 # Wake the Dead (W19-9a): an item the run has sold, at half price
const EXTRA_CATEGORIES := ["charm", "ball", "pin", "consumable", "pin_mod", "ball_mod"]
const SLOT_NAMES := ["Charm", "Charm", "Equipment", "Tactical", "Workshop", "Extra Shelf", "License", "Specialist", "Risen"]
## Provisional ordinary-shop rarity weights (percent). Legendary is reward-only.
const RARITY_WEIGHTS := {"common": 55, "uncommon": 30, "rare": 12, "epic": 3, "legendary": 0}
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]
## W20-9: what the Smelter and the Pattern Shop work on (never a shop upgrade), and the
## selection log's slots for their draws.
const WORKED := ["charm", "ball", "pin", "consumable", "pin_mod", "ball_mod"]
const SMELTER := 9
const PATTERN := 10

## ASTRA-ENDLESS: each item's home League (content/catalogue/homes.json).
const Homes = preload("res://content/catalogue/homes.json")
## The Leagues whose items this run may be offered, snapshot at its start (empty: no
## filter, as in fixtures and runs saved before it). A League run lists the Leagues the
## player has opened; a tour, the Leagues it visits.
var open_leagues: Array = []
## An Endless Tour's shop: the first reroll of a visit costs at most $1, and an extra
## Equipment and Workshop offer.
var tour := false
var offers: Array = [] # {slot, item_id ("" = nothing eligible), price, sold}; the License offer also has division; a kept one kept and waited
var visit := 0
var rerolls := 0 # this visit
var division := 1
var specialists: Dictionary = {} # the League's {tags, weight} (E22-L02); content, not saved state
var unlocked: Array = [] # unlock prerequisites already met (E15 supplies these)
var selection_log: Array = []
var risen: Array = [] # W19-9a: item ids bought back from the Risen shelf; each rises once a run
var smelted := 0 # W20-9: the visit the Smelter last melted in (0: never)
var cast_visit := 0 # W20-9: the visit the Pattern Shop last cast in (0: never)
var rng_seed := 0
var _rng := RandomNumberGenerator.new()
var _catalogue: Dictionary = {}

static func create(catalogue: Dictionary, shop_seed: int) -> RefCounted:
	var shop = load("res://src/rules/shop.gd").new()
	shop._catalogue = catalogue
	shop.rng_seed = shop_seed
	shop._rng.seed = shop_seed
	return shop

## Why an item cannot be offered to this run now, or "" when it can.
func ineligibility(item: Dictionary, inventory) -> String:
	if not open_leagues.is_empty() and Homes.data.homes.get(item.id, "") not in open_leagues:
		return "League locked"
	if float(item.pool_weight) <= 0.0 or item.rarity == "legendary":
		return "not in the shop pool"
	if item.unlock.kind != "initial" and not item.unlock.prerequisites.all(func(p): return p in unlocked):
		return "locked"
	if int(item.earliest_division) > division:
		return "later Division"
	if Upgrades.kind(item.id) == "specialist_offer" and specialists.get("tags", []).is_empty():
		return "no specialists in this League"
	if inventory.owned_count(item.id) >= inventory.copy_limit(item.id):
		return "owned limit"
	if inventory.slot_kind(item.category) == "mod":
		if inventory.mod_hosts(item.id).is_empty():
			return "nothing to modify"
	elif inventory.incompatible(item.id):
		return "incompatible with owned items"
	return ""

## tags: when not empty, only items carrying one of them (the Warrant's slot).
func _pool(categories: Array, inventory, excluded: Array, slot: int = -1, tags: Array = []) -> Array:
	var pool: Array = []
	for item in _catalogue.get("items", []):
		if item.category in categories and item.id not in excluded and ineligibility(item, inventory).is_empty() and (slot != SPECIALIST or is_specialist(item)) \
				and (tags.is_empty() or item.get("synergy_tags", []).any(func(t): return t in tags)):
			pool.append(item)
	return pool

## W19-9a (Wake the Dead): the items the run has sold or replaced (its ledger's sales)
## that may rise now, by id: never a legendary or an item with no price, not one that
## has risen already this run, and only what the run could take (its owned limit, a
## host for a modification, no incompatibility). Pool weight, locks and the Division
## do not apply: the run has owned it.
func returnable(inventory) -> Array:
	var out: Array = []
	for row in inventory.ledger:
		var id := String(row.item_id)
		if row.kind != "sale" or id in out or id in risen:
			continue
		var item: Dictionary = inventory.item(id)
		if item.is_empty() or item.rarity == "legendary" or int(item.get("purchase_price", 0)) <= 0:
			continue
		if inventory.owned_count(id) >= inventory.copy_limit(id):
			continue
		if inventory.slot_kind(item.category) == "mod":
			if inventory.mod_hosts(id).is_empty(): continue
		elif inventory.incompatible(id):
			continue
		out.append(id)
	out.sort()
	return out

## An item carrying one of the League's specialist tags.
func is_specialist(item: Dictionary) -> bool:
	var tags: Array = specialists.get("tags", [])
	return item.get("synergy_tags", []).any(func(t): return t in tags)

## New visit after a match: fresh offers, reroll price back to the base.
func open_visit(inventory, at_division: int = 1) -> void:
	visit += 1
	rerolls = 0
	division = at_division
	for offer in offers:
		if offer.has("kept"):
			offer.waited = int(offer.waited) + 1
	_generate(inventory, [])

## inventory: the run, for Punch Card (the first reroll in a visit is free).
func reroll_cost(inventory = null) -> int:
	if tour and rerolls == 0:
		return mini(1, Upgrades.reroll_cost(rerolls, inventory))
	return Upgrades.reroll_cost(rerolls, inventory)

## Replaces every offer, avoiding the previous items wherever the pool allows.
func reroll(inventory) -> Array[String]:
	var errors: Array[String] = inventory.pay(reroll_cost(inventory), "reroll")
	if not errors.is_empty():
		return errors
	rerolls += 1
	_generate(inventory, offers.map(func(o): return o.item_id))
	return errors

func _generate(inventory, previous: Array) -> void:
	var license: Array = offers.filter(func(o): return o.slot == LICENSE and int(o.get("division", 0)) == division)
	var kept: Array = offers.filter(func(o): return o.has("kept") and not o.sold and Upgrades.owned(inventory, "keep_offer") and ineligibility(inventory.item(o.item_id), inventory).is_empty())
	offers = []
	for slot in _slots(inventory):
		if not kept.is_empty() and int(kept[0].slot) == slot: # E18-C50: a Greenhouse's offer, in its own slot
			offers.append(kept.pop_front())
			continue
		var taken: Array = (offers + kept).map(func(o): return o.item_id)
		var pick := _pick_slot(slot, inventory, taken + previous)
		if pick.is_empty():
			pick = _pick_slot(slot, inventory, taken) # the pool allows no visible change
		offers.append({"slot": slot, "item_id": pick.get("id", ""), "price": _price(pick, inventory, slot), "sold": false})
	_guarantee_affordable(inventory)
	if _catalogue.get("items", []).any(func(i): return i.category == "shop_upgrade"):
		offers.append(license[0] if not license.is_empty() else _draw_license(inventory))
	reprice(inventory)

## The ordinary slots, plus Extra Shelf's.
func _slots(inventory) -> Array:
	return range(SLOTS.size()) + ([2, 4] if tour else []) + ([EXTRA] if Upgrades.owned(inventory, "extra_offer") else []) \
		+ ([SPECIALIST] if Upgrades.owned(inventory, "specialist_offer") and not specialists.get("tags", []).is_empty() else [])\
		+ ([RISEN] if Upgrades.owned(inventory, "sold_return") and not returnable(inventory).is_empty() else [])

func _categories(slot: int) -> Array:
	return EXTRA_CATEGORIES if slot in [EXTRA, SPECIALIST] else (["shop_upgrade"] if slot == LICENSE else SLOTS[slot])

## slot: the Risen shelf's offers cost half the price, rounded up (W19-9a), so buying
## one back never costs less than it sold for.
func _price(item: Dictionary, inventory, slot: int = -1) -> int:
	var base := int(item.get("purchase_price", 0))
	if slot == RISEN:
		base = ceili(base / 2.0)
	return Upgrades.price(base, inventory)

## This Division's License offer: one upgrade by rarity and weight, or nothing.
func _draw_license(inventory) -> Dictionary:
	var pick := _pick_slot(LICENSE, inventory, [])
	return {"slot": LICENSE, "item_id": pick.get("id", ""), "price": _price(pick, inventory), "sold": false, "division": division}

## Unsold offers at the run's current prices (a Clearance Tag applies at once).
func reprice(inventory) -> void:
	for offer in offers:
		if not offer.sold and not offer.item_id.is_empty():
			offer.price = _price(inventory.item(offer.item_id), inventory, int(offer.slot))
			if int(offer.get("waited", 0)) > 0:
				offer.price = maxi(Upgrades.MIN_PRICE, int(offer.price) - Upgrades.KEPT_DISCOUNT * int(offer.waited))

## E18-C50 (the Greenhouse): why the offer at `index` cannot be kept for the next visit, or
## "" when it can: not the License (it stays anyway), nor a Risen one.
func keep_blocked(index: int, inventory) -> String:
	if not Upgrades.owned(inventory, "keep_offer"):
		return "no Greenhouse"
	if index < 0 or index >= offers.size() or offers[index].item_id.is_empty() or offers[index].sold:
		return "nothing to keep"
	return "that offer cannot be kept" if int(offers[index].slot) in [LICENSE, RISEN] else ""

## Keeps the offer at `index` for the next visit, or lets it go when it is the one kept. One
## at a time: keeping another lets the last one go, with what it had dropped.
func keep(index: int, inventory) -> Array[String]:
	var errors: Array[String] = []
	var why := keep_blocked(index, inventory)
	if not why.is_empty():
		errors.append(why)
		return errors
	var had: bool = offers[index].has("kept")
	for offer in offers:
		offer.erase("kept")
		offer.erase("waited")
	if not had:
		offers[index].merge({"kept": true, "waited": 0})
	reprice(inventory)
	return errors

## Category first, then rarity among those present, then pool weight.
## E18-C32: with a Royal Warrant the first slot draws from the positional items of
## every ordinary category (as the Charm slot would, when none is eligible).
## W19-9a: Wake the Dead's Risen shelf picks one of the returnable items, evenly.
func _pick_slot(slot: int, inventory, excluded: Array) -> Dictionary:
	if slot == RISEN:
		return _pick_risen(inventory, excluded)
	var tags: Array = []
	if slot == 0 and Upgrades.owned(inventory, "positional_offer"):
		tags = [Upgrades.POSITIONAL]
	if not tags.is_empty() and _pool(EXTRA_CATEGORIES, inventory, excluded, slot, tags).is_empty():
		tags = []
	var categories: Array = []
	for category in (EXTRA_CATEGORIES if not tags.is_empty() else _categories(slot)):
		if not _pool([category], inventory, excluded, slot, tags).is_empty():
			categories.append(category)
	var entry := {"visit": visit, "reroll": rerolls, "slot": slot, "category": "", "rarity": "", "eligible": 0, "item_id": ""}
	if Upgrades.POSITIONAL in tags:
		entry["warrant"] = true
	if categories.is_empty():
		selection_log.append(entry)
		return {}
	var category: String = categories[_rng.randi_range(0, categories.size() - 1)]
	var pool := _pool([category], inventory, excluded, slot, tags)
	var rarity := _roll_rarity(pool, Upgrades.rarity_weights(RARITY_WEIGHTS, inventory))
	var choice := _weighted(pool.filter(func(i): return i.rarity == rarity))
	entry.merge({"category": category, "rarity": rarity, "eligible": pool.size(), "item_id": choice.id}, true)
	selection_log.append(entry)
	return choice

## W19-9a (Wake the Dead): one of the returnable items, evenly, avoiding `excluded`
## where it can.
func _pick_risen(inventory, excluded: Array) -> Dictionary:
	var ids := returnable(inventory)
	var fresh: Array = ids.filter(func(id): return id not in excluded)
	if not fresh.is_empty():
		ids = fresh
	var entry := {"visit": visit, "reroll": rerolls, "slot": RISEN, "category": "", "rarity": "", "eligible": ids.size(), "item_id": "", "risen": true}
	if ids.is_empty():
		selection_log.append(entry)
		return {}
	var item: Dictionary = inventory.item(ids[_rng.randi_range(0, ids.size() - 1)])
	entry.merge({"category": item.category, "rarity": item.rarity, "item_id": item.id}, true)
	selection_log.append(entry)
	return item

## W19-9a (Clairvoyance): what the visit's first reroll would offer, slot by slot
## ({slot, item_id, price}; not the License offer, which a reroll keeps). It is worked
## out on the shop's own stream as reroll() would, after paying, and then everything
## is put back exactly, so the reroll draws the same. Empty without the upgrade, after
## the visit's first reroll, or when the run cannot pay for it.
func vision(inventory) -> Array:
	if rerolls > 0 or not Upgrades.owned(inventory, "reroll_vision"):
		return []
	var cost := reroll_cost(inventory)
	if cost > inventory.money:
		return []
	var kept := {"offers": offers.duplicate(true), "log": selection_log.duplicate(true), "state": _rng.state}
	inventory.money -= cost
	rerolls += 1
	_generate(inventory, offers.map(func(o): return o.item_id))
	var seen: Array = offers.filter(func(o): return o.slot != LICENSE).map(func(o): return {"slot": o.slot, "item_id": o.item_id, "price": o.price})
	inventory.money += cost
	rerolls -= 1
	offers = kept.offers
	selection_log = kept.log
	_rng.state = kept.state
	return seen

# --- W20-9 (E18-C46): the Smelter and the Pattern Shop ---------------------------

## The rarity one step up for the Smelter ("" when there is none the shop sells).
static func next_rarity(rarity: String) -> String:
	var at := RARITIES.find(rarity)
	return RARITIES[at + 1] if at >= 0 and at + 1 < RARITIES.size() and RARITY_WEIGHTS[RARITIES[at + 1]] > 0 else ""

## The item an owned ref holds (a modification for `mod-` refs).
static func held(ref: String, inventory) -> String:
	if ref.begins_with(RunInventory.MOD_REF):
		var host = inventory.entry_at(ref.trim_prefix(RunInventory.MOD_REF))
		return String(host.mod) if host != null else ""
	var entry = inventory.entry_at(ref)
	return String(entry.item_id) if entry != null else ""

## What the Smelter can melt now, as owned refs: items of the worked categories with a
## price and something a rarity up to pour, never a Wood Pin (the rack's base pin) or a
## ball card that carries a modification (it would be lost with it). Empty without the
## upgrade or once it has melted this visit.
func meltable(inventory) -> Array:
	var out: Array = []
	if not Upgrades.owned(inventory, "smelt") or smelted == visit:
		return out
	for owned in inventory.entries():
		var ref: String = owned.ref
		if ref.begins_with("upgrade:"):
			continue
		var refs: Array = [ref]
		if not String(owned.entry.mod).is_empty():
			refs.append(RunInventory.MOD_REF + ref)
		for r in refs:
			var id := held(r, inventory)
			var item: Dictionary = inventory.item(id)
			if item.is_empty() or id == RunInventory.WOOD or item.category not in WORKED or int(item.get("purchase_price", 0)) <= 0:
				continue
			if r.begins_with("card:") and not String(owned.entry.mod).is_empty():
				continue
			if not smelt_pool(inventory, r, 1).is_empty():
				out.append(r)
	return out

## What melting the item at `ref` could pour: the items of its category one rarity up
## that the shop could offer the run once it is gone (League, pool, unlock, Division,
## owned limit, a host, no incompatibility) and that can stand in its place. `most`
## stops the search there (0: all of them).
func smelt_pool(inventory, ref: String, most := 0) -> Array:
	var old: Dictionary = inventory.item(held(ref, inventory))
	var rarity := next_rarity(String(old.get("rarity", "")))
	if rarity.is_empty():
		return []
	var after = RunInventory.from_dict(inventory.to_dict(), _catalogue)
	after.melt(ref)
	var place := ref.trim_prefix(RunInventory.MOD_REF)
	var out: Array = []
	for item in _catalogue.get("items", []):
		if item.category != old.category or item.rarity != rarity or not ineligibility(item, after).is_empty():
			continue
		if item.category == "pin" and place.begins_with("rack:"):
			var mod_id: String = after.rack[int(place.get_slice(":", 1))].mod
			if not mod_id.is_empty() and (item.id in after.item(mod_id).get("incompatibilities", []) or mod_id in item.get("incompatibilities", [])):
				continue
		if RunInventory.slot_kind(item.category) == "mod" and place not in after.mod_hosts(item.id):
			continue
		out.append(item)
		if out.size() == most:
			break
	return out

## The Smelter: melts the item at `ref` (one of meltable()) and pours one item of its
## pool, by pool weight on the shop's own stream, into its place. Once a visit. Returns
## {errors, item_id, melted: the id lost}. It took two of one rarity until W20-14 (G17:
## a run seldom held a pair it could spare).
func smelt(ref: String, inventory) -> Dictionary:
	var errors: Array[String] = []
	if not Upgrades.owned(inventory, "smelt"):
		errors.append("no Smelter")
	elif smelted == visit:
		errors.append("the Smelter has melted this visit")
	elif ref not in meltable(inventory):
		errors.append("that cannot melt")
	if not errors.is_empty():
		return {"errors": errors, "item_id": "", "melted": ""}
	var pool := smelt_pool(inventory, ref)
	var choice := _weighted(pool)
	var melted: String = inventory.melt(ref)
	errors = inventory.put(choice.id, ref)
	inventory.tidy_reserves() # PIN-KEEP: a reserve Wood whose modification melted
	smelted = visit
	selection_log.append({"visit": visit, "reroll": rerolls, "slot": SMELTER, "category": choice.category, "rarity": choice.rarity,
		"eligible": pool.size(), "item_id": choice.id, "melted": melted})
	reprice(inventory)
	return {"errors": errors, "item_id": choice.id, "melted": melted}

## The Pattern Shop's price for another copy: $1 under the shop's own (a Clearance Tag
## takes its dollar too), never under $1. It asked $2 over until W20-14 (G17).
func cast_price(item_id: String, inventory) -> int:
	return maxi(Upgrades.MIN_PRICE, Upgrades.price(int(inventory.item(item_id).get("purchase_price", 0)), inventory) - Upgrades.CAST_DISCOUNT)

## What the Pattern Shop can cast now: the run's own items (worked categories, with a
## price, not legendary, never a Wood Pin) that it can take another copy of and has a
## place for. Empty without the upgrade or once it has cast this visit.
func castable(inventory) -> Array:
	var out: Array = []
	if not Upgrades.owned(inventory, "cast") or cast_visit == visit:
		return out
	for owned in inventory.entries():
		for id in [String(owned.entry.item_id), String(owned.entry.mod)]:
			var item: Dictionary = inventory.item(id)
			if id.is_empty() or id == RunInventory.WOOD or id in out or item.is_empty() or item.category not in WORKED or item.rarity == "legendary" or int(item.get("purchase_price", 0)) <= 0:
				continue
			if inventory.owned_count(id) >= inventory.copy_limit(id) or inventory.placements(id).is_empty():
				continue
			out.append(id)
	return out

## Everything a cast would do, without doing it (as plan() does for an offer).
func cast_plan(item_id: String, inventory) -> Dictionary:
	if item_id not in castable(inventory):
		return {"ok": false, "reason": "the Pattern Shop cannot cast that now"}
	var price := cast_price(item_id, inventory)
	if price > inventory.money:
		return {"ok": false, "reason": "insufficient funds"}
	return {"ok": true, "price": price, "item_id": item_id, "placements": inventory.placements(item_id)}

## The Pattern Shop: pays and places another copy of `item_id` at `target` (a place from
## cast_plan's placements). Once a visit. Refused requests change nothing.
func cast(item_id: String, target: String, inventory, give_up: String = "") -> Array[String]:
	var errors: Array[String] = []
	var p := cast_plan(item_id, inventory)
	if not p.ok:
		errors.append(p.reason)
		return errors
	if not p.placements.any(func(o): return o.target == target):
		errors.append("not a valid place: " + target)
		return errors
	errors = inventory.pay(p.price, "purchase", item_id)
	if not errors.is_empty():
		return errors
	errors = inventory.place(item_id, p.price, target, give_up)
	if not errors.is_empty():
		inventory.credit(p.price, "refund", item_id)
		return errors
	cast_visit = visit
	selection_log.append({"visit": visit, "reroll": rerolls, "slot": PATTERN, "category": inventory.item(item_id).category,
		"rarity": inventory.item(item_id).rarity, "eligible": 1, "item_id": item_id})
	reprice(inventory)
	return errors

## Rarities with nothing eligible are dropped and the rest renormalized.
func _roll_rarity(pool: Array, weights: Dictionary = RARITY_WEIGHTS) -> String:
	var present := {}
	for item in pool:
		present[item.rarity] = true
	var total := 0.0
	for rarity in RARITIES:
		if present.has(rarity): total += weights[rarity]
	if total <= 0.0:
		return pool[0].rarity
	var roll := _rng.randf() * total
	for rarity in RARITIES:
		if not present.has(rarity) or weights[rarity] <= 0:
			continue
		roll -= weights[rarity]
		if roll < 0.0:
			return rarity
	for rarity in RARITIES:
		if present.has(rarity) and weights[rarity] > 0: return rarity
	return pool[0].rarity

## E22-L02: a League's specialist weights. An item carrying one of the League's tags
## counts `weight` times in the pick within its category and rarity; nothing is
## excluded, and a League without specialists picks exactly as before.
func pool_weight(item: Dictionary) -> float:
	var base := float(item.pool_weight)
	var tags: Array = specialists.get("tags", [])
	if tags.is_empty() or not item.get("synergy_tags", []).any(func(t): return t in tags):
		return base
	return base * float(specialists.get("weight", 1.0))

func _weighted(pool: Array) -> Dictionary:
	pool.sort_custom(func(a, b): return a.id < b.id)
	var total := 0.0
	for item in pool:
		total += pool_weight(item)
	var roll := _rng.randf() * total
	for item in pool:
		roll -= pool_weight(item)
		if roll < 0.0:
			return item
	return pool[-1]

## If nothing on offer is affordable but something eligible is, one slot offers it.
func _guarantee_affordable(inventory) -> void:
	if offers.any(func(o): return not o.item_id.is_empty() and o.price <= inventory.money):
		return
	var taken: Array = offers.map(func(o): return o.item_id)
	var candidates: Array = []
	for slot in SLOTS.size():
		if offers[slot].has("kept"): continue
		var affordable := _pool(SLOTS[slot], inventory, taken).filter(func(i): return _price(i, inventory) <= inventory.money)
		if not affordable.is_empty():
			candidates.append([slot, affordable])
	if candidates.is_empty():
		return
	var pick: Array = candidates[_rng.randi_range(0, candidates.size() - 1)]
	var choice := _weighted(pick[1])
	offers[pick[0]] = {"slot": pick[0], "item_id": choice.id, "price": _price(choice, inventory), "sold": false}
	selection_log.append({"visit": visit, "reroll": rerolls, "slot": pick[0], "category": choice.category, "rarity": choice.rarity,
		"eligible": pick[1].size(), "item_id": choice.id, "guarantee": true})

## Everything a purchase would do, without doing it: price, affordability and the
## explicit placements (including replacements that sell what they replace).
func plan(index: int, inventory) -> Dictionary:
	if index < 0 or index >= offers.size():
		return {"ok": false, "reason": "no such offer"}
	var offer: Dictionary = offers[index]
	if offer.item_id.is_empty() or offer.sold:
		return {"ok": false, "reason": "sold" if offer.sold else "nothing on offer"}
	var item: Dictionary = inventory.item(offer.item_id)
	var reason := ineligibility(item, inventory) if int(offer.slot) != RISEN else ("" if offer.item_id in returnable(inventory) else "cannot take it now")
	if not reason.is_empty():
		return {"ok": false, "reason": reason}
	if offer.price > inventory.money:
		return {"ok": false, "reason": "insufficient funds"}
	var options: Array = inventory.placements(offer.item_id)
	if options.is_empty():
		return {"ok": false, "reason": "no place for it"}
	return {"ok": true, "price": offer.price, "item_id": offer.item_id, "placements": options}

## Buys an offer into a target chosen from plan().placements (give_up: see place()). Refused requests
## change nothing; cancelling is simply not calling this.
func buy(index: int, target: String, inventory, give_up: String = "") -> Array[String]:
	var errors: Array[String] = []
	var p := plan(index, inventory)
	if not p.ok:
		errors.append(p.reason)
		return errors
	if not p.placements.any(func(o): return o.target == target):
		errors.append("not a valid place: " + target)
		return errors
	errors = inventory.pay(p.price, "purchase", p.item_id)
	if not errors.is_empty():
		return errors
	errors = inventory.place(p.item_id, p.price, target, give_up)
	if not errors.is_empty(): # cannot happen after plan(); refund so state stays whole
		inventory.credit(p.price, "refund", p.item_id)
		return errors
	offers[index].sold = true
	if int(offers[index].slot) == RISEN:
		risen.append(p.item_id)
	reprice(inventory)
	return errors

func to_dict() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "offers": offers.duplicate(true), "visit": visit, "rerolls": rerolls, "division": division,
		"unlocked": unlocked.duplicate(), "risen": risen.duplicate(), "selection_log": selection_log.duplicate(true), "seed": str(rng_seed), "rng_state": str(_rng.state)} \
		.merged({"open_leagues": open_leagues.duplicate()} if not open_leagues.is_empty() else {}) \
		.merged({"smelted": smelted} if smelted > 0 else {}).merged({"cast": cast_visit} if cast_visit > 0 else {}) # W20-9

static func from_dict(data: Dictionary, catalogue: Dictionary) -> RefCounted:
	var shop = create(catalogue, int(data.seed))
	shop.offers = data.offers.map(func(o):
		var offer := {"slot": int(o.slot), "item_id": o.item_id, "price": int(o.price), "sold": bool(o.sold)}
		if o.has("division"): offer["division"] = int(o.division)
		if o.has("kept"): offer.merge({"kept": true, "waited": int(o.get("waited", 0))})
		return offer)
	shop.visit = int(data.visit)
	shop.rerolls = int(data.rerolls)
	shop.division = int(data.division)
	shop.unlocked = data.unlocked.duplicate()
	shop.open_leagues = data.get("open_leagues", []).duplicate()
	shop.risen = data.get("risen", []).duplicate()
	shop.smelted = int(data.get("smelted", 0)) # W20-9
	shop.cast_visit = int(data.get("cast", 0))
	shop.selection_log = data.selection_log.map(func(e):
		var entry: Dictionary = e.duplicate()
		for key in ["visit", "reroll", "slot", "eligible"]:
			entry[key] = int(entry[key])
		return entry)
	shop._rng.state = int(data.rng_state)
	return shop

## ASTRA-ENDLESS (Gauntlet): the next shop holds a Rare or better offer when any can be
## offered, replacing the first ordinary slot's.
func guarantee_rare(inventory) -> void:
	for offer in offers:
		if inventory.item(offer.item_id).get("rarity","") in ["rare","epic"]: return
	for slot in SLOTS.size():
		if offers[slot].has("kept"): continue
		var pool := _pool(SLOTS[slot],inventory,[]).filter(func(item): return item.rarity in ["rare","epic"])
		if pool.is_empty(): continue
		var chosen := _weighted(pool)
		offers[slot].item_id = chosen.id
		offers[slot].price = _price(chosen,inventory,slot)
		return
