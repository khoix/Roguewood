extends RefCounted
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in preload("res://src/presentation/salvage_s2_events.gd").IDS and id not in preload("res://src/presentation/salvage_s2_events.gd").ROLL_IDS: return false
	var d: Dictionary = view.details
	if view.identity: view.draw_texture_rect(view.identity,Rect2(c-Vector2(17,23),Vector2(34,34)),false)
	var rise := 0.0 if view.still else sin(t*PI)*3.0
	var caption := "+%d VALUE" % int(d.get("amount",0))
	match id:
		"ball_mod.ballast":
			caption = "MASS ×%.1f" % float(d.get("mass_scale",1.0))
			for side in [-1,1]:
				view.draw_rect(Rect2(c+Vector2(side*24-4,-20+rise),Vector2(8,24)),ink,false,2)
				view.draw_circle(c+Vector2(side*24,-8+rise),2,ink)
		"ball_mod.true_rail":
			caption = "HOLDS LINE"
			for side in [-1,1]:
				view.draw_line(c+Vector2(side*24,-26),c+Vector2(side*24,13),ink,2,true)
				view.draw_line(c+Vector2(side*24,-26),c+Vector2(side*24-4,-20),ink,2,true)
		"ball.gold":
			caption = "+$%d" % int(d.get("amount",0))
			for i in mini(int(d.get("count",0)),3):
				view.draw_circle(c+Vector2(-18+i*18,-27-rise),4,ink)
		"pin.iron":
			if d.get("first_hit",false):
				view.draw_polyline(PackedVector2Array([c+Vector2(-27,-16),c+Vector2(-19,-21-rise),c+Vector2(-27,-27-rise)]),ink,3,true)
				caption = "+%d FIRST" % int(d.get("amount",0))
		"pin_mod.spread":
			view.draw_line(c+Vector2(-25,-25),c+Vector2(25,-25),ink,2,true)
			for side in [-1,1]: view.draw_arc(c+Vector2(side*25,-25),4,0,TAU,12,ink,2,true)
			caption = "%d: +%d" % [int(d.get("position",0)),int(d.get("amount",0))]
		"pin_mod.strongbox":
			view.draw_rect(Rect2(c+Vector2(-24,-29-rise),Vector2(48,6)),ink,false,2)
			caption = "+$%d STAND" % int(d.get("amount",0))
	view.draw_string(FONT,c+Vector2(-31,27),caption,HORIZONTAL_ALIGNMENT_CENTER,62,11,ink)
	return true
