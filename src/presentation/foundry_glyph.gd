extends RefCounted
## W20-16 (AV-FO3): the Foundry items' cues, as spectral_glyph draws Spectral's. The
## item's own icon sits in the middle (empty until its art lands); a small motif above it
## shows the resolver's or the lane's count or fact (never the animation's), and the
## caption below names the payment, cost or fact. A cost is drawn in cold steel, with
## its minus sign. Reduced Motion draws the finished motif still.
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const Foundry = preload("res://src/presentation/foundry_events.gd")
const COLD := Color("a9b7c0")
const EDGE := Color("1c1216")
const WIDTH := 62.0

static func draw_cue(view: Control, c: Vector2, t: float, hot: Color) -> bool:
	var id: String = view.style.item_id
	if id not in Foundry.IDS and id not in Foundry.PHYSICAL and id not in Foundry.ELSEWHERE: return false
	var d: Dictionary = view.details
	var ink := COLD if d.get("lost", false) or d.get("zero", false) else hot
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c - Vector2(17, 23), Vector2(34, 34)), false)
	var grow := 1.0 if view.still else clampf(t * 2.2, 0, 1)
	var count := int(d.get("count", 0))
	var top := c + Vector2(0, -26) # the motif stays inside the 64px box
	match id:
		"ball.counterweight", "ball_mod.lead_core", "ball.cannonball", "pin_mod.lead_weight", "charm.dead_weight":
			# A weight that settles; the Charm's is a beam, tipped the way the rack is.
			if id == "charm.dead_weight":
				var tip := (-4.0 if d.get("lost", false) else 4.0) * grow
				view.draw_line(top + Vector2(-13, -tip), top + Vector2(13, tip), ink, 2, true)
				view.draw_line(top, top + Vector2(0, 6), ink, 2, true)
			else:
				var at := top + Vector2(0, -4 * (1 - grow))
				view.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -3), at + Vector2(5, -3), at + Vector2(9, 5), at + Vector2(-9, 5)]), ink)
				view.draw_arc(at + Vector2(0, -4), 2.5, PI, TAU, 8, ink, 1.5, true)
		"ball.wrecking", "consumable.hard_hat", "charm.heavy_duty", "ball_mod.hot_iron", "charm.pressure_cooker", "charm.powder_room", "pin.crucible", "charm.blast_radius":
			if d.has("kind"): _brim(view, top, ink, grow) # the Hard Hat as it is played
			else: _marks(view, top, ink, count, grow, id in ["charm.blast_radius", "pin.crucible"])
		"ball.spark", "ball_mod.shrapnel_coat", "pin.fuse", "consumable.powder_keg", "charm.chain_reaction":
			if d.get("lost", false): view.draw_line(top + Vector2(-10, 4), top + Vector2(10, 4), ink, 2, true)
			elif d.has("kind"): _label(view, c, "PIN %d" % int(d.get("position", 0)), ink, grow) # the Keg as it is played
			else: _burst(view, top, ink, grow, id == "charm.chain_reaction")
		"ball.splitter":
			for side in [-1, 1]: view.draw_line(top + Vector2(0, 5), top + Vector2(side * 10 * grow, 5 - 11 * grow), ink, 2, true)
		"ball_mod.flux_coat":
			# A level line that skids over a groove or a lump.
			view.draw_line(top + Vector2(-13, -2), top + Vector2(-13 + 26 * grow, -2), ink, 2, true)
			view.draw_arc(top + Vector2(0, 8), 5, PI + .3, TAU - .3, 8, Color(ink, .6), 1.5, true)
		"pin.detonator":
			view.draw_circle(top + Vector2(0, 4), 2.5, ink)
			for a in [-2.5, -1.57, -.64]: view.draw_line(top + Vector2(0, 4), top + Vector2(0, 4) + Vector2.from_angle(a) * 11 * grow, ink, 1.5, true)
		"pin.boiler", "charm.redline", "charm.safety_valve", "consumable.blowdown":
			# A dial: its needle climbs with the store or the bank, and falls when vented.
			var vent: bool = id in ["charm.safety_valve", "consumable.blowdown"] and not d.get("lost", false)
			var angle := lerpf(PI + .35, TAU - .35, (1.0 - grow) if vent or d.get("lost", false) else grow)
			view.draw_arc(top + Vector2(0, 5), 11, PI, TAU, 14, ink, 1.5, true)
			view.draw_line(top + Vector2(0, 5), top + Vector2(0, 5) + Vector2.from_angle(angle) * 8, ink, 2, true)
			if vent: _steam(view, top + Vector2(18, 4), ink, grow)
		"consumable.quench":
			for x in [-10, 0, 10]: _steam(view, top + Vector2(x, 6), ink, grow)
		"pin.tempered":
			view.draw_line(top + Vector2(-12, 3), top + Vector2(-12 + 24 * grow, 3), ink, 2, true)
			view.draw_line(top + Vector2(-8, -2), top + Vector2(-8 + 16 * grow, -2), Color(ink, .6), 1.5, true)
		"pin_mod.rivet":
			var spots: Array = d.get("positions", [])
			if spots.size() == 2: _label(view, c, "%d PULLS %d" % [int(spots[0]), int(spots[1])], ink, grow)
		"pin_mod.hairline_crack":
			var line := PackedVector2Array([top + Vector2(-3, 7), top + Vector2(2, 3), top + Vector2(-2, -1), top + Vector2(3, -6)])
			view.draw_polyline(line, ink, 1.5 if d.get("phase", "") != "cracked" else 3.0, true)
		"pin_mod.heat_sink":
			for y in [-4, 0, 4]: view.draw_line(top + Vector2(-9, y), top + Vector2(9, y), Color(ink, lerpf(.35, 1.0, grow)), 2, true)
		"charm.molten_core":
			view.draw_circle(top, 3.0 if d.get("lost", false) else 3.0 + 4.0 * grow, ink)
		"charm.clean_hit":
			view.draw_polyline(PackedVector2Array([top + Vector2(-7, 0), top + Vector2(-2, 5), top + Vector2(-2, 5) + Vector2(10, -11) * grow]), ink, 2, true)
		"charm.momentum":
			# A flywheel; it stands when the ball was light.
			var turn := 0.0 if d.get("lost", false) else grow * PI
			view.draw_arc(top, 7, 0, TAU, 16, ink, 1.5, true)
			for j in 3: view.draw_line(top - Vector2.from_angle(turn + PI * j / 3.0) * 6, top + Vector2.from_angle(turn + PI * j / 3.0) * 6, ink, 1, true)
		"charm.overtime_shift":
			_label(view, c, "NO BOSS" if d.get("lost", false) else "BOSS", ink, grow)
		"shop_upgrade.smelter":
			view.draw_polyline(PackedVector2Array([top + Vector2(-8, -5), top + Vector2(-5, 5), top + Vector2(5, 5), top + Vector2(8, -5)]), ink, 2, true)
			view.draw_circle(top + Vector2(0, -6 + 8 * grow), 2.5, ink)
		"shop_upgrade.pattern_shop":
			view.draw_rect(Rect2(top + Vector2(-13, -4), Vector2(9, 9)), ink, false, 1.5)
			view.draw_rect(Rect2(top + Vector2(4, -4), Vector2(9, 9) * grow), ink)
	var text := caption(d)
	view.draw_string_outline(FONT, c + Vector2(-WIDTH * .5, 27), text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, size_for(text), 4, EDGE) # read over pale pins
	view.draw_string(FONT, c + Vector2(-WIDTH * .5, 27), text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, size_for(text), ink)
	return true

