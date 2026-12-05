extends Node
## Read only confirmed credits; never predict a payout from ownership or UI intent.
const ID = "charm.scrap_dealer"
const Assets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var director: Node
var observed_run: RefCounted
var cursor := 0
var row: HBoxContainer
var glyph: Control
var caption: Label
func _ready() -> void:
	row = HBoxContainer.new()
	row.name = "ScrapDealerPayout"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lab.shop_panel._main.add_child(row)
	lab.shop_panel._main.move_child(row,2)
	glyph = preload("res://src/presentation/ability_glyph.gd").new()
	row.add_child(glyph)
	caption = Label.new()
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",20)
	row.add_child(caption)
	row.hide()
func _process(_delta: float) -> void:
	if lab.run == null: return
	if observed_run != lab.run:
		observed_run = lab.run
		cursor = lab.run.ledger.size()
		glyph.age = 10.0
	# A replaced/shortened ledger is a restored state, not a fresh transaction.
	if cursor > lab.run.ledger.size(): cursor = lab.run.ledger.size()
	while cursor < lab.run.ledger.size():
		var entry: Dictionary = lab.run.ledger[cursor]
		cursor += 1
		if lab.state != "shop" or entry.get("kind","") != "item_income" or entry.get("item_id","") != ID or int(entry.get("amount",0)) <= 0: continue
		var details := {"amount":int(entry.amount), "ledger_index":cursor-1}
		director.cue(ID,"sold_income",false,details)
		glyph.show_cue(Assets.slot(ID,"activation"),lab.settings.reduced_motion or lab.settings.reduced_flash,Assets.slot(ID,"icon"),details)
		caption.text = "Scrap Dealer · +$%d" % details.amount
	glyph.enabled = lab.motion.sound.enabled
	row.visible = lab.state == "shop" and glyph.enabled and glyph.style != null and glyph.age < glyph.style.duration
