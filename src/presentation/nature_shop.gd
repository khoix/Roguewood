extends "res://src/presentation/foundry_shop.gd"
## W21-18 (AV-NA3): Nature in the shop, one row at a time as Foundry's:
## - the Greenhouse: the offer put under glass, and at the next visit what waiting saved;
## - the Late Bloomer: how far its bud has opened after each match, until it is in bloom.
## Read from what happened (the shop's kept offer, the match's settlement), never from
## ownership alone; a restored shop sets its baseline first, so nothing replays.
const GREENHOUSE = "shop_upgrade.greenhouse"
const BLOOMER = "charm.late_bloomer"
const BLOOMS := 4 # the matches its bud needs (content/catalogue.json, growth_min)
var _kept: Array = []
var _settled := -1

func _row_name() -> String: return "NatureShopCue"

func _busy() -> bool:
	return super() or (director != null and director.foundry_shop.row.visible)

func _baseline() -> void:
	_kept = _under_glass()
	_settled = int(lab.settlement.get("match", -1))

## [the kept offer, the visits it has waited], [] for none.
func _under_glass() -> Array:
	for offer in _shop.offers:
		if offer.has("kept") and not offer.sold: return [offer.item_id, int(offer.get("waited", 0)), int(offer.price)]
	return []

func _watch() -> void:
	if lab.state != "shop": return
	if int(lab.settlement.get("match", -1)) != _settled:
		_settled = int(lab.settlement.get("match", -1))
		for grown in lab.settlement.get("grown", []):
			if grown.item_id == BLOOMER: _bloom(int(_run.charms[int(String(grown.ref).get_slice(":", 1)) - 1].get("growth", 0)))
	var now := _under_glass()
	if now.slice(0, 2) == _kept.slice(0, 2): return
	_kept = now
	if now.is_empty(): return
	var made: Dictionary = _run.item(now[0])
	var saved: int = int(now[1]) * preload("res://src/rules/upgrades.gd").KEPT_DISCOUNT
	_pending.append({"id": GREENHOUSE, "details": {"item": now[0], "visit": _shop.visit, "waited": now[1], "caption": "KEPT" if saved == 0 else "−$%d" % saved},
		"text": ("Greenhouse · %s is under glass until your next visit" % made.name) if saved == 0 else "Greenhouse · %s waited for you: Now $%d" % [made.name, now[2]]})

func _bloom(matches: int) -> void:
	if matches > BLOOMS: return
	var open := matches == BLOOMS
	_pending.append({"id": BLOOMER, "details": {"visit": _shop.visit, "count": matches, "grown": true, "caption": "IN BLOOM" if open else "%d OF %d" % [matches, BLOOMS]},
		"text": "Late Bloomer · In bloom: ×1.75 Mult from now on" if open else "Late Bloomer · Its bud opens: %d of %d matches" % [matches, BLOOMS]})
