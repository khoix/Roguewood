extends RefCounted
## UI-1: the card component's short rules (bound to catalogue rules, not samples)
## and its states, without a scene tree.
const CardView = preload("res://src/presentation/card_view.gd")
const ItemAssets = preload("res://src/presentation/item_assets.gd")
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	ItemAssets._ensure()
	var names := {}
	for item in ItemAssets._items.values():
		names[item.id] = item.name
	var cases := {
		"pin.ruby": ["mult", "+2 Mult", "When down"],
		"charm.crown_jewel": ["mult", "×2 Mult", "Crown Pin fell last"],
		"charm.trophy_case": ["mult", "+1 Mult", "Per growth"],
		"charm.strike_fund": ["money", "+$1", "Strike"],
		"charm.wood_grain": ["value", "+3 Value", "Per Wood Pin down"],
		"ball.house": ["ball", "Reliable roll", "Standard weight"],
		"ball.hook": ["ball", "Hook ×1.6", "Spin response"],
		"ball.gold": ["money", "+$1", "Per 3 pins · Max $3"], # Wave 16 close (Codex's AV-S2 notes)
		"ball_mod.true_rail": ["ball", "Holds the line", "On Warped Boards"],
		"pin_mod.spread": ["value", "+10 Value", "Both down, same roll"],
		"consumable.nudge": ["consumable", "", "Before roll 2 · Once"],
		"shop_upgrade.punch_card": ["shop_upgrade", "Free first reroll", "Kept for the run"], # UI-81 shorthand
		"consumable.strip_and_refit": ["consumable", "Move a mod", "Once"], # UI-81: not "Once · once"
		"charm.sweet_spot": ["mult", "+3 Mult", "Per Sweet+ roll"],
		"pin.frost": ["value", "+30 Value", "Roll 2 · Else +10"], # W19-9b: its signature, not its first effect
		"pin.phantom": ["value", "+50 Value", "Ball passes through"],
		# E18-C44 (W20-7, G2): each Foundry spine face names its signature effect.
		"ball.counterweight": ["ball", "Mass +5%", "Per heavy pin"], "pin.tempered": ["value", "+25 Value", "Never cracks"],
		"pin.detonator": ["pin", "Ball's own hits", "Pins it topples"], "pin.boiler": ["value", "Stores +40 Value", "Per frame standing"],
		"charm.molten_core": ["mult", "×2 Mult", "Heavy-ball strike"], "ball.splitter": ["ball", "Splits in two", "At 15 ft"],
		"pin.crucible": ["value", "+15 Value", "Per pin blasted"],
		# E18-C51 (W21-10): Nature's earned items, each by its signature effect.
		"ball.hive": ["ball", "Honeys the leave", "+25 Value each"], "ball.heartwood": ["mult", "Up to ×2 Mult", "+0.1 per year"],
		"pin.goose": ["value", "+5 Value × spot", "Moves every frame"], "pin.mushroom": ["value", "+5 Value, then +20", "Grows back once"],
		"charm.winter_store": ["charm", "A fifth of Autumn", "Banked in Winter"], "charm.wildwood": ["mult", "×2 Mult", "Spare · Pin regrows"],
		# E18-C52 (W21-11): Nature's opening pool.
		"ball.acorn": ["ball", "Gains weight", "Per strike, to ×1.5"], "ball.homing": ["ball", "Returns to hand", "After a strike"],
		"pin.honeycomb": ["value", "Honeys the leave", "When down on roll 1"], "pin.orchard": ["value", "Up to +45 Value", "Best in Autumn"],
		"pin.clover": ["value", "+55 Value", "1 in 4 · Else +5"], "ball_mod.moss_wrap": ["ball", "Rolls through", "Thorns and moss"],
		"ball_mod.beeswax": ["ball", "Frees honey", "On any contact"], "ball_mod.harvest_edge": ["mult", "+6 Mult", "In Autumn"],
		"pin_mod.graft": ["pin", "Two kinds in one", "A neighbour's too"], "pin_mod.honey_jar": ["value", "+25 Value", "Honeyed pin down"],
		"pin_mod.ivy": ["value", "+3 Value", "Per frame in place"], "charm.almanac": ["mult", "Pays by season", "Autumn: ×1.5 Mult"],
		"charm.busy_bees": ["mult", "+3 Mult", "Per honeyed pin"], "charm.food_chain": ["value", "+2, +4, +6 Value", "Pins others topple"],
		"charm.second_crop": ["value", "+30 Value", "Per regrown pin"], "charm.late_bloomer": ["mult", "×1.75 Mult", "After four matches"],
		# E18-C53 (W21-12): Nature's tactical cards and the Greenhouse.
		"consumable.smoker": ["consumable", "Honey lets go", "This roll · Still pays"], "consumable.leap_year": ["consumable", "Next season now", "For the whole run"],
		"consumable.replant": ["consumable", "Stand a pin up", "Before roll 2"], "consumable.tanglevine": ["consumable", "Ties two pins", "One falls, both do"],
		"shop_upgrade.greenhouse": ["shop_upgrade", "Keep an offer", "$1 less per visit"],
		# E18-C54 (W21-13): Nature's mastery items.
		"pin.cicada": ["value", "+120 Value", "Every fourth fall"], "pin_mod.evergreen": ["pin", "Best season", "All year round"],
		"charm.queen_bee": ["charm", "Honey stays", "+10 Value a frame"], "charm.compost": ["value", "+2 Value for good", "Per regrown pin"],
	}
	for id in cases:
		var got := CardView.summary(ItemAssets._items[id], names)
		var want: Array = cases[id]
		var hint_ok: bool = want[1].is_empty() or got.hint == want[1]
		_expect(got.icon == want[0] and hint_ok and got.detail == want[2], "%s summarises as %s / %s / %s (got %s)" % [id, want[0], want[1], want[2], str(got)], failures)
	# Every catalogue item gets a non-empty face: a hint, and a known icon.
	for item in ItemAssets._items.values():
		var got := CardView.summary(item, names)
		_expect(not String(got.hint).is_empty() and ResourceLoader.exists("res://assets/ui/cards/%s.svg" % got.icon), "%s has a short rule and a known icon" % item.id, failures)
		# UI-81: each face line fits on one line at its own size; never "…" on a card.
		var hint_w := CardView.FONT.get_string_size(got.hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var detail_w := CardView.FONT.get_string_size(got.detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		_expect(hint_w <= CardView.FACE_LINE and detail_w <= CardView.FACE_LINE, "UI-81: %s's face fits its line (%s %d px / %s %d px of %d); add shorthand to CardView.SHORT" % [item.id, got.hint, hint_w, got.detail, detail_w, CardView.FACE_LINE], failures)
		# E18-C44 (W20-7): the name fits the full card's title line (174 px at 20 px), never "…".
		var name_w := CardView.FONT.get_string_size(String(item.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_expect(name_w <= CardView.NAME_LINE, "%s's name fits the card's title line (%s %d px of %d)" % [item.id, item.name, name_w, CardView.NAME_LINE], failures)
	for id in CardView.SHORT:
		_expect(ItemAssets._items.has(id), "UI-81: shorthand for %s names a catalogue item" % id, failures)
	# States: SOLD and LOCKED stamp the art; armed lifts with a tab; the text stays readable.
	var card := CardView.new()
	card.size = Vector2(210, 300)
	card.set_item("charm.trophy_case")
	card.set_state("sold", "", "", "Trophy Case  SOLD")
	_expect(card._parts.stamp.visible and card._parts.stamp.text == "SOLD" and card._parts.hatch.visible and card.text.contains("SOLD"), "sold stamps the art and keeps SOLD in the label", failures)
	card.set_state("armed", "ARMED")
	_expect(card._parts.tag.visible and card._parts.tag.text == "ARMED" and card._lift == 8.0 and not card._parts.stamp.visible, "armed lifts 8 px with an ARMED tab", failures)
	card.reduced_motion = true
	card.set_state("armed", "ARMED")
	_expect(card._lift == 0.0, "reduced motion: no lift", failures)
	card.set_state("", "", "$6")
	_expect(card._parts.price.visible and card._parts.price.text == "$6" and card.icon == ItemAssets.slot("charm.trophy_case", "icon"), "the price is an overlay; the production icon stays set", failures)
	card.size = Vector2(96, 137)
	card._layout()
	_expect(not card._parts.hint.visible and card._parts.name.visible and card._parts.rarity.visible, "a small card keeps name and rarity, and moves the rule to inspection", failures)
	# The rings are drawn on the face, so they turn with a fanned card and stay
	# within reach of the card's own edge (owner's play notes, 2026-11-14).
	card.set_fan(8.0, 4.0)
	_expect(card._ring.get_parent() == card._face and card._ring.get_index() == card._face.get_child_count() - 1 and is_equal_approx(card._face.rotation, deg_to_rad(8.0))
		and card._ring.size.is_equal_approx(card._face.size) and card.get_theme_stylebox("focus") is StyleBoxEmpty, "the selection and focus rings ride on the fanned face", failures)
	# An item whose art is still to come shows its category mark, dimmed and labelled.
	card.size = Vector2(210, 300)
	card.set_item("charm.laser_level" if ItemAssets.slot("charm.laser_level", "card") == null else "none.such")
	_expect(card.art_pending and card._parts.pending.visible and card.art.texture == load("res://assets/ui/cards/charm.svg") and card.art.modulate.a < 0.5, "a card without art shows its category mark and ART TO COME", failures)
	card.set_item("charm.trophy_case")
	_expect(not card.art_pending and not card._parts.pending.visible and card.art.modulate.a == 1.0, "a card with art shows it at full strength", failures)
	card.free()
	failures.append_array(_large_faces())
	failures.append_array(_font_covers_text())
	return failures

## W21-4: with Larger Text on, every item's name, hint and condition shows whole on the
## smallest shop card, each at the setting's floor or more; off, the face is as it was.
static func _large_faces() -> Array[String]:
	var failures: Array[String] = []
	var card := CardView.new()
	card.size = Vector2(150, 214)
	card.set_item("charm.trophy_case")
	card._layout()
	var before := _face(card)
	UiTheme.set_large(true)
	for item in ItemAssets._items.values():
		card.set_item(item.id)
		card._layout()
		for part in ["name", "hint", "detail"]:
			var label: Label = card._parts[part]
			if label.text.is_empty(): continue
			var px := label.get_theme_font_size("font_size")
			_expect(label.visible and px >= UiTheme.floor_px(), "Larger Text: %s's %s shows at %d px or more (%d, %s)" % [item.id, part, UiTheme.floor_px(), px, "shown" if label.visible else "hidden"], failures)
	UiTheme.set_large(false)
	card.set_item("charm.trophy_case")
	card._layout()
	_expect(_face(card) == before, "Larger Text off again: the card's face is exactly what it was", failures)
	card.free()
	return failures

static func _face(card: CardView) -> Array:
	var face: Array = []
	for part in card._parts.values(): face.append([part.visible, part.position, part.size, part.get_theme_font_size("font_size") if part is Label else 0])
	return face

## Every character the game can show has a glyph in the bundled font. A desktop
## borrows a missing one from a system font; a browser cannot, and a phone draws a
## box (owner's play notes, 2026-11-14). New symbols: docs/art/ui/patch_symbols.py.
static func _font_covers_text() -> Array[String]:
	var failures: Array[String] = []
	var font: FontFile = load("res://assets/ui/fonts/PixelifySans.ttf")
	var clear: FontFile = load(UiTheme.CLEAR_FONT) # W21-4: Larger Text's letters
	var missing := {}
	var pending: Array = ["res://src", "res://content"]
	while not pending.is_empty():
		var dir: String = pending.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			pending.append(dir.path_join(sub))
		for file in DirAccess.get_files_at(dir):
			if file.get_extension() not in ["gd", "json", "tscn"]: continue
			var text := FileAccess.get_file_as_string(dir.path_join(file))
			for i in text.length():
				var code := text.unicode_at(i)
				if code > 126 and not (font.has_char(code) and clear.has_char(code)):
					missing[String.chr(code)] = dir.path_join(file)
	for symbol in missing:
		failures.append("the font has no glyph for '%s' (U+%04X), used in %s" % [symbol, symbol.unicode_at(0), missing[symbol]])
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition: failures.append(label)
