extends Button
## UI-1: the one playing card used everywhere (hand, shop, binder, inspection).
## Layout, materials and motion follow docs/art/ui/UI-A1.md: the canonical face is
## 210×300 and every layer is placed from those coordinates at the card's actual
## size (text is laid out at real pixel sizes, never a scaled bitmap). A Button, so
## touch, mouse and keyboard/gamepad focus all work, and `text` carries the card's
## accessible label (status words such as SOLD stay readable to tools) while the
## face draws the card. A view only: callers own every rule and number.
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const DIR := "res://assets/ui/cards/"
const NATIVE := Vector2(210, 300)
const ASPECT := 300.0 / 210.0
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]
const SEALS := {"common": "■", "uncommon": "Ⅱ", "rare": "◆", "epic": "✦", "legendary": "♛"}
const INK := Color("101820")
const INK_SOFT := Color("573a2e")
const SEA_GLASS := Color("95d9cb")
const BRASS := Color("e7bc70")
## Below this scale a card is "compact": name, art, category and rarity only; the
## short rule moves to inspection (UI-A1: small hand cards keep name, category, rarity).
const COMPACT_SCALE := 0.62

signal long_pressed

var item_id := ""
var face_up := true
## "", "armed", "tactic", "keep", "sold", "locked", "unaffordable"
var state := ""
var tag_text := "" # the small tab above the card (ARMED, KEEP, TACTIC, ...)
var price_text := "" # shop overlay, never part of the permanent face
## Reduced motion (or reduced flash): no lift or tilt, and the rarity material holds
## its rest phase (UI-A2).
var reduced_motion := false:
	set(value):
		reduced_motion = value
		_apply_material()
var art: TextureRect # the item illustration
## UI-A2: the rarity material, an additive overlay over the whole face, above the
## illustration and below every badge and label. Its own duplicated ShaderMaterial.
var sheen: ColorRect
var rarity := "common"
var league := "league.house"
const MATERIALS := "res://assets/ui/materials/manifest.json"
const REST_PHASE := 0.42
static var _manifest: Dictionary = {}
var _face: Control
var _ring: Control
## True while the item has no illustration yet: the face shows its category mark,
## dimmed, with "ART TO COME" (art batches follow the item batches).
var art_pending := false
## UI-8: off in the Binder, where a finger on a card scrolls the page.
var tilt_enabled := true
var _back: TextureRect
var _parts: Dictionary = {}
var _hint := ""
var _detail := ""
var _icon := "value"
var _press_started := 0
var _held := 0.0 # seconds the press has lasted, on the frame clock
var _long_fired := false
var _lift := 0.0
## UI-53 (owner, 2026-12-01: "make it so you can drag the cards out a little further,
## this way you can view mods"): a hand card pulled upward slides out of the hand and
## grows, up to PULL_MAX of its height, with `peek_text` (its effect and its
## modification) in a strip above it. It springs back on release; a pull never plays.
const PULL_MAX := 0.75 # of the card's height
const PULL_GROW := 0.35 # extra scale at the full pull
const PULL_THRESHOLD := 14.0 # px before a press counts as a pull
var pull_enabled := false
var peek_text := ""
var pull := 0.0 # px the face is pulled up now
var _press_pos := Vector2.ZERO
var _peek: Label
var fan_angle := 0.0 # radians
var fan_drop := 0.0
var _tween: Tween

func _init() -> void:
	clip_contents = false
	focus_mode = Control.FOCUS_ALL
	flat = true
	expand_icon = true # the hidden icon must not grow the card's minimum size
	mouse_filter = Control.MOUSE_FILTER_STOP
	for key in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	# The focus ring is drawn with the face (_draw_ring), so it turns with a fanned card.
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# The accessible label stays in `text`; the face draws the visible card.
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		add_theme_color_override(key, Color.TRANSPARENT)
	add_theme_font_size_override("font_size", 1)
	# `icon` stays set to the item's production icon (art journeys check it); the face draws the card.
	for key in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_disabled_color", "icon_hover_pressed_color"]:
		add_theme_color_override(key, Color.TRANSPARENT)
	_face = Control.new()
	_face.name = "Face"
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_back = TextureRect.new()
	_back.name = "Back"
	_back.texture = load(DIR + "back.svg")
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.stretch_mode = TextureRect.STRETCH_SCALE
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.visible = false
	add_child(_back)
	for key in ["frame", "art", "pending", "sheen", "badge", "rule_icon", "name", "hint", "detail", "rarity", "hatch", "stamp", "price", "tag"]:
		var node: Control
		if key in ["frame", "art", "badge", "rule_icon"]:
			var image := TextureRect.new()
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_SCALE if key == "frame" else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			node = image
		elif key == "sheen":
			node = ColorRect.new()
			(node as ColorRect).color = Color.WHITE
		elif key == "hatch":
			var shade := ColorRect.new()
			shade.color = Color(0.06, 0.09, 0.12, 0.72)
			node = shade
		else:
			var label := Label.new()
			label.add_theme_font_override("font", FONT)
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			label.clip_text = true
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			node = label
		node.name = key.capitalize().replace(" ", "")
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.add_child(node)
		_parts[key] = node
	art = _parts.art
	sheen = _parts.sheen
	_parts.pending.text = "ART TO COME"
	_parts.pending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Selection and focus rings: the face's last child, so they lift, turn and tilt with it.
	_ring = Control.new()
	_ring.name = "Ring"
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_face.add_child(_ring)
	focus_entered.connect(_ring.queue_redraw)
	focus_exited.connect(_ring.queue_redraw)
	toggled.connect(func(_on): _ring.queue_redraw())
	resized.connect(_layout)
	button_down.connect(_on_down)
	button_up.connect(func(): _press_started = 0; _settle())
	mouse_exited.connect(func():
		if pull > 0.0 and is_pressed(): return # UI-53: a pull leaves the card's rect upward
		_press_started = 0; _settle())

func _ready() -> void:
	_layout()

