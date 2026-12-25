extends RefCounted
## UI-2: the House interface theme from Codex's UI-A1 frame kit (assets/ui/house/)
## and the bundled Pixelify Sans. One Theme for the whole game, so every panel,
## button and label shares the kit instead of plain flat boxes. Kit textures
## nine-slice; they are never stretched as pictures.
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const KIT := "res://assets/ui/house/"
## E22-L02: a League may bring its own frame kit (the same five frames by name).
## The kit in use is chosen before an attempt's screens are built and put back to
## the House kit when the attempt's lab is cleared; the Clubhouse is always House.
## Salvage, Royal, Spectral and Foundry (E22-L06, D9) wear House's frames.
const KITS := {"league.house": KIT, "league.neon": "res://assets/ui/neon/"}
static var kit := KIT

static func use_kit(league_id: String) -> void:
	kit = KITS.get(league_id, KIT)

## W21-4: the Larger Text setting (Game Settings, off by default). Screens read `large`
## as they lay out; `large_text.gd` keeps everything else at `floor_px()` or more.
static var large := false
const CLEAR_FONT := "res://assets/ui/fonts/PixelifySansClear.ttf"
static var _plain_letters: PackedByteArray

## Turns the setting on or off for whatever is laid out next. Every screen shares the
## one FONT, so its letters change in place: the clearer B and 7 have the same widths.
static func set_large(on: bool) -> void:
	if large == on: return
	large = on
	var face: FontFile = FONT # the shared resource itself, not a copy
	if _plain_letters.is_empty(): _plain_letters = face.data
	face.data = (load(CLEAR_FONT) as FontFile).data if on else _plain_letters

## The least size any text has with Larger Text on: about 13 points on an iPhone, which shows
## 540 units across its 390 points upright and 576 down its 390 points sideways.
static func floor_px() -> int:
	var root := (Engine.get_main_loop() as SceneTree).root
	return 19 if root.size.x > root.size.y else 18

## `size` for text drawn by hand: at least the floor while the setting is on.
static func drawn_px(size: int) -> int:
	return maxi(size, floor_px()) if large else size

## The same for one line that has only `room` across: as near the floor as fits, and never
## smaller than `size`.
static func fit_px(text: String, size: int, room: float) -> int:
	var px := drawn_px(size)
	while px > size and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room: px -= 1
	return px

## `normal`, or `big` while the setting is on.
static func pick(normal: Variant, big: Variant) -> Variant:
	return big if large else normal

static func kit_id() -> String:
	return kit.trim_suffix("/").get_file()
const IVORY := Color("f4e6cd")
const BRASS := Color("e7bc70")
const SEA_GLASS := Color("95d9cb")
const INK := Color("101820")
## UI-35 (owner, 2026-11-20): one scrim behind every overlay, so whatever is under
## a sheet, menu or preview darkens the same way everywhere in the game.
const SCRIM := Color(0.03, 0.05, 0.08, 0.72)

## A copy of one kit frame ("hud", "panel", "slip", "menu", "shop") with the
## given content margins, so callers can tighten padding without editing the kit.
static func frame(kind: String, margin_x: float = -1.0, margin_y: float = -1.0) -> StyleBox:
	var style: StyleBoxTexture = load(kit + kind + ".tres").duplicate()
	if margin_x >= 0.0:
		style.content_margin_left = margin_x
		style.content_margin_right = margin_x
	if margin_y >= 0.0:
		style.content_margin_top = margin_y
		style.content_margin_bottom = margin_y
	return style

## HEADER-1: a button with an icon at its left centres its words in what the icon leaves,
## so they sit right of the middle. The same room on the right puts them back; `icon_room`
## is the icon's width, 0 for a button without one.
static func centre_words(button: Button, icon_room: int) -> void:
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		button.remove_theme_stylebox_override(state)
		if icon_room == 0: continue
		var style: StyleBox = button.get_theme_stylebox(state).duplicate()
		style.content_margin_right = style.get_margin(SIDE_RIGHT) + icon_room + button.get_theme_constant("h_separation")
		button.add_theme_stylebox_override(state, style)

static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 22
	theme.set_stylebox("panel", "PanelContainer", frame("panel", 14.0, 12.0))
	theme.set_stylebox("panel", "Panel", frame("panel"))
	var normal := frame("shop", 14.0, 8.0)
	var pressed := frame("hud", 14.0, 8.0)
	var hover: StyleBoxTexture = normal.duplicate()
	hover.modulate_color = Color(1.12, 1.08, 1.0)
	var disabled: StyleBoxTexture = normal.duplicate()
	disabled.modulate_color = Color(1.0, 1.0, 1.0, 0.45)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = SEA_GLASS
	focus.set_border_width_all(3)
	focus.set_corner_radius_all(8)
	focus.set_expand_margin_all(2)
	for type in ["Button", "OptionButton", "CheckButton"]:
		theme.set_stylebox("normal", type, normal)
		theme.set_stylebox("hover", type, hover)
		theme.set_stylebox("pressed", type, pressed)
		theme.set_stylebox("hover_pressed", type, pressed)
		theme.set_stylebox("disabled", type, disabled)
		theme.set_stylebox("focus", type, focus)
		theme.set_color("font_color", type, IVORY)
		theme.set_color("font_hover_color", type, Color.WHITE)
		theme.set_color("font_pressed_color", type, BRASS)
		theme.set_color("font_focus_color", type, Color.WHITE)
		theme.set_color("font_disabled_color", type, Color(IVORY, 0.5))
	theme.set_color("font_color", "Label", IVORY)
	theme.set_color("font_outline_color", "Label", INK)
	return theme
