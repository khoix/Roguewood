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
const Economy = preload("res://src/rules/economy.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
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

## ASTRA-ENDLESS: each item's home League (content/catalogue/homes.json).
const Homes = preload("res://content/catalogue/homes.json")
## The Leagues whose items this run may be offered, snapshot at its start (empty: no
## filter, as in fixtures and runs saved before it). A League run lists the Leagues the
## player has opened; a tour, the Leagues it visits.
var open_leagues: Array = []
## An Endless Tour's shop: the first reroll of a visit costs at most $1, and an extra
## Equipment and Workshop offer.
var tour := false
var offers: Array = [] # {slot, item_id ("" = nothing eligible), price, sold}; the License offer also has division
var visit := 0
var rerolls := 0 # this visit
var division := 1
var specialists: Dictionary = {} # the League's {tags, weight} (E22-L02); content, not saved state
var unlocked: Array = [] # unlock prerequisites already met (E15 supplies these)
var selection_log: Array = []
var risen: Array = [] # W19-9a: item ids bought back from the Risen shelf; each rises once a run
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
	offers = []
	for slot in _slots(inventory):
		var taken: Array = offers.map(func(o): return o.item_id)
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

## Buys an offer into a target chosen from plan().placements. Refused requests
## change nothing; cancelling is simply not calling this.
func buy(index: int, target: String, inventory) -> Array[String]:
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
	errors = inventory.place(p.item_id, p.price, target)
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
		.merged({"open_leagues": open_leagues.duplicate()} if not open_leagues.is_empty() else {})

static func from_dict(data: Dictionary, catalogue: Dictionary) -> RefCounted:
	var shop = create(catalogue, int(data.seed))
	shop.offers = data.offers.map(func(o):
		var offer := {"slot": int(o.slot), "item_id": o.item_id, "price": int(o.price), "sold": bool(o.sold)}
		if o.has("division"): offer["division"] = int(o.division)
		return offer)
	shop.visit = int(data.visit)
	shop.rerolls = int(data.rerolls)
	shop.division = int(data.division)
	shop.unlocked = data.unlocked.duplicate()
	shop.open_leagues = data.get("open_leagues", []).duplicate()
	shop.risen = data.get("risen", []).duplicate()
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
		var pool := _pool(SLOTS[slot],inventory,[]).filter(func(item): return item.rarity in ["rare","epic"])
		if pool.is_empty(): continue
		var chosen := _weighted(pool)
		offers[slot].item_id = chosen.id
		offers[slot].price = _price(chosen,inventory,slot)
		return
