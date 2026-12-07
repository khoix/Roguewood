extends Node
## W17-1 (AV-S4): the Repair Bench's mend and the Scrap Stall's sale, shown in the shop
## when they happen. Both come from the throw lab's own action signals (`spot_mended`,
## `mod_sold`), never from what the run owns, so a restored shop replays nothing.
const BENCH = "shop_upgrade.repair_bench"
const STALL = "shop_upgrade.scrap_stall"
const Assets = preload("res://src/presentation/item_assets.gd")
var lab: Control
var director: Node
var row: HBoxContainer
var glyph: Control
var caption: Label
var history: Array = [] # {id, details, audio}

func _ready() -> void:
	row = HBoxContainer.new()
	row.name = "SalvageUpgradeCue"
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
	lab.spot_mended.connect(func(spot: int): _show(BENCH, {"position": spot}, "Repair Bench · the %d-pin's modification works through Rust" % spot))
	lab.mod_sold.connect(func(_ref: String, mod_id: String, amount: int):
		if Assets.slot(STALL, "activation") == null: return
		_show(STALL, {"mod": mod_id, "amount": amount}, "Scrap Stall · sold the %s on its own for $%d" % [lab._names.get(mod_id, mod_id), amount]))

func _show(id: String, details: Dictionary, text: String) -> void:
	if lab.state != "shop": return
	var before: int = lab.motion.sound.played
	director.cue(id, "shop", false, details)
	glyph.show_cue(Assets.slot(id, "activation"), lab.settings.reduced_motion or lab.settings.reduced_flash, Assets.slot(id, "icon"), details)
	caption.text = text
	history.append({"id": id, "details": details.duplicate(), "audio": lab.motion.sound.played > before})

func _process(_delta: float) -> void:
	glyph.enabled = lab.motion.sound.enabled
	row.visible = lab.state == "shop" and glyph.enabled and glyph.style != null and glyph.age < glyph.style.duration
