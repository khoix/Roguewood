extends RefCounted
## E18-C07 shop upgrades ("Pro Shop licences", design §3 and §15): bought from the
## shop's License offer, kept for the rest of the attempt, never sold, one of each.
## A closed vocabulary keyed by catalogue id, like rival rules and tactics; unknown
## upgrades do nothing. Every number here is provisional (E24).
##   free_reroll  (Punch Card):     the first reroll in each shop visit is free.
##   reserve_slot (Pin Caddy):      one more reserve slot for pins.
##   discount     (Clearance Tag):  every offer costs $1 less (never under $1).
##   interest_cap (Savings Book):   the interest cap rises by $2.
##   extra_offer  (Extra Shelf):    the shop shows one more offer, of any category.
##   rarity_shift (Spotlight Sign): uncommon and rare offers come up more often.
## E18-C18 (Neon):
##   sell_bonus       (Trade-In):          a sale returns $1 more, never more than was paid.
##   specialist_offer (Specialist Shelf):  one more offer, drawn from the League's
##                    specialist items; never offered in a League without specialists.
## E18-C27 (Salvage):
##   mend_spot (Repair Bench): mends one rack spot, chosen when bought: the modification
##                    there works through Rust (RunInventory.mended_spot).
##   sell_mods (Scrap Stall): a modification can be sold on its own; its host stays.
## E18-C32 (Royal):
##   positional_offer (Royal Warrant): the first offer of every visit and reroll is a
##                    positional item (synergy tag `positional`), of any ordinary category.
##   rack_savings (Treasury): for interest, each rack pin that is not Wood counts as
##                    $3 held (the cap still applies).
## E18-C38 (Spectral):
##   echo_offer (Séance Table): the first offer of every visit and reroll is a retrigger
##                    or phase item (synergy tag `retrigger` or `phase`), of any ordinary
##                    category; with a Royal Warrant it is the second offer instead.
##   charm_copy (Echo Stall): one more offer each visit and reroll, a copy of a Charm the
##                    run owns (not a legendary), at its price. It may be bought though
##                    the run owns that Charm already: two of it play side by side.
const Economy = preload("res://src/rules/economy.gd")
const KINDS := {"shop_upgrade.punch_card": "free_reroll", "shop_upgrade.pin_caddy": "reserve_slot", "shop_upgrade.clearance_tag": "discount",
	"shop_upgrade.savings_book": "interest_cap", "shop_upgrade.extra_shelf": "extra_offer", "shop_upgrade.spotlight_sign": "rarity_shift",
	"shop_upgrade.trade_in": "sell_bonus", "shop_upgrade.specialist_shelf": "specialist_offer",
	"shop_upgrade.repair_bench": "mend_spot", "shop_upgrade.scrap_stall": "sell_mods",
	"shop_upgrade.royal_warrant": "positional_offer", "shop_upgrade.treasury": "rack_savings", # E18-C32
	"shop_upgrade.seance_table": "echo_offer", "shop_upgrade.echo_stall": "charm_copy"} # E18-C38
const POSITIONAL := "positional"
const SEANCE_TAGS := ["retrigger", "phase"] # E18-C38
const RACK_SAVINGS := 3
const SELL_BONUS := 1
const DISCOUNT := 1
const MIN_PRICE := 1
const INTEREST_BONUS := 2
const RESERVE_BONUS := 1
const SPOTLIGHT_WEIGHTS := {"common": 40, "uncommon": 38, "rare": 18, "epic": 4, "legendary": 0}

static func kind(item_id: String) -> String:
	return KINDS.get(item_id, "")

## What the upgrade does, for cards and shop offers ("" for other items).
static func describe(item_id: String) -> String:
	match kind(item_id):
		"free_reroll": return "First reroll each visit is free · kept"
		"reserve_slot": return "+%d reserve slot · kept" % RESERVE_BONUS
		"discount": return "Offers cost $%d less (min $%d) · kept" % [DISCOUNT, MIN_PRICE]
		"interest_cap": return "Interest cap $%d → $%d · kept" % [Economy.INTEREST_CAP, Economy.INTEREST_CAP + INTEREST_BONUS]
		"extra_offer": return "+1 shop offer, any category · kept"
		"rarity_shift": return "Rarer offers: Uncommon %d%%, rare %d%% · kept" % [SPOTLIGHT_WEIGHTS.uncommon, SPOTLIGHT_WEIGHTS.rare]
		"sell_bonus": return "Sales return $%d more · kept" % SELL_BONUS
		"specialist_offer": return "+1 offer from the League's specialists · kept"
		"mend_spot": return "One rack spot's modification works through Rust · kept"
		"sell_mods": return "Sell a modification on its own · kept"
		"positional_offer": return "The first offer is always a positional item · kept"
		"rack_savings": return "Interest counts each non-Wood rack pin as $%d held · kept" % RACK_SAVINGS
		"echo_offer": return "The first offer is always a retrigger or phase item · kept"
		"charm_copy": return "+1 offer: A copy of a Charm you own · kept"
	return ""

## True when the run owns an upgrade of this kind. inventory: a RunInventory (or null).
static func owned(inventory, upgrade_kind: String) -> bool:
	return inventory != null and inventory.upgrades.any(func(e): return kind(e.item_id) == upgrade_kind)

static func price(base: int, inventory) -> int:
	return maxi(MIN_PRICE, base - DISCOUNT) if owned(inventory, "discount") and base > 0 else base

## Reroll cost after `rerolls` paid this visit: with Punch Card the first is free and
## the usual sequence follows it.
static func reroll_cost(rerolls: int, inventory) -> int:
	if not owned(inventory, "free_reroll"):
		return Economy.reroll_cost(rerolls)
	return 0 if rerolls == 0 else Economy.reroll_cost(rerolls - 1)

## A sale with Trade-In: $1 more, but never more than was paid (paid 0: kit and
## reward items, whose base sale value takes the bonus).
static func sale(value: int, paid: int, inventory) -> int:
	if not owned(inventory, "sell_bonus"):
		return value
	return mini(value + SELL_BONUS, paid) if paid > 0 else value + SELL_BONUS

static func interest(balance: int, inventory) -> int:
	var cap: int = Economy.INTEREST_CAP + (INTEREST_BONUS if owned(inventory, "interest_cap") else 0)
	return mini(floori((maxi(balance, 0) + savings(inventory)) / float(Economy.INTEREST_STEP)), cap)

## E18-C32: what a Treasury adds to the balance for interest ($3 a non-Wood rack pin).
static func savings(inventory) -> int:
	if not owned(inventory, "rack_savings"):
		return 0
	return RACK_SAVINGS * inventory.rack.values().filter(func(e): return e != null and String(e.item_id) != "pin.wood").size()

static func rarity_weights(base: Dictionary, inventory) -> Dictionary:
	return SPOTLIGHT_WEIGHTS if owned(inventory, "rarity_shift") else base

## One line per owned upgrade for the shop's summary.
static func summary(inventory, names: Dictionary) -> String:
	return ", ".join(inventory.upgrades.map(func(e): return names.get(e.item_id, e.item_id)))