## Shows the item's face. Reads the catalogue entry for name, rarity, category and
## rules; `names` turns item ids in rule text into names.
## UI-90: `defer_art` builds the face without its picture; `load_art()` adds it later
## (the Binder loads only the cards near the screen, a few a frame).
func set_item(id: String, names: Dictionary = {}, title: String = "", fallback_art: Texture2D = null, defer_art: bool = false) -> void:
	item_id = id
	ItemAssets._ensure()
	var item: Dictionary = ItemAssets._items.get(id, {})
	rarity = item.get("rarity", "common")
	if rarity not in RARITIES: rarity = "common"
	_apply_material()
	_parts.frame.texture = load(DIR + "face-%s.svg" % rarity)
	_fallback_art = fallback_art
	art_deferred = defer_art
	if defer_art:
		_parts.art.texture = null
		art_pending = false
		_parts.art.modulate = Color.WHITE
		icon = null
	else:
		_set_art(false)
	_parts.badge.texture = load(DIR + category_icon(id) + ".svg")
	if names.is_empty():
		for other in ItemAssets._items.values():
			names[other.id] = other.get("name", other.id)
	var summary := summary(item, names)
	_icon = summary.icon
	_hint = summary.hint
	_detail = summary.detail
	_parts.rule_icon.texture = load(DIR + _icon + ".svg")
	_parts.name.text = item.get("name", title if not title.is_empty() else id)
	_parts.rarity.text = "%s %s" % [SEALS.get(rarity, "■"), rarity.to_upper()]
	_layout()

var art_deferred := false
var _fallback_art: Texture2D

## A deferred card's picture, now; at Low texture detail its small copy when one can
## be made this frame.
func load_art() -> void:
	if not art_deferred: return
	art_deferred = false
	_set_art(true)
	_layout()

func _set_art(small: bool) -> void:
	var art := ItemAssets.slot(item_id, "card") as Texture2D
	var copy: Texture2D = ItemAssets.copy_of(art) if small else null
	_parts.art.texture = copy if copy != null else art
	if _parts.art.texture == null:
		_parts.art.texture = _fallback_art # lab fixtures have no catalogue art
	art_pending = _parts.art.texture == null
	if art_pending:
		_parts.art.texture = load(DIR + category_icon(item_id) + ".svg")
	_parts.art.modulate = Color(1, 1, 1, 0.3) if art_pending else Color.WHITE
	var mark := ItemAssets.slot(item_id, "icon") as Texture2D
	var small_mark: Texture2D = ItemAssets.copy_of(mark) if small else null
	icon = small_mark if small_mark != null else mark

## Card state, tab and shop price overlay; `label` is the accessible text.
func set_state(new_state: String, tag: String = "", price: String = "", label: String = "") -> void:
	state = new_state
	tag_text = tag
	price_text = price
	text = label if not label.is_empty() else "%s%s" % [_parts.name.text, ("\n" + tag) if not tag.is_empty() else ""]
	tooltip_text = text if not text.is_empty() else tooltip_text
	_refresh()

func show_face(up: bool) -> void:
	face_up = up
	_refresh()

## Flip with the swap at the edge-on midpoint (180 ms); immediate under reduced motion.
func flip_to(up: bool) -> void:
	if reduced_motion or not is_inside_tree():
		show_face(up)
		return
	_kill_tween()
	pivot_offset = size * 0.5
	_tween = create_tween()
	_tween.tween_property(self, "scale:x", 0.0, 0.09)
	_tween.tween_callback(func(): show_face(up))
	_tween.tween_property(self, "scale:x", 1.0, 0.09)

## Deal in: 180 ms ease-out from below, after `delay` (35 ms stagger per card).
## UI state never waits for it; the card is usable at once.
func deal_in(delay: float = 0.0) -> void:
	if reduced_motion or not is_inside_tree():
		return
	_kill_tween()
	_face.modulate.a = 0.0
	_face.position.y = _rest_y() + 24.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_face, "modulate:a", 1.0, 0.18).set_delay(delay)
	_tween.tween_property(_face, "position:y", _rest_y(), 0.18).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

## Tilt toward a point (card-local), at most 6°, settling in 150 ms on release.
func tilt_toward(local: Vector2) -> void:
	if reduced_motion or not tilt_enabled: return
	var x := clampf((local.x / maxf(size.x, 1.0) - 0.5) * 2.0, -1.0, 1.0)
	_face.rotation = fan_angle + deg_to_rad(6.0) * x

## True once, after a long press fired: the caller ignores the press that follows.
func consume_long_press() -> bool:
	var fired := _long_fired
	_long_fired = false
	return fired

