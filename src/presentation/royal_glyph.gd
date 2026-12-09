extends RefCounted
## W18-8 (AV-R4): the Royal items' cues. The item's own icon sits in the middle; a small
## gold motif above it shows the resolver's count or fact (never the animation's), and
## the caption below names the payment. Reduced Motion draws the finished motif still.
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const Royal = preload("res://src/presentation/royal_events.gd")

static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in Royal.IDS and id not in Royal.ELSEWHERE: return false
	var d: Dictionary = view.details
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c - Vector2(17, 23), Vector2(34, 34)), false)
	var grow := 1.0 if view.still else clampf(t * 2.2, 0, 1)
	var count := int(d.get("count", 0))
	var top := c + Vector2(0, -26) # the motif stays inside the 64px box
	match id:
		"pin.page":
			# The copied spot: the Page serves its neighbour's Value.
			_label(view, c, "FROM %d" % int(d.get("copy_spot", 0)), ink, grow)
		"pin.throne", "ball.regent", "charm.coronation":
			# A crown's three points rise (Coronation's under One and Done is doubled).
			var lift := (1.0 - grow) * 5.0
			var points := PackedVector2Array([top + Vector2(-12, 5 + lift), top + Vector2(-12, -3 + lift), top + Vector2(-6, 1 + lift), top + Vector2(0, -6 + lift),
				top + Vector2(6, 1 + lift), top + Vector2(12, -3 + lift), top + Vector2(12, 5 + lift)])
			if bool(d.get("court", false)): _label(view, c, "COURT", ink, grow)
			else: view.draw_colored_polygon(points, ink)
		"consumable.heralds_call", "charm.precedence", "charm.chamberlain", "ball.scepter", "ball.orb":
			# The head pin first.
			_label(view, c, "1ST", ink, grow)
		"pin_mod.sash":
			_label(view, c, "LAST", ink, grow)
		"pin_mod.spearhead":
			view.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -7 + 4 * (1 - grow)), top + Vector2(5, 3), top + Vector2(-5, 3)]), ink)
			view.draw_line(top + Vector2(0, 3), top + Vector2(0, 7), ink, 2)
		"charm.bookends":
			# Two brackets; the paying end is filled (left +Value, right ×Mult).
			for side in [-1, 1]:
				var x: float = 14.0 * side
				var paid: bool = (side < 0) == (d.get("side", "left") == "left")
				var bracket := PackedVector2Array([top + Vector2(x - 3 * side, -6), top + Vector2(x, -6), top + Vector2(x, 6), top + Vector2(x - 3 * side, 6)])
				view.draw_polyline(bracket, ink if paid else Color(ink, .35), 3 if paid else 1)
		"pin.marble":
			view.draw_circle(top, 6, Color(ink, .35))
			view.draw_arc(top, 6, 0, TAU, 16, ink, 1.5, true)
			view.draw_line(top + Vector2(-4, -3), top + Vector2(2 * grow, 3 * grow), ink, 1.5, true)
		"pin.coffer", "charm.royal_mint", "shop_upgrade.treasury":
			# A coin for each counted step (the Coffer's $5s, the Mint's materials, the
			# Treasury's counted pins), at most six.
			var coins := mini(maxi(count, 1), 6)
			for j in coins:
				var at := top + Vector2(-((coins - 1) * 8) * .5 + j * 8, 0)
				if j < ceili(coins * grow): view.draw_circle(at, 3.5, ink)
				view.draw_arc(at, 3.5, 0, TAU, 10, ink, 1, true)
		"charm.heirloom":
			# The Mult it costs, beside the Value it pays.
			_label(view, c, "−%d MULT" % int(d.get("lose", 2)), ink, grow)
		"charm.rear_guard", "charm.sentries", "charm.rank_and_file", "charm.grace", "charm.regalia":
			# One mark for each counted thing (back-row pins, corners, cleared rows, pins,
			# materials), at most ten.
			var shown: int = mini(maxi(count, d.get("positions", []).size()), 10)
			for j in shown:
				var at := top + Vector2(-((shown - 1) * 6) * .5 + j * 6 - 2, 0)
				view.draw_rect(Rect2(at, Vector2(4, 4)), ink, j < ceili(shown * grow))
		"consumable.royal_decree":
			# Twice the pin's Value (when played: the pin decreed).
			if d.has("decreed_from"): _label(view, c, "×2 OF %d" % int(d.decreed_from), ink, grow)
			elif d.has("position"): _label(view, c, "PIN %d" % int(d.position), ink, grow)
		"charm.single_combat":
			# Two crossed blades: the one throw, met.
			view.draw_line(top + Vector2(-8, -6), top + Vector2(-8, -6).lerp(Vector2(8, 6), grow), ink, 2, true)
			view.draw_line(top + Vector2(8, -6), top + Vector2(-8, 6), ink, 2, true)
		"pin.signet":
			# The ring of neighbours that fell with it.
			var ring: Array = d.get("positions", [])
			for j in ring.size():
				var a := TAU * j / maxf(1, ring.size()) - PI * .5
				view.draw_circle(top + Vector2.from_angle(a) * (4 + 5 * grow), 2, ink)
		"consumable.second_audience":
			_label(view, c, "2ND ROLL", ink, grow)
		"shop_upgrade.royal_warrant":
			view.draw_rect(Rect2(top + Vector2(-11, -5), Vector2(22, 10)), ink, false, 1.5)
			view.draw_line(top + Vector2(-6, 0), top + Vector2(-6 + 12 * grow, 0), ink, 1.5)
	view.draw_string(FONT, c + Vector2(-31, 27), caption(d), HORIZONTAL_ALIGNMENT_CENTER, 62, 11, ink)
	return true

## The payment in the player's words: "+35 VALUE", "+5 MULT", "×2 MULT", "+$3".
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
