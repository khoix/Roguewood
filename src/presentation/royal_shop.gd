extends Node
## W18-8 (AV-R4): Royal's two shop upgrades, shown in the shop when they act.
## - Royal Warrant: a visit or reroll whose first offer the Warrant drew (the shop's own
##   selection log marks it), named with the item it brought.
## - Treasury: a settlement whose interest the counted rack pins raised (the run's
##   ledger and the settlement's own numbers), with the pins counted and the dollars.
## Both are read from what happened, never from ownership alone; a restored shop or a
## new attempt sets its baseline first, so nothing replays.
const WARRANT = "shop_upgrade.royal_warrant"
const TREASURY = "shop_upgrade.treasury"
const Assets = preload("res://src/presentation/item_assets.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Economy = preload("res://src/rules/economy.gd")
var lab: Control
var director: Node
var row: HBoxContainer
var glyph: Control
var caption: Label
var history: Array = [] # {id, details, text, audio}
var _shop: RefCounted
var _seen := Vector2i(-1, -1) # (visit, reroll) already shown or set as the baseline
var _run: RefCounted
var _cursor := 0
var _pending: Array = [] # cues waiting for the shop to show

func _ready() -> void:
	row = HBoxContainer.new()
	row.name = "RoyalUpgradeCue"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	lab.shop_panel._main.add_child(row)
	lab.shop_panel._main.move_child(row, 2)
	glyph = preload("res://src/presentation/ability_glyph.gd").new()
	row.add_child(glyph)
	caption = Label.new()
	caption.name = "Caption"
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 20)
	row.add_child(caption)
	row.hide()

func _process(_delta: float) -> void:
	glyph.enabled = lab.motion.sound.enabled
	if lab.run == null or lab.shop == null:
		row.visible = false
		return
	if lab.shop != _shop or lab.run != _run:
		_shop = lab.shop
		_run = lab.run
		_seen = Vector2i(_shop.visit, _shop.rerolls)
		_cursor = _run.ledger.size()
		_pending.clear()
	if _cursor > _run.ledger.size(): _cursor = _run.ledger.size()
	while _cursor < _run.ledger.size():
		var entry: Dictionary = _run.ledger[_cursor]
		_cursor += 1
		if entry.get("kind", "") == "interest": _treasury()
	var now := Vector2i(_shop.visit, _shop.rerolls)
	if now != _seen:
		_seen = now
		_warrant()
	# One at a time: the next waits for the one showing to finish.
	if lab.state == "shop" and not _pending.is_empty() and (glyph.style == null or glyph.age >= glyph.style.duration):
		var next: Dictionary = _pending.pop_front()
		_show(next.id, next.details, next.text)
	row.visible = lab.state == "shop" and glyph.enabled and glyph.style != null and glyph.age < glyph.style.duration

## The first offer of this visit or reroll, when the Warrant drew it.
func _warrant() -> void:
	if Assets.slot(WARRANT, "activation") == null: return
	for entry in _shop.selection_log:
		if int(entry.visit) == _shop.visit and int(entry.reroll) == _shop.rerolls and int(entry.slot) == 0 and entry.get("warrant", false) and not String(entry.item_id).is_empty():
			var name: String = lab._names.get(entry.item_id, entry.item_id)
			_pending.append({"id": WARRANT, "details": {"item": entry.item_id, "visit": _shop.visit, "reroll": _shop.rerolls},
				"text": "Royal Warrant · the first offer is positional: %s" % name})
			return

## The interest the Treasury's counted pins added at this settlement, if any.
func _treasury() -> void:
	if not Upgrades.owned(_run, "rack_savings") or Assets.slot(TREASURY, "activation") == null: return
	var settled: Dictionary = lab.settlement
	var held := int(settled.get("balance_before", 0))
	var cap: int = Economy.INTEREST_CAP + (Upgrades.INTEREST_BONUS if Upgrades.owned(_run, "interest_cap") else 0)
	var plain: int = mini(floori(maxi(held, 0) / float(Economy.INTEREST_STEP)), cap)
	var bonus: int = int(settled.get("interest", 0)) - plain
	if bonus <= 0: return
	var savings: int = Upgrades.savings(_run)
	var pins: int = savings / Upgrades.RACK_SAVINGS
	_pending.append({"id": TREASURY, "details": {"op": "payout", "amount": bonus, "count": pins, "savings": savings, "match": int(settled.get("match", 0))},
		"text": "Treasury · %d rack pin%s count as $%d held: interest +$%d" % [pins, "" if pins == 1 else "s", savings, bonus]})

func _show(id: String, details: Dictionary, text: String) -> void:
	var before: int = lab.motion.sound.played
	director.cue(id, "shop", false, details)
	glyph.show_cue(Assets.slot(id, "activation"), lab.settings.reduced_motion or lab.settings.reduced_flash, Assets.slot(id, "icon"), details)
	caption.text = text
	history.append({"id": id, "details": details.duplicate(), "text": text, "audio": lab.motion.sound.played > before})