## UI-81 (owner, 2026-12-05: "find a shorthand summary that fits and leave the rest
## to the preview when the card is tapped"): a face line never wraps, shrinks or ends
## in "…". Where the rule's own words are longer than the line, the face says this
## shorthand; the card inspector keeps the full rules text. card_view_test measures
## every catalogue item's face against FACE_LINE, so a new item needs a line here if
## its words do not fit.
const FACE_LINE := 142.0 # px at the native size: the hint at 16 px, the detail at 14 px
const NAME_LINE := 174.0 # px at the native size: the full card's name banner at 20 px (card_view_test)
const SHORT := {
	"charm.requiem": {"hint": "Repeat first", "detail": "And the last down"}, # E18-C36
	# W19-9b (the League checklist, steps 5–7): the face names the signature effect,
	# not only the first one: the Frost Pin's roll-2 bonus, the Phantom Pin's pass-through.
	"pin.frost": {"hint": "+30 Value", "detail": "Roll 2 · Else +10"}, "pin.phantom": {"detail": "Ball passes through"},
	# E18-C37 (DC-SP2)
	"ball.wraith": {"detail": "Twice a roll"}, "charm.haunting": {"detail": "Per retrigger, max 5"},
	"charm.second_sight": {"detail": "Per pin, roll 2"}, "charm.vigil": {"detail": "Pins left, ×2 Fading"},
	# E18-C38 (DC-SP3)
	"consumable.ghost_step": {"detail": "First pin it meets"}, "consumable.changeling": {"hint": "Swap two Charms"},
	# W19-9a (E18-C40)
	"shop_upgrade.clairvoyance": {"hint": "Sees the reroll"}, "shop_upgrade.wake_the_dead": {"hint": "Sold items return"},
	# W20-9 (E18-C46, DC-FO3): Foundry's tactical cards and shop upgrades.
	"consumable.powder_keg": {"hint": "Bursts as it falls", "detail": "A pin, before roll 1"}, "consumable.quench": {"hint": "No pin cracks", "detail": "Rest of the match"},
	"consumable.hard_hat": {"hint": "Braced pins", "detail": "+10 Value per hit"}, "consumable.blowdown": {"hint": "Gauge lifted", "detail": "This frame · $2"},
	"shop_upgrade.smelter": {"hint": "Melt an item", "detail": "Into a rarer one"}, "shop_upgrade.pattern_shop": {"hint": "Copy an item", "detail": "For $1 less"},
	# W20-10 (E18-C47, DC-FO4): Foundry's mastery items.
	"ball.cannonball": {"hint": "×1.5 Mult strike", "detail": "Mass ×2 · No hook"}, "pin.fuse": {"hint": "+10 Value", "detail": "Bursts as it falls"},
	"charm.momentum": {"hint": "+40 Value", "detail": "Per 0.1× mass"}, "charm.heavy_duty": {"hint": "+15 Value", "detail": "Heavy ball, heavy pin"},
	"charm.chain_reaction": {"hint": "Chain blast", "detail": "When 3 pins blast"}, "charm.powder_room": {"hint": "+1 Mult", "detail": "Per blast stored"},
	"charm.redline": {"hint": "×1.5 Mult", "detail": "After a big frame"}, "charm.pressure_cooker": {"hint": "+1 Mult", "detail": "Per steady frame"},
	"charm.overtime_shift": {"hint": "+2 Mult", "detail": "In a boss match"},
	# E18-C39 (DC-SP4)
	"pin.echo": {"detail": "The pin before it"}, "ball.ghost": {"detail": "Past the first pin"},
	"charm.ember": {"detail": "Spare: Per pin, roll 2"}, "charm.bell_tower": {"detail": "Per retrigger, max 3"},
	"charm.vow_of_silence": {"detail": "Strike, ×2 Silence"}, "charm.wick": {"detail": "Spare, ×2.25 Fading"},
	"charm.standing_order": {"detail": "Per Anchor standing"},
	"charm.hot_streak": {"detail": "Strike streak 2+"},
	"charm.split_specialist": {"detail": "Spare after 4+ left"},
	"charm.cleanup_crew": {"detail": "Spare after 2+ left"},
	"charm.sweet_spot": {"detail": "Per Sweet+ roll"},
	"ball.laser": {"detail": "Per Sweet+ roll"},
	"pin.tempo": {"detail": "Per Sweet+ roll"},
	"charm.neon_sign": {"detail": "Per Sweet+ roll"},
	"ball.comet": {"detail": "Curved, Sweet+"},
	"consumable.steady_hand": {"detail": "Curved, Sweet+"},
	"charm.metronome": {"detail": "Strike, Sweet+"},
	"charm.back_row": {"detail": "Per pin down at 7–10"},
	"charm.front_line": {"detail": "Per pin down at 1–3"},
	"charm.underdog": {"detail": "Under half target"},
	"charm.late_rally": {"detail": "Frame 2, under half"},
	"pin.prism": {"detail": "Downed by a curve"},
	"pin_mod.spotlight": {"detail": "First pin hit, curved"},
	"charm.dry_side": {"detail": "Left side at 34 ft"},
	"charm.lane_reader": {"detail": "Strike, oil pattern"},
	"pin.compass": {"detail": "On an oil pattern"},
	"charm.long_game": {"detail": "Long Oil curve strike"},
	"charm.bounce_back": {"detail": "Off the gutter"},
	"charm.second_chance": {"detail": "Mark off gutter"}, # UI-92: no "ff" ligature now
	"consumable.elbow_grease": {"detail": "Through Grit"},
	"pin_mod.shared": {"detail": "Per mod beside it"},
	"charm.mended": {"detail": "Per mod past Rust"},
	"charm.scrap_pile": {"detail": "Per sale or swap"},
	"consumable.nudge": {"hint": "Move a pin"},
	"consumable.reserve_call": {"hint": "Call a reserve"},
	"consumable.rule_waiver": {"hint": "Rival rules off"},
	"consumable.quick_fix": {"hint": "Lifts Rust"},
	"consumable.strip_and_refit": {"hint": "Move a mod"},
	"shop_upgrade.punch_card": {"hint": "Free first reroll"},
	"shop_upgrade.pin_caddy": {"hint": "+1 Reserve Slot"},
	"shop_upgrade.clearance_tag": {"hint": "Offers $1 less"},
	"shop_upgrade.savings_book": {"hint": "Interest cap $5"},
	"shop_upgrade.extra_shelf": {"hint": "+1 Shop Offer"},
	"shop_upgrade.spotlight_sign": {"hint": "Rarer offers"},
	"shop_upgrade.trade_in": {"hint": "Sales +$1"},
	"shop_upgrade.specialist_shelf": {"hint": "+1 Specialist"},
	"shop_upgrade.repair_bench": {"hint": "Rust-proof spot"},
	"shop_upgrade.scrap_stall": {"hint": "Sell mods alone"},
	"pin.throne": {"hint": "+40 Value", "detail": "At the head spot"}, # DC-R1: its headline, not its Wood 10
	"consumable.heralds_call": {"detail": "Head pin first"},
	"pin.page": {"detail": "Richest neighbour"},
	"charm.bookends": {"detail": "At either end"},
	"pin.coffer": {"detail": "Per $5 held"}, # DC-R2: its headline is the money count, not its base 5
	"ball.scepter": {"detail": "Head pin first"},
	"charm.precedence": {"detail": "Head pin first"},
	"charm.heirloom": {"detail": "Costs 2 Mult"},
	# E18-C32 (DC-R3)
	"charm.rear_guard": {"detail": "Back row all down"}, "charm.sentries": {"detail": "Both corners down"},
	"charm.rank_and_file": {"detail": "Per row cleared"},
	"consumable.second_audience": {"hint": "Second roll"}, "consumable.royal_decree": {"hint": "A pin ×2 Value"},
	"shop_upgrade.royal_warrant": {"hint": "Positional first"}, "shop_upgrade.treasury": {"hint": "Pins as savings"},
	# E18-C33 (DC-R4)
	"ball.orb": {"detail": "Head pin first"}, "charm.chamberlain": {"detail": "Headed strike"},
	"charm.single_combat": {"detail": "Strike, One and Done"}, "charm.grace": {"detail": "Per pin, open frame"},
	"pin.signet": {"hint": "+60 Value", "detail": "Neighbours all down"}, "charm.royal_mint": {"detail": "Per material, strike"},
	# E18-C44 (DC-FO1)
	"charm.molten_core": {"detail": "Heavy-ball strike"}, "pin.crucible": {"detail": "Per pin blasted"},
	# E18-C45 (DC-FO2)
	"ball.wrecking": {"detail": "Per pin it hits"}, "ball_mod.hot_iron": {"detail": "Per roll in a row"},
	"pin_mod.lead_weight": {"detail": "Mass ×1.3"}, "pin_mod.hairline_crack": {"detail": "Cracks 1 in 3"},
	"pin_mod.heat_sink": {"detail": "Felled by a blast"}, "charm.blast_radius": {"detail": "Per pin blasted"},
	"charm.dead_weight": {"detail": "Per heavy pin"}, "charm.clean_hit": {"detail": "Ball's own hits only"},
	# W21-10 (E18-C51, DC-NA1): Nature's earned items.
	"ball.hive": {"hint": "Honeys the leave", "detail": "+25 Value each"}, "ball.heartwood": {"hint": "Up to ×2 Mult", "detail": "+0.1 per year"},
	"pin.goose": {"hint": "+5 Value × spot", "detail": "Moves every frame"}, "pin.mushroom": {"hint": "+5 Value, then +20", "detail": "Grows back once"},
	"charm.winter_store": {"hint": "A fifth of Autumn", "detail": "Banked in Winter"}, "charm.wildwood": {"hint": "×2 Mult", "detail": "Spare · Pin regrows"},
	# W21-11 (E18-C52, DC-NA2): Nature's opening pool.
	"ball.acorn": {"hint": "Gains weight", "detail": "Per strike, to ×1.5"}, "ball.homing": {"hint": "Returns to hand", "detail": "After a strike"},
	"pin.honeycomb": {"hint": "Honeys the leave", "detail": "When down on roll 1"}, "pin.orchard": {"hint": "Up to +45 Value", "detail": "Best in Autumn"},
	"pin.clover": {"hint": "+55 Value", "detail": "1 in 4 · Else +5"}, "ball_mod.moss_wrap": {"hint": "Rolls through", "detail": "Thorns and moss"},
	"ball_mod.beeswax": {"hint": "Frees honey", "detail": "On any contact"}, "pin_mod.graft": {"hint": "Two kinds in one", "detail": "A neighbour's too"},
	"pin_mod.honey_jar": {"detail": "Honeyed pin down"}, "pin_mod.ivy": {"detail": "Per frame in place"},
	"charm.almanac": {"hint": "Pays by season", "detail": "Autumn: ×1.5 Mult"}, "charm.busy_bees": {"detail": "Per honeyed pin"}, "charm.food_chain": {"hint": "+2, +4, +6 Value", "detail": "Pins others topple"},
	"charm.second_crop": {"detail": "Per regrown pin"}, "charm.late_bloomer": {"detail": "After four matches"},
	# W21-12 (E18-C53, DC-NA3): Nature's tactical cards and the Greenhouse.
	"consumable.smoker": {"hint": "Honey lets go", "detail": "This roll · Still pays"}, "consumable.leap_year": {"hint": "Next season now", "detail": "For the whole run"},
	"consumable.replant": {"hint": "Stand a pin up", "detail": "Before roll 2"}, "consumable.tanglevine": {"hint": "Ties two pins", "detail": "One falls, both do"},
	"shop_upgrade.greenhouse": {"hint": "Keep an offer", "detail": "$1 less per visit"},
	# W21-13 (E18-C54, DC-NA4): Nature's mastery items.
	"pin.cicada": {"detail": "Every fourth fall"}, "pin_mod.evergreen": {"hint": "Best season", "detail": "All year round"},
	"charm.queen_bee": {"hint": "Honey stays", "detail": "+10 Value a frame"}, "charm.compost": {"hint": "+2 Value for good", "detail": "Per regrown pin"},
}

