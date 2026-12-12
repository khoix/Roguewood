extends RefCounted
## W19-10 (AV-SP3): the Spectral items' cues, as royal_glyph draws Royal's. The item's
## own icon sits in the middle (the "art to come" mark until its art lands); a small
## pale motif above it shows the resolver's count or fact (never the animation's), and
## the caption below names the payment or the repeat. Reduced Motion draws the
## finished motif still.
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const Spectral = preload("res://src/presentation/spectral_events.gd")

static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in Spectral.IDS and id not in Spectral.PHYSICAL and id not in Spectral.ELSEWHERE: return false
	var d: Dictionary = view.details
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c - Vector2(17, 23), Vector2(34, 34)), false)
	var grow := 1.0 if view.still else clampf(t * 2.2, 0, 1)
	var count := int(d.get("count", 0))
	var top := c + Vector2(0, -26) # the motif stays inside the 64px box
	match id:
		"ball.revenant", "ball.spectre", "ball.wraith", "consumable.echo_call", "charm.requiem", "pin.bell":
			# The pin repeated, with an echo ring widening from it.
			_label(view, c, "PIN %d" % int(d.get("position", 0)), ink, grow)
			view.draw_arc(top + Vector2(22, 4), 3 + 4 * grow, 0, TAU, 12, Color(ink, 1.0 - .6 * grow), 1, true)
		"ball_mod.second_echo":
			# Two rings: the first repeat happened twice.
			_label(view, c, "PIN %d" % int(d.get("position", 0)), ink, grow)
			for r in [3.0, 6.0]: view.draw_arc(top + Vector2(22, 4), r * (.5 + .5 * grow), 0, TAU, 12, ink, 1, true)
		"pin.frost":
			# A frost star: the bonus for a pin roll 2 knocked down.
			for j in 3:
				var a := PI * j / 3.0
				view.draw_line(top - Vector2.from_angle(a) * 6 * grow, top + Vector2.from_angle(a) * 6 * grow, ink, 1.5, true)
		"pin.phantom", "ball.ghost", "ball_mod.phase_coat", "consumable.ghost_step":
			# A dashed outline: the ball passed through, or the pin let it.
			for j in 8:
				var a := TAU * j / 8.0
				view.draw_arc(top, 6, a, a + TAU / 16.0 * grow, 3, ink, 1.5, true)
			if id != "pin.phantom" and d.has("position"): _label(view, c, "PIN %d" % int(d.position), ink, grow)
		"pin.echo":
			_label(view, c, "FROM %d" % int(d.get("echo_spot", 0)), ink, grow)
		"charm.reflection":
			_label(view, c, "COPIES %d" % int(d.get("copy_slot", 0)), ink, grow)
		"charm.last_rites":
			_label(view, c, "1 LAST", ink, grow)
		"charm.haunting", "charm.choir", "charm.bell_tower", "charm.second_sight", "charm.ember":
			# One mark for each counted thing (retriggers, roll 2's pins), at most ten.
			var shown: int = mini(count, 10)
			for j in shown:
				var at := top + Vector2(-((shown - 1) * 6) * .5 + j * 6 - 2, 0)
				view.draw_rect(Rect2(at, Vector2(4, 4)), ink, j < ceili(shown * grow))
		"charm.vigil":
			if bool(d.get("rule", false)): _label(view, c, "FADING", ink, grow)
			else:
				var shown: int = mini(count, 10)
				for j in shown:
					view.draw_line(top + Vector2(-((shown - 1) * 6) * .5 + j * 6, 4), top + Vector2(-((shown - 1) * 6) * .5 + j * 6, 4 - 8 * grow), ink, 2)
		"charm.vow_of_silence":
			_label(view, c, "SILENCE" if bool(d.get("rule", false)) else "STRIKE", ink, grow)
		"charm.stillness":
			# Still water: a level line that settles.
			view.draw_line(top + Vector2(-12, 2 * (1 - grow)), top + Vector2(12, -2 * (1 - grow)), ink, 2, true)
		"charm.wick":
			if bool(d.get("rule", false)): _label(view, c, "FADING", ink, grow)
			else: view.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -7 * grow - 1), top + Vector2(4, 4), top + Vector2(-4, 4)]), ink)
		"consumable.still_air":
			for j in 3: view.draw_line(top + Vector2(-12, -4 + 4 * j), top + Vector2(-12 + 24 * grow, -4 + 4 * j), ink, 1, true)
		"consumable.changeling":
			var slots: Array = d.get("slots", [])
			if slots.size() == 2: _label(view, c, "%d + %d" % [int(slots[0]), int(slots[1])], ink, grow)
		"consumable.apparition":
			# The ball lifts off a straight line: it floats, so nothing on the lane turns it.
			view.draw_line(top + Vector2(-12, 5), top + Vector2(12, 5), Color(ink, .5), 1, true)
			view.draw_arc(top + Vector2(0, 1 - 4 * grow), 3.5, 0, TAU, 12, ink, 1.5, true)
		"charm.ouija_ball":
			# A hook drawn by an unseen hand: a curve that bends as it grows.
			var points := PackedVector2Array()
			for j in 9:
				var u := j / 8.0 * grow
				points.append(top + Vector2(-10 + 20 * u, 4 - 10 * u + 12 * u * u))
			if points.size() > 1: view.draw_polyline(points, ink, 1.5, true)
		"shop_upgrade.clairvoyance":
			# An eye opening on what the reroll would bring.
			view.draw_arc(top + Vector2(0, 5), 9, PI + .5, TAU - .5, 10, ink, 1.5, true)
			view.draw_arc(top + Vector2(0, -3), 9, .5, PI - .5, 10, ink, 1.5, true)
			view.draw_circle(top + Vector2(0, 1), 2.5 * grow, ink)
		"shop_upgrade.wake_the_dead":
			_label(view, c, "½ PRICE", ink, grow)
	view.draw_string(FONT, c + Vector2(-31, 27), caption(d), HORIZONTAL_ALIGNMENT_CENTER, 62, 11, ink)
	return true

## The payment in the player's words ("+20 VALUE", "×1.5 MULT", "+$2"), or the cue's
## own caption ("AGAIN" for a repeat).
static func caption(d: Dictionary) -> String:
	var amount := float(d.get("amount", 0))
	var n := ("%d" % int(amount)) if amount == floorf(amount) else ("%.1f" % amount)
	match String(d.get("op", "")):
		"add_mult": return "+%s MULT" % n
		"multiply_mult": return "×%s MULT" % n
		"payout": return "+$%s" % n
		"add_value": return "+%s VALUE" % n
	return String(d.get("caption", ""))

## A short fact above the icon, inside the 64px box (it fades in with the motion).
static func _label(view: Control, c: Vector2, text: String, ink: Color, grow: float) -> void:
	view.draw_string(FONT, c + Vector2(-32, -25), text, HORIZONTAL_ALIGNMENT_CENTER, 64, 9, Color(ink, lerpf(.35, 1.0, grow)))
