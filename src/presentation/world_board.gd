extends Control
## Draw the same mahogany board in the picker, hand area and results.
const Ui = preload("res://src/presentation/house_ui_theme.gd")
const Score = preload("res://src/presentation/score_panel.gd")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
const ORDER := [20,1,18,4,13,6,10,15,2,17,3,19,7,16,8,11,14,9,12,5]
const GOLD := Color("ffd27e")
const DARK := Color("15171e")
const TEAL := Color("46c6b1")
const RED := Color("a03e4d")
var game
var dial_only := false

static func dial(canvas: Control, area: Rect2, target: int) -> void:
	var r := minf(area.size.x, area.size.y) * 0.49
	if r < 8: return
	var c := area.get_center()
	var width := maxf(1, r * 0.012)
	canvas.draw_circle(c, r, Color("623335"))
	canvas.draw_circle(c, r * 0.95, DARK)
	canvas.draw_arc(c, r, 0, TAU, 100, GOLD, width, true)
	var step := TAU / 20
	for i in 20:
		var n: int = ORDER[i]
		var a := -PI/2 + step*i
		var v := Vector2.from_angle(a)
		var shade := Color("ebd5af") if i%2 else Color("362634")
		var band := Color("256653") if i%2 else RED
		if n < target:
			shade = Color("176360")
			band = TEAL
		if n == target:
			shade = GOLD
			band = Color("dc8136")
		canvas.draw_colored_polygon(PackedVector2Array([c,c+Vector2.from_angle(a-step/2)*r*0.79,c+Vector2.from_angle(a+step/2)*r*0.79]),shade)
		for scale in [0.47,0.76]:
			canvas.draw_arc(c, r*scale, a-step/2, a+step/2, 6, band, r*0.064, true)
		canvas.draw_line(c,c+Vector2.from_angle(a-step/2)*r*0.79,DARK,width,true)
		if r >= 62:
			var fs := int(r*0.133)
			var at := c+v*r*0.874
			canvas.draw_string(FONT,at+Vector2(-fs,fs*0.34),str(n),HORIZONTAL_ALIGNMENT_CENTER,fs*2,fs,GOLD if n==target else (TEAL if n<target else Ui.IVORY))
		if n == target: canvas.draw_circle(c+v*r*0.625,r*0.044,DARK)
	canvas.draw_circle(c,r*0.16,DARK)
	canvas.draw_circle(c,r*0.14,TEAL if target>21 else (GOLD if target==21 else Color("226657")))
	canvas.draw_circle(c,r*0.075,TEAL if target>22 else (GOLD if target==22 else RED))
	canvas.draw_arc(c,r*0.075,0,TAU,32,DARK,width,true)

func present(rect: Rect2, phase: String) -> void:
	visible = phase == "aim" and not game.finished()
	if visible:
		position = rect.position
		size = rect.size
		queue_redraw()

func _line(box: Rect2, value: String, y: float, fs: int, color: Color) -> void:
	while fs > 13 and FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > box.size.x:
		fs -= 1
	draw_string(FONT,Vector2(box.position.x,box.get_center().y+y),value,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,fs,color)

func _draw() -> void:
	if game == null: return
	if dial_only:
		dial(self, Rect2(Vector2.ZERO,size),game.target)
		return
	var area := Rect2(Vector2.ZERO,size)
	draw_style_box(Ui.frame("menu",14,12),area)
	area = area.grow(-16)
	var stack := area.size.x < 410
	var side := minf(area.size.x,area.size.y-152) if stack else minf(area.size.x*0.45,area.size.y)
	var disc := Rect2(area.position,Vector2.ONE*side)
	if stack:
		disc.position.x = area.get_center().x-side/2
		area.position.y += side
		area.size.y -= side
	else:
		disc.position.y = area.get_center().y-side/2
		area.position.x += side+8
		area.size.x -= side+8
	dial(self,disc,game.target)
	var plate := Rect2(area.get_center()-Vector2(78,78),Vector2(156,40))
	draw_style_box(Score.plate_style(),plate)
	_line(area,game.label(),-50,23,Ui.INK)
	_line(area,game.objective(),-8,32,Ui.IVORY)
	var detail := "One roll"
	if game.converting:
		detail = "Same rack · No roll cap"
	elif game.target < 10 or game.target in range(11,20):
		if game.pending_pins: detail = "Same rack · %d standing" % game.pending_pins
		else: detail = "Roll on · Too many down resets" if game.target < 10 else "Then clear them"
	if game.target == 21: detail = "Two strikes in a row"
	if game.target == 22: detail = "1 of 2 · One more strike"
	_line(area,detail,19,19,Ui.SEA_GLASS)
	draw_style_box(Score.inset_style(4),Rect2(area.position.x,area.get_center().y+33,area.size.x,39))
	_line(area.grow(-7),game.feedback if game.feedback else "Perfect game · 31 throws",58,19,GOLD)