## The short rule for a card face: an icon (value, mult, money or the category),
## a hint (the headline effect) and a qualifier, bound to the catalogue's rules,
## in UI-81's shorthand where those words would not fit the line.
static func summary(item: Dictionary, names: Dictionary = {}) -> Dictionary:
	var face := rule_summary(item, names)
	face.merge(SHORT.get(String(item.get("id", "")), {}), true)
	return face

static func rule_summary(item: Dictionary, names: Dictionary = {}) -> Dictionary:
	var id: String = item.get("id", "")
	var category: String = item.get("category", "")
	var tactic: String = Tactics.describe(id)
	if not tactic.is_empty():
		var when := tactic.get_slice(":", 0) if tactic.contains(":") else "Once"
		var what := tactic.get_slice(":", 1).strip_edges() if tactic.contains(":") else tactic
		return {"icon": "consumable", "hint": what.capitalize() if what.length() < 3 else what[0].to_upper() + what.substr(1), "detail": when + ("" if when == "Once" else " · Once")}
	var upgrade: String = Upgrades.describe(id)
	if not upgrade.is_empty():
		return {"icon": "shop_upgrade", "hint": upgrade, "detail": "Kept for the run"}
	var effects: Array = item.get("effects", [])
	var physics: Dictionary = item.get("physics", {})
	var pick: Dictionary = {}
	for op in ["copy_right", "copy_left", "copy_neighbour", "copy_previous", "retrigger_bonus", "multiply_mult", "add_mult", "payout", "retrigger", "add_value", "lose_mult"]:
		for effect in effects:
			if effect.op == op and pick.is_empty():
				pick = effect
	if pick.is_empty() or pick.op == "lose_mult":
		# E18-C14: what a card does to its roll leads; a Mult loss is its cost, never its headline.
		if physics.get("gutter_rebound", false):
			return {"icon": category_icon(id), "hint": "Gutter rebound", "detail": "Once a frame"}
		# E18-C35: phasing, a phantom pin and a throw on House Oil.
		if physics.get("phase_first", false):
			return {"icon": category_icon(id), "hint": "Phases", "detail": ("Roll %d · First pin" % int(physics.phase_roll)) if physics.has("phase_roll") else "Through the first pin"}
		if physics.get("phantom", false):
			return {"icon": category_icon(id), "hint": "Phantom", "detail": "Only pins fell it"}
		if physics.get("float", false): # W19-9a: Apparition
			return {"icon": category_icon(id), "hint": "Floats", "detail": "Straight, no lane"}
		if physics.has("auto_hook"): # W19-9a: the Ouija Ball
			return {"icon": category_icon(id), "hint": "Hooks by itself", "detail": "Rightmost Charm"}
		if physics.get("oil_hold", false) and category == "consumable":
			return {"icon": category_icon(id), "hint": "House Oil", "detail": "For one throw"}
		if physics.get("oil_hold", false) and not physics.has("spin_response"):
			return {"icon": category_icon(id), "hint": "Holds its hook", "detail": "On any oil"}
		# E18-C24/C27: a line held on Warped Boards (True Rail) leads its small hook cost
		# (Wave 16 close, from Codex's AV-S2 note: it read "Spin response").
		if physics.get("drift_hold", false):
			return {"icon": category_icon(id), "hint": "Holds the line", "detail": "On Warped Boards"}
		# E18-C45 (DC-FO2): the Flux Coat rides over Foundry's lanes; its hook cost follows.
		if physics.get("mill_hold", false) or physics.get("slag_hold", false):
			return {"icon": category_icon(id), "hint": "Rides the steel", "detail": "Grooves and slag"}
		if physics.has("spin_response"):
			return {"icon": category_icon(id), "hint": "Hook ×%s" % String.num(physics.spin_response, 2), "detail": ("Mass ×%s" % String.num(physics.mass_scale, 2)) if physics.has("mass_scale") else "Spin response"}
		# A heavier roll (Ballast, Elbow Grease).
		if physics.has("mass_scale") and category != "ball":
			return {"icon": category_icon(id), "hint": "Mass ×%s" % String.num(physics.mass_scale, 2), "detail": "Carries through Grit"}
		# E18-C44 (DC-FO1): a split, a mass that follows the rack, a pin that relays hits.
		if physics.has("split"):
			return {"icon": category_icon(id), "hint": "Splits in two", "detail": "At %s ft" % String.num(float(physics.split.at) / 0.3048, 0)}
		if physics.has("rack_mass"):
			return {"icon": category_icon(id), "hint": "Mass +%d%%" % roundi(float(physics.rack_mass.per_heavy) * 100.0), "detail": "Per heavy pin"}
		if bool(item.get("relays_direct", false)):
			return {"icon": category_icon(id), "hint": "Ball's own hits", "detail": "Pins it topples"}
		# E18-C45 (DC-FO2): a blast at the first pin hit, a blast beside the gutter (its
		# Mult loss is the cost), a riveted pair and a bank floor.
		if physics.has("contact_burst"):
			return {"icon": category_icon(id), "hint": "Bursts on impact", "detail": "First pin it hits"}
		if physics.has("gutter_burst"):
			return {"icon": category_icon(id), "hint": "Gutter blast", "detail": "When it drops in"}
		if bool(item.get("rivet", false)):
			return {"icon": category_icon(id), "hint": "Riveted pair", "detail": "One falls, both fall"}
		if effects.any(func(e): return e.op == "bank_floor"):
			return {"icon": category_icon(id), "hint": "Saves a frame", "detail": "Once a match"}
		if id == "ball.house":
			return {"icon": "ball", "hint": "Reliable roll", "detail": "Standard weight"}
		return {"icon": category_icon(id), "hint": item.get("name", id), "detail": category.capitalize().replace("_", " ")}
	# E18-C44: a store released when the pin falls (the Boiler Pin) leads with the store.
	if pick.op == "add_value" and String(pick.get("per", "")) == "charge":
		for effect in effects:
			if effect.op == "charge":
				return {"icon": "value", "hint": "Stores +%s Value" % String.num(float(effect.amount), 2).trim_suffix(".00").trim_suffix(".0"), "detail": "Per frame standing"}
	var amount := String.num(float(pick.amount), 2).trim_suffix(".00").trim_suffix(".0")
	var hint := ""
	var icon := "value"
	match pick.op:
		"add_value": hint = "+%s Value" % amount
		"add_mult": hint = "+%s Mult" % amount; icon = "mult"
		"multiply_mult": hint = "×%s Mult" % amount; icon = "mult"
		"payout": hint = "+$%s" % amount; icon = "money"
		"retrigger": hint = {"last_fallen": "Repeat last down", "first_fallen": "Repeat first down", "direct": "Repeat each hit", "first_roll": "Repeat roll 1", "next_fallen": "Repeat next down"}.get(String(pick.get("target", "")), "Repeat first hit"); icon = category_icon(id)
		"retrigger_bonus": return {"icon": category_icon(id), "hint": "+%s Repeat" % amount, "detail": "First retrigger"}
		"copy_right": return {"icon": category_icon(id), "hint": "Copies a Charm", "detail": "The one to its right"}
		"copy_left": return {"icon": category_icon(id), "hint": "Copies a Charm", "detail": "The one to its left"}
		"copy_previous": return {"icon": "value", "hint": "Echoes a pin", "detail": "The one down before it"}
		"copy_neighbour": return {"icon": "value", "hint": "Copies Value", "detail": "Best fallen neighbour"}
	var qualifier := ""
	if pick.has("per") and int(pick.get("per_every", 1)) > 1:
		# Gold Ball: "+$1 / Per 3 pins · max $3", not "Per pin this roll" (Codex's AV-S2 note).
		qualifier = ("per $%d held" if String(pick.per) == "money" else "per %d pins") % int(pick.per_every)
		if pick.has("per_max"):
			var most := String.num(float(pick.amount) * int(pick.per_max), 2).trim_suffix(".00").trim_suffix(".0")
			qualifier += " · Max " + ("$" + most if pick.op == "payout" else "%d×" % int(pick.per_max))
	elif pick.has("per"):
		qualifier = ScoreLog._per_text(String(pick.per), names).strip_edges()
	elif String(item.get("reach", "")) == "chosen_neighbour":
		# Spread: its pin and the neighbour it links to (Codex's AV-S2 note).
		# SPREAD-2 (owner, 2026-12-09): each pays only with the other down in the same roll.
		qualifier = "both down, same roll"
	elif pick.has("condition"):
		qualifier = ScoreLog.condition_text(pick.condition, {}, names)
	elif pick.trigger == "fallen":
		qualifier = "never cracks" if bool(item.get("uncrackable", false)) else "when down" # E18-C44: the Tempered Pin
	elif pick.trigger == "standing":
		qualifier = "if standing"
	elif pick.trigger == "match_end":
		qualifier = "after each match"
	# E18-C36: a capped retrigger (the Spectre Ball), or a second one (Requiem's last pin).
	if qualifier.is_empty() and pick.op == "retrigger" and pick.has("limit"):
		qualifier = "at most %d" % int(pick.limit)
	elif qualifier.is_empty() and pick.op == "retrigger" and effects.any(func(e): return e != pick and e.op == "retrigger" and String(e.get("target", "")) == "last_fallen"):
		qualifier = "and the last down"
	if qualifier.is_empty():
		for effect in effects:
			if effect != pick and effect.op in ["add_value", "add_mult", "payout"]:
				qualifier = {"add_value": "+%s Value", "add_mult": "+%s Mult", "payout": "+$%s"}[effect.op] % String.num(float(effect.amount), 2).trim_suffix(".00").trim_suffix(".0")
				break
	if qualifier.is_empty() and category == "consumable":
		qualifier = "once"
	return {"icon": icon, "hint": hint, "detail": qualifier[0].to_upper() + qualifier.substr(1) if not qualifier.is_empty() else ""}

