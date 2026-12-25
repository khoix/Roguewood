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
## W19-9a (Spectral, E18-C40; in place of E18-C38's Séance Table and Echo Stall):
##   reroll_vision (Clairvoyance): before the first reroll of each visit, the shop shows
##                    what that reroll would offer (Shop.vision).
##   sold_return (Wake the Dead): one more offer each visit and reroll, on the Risen
##                    shelf: an item the run has sold, at half its price; each item rises
##                    once a run (Shop.RISEN).
## W20-9 (Foundry, E18-C46; new patterns, D13):
##   smelt (Smelter): once each visit, an owned item melts into a random one of its
##                    category, a rarity up (Shop.smelt; two into one until W20-14).
##   cast (Pattern Shop): once each visit, another copy of an owned item, not offered,
##                    for $1 less than its price (Shop.cast; +$2 until W20-14).
## W21-9 (Nature, E18-C50; its card comes with W21-12):
##   keep_offer (Greenhouse): one offer can be kept for the next visit, in its own slot and
##                    through rerolls, $1 cheaper for each visit it waits (Shop.keep).
const Economy = preload("res://src/rules/economy.gd")
const KINDS := {"shop_upgrade.punch_card": "free_reroll", "shop_upgrade.pin_caddy": "reserve_slot", "shop_upgrade.clearance_tag": "discount",
	"shop_upgrade.savings_book": "interest_cap", "shop_upgrade.extra_shelf": "extra_offer", "shop_upgrade.spotlight_sign": "rarity_shift",
	"shop_upgrade.trade_in": "sell_bonus", "shop_upgrade.specialist_shelf": "specialist_offer",
	"shop_upgrade.repair_bench": "mend_spot", "shop_upgrade.scrap_stall": "sell_mods",
	"shop_upgrade.royal_warrant": "positional_offer", "shop_upgrade.treasury": "rack_savings", # E18-C32
	"shop_upgrade.clairvoyance": "reroll_vision", "shop_upgrade.wake_the_dead": "sold_return", # W19-9a
	"shop_upgrade.smelter": "smelt", "shop_upgrade.pattern_shop": "cast", # W20-9
	"shop_upgrade.greenhouse": "keep_offer"} # E18-C50
const KEPT_DISCOUNT := 1 # E18-C50: what a kept offer drops by each visit it waits
const CAST_DISCOUNT := 1 # W20-14 (G17): the Pattern Shop's copy costs this much under its price
const POSITIONAL := "positional"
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
		"free_reroll": return "First reroll each visit is free · Kept"
		"reserve_slot": return "+%d Reserve Slot · Kept" % RESERVE_BONUS
		"discount": return "Offers cost $%d less (min $%d) · Kept" % [DISCOUNT, MIN_PRICE]
		"interest_cap": return "Interest cap $%d → $%d · Kept" % [Economy.INTEREST_CAP, Economy.INTEREST_CAP + INTEREST_BONUS]
		"extra_offer": return "+1 Shop Offer, any category · Kept"
		"rarity_shift": return "Rarer offers: Uncommon %d%%, rare %d%% · Kept" % [SPOTLIGHT_WEIGHTS.uncommon, SPOTLIGHT_WEIGHTS.rare]
		"sell_bonus": return "Sales return $%d more · Kept" % SELL_BONUS
		"specialist_offer": return "+1 Offer from the League's specialists · Kept"
		"mend_spot": return "One rack spot's modification works through Rust · Kept"
		"sell_mods": return "Sell a modification on its own · Kept"
		"positional_offer": return "The first offer is always a positional item · Kept"
		"rack_savings": return "Interest counts each non-Wood rack pin as $%d held · Kept" % RACK_SAVINGS
		"reroll_vision": return "See the first reroll's offers before you pay · Kept"
		"sold_return": return "+1 Offer: An item you sold, at half price · Kept"
		"smelt": return "Once a visit: Melt an item into a random rarer one · Kept"
		"keep_offer": return "Keep one offer for the next visit: $%d cheaper each visit it waits · Kept" % KEPT_DISCOUNT
		"cast": return "Once a visit: Copy an item you own for $%d less · Kept" % CAST_DISCOUNT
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
