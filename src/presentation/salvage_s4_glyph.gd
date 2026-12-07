extends RefCounted
const IDS = ["pin.patched", "pin_mod.patch", "consumable.quick_fix", "consumable.strip_and_refit", "consumable.elbow_grease",
	"shop_upgrade.repair_bench", "shop_upgrade.scrap_stall"]
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in IDS: return false
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c-Vector2(18,25),Vector2(36,36)),false)
	if id == "shop_upgrade.repair_bench":
		# W17-1: a vice's jaws close on the mended spot.
		var gap := 6.0 if view.still else lerpf(16.0, 6.0, clampf(t * 2.0, 0, 1))
		for side in [-1, 1]:
			view.draw_rect(Rect2(c + Vector2(side * (gap + 6) - 3, -18), Vector2(6, 22)), ink)
		view.draw_string(FONT, c + Vector2(-32, 29), "%d-PIN MENDED" % int(view.details.get("position", 0)), HORIZONTAL_ALIGNMENT_CENTER, 64, 10, ink)
		return true
	if id == "shop_upgrade.scrap_stall":
		# W17-1: a coin rises off the sold modification.
		var rise := 0.0 if view.still else -10.0 * clampf(t * 1.6, 0, 1)
		view.draw_circle(c + Vector2(22, 2 + rise), 6, ink)
		view.draw_circle(c + Vector2(22, 2 + rise), 3, Color(ink, 0.35))
		view.draw_string(FONT, c + Vector2(-32, 29), "+$%d" % int(view.details.get("amount", 0)), HORIZONTAL_ALIGNMENT_CENTER, 64, 12, ink)
		return true
	if id == "consumable.elbow_grease":
		for side in [-1,1]:
			var y := 0.0 if view.still else sin(t*PI)*3.0
			view.draw_line(c+Vector2(side*23,-16+y),c+Vector2(side*23,9+y),ink,3)
		view.draw_string(FONT,c+Vector2(-32,29),"MASS x1.5",HORIZONTAL_ALIGNMENT_CENTER,64,10,ink)
		return true
	if id == "consumable.strip_and_refit":
		var x := 0.0 if view.still else lerpf(-19.0,19.0,clampf(t*1.7,0,1))
		view.draw_line(c+Vector2(-23,17),c+Vector2(23,17),ink,2)
		view.draw_polyline(PackedVector2Array([c+Vector2(18,12),c+Vector2(23,17),c+Vector2(18,22)]),ink,2)
		view.draw_circle(c+Vector2(x,17),3,ink)
		var transfer := "%d > %d" % [int(view.details.get("position",0)),int(view.details.get("to",0))]
		view.draw_string(FONT,c+Vector2(-32,30),transfer,HORIZONTAL_ALIGNMENT_CENTER,64,12,ink)
		return true
	var spread := 0.0 if view.still else sin(t*PI)*3.0
	if id == "pin.patched":
		for side in [-1,1]:
			for y in [-20,8]: view.draw_circle(c+Vector2(side*(23+spread),y),2,ink)
	elif id == "pin_mod.patch":
		for side in [-1,1]:
			for y in [-20,-8,4]: view.draw_line(c+Vector2(side*(22+spread)-2,y-2),c+Vector2(side*(22+spread)+2,y+2),ink,2)
	else:
		view.draw_arc(c+Vector2(0,-7),25+spread,PI*.1,PI*.9,16,ink,2)
	var label := "RUST LIFTED" if id == "consumable.quick_fix" else "+%d VALUE" % int(view.details.get("amount",0))
	view.draw_string(FONT,c+Vector2(-32,26),label,HORIZONTAL_ALIGNMENT_CENTER,64,10,ink)
	return true