static func category_icon(id: String) -> String:
	var prefix := id.get_slice(".", 0)
	return {"ball": "ball", "ball_mod": "ball", "pin": "pin", "pin_mod": "pin", "charm": "charm", "consumable": "consumable", "shop_upgrade": "shop_upgrade"}.get(prefix, "charm")

## Fits the face to the card's rect at the canonical aspect, centered.
func card_rect() -> Rect2:
	var w := minf(size.x, size.y / ASPECT)
	var face_size := Vector2(w, w * ASPECT)
	return Rect2((size - face_size) * 0.5, face_size)

func _layout() -> void:
	var r := card_rect()
	_face.size = r.size
	_face.position = Vector2(r.position.x, _rest_y())
	_face.pivot_offset = r.size * 0.5
	_face.rotation = fan_angle
	_back.position = r.position
	_back.size = r.size
	var s := r.size.x / NATIVE.x
	var compact := _is_compact()
	var place := func(key: String, rect: Rect2) -> void:
		_parts[key].position = rect.position * s
		_parts[key].size = rect.size * s
	place.call("frame", Rect2(Vector2.ZERO, NATIVE))
	place.call("sheen", Rect2(Vector2.ZERO, NATIVE))
	place.call("badge", Rect2(17, 44, 26, 26) if not compact else Rect2(14, 42, 40, 40))
	place.call("rule_icon", Rect2(17, 235, 28, 28))
	place.call("hint", Rect2(51, 228, 144, 18))
	place.call("detail", Rect2(51, 248, 144, 16))
	place.call("rarity", Rect2(18, 268, 174, 18) if not compact else Rect2(14, 258, 182, 30))
	place.call("hatch", Rect2(15, 41, 180, 181))
	place.call("stamp", Rect2(15, 100, 180, 60))
	place.call("price", Rect2(120, 190, 76, 30) if not compact else Rect2(100, 176, 96, 44))
	if compact:
		# Small hand cards: a taller name banner and art filling the face down to the rarity line.
		place.call("name", Rect2(12, 6, 186, 36))
		place.call("art", Rect2(15, 44, 180, 210) if not art_pending else Rect2(55, 99, 100, 100))
	else:
		place.call("name", Rect2(18, 10, NAME_LINE, 28))
		place.call("art", Rect2(15, 41, 180, 181) if not art_pending else Rect2(60, 76, 90, 90))
	place.call("pending", Rect2(15, 178, 180, 24))
	_ring.position = Vector2.ZERO
	_ring.size = r.size
	_parts.tag.position = Vector2(r.size.x * 0.5 - 48.0, -24.0)
	_parts.tag.size = Vector2(96, 22)
	_font(_parts.name, 20 * s, 12, INK)
	_font(_parts.hint, 16 * s, 11, INK)
	_font(_parts.detail, 14 * s, 10, INK_SOFT)
	_font(_parts.rarity, 14 * s, 10, INK)
	_font(_parts.stamp, 30 * s, 14, Color("b8322a"))
	_font(_parts.price, 20 * s, 12, BRASS)
	_font(_parts.tag, UiTheme.drawn_px(14), 14, INK)
	_font(_parts.pending, 13 * s, 9, Color(SEA_GLASS, 0.55))
	for key in ["rule_icon", "hint", "detail"]:
		_parts[key].visible = not compact and face_up
	_plain_face(not UiTheme.large)
	if UiTheme.large and s > 0.0: _large_face(s, place) # not before it has a size
	_refresh()

