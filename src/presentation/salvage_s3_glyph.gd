extends RefCounted
## Material Charms annotate only resolver-projected, nonzero scoring events.
const IDS = ["charm.tin_tally", "charm.rubber_band", "charm.cast_iron"]
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
static func draw_cue(view: Control, c: Vector2, t: float, ink: Color) -> bool:
	var id: String = view.style.item_id
	if id not in IDS: return false
	var count := clampi(int(view.details.get("count",0)),0,10)
	var amount := int(view.details.get("amount",0))
	var lift := 0.0 if view.still else sin(t*PI)*3.0
	if view.identity: view.draw_texture_rect(view.identity,Rect2(c-Vector2(17,23),Vector2(34,34)),false)
	for i in count:
		var x := -27.0 + i*6.0
		match id:
			"charm.tin_tally":
				view.draw_line(c+Vector2(x,-29-lift),c+Vector2(x+3,-23-lift),ink,2,true)
			"charm.rubber_band":
				view.draw_arc(c+Vector2(x,-26),2+lift*.2,0,TAU,12,ink,1.5,true)
			"charm.cast_iron":
				view.draw_rect(Rect2(c+Vector2(x,-29+lift),Vector2(4,5)),ink,false,1.5)
	var unit := "VALUE" if id == "charm.rubber_band" else "MULT"
	view.draw_string(FONT,c+Vector2(-31,27),"+%d %s" % [amount,unit],HORIZONTAL_ALIGNMENT_CENTER,62,11,ink)
	return true
