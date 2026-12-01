extends RefCounted
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in preload("res://src/presentation/salvage_s1_events.gd").IDS: return false
	var d: Dictionary = view.details
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c - Vector2(17,23),Vector2(34,34)), false)
	var caption := "+%d %s" % [int(d.get("amount",0)), "MULT" if d.get("op","") == "add_mult" else "VALUE"]
	match String(d.get("op", "")):
		"payout": caption = "+$%d" % int(d.amount)
		"multiply_mult": caption = "×%.1f MULT" % float(d.amount)
		"lose_mult": caption = "−%d MULT" % int(d.amount)
		"grow_value": caption = "+%d GROW" % int(d.amount)
	var extent := 23.0 + (0.0 if view.still else sin(t*PI)*3.0)
	match id:
		"pin.chain":
			for j in mini(int(d.get("count",0)),6):
				view.draw_arc(c+Vector2(-25+j*10,-26),5,0,TAU,12,ink,2,true)
		"pin.polished":
			var at := c+Vector2(extent,-extent)
			view.draw_line(at-Vector2(5,0),at+Vector2(5,0),ink,2,true)
			view.draw_line(at-Vector2(0,6),at+Vector2(0,6),ink,2,true)
			if d.get("resisted_dull",false): view.draw_arc(c,26,PI*1.15,PI*1.85,16,ink,2,true)
		"pin_mod.copper_coating":
			view.draw_circle(c+Vector2(-24,-23),5,ink)
			if d.get("op","") == "payout": caption = "+$%d" % int(d.amount)
			else:
				view.draw_line(c+Vector2(-23,-16),c+Vector2(-23,5),ink,2,true)
				view.draw_line(c+Vector2(-23,5),c+Vector2(-18,0),ink,2,true)
		"ball.rebuilt":
			for j in mini(int(d.get("count",0)),8):
				view.draw_rect(Rect2(c+Vector2(-27+j*7,-28),Vector2(5,5)),ink,true)
		"ball_mod.title_weld":
			view.draw_polyline(PackedVector2Array([c+Vector2(-23,-24),c+Vector2(-19,-30),c+Vector2(-12,-24),c+Vector2(-5,-30),c+Vector2(0,-24)]),ink,2,true)
			view.draw_arc(c,25,PI*1.1,PI*1.9,20,ink,2,true)
		"charm.carbon_copy":
			view.draw_rect(Rect2(c+Vector2(-26,-27),Vector2(13,10)),ink,false,2)
			view.draw_rect(Rect2(c+Vector2(-20,-23),Vector2(13,10)),ink,false,2)
			view.draw_line(c+Vector2(15,-26),c+Vector2(27,-26),ink,2,true)
			view.draw_line(c+Vector2(27,-26),c+Vector2(23,-30),ink,2,true)
	view.draw_string(FONT,c+Vector2(-31,27),caption,HORIZONTAL_ALIGNMENT_CENTER,62,11,ink)
	return true
