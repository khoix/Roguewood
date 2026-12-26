extends Node
## W20-16 (AV-FO3): Foundry's two shop upgrades, shown in the shop when they act, as
## spectral_shop shows Spectral's:
## - the Smelter: the item it melted down and the one it poured, a rarity up;
## - the Pattern Shop: the copy it cast, and its price.
## Both are read from what happened (the shop's `smelted` and `cast_visit`, and its
## selection log), never from ownership alone; a restored shop or a new attempt sets its
## baseline first, so nothing replays.
const SMELTER = "shop_upgrade.smelter"
const PATTERN = "shop_upgrade.pattern_shop"
const Assets = preload("res://src/presentation/item_assets.gd")
const Shop = preload("res://src/rules/shop.gd")
var lab: Control
var director: Node
var row: HBoxContainer
var glyph: Control
var caption: Label
var history: Array = [] # {id, details, text, audio}
var _shop: RefCounted
var _run: RefCounted
var _melted := 0 # the visits already shown, or set as the baseline
var _cast := 0
var _pending: Array = [] # cues waiting for the shop to show

func _ready() -> void:
	row = HBoxContainer.new()
	row.name = _row_name()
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
		_pending.clear()
		_baseline()
	_watch()
	# One at a time, and after the other Leagues' rows, which share the shop's top line.
	if lab.state == "shop" and not _busy() and not _pending.is_empty() and (glyph.style == null or glyph.age >= glyph.style.duration):
		var next: Dictionary = _pending.pop_front()
		# A cue for a visit the player has already left is dropped, not shown late.
		if int(next.details.visit) == _shop.visit: _show(next.id, next.details, next.text)
	row.visible = lab.state == "shop" and glyph.enabled and glyph.style != null and glyph.age < glyph.style.duration

func _row_name() -> String: return "FoundryUpgradeCue"

func _busy() -> bool:
	return director != null and (director.royal_shop.row.visible or director.spectral_shop.row.visible)

## What has already happened as a shop opens or is read back.
func _baseline() -> void:
	_melted = _shop.smelted
	_cast = _shop.cast_visit

## What has happened since: each thing once.
func _watch() -> void:
	if _shop.smelted != _melted:
		_melted = _shop.smelted
		_read(Shop.SMELTER)
	if _shop.cast_visit != _cast:
		_cast = _shop.cast_visit
		_read(Shop.PATTERN)

## This visit's melt or cast, from the newest entry of its slot in the selection log.
func _read(slot: int) -> void:
	for i in range(_shop.selection_log.size() - 1, -1, -1):
		var entry: Dictionary = _shop.selection_log[i]
		if int(entry.slot) != slot or int(entry.visit) != _shop.visit: continue
		var made: Dictionary = _run.item(entry.item_id)
		var details := {"item": entry.item_id, "visit": _shop.visit, "caption": "POURED" if slot == Shop.SMELTER else "CAST"}
		if slot == Shop.SMELTER:
			var lost: Dictionary = _run.item(entry.melted)
			details["melted"] = entry.melted
			_pending.append({"id": SMELTER, "details": details, "text": "Smelter · %s %s in, %s %s out" % [String(lost.rarity).capitalize(), lost.name, made.rarity, made.name]})
		else:
			details["price"] = int(_run.ledger[-1].amount) if not _run.ledger.is_empty() else 0
			_pending.append({"id": PATTERN, "details": details, "text": "Pattern Shop · Another %s from the same mould: $%d" % [made.name, details.price]})
		return

func _show(id: String, details: Dictionary, text: String) -> void:
	var before: int = lab.motion.sound.played
	director.cue(id, "shop", false, details)
	glyph.show_cue(Assets.slot(id, "activation"), lab.settings.reduced_motion or lab.settings.reduced_flash, Assets.slot(id, "icon"), details)
	caption.text = text
	history.append({"id": id, "details": details.duplicate(), "text": text, "audio": lab.motion.sound.played > before})