## The payment or cost in the player's words ("+20 VALUE", "×1.5 MULT", "−1 MULT"), or the
## cue's own caption ("PULLED", "BANKS 200"); a played card's by its kind.
static func caption(d: Dictionary) -> String:
	if d.has("caption"): return String(d.caption)
	var amount := float(d.get("amount", 0))
	var n := ("%d" % int(amount)) if amount == floorf(amount) else ("%.1f" % amount)
	match String(d.get("op", "")):
		"add_mult": return "+%s MULT" % n
		"multiply_mult": return "×%s MULT" % n
		"lose_mult": return "−%s MULT" % n
		"lose_value": return "−%s VALUE" % n
		"add_value": return "+%s VALUE" % n
	match String(d.get("kind", "")):
		"keg": return "PRIMED"
		"quench": return "QUENCHED"
		"brace": return "BRACED"
		"blowdown": return "LIFTED"
	return ""

## A thrown ball's weight against the House Ball's ("MASS ×1.15").
static func weight(mass: float) -> String:
	return "MASS ×%s" % String.num(mass, 2)

## The largest font size, from 11 down, at which a caption fits the 64px box.
static func size_for(text: String) -> int:
	for size in [11, 10, 9]:
		if FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= WIDTH: return size
	return 8

## One mark for each counted thing, at most ten: squares, or a ring of scorch marks.
static func _marks(view: Control, top: Vector2, ink: Color, count: int, grow: float, ring: bool) -> void:
	var shown: int = mini(count, 10)
	for j in shown:
		if ring:
			var a := -PI * .5 + TAU * j / maxf(shown, 3.0)
			view.draw_circle(top + Vector2.from_angle(a) * 6, 2.0, Color(ink, 1.0 if j < ceili(shown * grow) else .3))
		else:
			view.draw_rect(Rect2(top + Vector2(-((shown - 1) * 6) * .5 + j * 6 - 2, 0), Vector2(4, 4)), ink, j < ceili(shown * grow))

static func _burst(view: Control, top: Vector2, ink: Color, grow: float, twice: bool) -> void:
	for x in ([-8, 8] if twice else [0]):
		view.draw_arc(top + Vector2(x, 0), 2 + 5 * grow, 0, TAU, 14, ink, 1.5, true)
	if twice: return
	for j in 8:
		var a := TAU * j / 8.0
		view.draw_line(top + Vector2.from_angle(a) * 4, top + Vector2.from_angle(a) * (4 + 6 * grow), Color(ink, .7), 1, true)

static func _steam(view: Control, foot: Vector2, ink: Color, grow: float) -> void:
	var points := PackedVector2Array()
	for j in 6: points.append(foot + Vector2(2.5 * sin(j * 1.6), -j * 2.4 * grow))
	view.draw_polyline(points, Color(ink, .8), 1.5, true)

static func _brim(view: Control, top: Vector2, ink: Color, grow: float) -> void:
	var at := top + Vector2(0, -5 * (1 - grow))
	view.draw_arc(at + Vector2(0, 4), 8, PI, TAU, 12, ink, 2, true)
	view.draw_line(at + Vector2(-12, 4), at + Vector2(12, 4), ink, 2, true)

## A short fact above the icon, inside the 64px box (it fades in with the motion).
static func _label(view: Control, c: Vector2, text: String, ink: Color, grow: float) -> void:
	view.draw_string_outline(FONT, c + Vector2(-32, -25), text, HORIZONTAL_ALIGNMENT_CENTER, 64, 9, 4, Color(EDGE, lerpf(.35, 1.0, grow)))
	view.draw_string(FONT, c + Vector2(-32, -25), text, HORIZONTAL_ALIGNMENT_CENTER, 64, 9, Color(ink, lerpf(.35, 1.0, grow)))