func _is_compact() -> bool:
	return card_rect().size.x / NATIVE.x < COMPACT_SCALE and not UiTheme.large

## W21-4: the face with Larger Text on (owner's pick, 2026-12-25). The rarity word goes
## (the frame shows it, and holding the card names it) and the picture gives up height,
## as much as the words need: the effect and its condition wrap under it on the card's
## own paper, and a long name takes a second line. When even that has no room the
## condition stays for the hold view, so nothing is ever cut mid-word.
const PAPER := Color("f4e6cd")
const LARGE_ART := 74.0 # native px the picture always keeps
const LINE_TIGHT := -4 # line spacing of the wrapped words
var _plate: ColorRect # paper over the frame's lower lines
var _banner: ColorRect # paper under a name of two lines
var _detail_fits := true

func _plain_face(on: bool) -> void:
	if _plate == null:
		if on: return
		for key in ["Plate", "Banner"]:
			var paper := ColorRect.new()
			paper.name = key
			paper.color = PAPER
			paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_face.add_child(paper)
			_face.move_child(paper, _parts.frame.get_index() + 1)
		_plate = _face.get_node("Plate")
		_banner = _face.get_node("Banner")
	_plate.visible = not on
	_banner.visible = not on
	for key in ["name", "hint", "detail"]:
		var label: Label = _parts[key]
		label.clip_text = on
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if on else TextServer.OVERRUN_NO_TRIMMING
		label.autowrap_mode = TextServer.AUTOWRAP_OFF if on else TextServer.AUTOWRAP_WORD_SMART
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if on or key == "name" else VERTICAL_ALIGNMENT_TOP
		if on: label.remove_theme_constant_override("line_spacing")
		else: label.add_theme_constant_override("line_spacing", LINE_TIGHT)

## The largest size from `px` down to `least` at which `words` take the fewest lines.
static func _wrapped(words: String, px: int, least: int, room: float) -> Dictionary:
	while least > 10 and Array(words.replace("-", "- ").split(" ", false)).any(func(word: String) -> bool: return FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, least).x > room):
		least -= 1 # a word is never broken: on a very small card the longest ones shrink
	var fewest := text_lines(words, least, room)
	for size in range(maxi(px, least), least - 1, -1):
		if text_lines(words, size, room) == fewest: return {"px": size, "lines": fewest}
	return {"px": least, "lines": fewest}

