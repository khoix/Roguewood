extends Node
## W19-10 (AV-SP3): Spectral's two shop upgrades, shown in the shop when they act, as
## royal_shop shows the Warrant's:
## - Clairvoyance: the first time in a visit that the shop shows what its reroll would
##   bring (the shop's own vision line, which names the offers);
## - Wake the Dead: a visit or reroll whose Risen shelf offers an item the run sold (the
##   shop's selection log marks it `risen`), named with the item and its half price.
## Both are read from what happened, never from ownership alone; a restored shop or a
## new attempt sets its baseline first, so nothing replays.
const VISION = "shop_upgrade.clairvoyance"
const WAKE = "shop_upgrade.wake_the_dead"
const Assets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var director: Node
var row: HBoxContainer
var glyph: Control
var caption: Label
var history: Array = [] # {id, details, text, audio}
var _shop: RefCounted
var _seen := Vector2i(-1, -1) # (visit, reroll) already shown or set as the baseline
var _vision_visit := -1 # the visit whose vision was cued (or set as the baseline)
var _run: RefCounted
var _pending: Array = [] # cues waiting for the shop to show

func _ready() -> void:
	row = HBoxContainer.new()
	row.name = "SpectralUpgradeCue"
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
		_vision_visit = _shop.visit if lab.shop_panel.vision.visible else -1
		_pending.clear()
	var now := Vector2i(_shop.visit, _shop.rerolls)
	if now != _seen:
		_seen = now
		_read_log()
	var vision: Label = lab.shop_panel.vision
	if lab.state == "shop" and vision.visible and _vision_visit != _shop.visit and Assets.slot(VISION, "activation") != null:
		_vision_visit = _shop.visit
		# The vision line itself names the offers; the cue says what it is.
		_pending.append({"id": VISION, "details": {"visit": _shop.visit, "count": _shop.vision(lab.run).size()},
			"text": "%s · you see what the reroll would bring before you pay" % lab._names.get(VISION, "Clairvoyance")})
	# One at a time: the next waits for the one showing to finish (and for the Royal
	# row, which shares the shop's top line).
	var royal: Node = director.royal_shop if director != null else null
	var busy: bool = royal != null and royal.row.visible
	if lab.state == "shop" and not busy and not _pending.is_empty() and (glyph.style == null or glyph.age >= glyph.style.duration):
		var next: Dictionary = _pending.pop_front()
		# A cue for a visit the player has already left is dropped, not shown late.
		if int(next.details.visit) == _shop.visit: _show(next.id, next.details, next.text)
	row.visible = lab.state == "shop" and glyph.enabled and glyph.style != null and glyph.age < glyph.style.duration

## This visit's or reroll's Risen offer, which Wake the Dead drew.
func _read_log() -> void:
	for entry in _shop.selection_log:
		if int(entry.visit) != _shop.visit or int(entry.reroll) != _shop.rerolls or String(entry.get("item_id", "")).is_empty(): continue
		if not entry.get("risen", false) or Assets.slot(WAKE, "activation") == null: continue
		var name: String = lab._names.get(entry.item_id, entry.item_id)
		var offer: Array = _shop.offers.filter(func(o): return int(o.slot) == int(entry.slot) and o.item_id == entry.item_id)
		var price: int = int(offer[0].price) if not offer.is_empty() else 0
		_pending.append({"id": WAKE, "details": {"item": entry.item_id, "slot": int(entry.slot), "price": price, "visit": _shop.visit, "reroll": _shop.rerolls},
			"text": "Wake the Dead · %s rises at half price: $%d" % [name, price]})

func _show(id: String, details: Dictionary, text: String) -> void:
	var before: int = lab.motion.sound.played
	director.cue(id, "shop", false, details)
	glyph.show_cue(Assets.slot(id, "activation"), lab.settings.reduced_motion or lab.settings.reduced_flash, Assets.slot(id, "icon"), details)
	caption.text = text
	history.append({"id": id, "details": details.duplicate(), "text": text, "audio": lab.motion.sound.played > before})
