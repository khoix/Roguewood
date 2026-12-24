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
## ASTRA-WORLD-3 (owner, 2026-12-21: "Maybe animate a dart hitting the dart board,
## including the sound, when the player achieves the target."): a dart flies into the
## number just cleared (the bull for the bulls), lands at FLIGHT, which is where
## world_dart.wav (tools/author_world_sounds.py) hits, wobbles, then fades.
const FLIGHT := 0.24
const HOLD := 1.1
const FADE := 0.35
var dart_number := 0 # the number the dart is in, 0 for none
var dart_clock := 0.0
var dart_reduced := false
var dart_stays := false # owner, 2026-12-22: on the finish, the dart stays in the bull
var _disc := Rect2()

## Throw a dart at `number` (1–20, 21 the outer bull, 22 the inner). Reduced motion:
## it is already there.
func throw_dart(number: int, reduced := false) -> void:
	dart_number = number
	dart_reduced = reduced
	dart_clock = FLIGHT if reduced else 0.0
	set_process(true)
	queue_redraw()

func _ready() -> void:
	set_process(false)

func _process(delta: float) -> void:
	dart_clock += delta
	if dart_stays and dart_clock >= FLIGHT + HOLD:
		dart_clock = FLIGHT + HOLD
		set_process(false)
	elif dart_clock >= FLIGHT + HOLD + FADE:
		dart_number = 0
		set_process(false)
	queue_redraw()

## Where a dart lands on a board drawn in `area`.
static func dart_spot(area: Rect2, number: int) -> Vector2:
	var r := minf(area.size.x, area.size.y) * 0.49
	var c := area.get_center()
	if number >= 22: return c
	if number == 21: return c + Vector2.from_angle(-PI * 0.3) * r * 0.11
	var i := ORDER.find(number)
	return c + Vector2.from_angle(-PI/2 + TAU / 20 * i) * r * 0.625

func _draw_dart(area: Rect2) -> void:
	if dart_number == 0: return
	var r := minf(area.size.x, area.size.y) * 0.49
	var hit := dart_spot(area, dart_number)
	var from := hit + Vector2(r * 1.5, -r * 1.3)
	var along := (hit - from).normalized()
	var tip := hit
	var grow := 1.0
	var alpha := 1.0
	if dart_clock < FLIGHT:
		var u := dart_clock / FLIGHT
		u = u * u # it speeds up into the board
		tip = from.lerp(hit, u)
		grow = lerpf(1.7, 1.0, u)
	else:
		var after := dart_clock - FLIGHT
		if not dart_reduced: along = along.rotated(sin(after * 42.0) * exp(-after * 7.0) * 0.12)
		alpha = clampf(1.0 - (after - HOLD) / FADE, 0.0, 1.0)
	var length := r * 0.62 * grow
	var w := maxf(2.0, r * 0.036) * grow
	var tail := tip - along * length
	var side := along.orthogonal()
	draw_line(tip, tip - along * length * 0.2, Color(Color("d8dde2"), alpha), w * 0.6, true) # the steel point
	draw_line(tip - along * length * 0.2, tip - along * length * 0.55, Color(GOLD, alpha), w * 1.6, true) # the barrel
	draw_line(tip - along * length * 0.55, tail, Color(Color("2b2b33"), alpha), w * 0.7, true) # the shaft
	for flank in [-1.0, 1.0]: # the flights
		draw_colored_polygon(PackedVector2Array([tail + along * length * 0.28, tail, tail + side * flank * length * 0.2 - along * length * 0.04]), Color(RED if flank < 0 else Color("dc8136"), alpha))
	if dart_clock >= FLIGHT and dart_clock < FLIGHT + 0.18 and not dart_reduced: # a small burst where it lands
		var k := (dart_clock - FLIGHT) / 0.18
		draw_arc(hit, r * (0.05 + 0.12 * k), 0, TAU, 20, Color(GOLD, 0.8 * (1.0 - k)), maxf(1.0, r * 0.015), true)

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
		_disc = Rect2(Vector2.ZERO,size)
		dial(self, _disc,game.target)
		_draw_dart(_disc)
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
	_disc = disc
	var plate := Rect2(area.get_center()-Vector2(78,78),Vector2(156,40))
	draw_style_box(Score.plate_style(),plate)
	_line(area,game.label(),-50,23,Ui.INK)
	_line(area,game.objective(),-8,32,Ui.IVORY)
	var detail := "One roll"
	if game.converting:
		detail = "Spare · One roll"
	elif game.target < 10 or game.target in range(11,20):
		if game.pending_pins: detail = "Same rack · %d Standing" % game.pending_pins
		else: detail = "Roll on · Too many down resets" if game.target < 10 else "Then clear them"
	if game.target == 21: detail = "Two strikes in a row"
	if game.target == 22: detail = "1 of 2 · One more strike"
	_line(area,detail,19,19,Ui.SEA_GLASS)
	draw_style_box(Score.inset_style(4),Rect2(area.position.x,area.get_center().y+33,area.size.x,39))
	_line(area.grow(-7),game.feedback if game.feedback else "Perfect game · 31 Throws",58,19,GOLD)
	_draw_dart(_disc) # over the text, as it flies in from the right