static func text_lines(words: String, px: int, room: float) -> int:
	var lines := 1
	var at := 0.0
	for word in words.replace("-", "- ").split(" ", false):
		var piece: String = word if word.ends_with("-") else word + " "
		var width := FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if at > 0.0 and at + width > room:
			lines += 1
			at = 0.0
		at += FONT.get_string_size(piece, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return lines

## The height wrapped words really take: the pitch of their lines, without the empty
## space the font keeps above its capitals.
static func _lines_height(px: int, lines: int) -> float:
	return (FONT.get_height(px) + LINE_TIGHT) * lines

func _large_face(s: float, place: Callable) -> void:
	var least := UiTheme.floor_px()
	var named := _wrapped(_parts.name.text, roundi(25 * s), least, 182.0 * s)
	var hinted := _wrapped(_hint, roundi(29 * s), least, 144.0 * s)
	var detailed := _wrapped(_detail, roundi(24 * s), least, 180.0 * s)
	var name_h := 32.0 if named.lines == 1 else _lines_height(named.px, named.lines) / s
	var hint_h := maxf(34.0, _lines_height(hinted.px, hinted.lines) / s)
	var detail_h := 0.0 if _detail.is_empty() else _lines_height(detailed.px, detailed.lines) / s
	var art_top := 9.0 + name_h
	_detail_fits = art_top + LARGE_ART + hint_h + detail_h + 8.0 <= 286.0
	if not _detail_fits: detail_h = 0.0
	var top := minf(178.0, 286.0 - hint_h - detail_h - 8.0)
	place.call("name", Rect2(15, 8, 182, name_h))
	_banner.position = Vector2(12, 12) * s
	_banner.size = Vector2(186, art_top - 12.0) * s
	_plate.position = Vector2(12, top) * s
	_plate.size = Vector2(186, 285.0 - top) * s
	place.call("art", Rect2(15, art_top, 180, top - art_top - 1.0) if not art_pending else Rect2(60, art_top + 20.0, 90, 90))
	place.call("pending", Rect2(15, top - 24.0, 180, 24))
	place.call("hatch", Rect2(15, art_top, 180, top - art_top))
	place.call("stamp", Rect2(15, (art_top + top) * 0.5 - 30.0, 180, 60))
	place.call("badge", Rect2(17, art_top + 3.0, 30, 30))
	place.call("price", Rect2(108, top - 40.0, 88, 38))
	place.call("rule_icon", Rect2(15, top + 5.0, 34, 34))
	place.call("hint", Rect2(53, top + 4.0, 146, hint_h))
	place.call("detail", Rect2(16, top + 6.0 + hint_h, 182, detail_h))
	_font(_parts.name, named.px, 10, INK)
	_font(_parts.hint, hinted.px, 10, INK)
	_font(_parts.detail, detailed.px, 10, INK)
	_font(_parts.price, 27 * s, least, BRASS)
	_font(_parts.stamp, 30 * s, least, Color("b8322a"))
	_font(_parts.pending, least, least, Color(SEA_GLASS, 0.55))

func _large_text_changed() -> void:
	_layout()

func _font(label: Label, pixels: float, minimum: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", maxi(int(round(pixels)), minimum))
	label.add_theme_color_override("font_color", color)

func _refresh() -> void:
	if _parts.is_empty(): return
	_face.visible = face_up
	_back.visible = not face_up
	var compact := _is_compact()
	_parts.hint.text = _hint
	_parts.detail.text = _detail
	for key in ["rule_icon", "hint", "detail"]:
		_parts[key].visible = not compact
	if UiTheme.large and not _detail_fits: _parts.detail.visible = false
	_parts.rarity.visible = not UiTheme.large
	# Compact cards use a different art recess: the canonical mask does not fit, so
	# the material is off there (UI-A2). Common is matte everywhere.
	sheen.visible = not compact and rarity != "common"
	_parts.pending.visible = art_pending and not compact
	_parts.hatch.visible = state in ["locked", "unaffordable", "sold"]
	_parts.hatch.color = Color(0.06, 0.09, 0.12, 0.45 if state == "unaffordable" else 0.72)
	_parts.stamp.visible = state in ["sold", "locked"]
	_parts.stamp.text = "SOLD" if state == "sold" else "LOCKED"
	_parts.stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_parts.stamp.rotation = deg_to_rad(-12.0)
	_parts.price.visible = not price_text.is_empty()
	_parts.price.text = price_text
	_parts.price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not _parts.price.has_theme_stylebox_override("normal"):
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color(0.06, 0.09, 0.12, 0.92)
		plate.border_color = BRASS
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(6)
		_parts.price.add_theme_stylebox_override("normal", plate)
	_parts.tag.visible = not tag_text.is_empty() and face_up
	_parts.tag.text = tag_text
	if UiTheme.large: # wide enough for its words, which stay on the card's own width
		var tab_px: int = _parts.tag.get_theme_font_size("font_size")
		_parts.tag.size = Vector2(clampf(FONT.get_string_size(tag_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tab_px).x + 14.0, 96.0, _face.size.x), 26.0)
		_parts.tag.position = Vector2((_face.size.x - _parts.tag.size.x) * 0.5, -26.0)
	_parts.tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not _parts.tag.has_theme_stylebox_override("normal"):
		var tab := StyleBoxFlat.new()
		tab.bg_color = SEA_GLASS
		tab.set_corner_radius_all(4)
		_parts.tag.add_theme_stylebox_override("normal", tab)
	var lifted := 8.0 if state in ["armed", "tactic"] and not reduced_motion else 0.0
	if lifted != _lift:
		_lift = lifted
		_face.position.y = _rest_y()
	_ring.queue_redraw()
	queue_redraw()

## Armed or tactic: a 3 px sea-glass ring on the card's own edge; kept or chosen
## (a pressed toggle): brass. Keyboard and gamepad focus adds a thin ring just
## outside it. Both are drawn on the face, inside its transform, so they follow a
## fanned card and never spill far enough to be clipped by a scrolling page.
func _draw_ring() -> void:
	var chosen := state == "keep" or (toggle_mode and button_pressed)
	var radius := int(round(14.0 * _face.size.x / NATIVE.x))
	if state in ["armed", "tactic"] or chosen:
		_ring.draw_style_box(_ring_style(BRASS if chosen else SEA_GLASS, 3, radius), Rect2(Vector2.ZERO, _face.size))
	if has_focus():
		_ring.draw_style_box(_ring_style(SEA_GLASS, 2, radius + 3), Rect2(Vector2.ZERO, _face.size).grow(3.0))

static func _ring_style(color: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = color
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.anti_aliasing = false
	return style

func _draw() -> void:
	# A face-down card has no face to carry the ring.
	if not face_up and has_focus():
		draw_style_box(_ring_style(SEA_GLASS, 2, 10), card_rect().grow(3.0))

## The UI-A2 material for a League and rarity, from the manifest (unprovided
## Leagues fall back to House). Always a fresh duplicate, so cards never share one.
static func material_for(rarity_id: String, reduced: bool = false, league_id: String = "league.house") -> ShaderMaterial:
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(MATERIALS))
	var leagues: Dictionary = _manifest.leagues
	var family: Dictionary = leagues.get(league_id, leagues[_manifest.fallback_league])
	var entry: Dictionary = family.get(rarity_id, family.common)
	return (load(entry.reduced if reduced else entry.overlay) as ShaderMaterial).duplicate()

func _apply_material() -> void:
	if sheen == null: return
	sheen.material = material_for(rarity, reduced_motion, league)
	set_material_phase(REST_PHASE)

## Inspection: shows this face in the given rarity's material.
func preview_material(rarity_id: String) -> void:
	rarity = rarity_id if rarity_id in RARITIES else "common"
	_apply_material()
	_refresh()

## Inspection drives the phase from tilt; reduced materials ignore it.
func set_material_phase(phase: float) -> void:
	if sheen and sheen.material:
		(sheen.material as ShaderMaterial).set_shader_parameter("progress", clampf(phase, 0.0, 1.0))

## UI-A2's tilt mapping: each axis in [-1, 1]; settles to the rest phase at zero.
func tilt_material(tilt: Vector2) -> void:
	set_material_phase(REST_PHASE + 0.25 * tilt.x + 0.15 * tilt.y)

## One 180 ms sweep when a card is played; never delays game state.
func sweep_material() -> void:
	if reduced_motion or rarity == "common" or not is_inside_tree(): return
	var sweep := create_tween()
	sweep.tween_method(set_material_phase, 0.0, 1.0, 0.18)
	sweep.tween_callback(set_material_phase.bind(REST_PHASE))

func _on_down() -> void:
	sweep_material()
	_press_started = 1
	_held = 0.0
	_long_fired = false
	if not reduced_motion:
		_face.position.y = _rest_y() + 2.0 # pressed: down 2 px

func _settle() -> void:
	if _face == null: return
	if pull > 0.0:
		_release_pull()
		return
	_face.position.y = _rest_y()
	if _face.rotation != fan_angle and not reduced_motion and is_inside_tree():
		var settle := create_tween()
		settle.tween_property(_face, "rotation", fan_angle, 0.15)
	elif reduced_motion:
		_face.rotation = fan_angle

## Where the face rests: lifted when armed, lowered along a fanned hand's arc.
func _rest_y() -> float:
	return card_rect().position.y - _lift + fan_drop

## UI-2: a place in a fanned hand (portrait). The face turns and drops; the
## card's touch area stays its upright rect, so taps land where the card sits.
func set_fan(angle_deg: float, drop: float) -> void:
	if is_equal_approx(fan_angle, deg_to_rad(angle_deg)) and is_equal_approx(fan_drop, drop): return
	fan_angle = deg_to_rad(angle_deg)
	fan_drop = drop
	_layout()

func _process(delta: float) -> void:
	# Long press (450 ms on the frame clock, so a slow frame never turns a tap into
	# one) opens inspection; the release that follows is not a play.
	if _press_started > 0 and not _long_fired:
		_held += delta
		if _held >= 0.45:
			_long_fired = true
			_press_started = 0
			long_pressed.emit()

func _gui_input(event: InputEvent) -> void:
	# Where the press landed, from the press itself: the pointer's position is not the
	# finger's on a touch screen.
	if (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)) and event.pressed:
		_press_pos = event.position
	if (event is InputEventMouseMotion or event is InputEventScreenDrag) and is_pressed():
		tilt_toward(event.position)
		if pull_enabled:
			set_pull(_press_pos.y - event.position.y)

## UI-53: pulls the face `amount` px up (clamped), growing it and showing the peek strip.
## Past PULL_THRESHOLD the press becomes a pull: no long press, and the release that
## follows is not a play (consume_long_press answers true).
func set_pull(amount: float) -> void:
	var r := card_rect()
	pull = clampf(amount, 0.0, r.size.y * PULL_MAX)
	if pull > PULL_THRESHOLD and not _long_fired:
		_long_fired = true # the release is not a play
		_press_started = 0 # nor a long press
	var grow := 1.0 + PULL_GROW * pull / maxf(r.size.y * PULL_MAX, 1.0)
	_face.scale = Vector2(grow, grow)
	_face.position.y = _rest_y() - pull
	z_index = 10 if pull > 0.0 else 0
	if pull > 0.0 and _peek == null and not peek_text.is_empty():
		_peek = Label.new()
		_peek.name = "Peek"
		_peek.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_peek.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_peek.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_peek.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_peek.add_theme_font_size_override("font_size", 14)
		_peek.add_theme_color_override("font_color", Color("f4e9cf"))
		_peek.add_theme_color_override("font_outline_color", Color("101820"))
		_peek.add_theme_constant_override("outline_size", 5)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.06, 0.09, 0.11, 0.9)
		back.set_corner_radius_all(6)
		back.content_margin_left = 6
		back.content_margin_right = 6
		back.content_margin_top = 4
		back.content_margin_bottom = 4
		_peek.add_theme_stylebox_override("normal", back)
		_face.add_child(_peek)
	if _peek != null:
		_peek.add_theme_font_size_override("font_size", UiTheme.drawn_px(14))
		_peek.text = peek_text
		var width := maxf(r.size.x * 1.5, UiTheme.pick(150.0, 220.0))
		_peek.size = Vector2(width, 0.0)
		_peek.reset_size()
		_peek.size.x = width
		_peek.position = Vector2((r.size.x - width) * 0.5, -_peek.size.y - 6.0)
		# The end cards' strip stays on the screen.
		var screen := get_viewport_rect().grow(-4.0)
		var strip := _peek.get_global_rect()
		var shift := maxf(screen.position.x - strip.position.x, 0.0) + minf(screen.end.x - strip.end.x, 0.0)
		_peek.position.x += shift / maxf(_face.get_global_transform().get_scale().x, 0.01)
		_peek.modulate.a = clampf(pull / maxf(r.size.y * 0.25, 1.0), 0.0, 1.0)
		_peek.visible = pull > 0.0

## Springs the pulled face back into the hand.
func _release_pull() -> void:
	pull = 0.0
	z_index = 0
	if _peek != null: _peek.visible = false
	if reduced_motion or not is_inside_tree():
		_face.scale = Vector2.ONE
		_face.position.y = _rest_y()
		return
	var back := create_tween().set_parallel(true)
	back.tween_property(_face, "scale", Vector2.ONE, 0.14)
	back.tween_property(_face, "position:y", _rest_y(), 0.14)

func _kill_tween() -> void:
	if _tween and _tween.is_running():
		_tween.kill()
