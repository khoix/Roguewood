extends RefCounted
const IDS = ["pin.patched", "pin_mod.patch", "consumable.quick_fix"]
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in IDS: return false
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c-Vector2(18,25),Vector2(36,36)),false)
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
