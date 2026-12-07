extends RefCounted
## W17-2 (AV-S5): the Salvage mastery items' score-side cues. The item's own icon sits in
## the middle; a small motif above it shows the resolver's count, never the animation's.
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in preload("res://src/presentation/salvage_s5_events.gd").IDS: return false
	var d: Dictionary = view.details
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c - Vector2(17, 23), Vector2(34, 34)), false)
	var count := int(d.get("count", 0))
	var grow := 1.0 if view.still else clampf(t * 2.2, 0, 1)
	var caption := "+%d %s" % [int(d.get("amount", 0)), "MULT" if d.get("op", "") == "add_mult" else "VALUE"]
	if d.get("op", "") == "multiply_mult": caption = "×%d MULT" % int(d.get("amount", 0))
	match id:
		"pin.alloy", "charm.mixed_bag":
			# One plate for each different material that fell.
			var shown := mini(count, 6)
			for j in shown:
				var at := c + Vector2(-((shown - 1) * 9) * .5 + j * 9 - 3, -30 + (1.0 - grow) * 4)
				if j < roundi(shown * grow): view.draw_rect(Rect2(at, Vector2(6, 6)), ink, j % 2 == 0)
				view.draw_rect(Rect2(at, Vector2(6, 6)), ink, false, 1)
		"pin_mod.shared":
			# Links reach out to each modified neighbour.
			for j in mini(count, 6):
				var angle := PI * (1.1 + .8 * (j + .5) / maxf(1, mini(count, 6)))
				var reach := 22.0 + 6.0 * grow
				view.draw_line(c + Vector2.from_angle(angle) * 16, c + Vector2.from_angle(angle) * reach, ink, 2, true)
				view.draw_circle(c + Vector2.from_angle(angle) * reach, 2.5, ink)
		"consumable.rebuild":
			# A blueprint grid, one cell inked for each modified pin.
			for j in mini(count, 10):
				var at := c + Vector2(-14 + (j % 5) * 6, -31 + (j / 5) * 6)
				view.draw_rect(Rect2(at, Vector2(5, 5)), ink, j < roundi(mini(count, 10) * grow))
			view.draw_rect(Rect2(c + Vector2(-15, -32), Vector2(31, 13)), ink, false, 1)
		"charm.full_kit":
			# Five slots of the kit, all filled: the doubling's threshold.
			for j in 5:
				var at := c + Vector2(-17 + j * 7, -31)
				view.draw_rect(Rect2(at, Vector2(5, 7)), ink, j < roundi(5 * grow))
		"charm.mended":
			# A vice's jaws hold each mended modification.
			var gap := 4.0 if view.still else lerpf(12.0, 4.0, grow)
			for side in [-1, 1]:
				view.draw_rect(Rect2(c + Vector2(side * (gap + 20) - 2, -22), Vector2(4, 18)), ink)
			view.draw_string(FONT, c + Vector2(-32, -25), "%d MENDED" % int(d.get("modified", count)), HORIZONTAL_ALIGNMENT_CENTER, 64, 9, ink)
		"charm.rust_proof":
			# A shield arc turns the rust flakes away.
			view.draw_arc(c + Vector2(0, -6), 26, PI * 1.15, PI * 1.85, 16, ink, 3, true)
			for j in 3:
				var fall := 0.0 if view.still else t * 8.0
				view.draw_rect(Rect2(c + Vector2(-20 + j * 18, -34 - fall), Vector2(3, 3)), Color(ink, .55))
		"charm.scrap_pile":
			# A stack of scrap: one plate for each sale this run.
			for j in mini(count, 6):
				var y := -18.0 - j * 4.0 + (0.0 if view.still else (1.0 - grow) * 6.0)
				view.draw_rect(Rect2(c + Vector2(20, y), Vector2(9, 3)), ink)
	view.draw_string(FONT, c + Vector2(-31, 27), caption, HORIZONTAL_ALIGNMENT_CENTER, 62, 11, ink)
	return true
