extends Control
## UI-A9-S (Claude, 2026-11-30; moved from Codex by the owner, 2026-11-24): the Salvage
## League's eighteen alley-screen storyboards on the UI-A9-H contract (play, skip,
## duration, finished; 252 x 90; reduced motion holds the final tableau; reduced flash
## keeps every light steady, with no shake). Five strikes and five spares from the
## yard's machinery, and two endings per rival, each turning that rival's rule on them:
## Miser Moll's till springs open, Grimewell gets scrubbed, Scrapjack is scrapped; the
## champion's two add a gold flourish. Names come from `context`.
signal finished
const Kit = preload("res://assets/ui/alley_screen/salvage/salvage_kit.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
@export var variant := "strike.crusher"
var context: Dictionary = {}
var elapsed := 0.0
var _clock := 0.0 # what the variants animate by (fixed under reduced motion)
var _done := true
var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()

func _ready() -> void:
	size = Vector2(252, 90)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)

func duration() -> float:
	return 3.0 if variant.begins_with("boss.") else (1.6 if variant.begins_with("spare.") else 1.8)

func play(with: Dictionary) -> void:
	context = with.duplicate(true)
	elapsed = 0.0
	_done = false
	texture = RivalArt.portrait(String(context.get("rival_id", "")), "defeated") if variant.begins_with("boss.") else null
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed = minf(elapsed + delta, duration())
	if not bool(context.get("reduced_motion", false)): queue_redraw()
	if elapsed >= duration(): _finish()

func skip() -> void:
	elapsed = duration()
	queue_redraw()
	_finish()

func _finish() -> void:
	if _done: return
	_done = true
	set_process(false)
	finished.emit()

func _draw() -> void:
	var reduced := bool(context.get("reduced_motion", false))
	_clock = duration() if reduced else elapsed
	var t := 1.0 if reduced else clampf(elapsed / (duration() * 0.7), 0.0, 1.0)
	Kit.stage(self, 0.0 if reduced else elapsed)
	match variant:
		"strike.crusher": _crusher(t)
		"strike.magnet": _magnet(t)
		"strike.weld": _weld(t)
		"strike.conveyor": _conveyor(t)
		"strike.scrap_heap": _scrap_heap(t)
		"spare.wrench": _wrench(t)
		"spare.hook": _hook(t)
		"spare.patch": _patch(t)
		"spare.tin_cans": _tin_cans(t)
		"spare.spare_parts": _spare_parts(t)
		"boss.miser_moll_till": _till(t)
		"boss.miser_moll_iou": _iou(t)
		"boss.grimewell_scrubbed": _scrubbed(t)
		"boss.grimewell_polish": _polish(t)
		"boss.scrapjack_rust": _rust(t)
		"boss.scrapjack_champion_crowned": _crowned(t)
		"boss.scrapjack_champion_trophy": _trophy(t)
		_: if variant.begins_with("boss."): _scrapped(t)
	Kit.frame(self)

# --- Shared pieces -----------------------------------------------------------------

## No shake or blink: reduced flash, or the held tableau of reduced motion.
func _steady() -> bool:
	return bool(context.get("reduced_flash", false)) or bool(context.get("reduced_motion", false))

## A small shake for an impact, `on` 0..1 (none when steady).
func _shake(on: float) -> Vector2:
	if _steady() or on <= 0.0 or on >= 1.0: return Vector2.ZERO
	return Vector2(sin(_clock * 90.0), cos(_clock * 77.0)).round() * 2.0 * (1.0 - on)

func _rack(i: int) -> Vector2: # pin i (0..9) of a small rack, head pin left
	var row := 0
	while (row + 1) * (row + 2) / 2 <= i: row += 1
	var k := i - row * (row + 1) / 2
	return Vector2(row * 10, (k - row * 0.5) * 11)

## The big word and its tag on the left, stencilled.
func _title(big: String, tag: String, lit: float, tag_lit: float, color: Color = Kit.HAZARD) -> void:
	Kit.word(self, big, Rect2(14, 24, 130, 30), 30, color, lit)
	Kit.word(self, tag, Rect2(16, 56, 126, 12), 10, Kit.CREAM, tag_lit)

## The rival's name from context ("Scrapjack, Salvage Champion" takes two lines).
func _name(color: Color = Kit.RUST) -> void:
	var parts := String(context.get("rival_name", "")).to_upper().split(",", false, 1)
	if parts.is_empty(): parts = PackedStringArray(["RIVAL"])
	if parts.size() == 2:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 12), 11, color, 1.0)
		Kit.word(self, parts[1].strip_edges(), Rect2(92, 27, 144, 9), 8, Kit.GOLD, 1.0)
	else:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 14), 13, color, 1.0)

## The big word's place: lower when the name takes two lines.
func _big() -> Rect2:
	return Rect2(92, 40, 144, 22) if String(context.get("rival_name", "")).contains(",") else Rect2(92, 33, 144, 22)

## `width` narrows the words when a prop stands at the right edge.
func _defeated(lit: float, tag: String, tag_lit: float, width: float = 144.0) -> void:
	var big := _big()
	big.size.x = width
	Kit.word(self, "DEFEATED!", big, 22, Kit.HAZARD, lit)
	Kit.word(self, tag, Rect2(92, 64, width, 11), 10, Kit.CREAM, tag_lit)

## The rival's portrait in a riveted iron frame, moved, turned or tinted for the gag.
func _portrait(offset: Vector2 = Vector2.ZERO, angle: float = 0.0, tint: Color = Color.WHITE, frame: Color = Kit.RUST_DARK) -> void:
	var r := Rect2(18, 14, 60, 60)
	draw_rect(r, frame)
	draw_rect(r.grow(-1), Kit.INK, false, 1.0)
	for p: Vector2 in [r.position + Vector2(3, 3), Vector2(r.end.x - 3, r.position.y + 3), r.end - Vector2(3, 3), Vector2(r.position.x + 3, r.end.y - 3)]:
		Kit.rivet(self, p)
	if texture == null:
		Kit.word(self, "?", Rect2(r.position + Vector2(0, 18), Vector2(60, 24)), 22, Kit.STEEL_DARK, 1.0)
		return
	var center := r.get_center() + offset
	draw_set_transform(center, angle, Vector2.ONE)
	draw_texture_rect(texture, Rect2(-26, -26, 52, 52), false, tint)
	draw_set_transform(Vector2.ZERO)

## The champion's flourish: a gold inner rule and slow gold sparks.
func _crown_flourish(t: float) -> void:
	var on := smoothstep(0.55, 0.8, t)
	if on <= 0.0: return
	draw_rect(Rect2(10, 10, 232, 70), Color(Kit.GOLD, on), false, 1.0)
	for i in 7:
		var p := Vector2(96 + i * 21, 12 + fposmod(i * 9.0 + _clock * 18.0, 64.0))
		Kit.spark(self, p, Vector2(0, -3), Kit.GOLD if i % 2 else Kit.CREAM)

# --- Strikes -----------------------------------------------------------------------

## The ball smashes the rack; a hydraulic press comes down on the pile and stamps it.
func _crusher(t: float) -> void:
	var hit := 0.3
	var home := Vector2(184, 54)
	var scatter := smoothstep(hit, 0.5, t)
	var press := smoothstep(0.5, 0.66, t) # the plate's travel down
	var plate_y := lerpf(-6.0, 42.0, press)
	for i in 10:
		var off := _rack(i)
		var heap := Vector2((i % 5) * 7 - 14, -(i / 5) * 6)
		var p := (home + off).lerp(home + Vector2(14, 6) + heap, scatter)
		if press >= 1.0: continue # crushed into the cube
		Kit.pin(self, p + Vector2(0, maxf(0.0, plate_y + 22 - p.y)), scatter * (i - 4.5) * 0.4 + scatter * 1.4)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y), Vector2(22, 0))
	var shake := _shake(smoothstep(0.66, 0.85, t))
	# The press: rails, a ram and a plate.
	for x in [168, 228]:
		Kit.rect(self, x, 9, 3, 55, Kit.STEEL_DARK)
	Kit.rect(self, 194, 9, 8, maxf(0.0, plate_y - 4), Kit.STEEL)
	Kit.rect(self, 166 + shake.x, plate_y + shake.y, 66, 8, Kit.STEEL)
	Kit.hazard_frame(self, Rect2(166 + shake.x, plate_y + shake.y, 66, 8), 2.0)
	if press >= 1.0: # the cube left under the plate
		Kit.rect(self, 182 + shake.x, 52, 34, 12, Kit.STEEL_DARK)
		Kit.rect(self, 182 + shake.x, 56, 34, 2, Kit.RUST)
		Kit.sparks(self, Vector2(199, 52), smoothstep(0.66, 0.95, t), 8, 30.0)
	_title("STRIKE!", "CRUSHED IT", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

## The ball hits; every pin flies up and an electromagnet on a crane swings in and
## carries the lot away.
func _magnet(t: float) -> void:
	var hit := 0.3
	var home := Vector2(180, 52)
	var fly := smoothstep(hit, 0.5, t)
	var swing := smoothstep(0.4, 0.62, t) # the magnet arrives
	var carry := smoothstep(0.7, 1.0, t) # and leaves with the pins
	var magnet := Vector2(lerpf(120.0, 196.0, swing) + carry * 70.0, 22 - carry * 10)
	Kit.chain(self, Vector2(magnet.x, 0), magnet + Vector2(0, -6))
	for i in 10:
		var off := _rack(i)
		var stuck := magnet + Vector2((i % 5) * 6 - 12, 10 + (i / 5) * 6)
		var loose := home + off + Vector2(cos(i * 1.7) * 20.0, -30.0 - (i % 3) * 6) * fly
		var p := loose.lerp(stuck, smoothstep(0.5, 0.66, t)) if t > 0.5 else loose
		Kit.pin(self, p, fly * (i - 4.5) * 0.5 + (PI if t > 0.6 else 0.0) * smoothstep(0.55, 0.66, t))
	Kit.rect(self, magnet.x - 16, magnet.y - 6, 32, 9, Kit.STEEL_DARK)
	Kit.rect(self, magnet.x - 16, magnet.y + 1, 32, 2, Kit.RUST)
	if swing > 0.5 and not _steady(): # the field, a faint pulse
		Kit.glow(self, magnet + Vector2(0, 8), 18.0, Kit.OXIDE, 0.8)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y), Vector2(22, 0))
	_title("STRIKE!", "CLEAN SWEEP", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## The pins go down at the right; then a welding bead runs along the word, writing it
## in hot metal that cools to steel, sparks flying from the tip.
func _weld(t: float) -> void:
	var hit := 0.22
	var home := Vector2(196, 50)
	var fall := smoothstep(hit, 0.42, t)
	for i in 10:
		Kit.pin(self, home + _rack(i) + Vector2(cos(i * 2.1) * 18.0, 8.0) * fall, fall * (1.3 + (i % 3) * 0.2) * (1 if i % 2 else -1))
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y), Vector2(22, 0))
	var bead := smoothstep(0.3, 0.85, t)
	var tip := Kit.letters(self, "STRIKE!", Rect2(14, 24, 140, 30), 30, Color("c9d1d4"), bead)
	if bead > 0.0 and bead < 1.0:
		Kit.glow(self, tip, 10.0, Kit.SPARK, 1.4)
		Kit.sparks(self, tip, fposmod(_clock * 4.0, 1.0) if not _steady() else 0.5, 7, 14.0)
	Kit.word(self, "SEAMLESS", Rect2(16, 56, 126, 12), 10, Kit.CREAM, smoothstep(0.85, 1.0, t))

## Pins stand on a conveyor; the ball knocks them flat and the belt carries them into
## the shredder at the right, which shakes as it eats them.
func _conveyor(t: float) -> void:
	var hit := 0.28
	var belt_y := 60.0
	Kit.rect(self, 150, belt_y, 70, 6, Kit.STEEL_DARK)
	var run := 0.0 if _steady() else _clock * 30.0
	for x in range(150, 220, 8): # the belt's cleats move
		Kit.rect(self, 150 + fposmod(x - 150 + run, 70.0), belt_y + 1, 2, 4, Kit.INK)
	for x in [154, 216]:
		Kit.gear(self, Vector2(x, belt_y + 3), 5.0, 6, run * 0.1)
	var down := smoothstep(hit, 0.42, t)
	var ride := smoothstep(0.42, 0.95, t) * 80.0
	for i in 10:
		var x := 158.0 + i * 6.5 + ride
		if x > 222: continue # inside the shredder
		Kit.pin(self, Vector2(x, belt_y - (2.0 if down > 0.5 else 0.0)), down * (PI * 0.5) * (1 if i % 2 else 0.9))
	var shake := _shake(fposmod(ride / 20.0, 1.0)) if ride > 0.0 else Vector2.ZERO
	Kit.rect(self, 222 + shake.x, 40 + shake.y, 22, 28, Kit.RUST_DARK) # the shredder
	Kit.hazard_frame(self, Rect2(222 + shake.x, 40 + shake.y, 22, 28), 2.0)
	for k in 3:
		Kit.gear(self, Vector2(233, 52 + k * 5) + shake, 3.0, 5, run * 0.3 * (1 if k % 2 else -1), Kit.STEEL)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(120.0, 160.0, minf(t / hit, 1.0)), belt_y - 8), Vector2(18, 0))
	_title("STRIKE!", "ALL TEN SCRAPPED", smoothstep(0.38, 0.52, t), smoothstep(0.55, 0.75, t))

## The pins fly onto a scrap heap; a little flag goes up on top.
func _scrap_heap(t: float) -> void:
	var hit := 0.25
	var home := Vector2(150, 50)
	var heap := Vector2(204, 64)
	var flight := smoothstep(hit, 0.62, t)
	var pile := PackedVector2Array([heap + Vector2(-34, 0), heap + Vector2(-18, -12), heap + Vector2(-4, -20), heap + Vector2(10, -14), heap + Vector2(30, 0)])
	draw_colored_polygon(pile, Kit.RUST_DARK)
	for i in 6:
		Kit.gear(self, heap + Vector2(-24 + i * 9, -4 - (i % 3) * 5), 3.0, 5, i * 0.7, Kit.STEEL_DARK)
	for i in 10:
		var landed := heap + Vector2(-20 + (i * 7) % 40, -12 - (i % 4) * 3)
		var p := (home + _rack(i)).lerp(landed, flight) + Vector2(0, -sin(flight * PI) * (24 + i * 2))
		Kit.pin(self, p, flight * (i - 4.5) * 0.7)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y), Vector2(22, 0))
	var flag := smoothstep(0.62, 0.82, t)
	if flag > 0.0:
		var top := heap + Vector2(-4, -20)
		Kit.rect(self, top.x, top.y - 16 * flag, 1, 16 * flag, Kit.CREAM)
		var wave := 0.0 if _steady() else sin(_clock * 8.0) * 1.0
		draw_colored_polygon(PackedVector2Array([top + Vector2(1, -16 * flag), top + Vector2(11, -13 * flag + wave), top + Vector2(1, -10 * flag)]), Kit.HAZARD)
	_title("STRIKE!", "TOP OF THE HEAP", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.9, t))

# --- Spares ------------------------------------------------------------------------

## A wrench tumbles in end over end and knocks the last two pins down.
func _wrench(t: float) -> void:
	var a := Vector2(200, 54)
	var b := Vector2(214, 50)
	var knock := smoothstep(0.62, 0.85, t)
	Kit.pin(self, a + Vector2(8, 6) * knock, knock * 1.5)
	Kit.pin(self, b + Vector2(10, 8) * knock, knock * 1.7)
	if t < 0.75:
		var p := Vector2(lerpf(110.0, 214.0, t / 0.75), 44 - sin(t / 0.75 * PI) * 14)
		var spin := t * 14.0
		var dir := Vector2.from_angle(spin)
		draw_line(p - dir * 10, p + dir * 10, Kit.STEEL, 3.0)
		draw_arc(p + dir * 11, 3.5, spin + 0.6, spin + TAU - 0.6, 8, Kit.STEEL, 2.0)
		draw_circle(p - dir * 11, 3.0, Kit.STEEL)
	else:
		Kit.sparks(self, b, smoothstep(0.62, 0.95, t), 6, 16.0)
	_title("SPARE!", "TIGHTENED UP", smoothstep(0.62, 0.78, t), smoothstep(0.78, 0.95, t), Kit.OXIDE)

## A crane hook drops on its chain, snags the last pin and yanks it up and away.
func _hook(t: float) -> void:
	var pin_at := Vector2(206, 60)
	var drop := smoothstep(0.0, 0.4, t)
	var lift := smoothstep(0.5, 0.85, t)
	var tip := Vector2(206, lerpf(6.0, pin_at.y - 15, drop) - lift * 60.0)
	Kit.hook(self, tip, 3.0)
	var caught := t > 0.45
	Kit.pin(self, (tip + Vector2(0, 17)) if caught else pin_at, (0.4 * lift) if caught else 0.0)
	_title("SPARE!", "PICKED CLEAN", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.9, t), Kit.OXIDE)

## The rack, mapped as holes in a plate; the last hole gets a patch plate, riveted on.
func _patch(t: float) -> void:
	var base := Vector2(176, 40)
	for i in 10:
		var p := base + _rack(i) * Vector2(1.6, 1.25)
		draw_circle(p, 4.0, Kit.INK)
		draw_arc(p, 4.0, 0.0, TAU, 10, Kit.RUST_DARK, 1.0)
	var last := base + _rack(9) * Vector2(1.6, 1.25)
	var slide := smoothstep(0.1, 0.5, t)
	var plate := Rect2(last + Vector2(-8, -8) + Vector2(40, 0) * (1.0 - slide), Vector2(16, 16))
	draw_rect(plate, Kit.STEEL)
	draw_rect(plate, Kit.INK, false, 1.0)
	for k in 4:
		var pop := smoothstep(0.5 + k * 0.08, 0.58 + k * 0.08, t)
		if pop > 0.0:
			Kit.rivet(self, plate.position + Vector2(3 + (k % 2) * 10, 3 + (k / 2) * 10))
	if t > 0.5 and t < 0.85:
		Kit.sparks(self, plate.get_center(), smoothstep(0.5, 0.85, t), 5, 12.0)
	_title("SPARE!", "PATCHED UP", smoothstep(0.66, 0.8, t), smoothstep(0.8, 0.95, t), Kit.OXIDE)

## Three tin cans on a fence rail; the ball comes through and they clatter off.
func _tin_cans(t: float) -> void:
	Kit.rect(self, 160, 50, 76, 3, Kit.RUST_DARK)
	for x in [170, 226]:
		Kit.rect(self, x, 50, 3, 14, Kit.RUST_DARK)
	var knock := smoothstep(0.45, 0.8, t)
	for i in 3:
		var p := Vector2(180 + i * 16, 42) + Vector2(10 + i * 6, -14 + i * 4) * knock + Vector2(0, 30.0 * knock * knock)
		draw_set_transform(p, knock * (2.0 + i), Vector2.ONE)
		draw_rect(Rect2(-4, -6, 8, 12), Kit.STEEL)
		draw_rect(Rect2(-4, -2, 8, 4), Kit.RUST)
		draw_rect(Rect2(-4, -6, 8, 12), Kit.INK, false, 1.0)
		draw_set_transform(Vector2.ZERO)
	if t < 0.6:
		Kit.ball(self, Vector2(lerpf(100.0, 230.0, t / 0.6), 40), Vector2(18, 0))
	_title("SPARE!", "CANS DOWN", smoothstep(0.5, 0.66, t), smoothstep(0.66, 0.85, t), Kit.OXIDE)

## Spare parts (a gear, a bolt, a spring, a nut) fly in from the edges and settle in a
## neat row under the word.
func _spare_parts(t: float) -> void:
	var settle := smoothstep(0.1, 0.6, t)
	var homes := [Vector2(170, 52), Vector2(188, 52), Vector2(206, 52), Vector2(224, 52)]
	var starts := [Vector2(150, -10), Vector2(260, 20), Vector2(240, 100), Vector2(120, 100)]
	for k in 4:
		var p: Vector2 = (starts[k] as Vector2).lerp(homes[k], settle)
		var turn := (1.0 - settle) * 6.0
		match k:
			0: Kit.gear(self, p, 6.0, 7, turn)
			1:
				draw_set_transform(p, turn, Vector2.ONE)
				draw_rect(Rect2(-2, -6, 4, 12), Kit.STEEL)
				draw_rect(Rect2(-4, -7, 8, 3), Kit.STEEL_DARK)
				draw_set_transform(Vector2.ZERO)
			2:
				for j in 4:
					draw_line(p + Vector2(-4, -6 + j * 3), p + Vector2(4, -4 + j * 3), Kit.OXIDE, 1.0)
			3:
				draw_set_transform(p, turn, Vector2.ONE)
				var hexagon := PackedVector2Array()
				for j in 6: hexagon.append(Vector2.from_angle(j * TAU / 6.0) * 5.0)
				draw_colored_polygon(hexagon, Kit.STEEL)
				draw_circle(Vector2.ZERO, 2.0, Kit.INK)
				draw_set_transform(Vector2.ZERO)
	_title("SPARE!", "SPARE PARTS", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.9, t), Kit.OXIDE)

# --- Rival endings -----------------------------------------------------------------

## Miser Moll: her till springs open and the coins she kept arc out across the yard.
func _till(t: float) -> void:
	_portrait()
	_name()
	var drawer := smoothstep(0.15, 0.3, t)
	var till := Rect2(206, 58, 32, 20)
	draw_rect(till, Kit.RUST_DARK)
	draw_rect(till, Kit.INK, false, 1.0)
	Kit.word(self, "TILL", Rect2(till.position + Vector2(0, 2), Vector2(32, 8)), 8, Kit.HAZARD, 1.0)
	draw_rect(Rect2(till.position + Vector2(3 - drawer * 10, 12), Vector2(26, 6)), Kit.STEEL)
	var fly := smoothstep(0.25, 0.75, t)
	for i in 9:
		var to := Vector2(96 + i * 11, 80 - (i % 3))
		var p := Vector2(204, 70).lerp(to, fly) + Vector2(0, -sin(fly * PI) * (30 + (i % 4) * 6))
		Kit.coin(self, p, cos(_clock * 9.0 + i) if not _steady() else 1.0)
	_defeated(smoothstep(0.55, 0.7, t), "TILL'S OPEN", smoothstep(0.7, 0.9, t), 112.0)

## Miser Moll: her IOU flutters down onto the counter and gets stamped PAID.
func _iou(t: float) -> void:
	_portrait()
	_name()
	var down := smoothstep(0.1, 0.5, t)
	var sway := 0.0 if _steady() else sin(_clock * 6.0) * 6.0 * (1.0 - down)
	var slip := Rect2(Vector2(202 + sway, lerpf(-20.0, 56.0, down)), Vector2(40, 24))
	draw_set_transform(slip.get_center(), sway * 0.03, Vector2.ONE)
	draw_rect(Rect2(-16, -12, 32, 24), Kit.CREAM)
	draw_rect(Rect2(-16, -12, 32, 24), Kit.INK, false, 1.0)
	Kit.word(self, "I.O.U.", Rect2(-16, -10, 32, 9), 8, Kit.INK, 1.0)
	var stamp := smoothstep(0.55, 0.62, t)
	if stamp > 0.0:
		draw_rect(Rect2(-14, 0, 28, 10), Color(Kit.RUST, stamp), false, 1.0)
		Kit.word(self, "PAID", Rect2(-14, 1, 28, 8), 8, Kit.RUST, stamp)
	draw_set_transform(Vector2.ZERO)
	_defeated(smoothstep(0.6, 0.72, t), "PAID IN FULL", smoothstep(0.72, 0.9, t), 112.0)

## Grimewell: a rag wipes across his grimy portrait and leaves it shining.
func _scrubbed(t: float) -> void:
	_portrait()
	var wipe := smoothstep(0.15, 0.6, t)
	var frame := Rect2(21, 17, 54, 54)
	var dirty := Rect2(frame.position.x + frame.size.x * wipe, frame.position.y, frame.size.x * (1.0 - wipe), frame.size.y)
	if dirty.size.x > 0.0:
		draw_rect(dirty, Color(Kit.GRIME, 0.75))
		for i in 12:
			var p := Vector2(frame.position.x + fposmod(i * 23.0, frame.size.x), frame.position.y + fposmod(i * 17.0, frame.size.y))
			if dirty.has_point(p): draw_rect(Rect2(p, Vector2(2, 2)), Color("2d2a18"))
	if wipe > 0.0 and wipe < 1.0: # the rag
		var x := frame.position.x + frame.size.x * wipe
		draw_rect(Rect2(x - 4, frame.position.y - 3, 8, frame.size.y + 6), Kit.CREAM)
		draw_rect(Rect2(x - 4, frame.position.y - 3, 8, frame.size.y + 6), Kit.STEEL_DARK, false, 1.0)
	if wipe >= 1.0: # the shine
		var on := smoothstep(0.6, 0.75, t)
		Kit.spark(self, frame.position + Vector2(44, 10), Vector2(0, -4), Kit.CREAM)
		Kit.glow(self, frame.position + Vector2(44, 10), 6.0 * on, Kit.CREAM, 1.5)
	_name(Kit.OXIDE)
	_defeated(smoothstep(0.55, 0.7, t), "SCRUBBED CLEAN", smoothstep(0.7, 0.9, t))

## Grimewell: one of his dull pins, buffed until it shines; a glint runs up it.
func _polish(t: float) -> void:
	_portrait(Vector2.ZERO, 0.0, Color(0.85, 0.85, 0.85))
	_name(Kit.OXIDE)
	var p := Vector2(222, 74)
	var shine := smoothstep(0.2, 0.6, t)
	Kit.pin(self, p, 0.0, Kit.GRIME.lerp(Color("dfe6e8"), shine))
	var rub := 0.0 if _steady() else sin(_clock * 18.0) * 7.0
	if shine < 1.0:
		draw_rect(Rect2(p + Vector2(-8 + rub, -10), Vector2(16, 6)), Kit.CREAM)
	else:
		var glint := smoothstep(0.6, 0.8, t)
		Kit.spark(self, p + Vector2(3, -16 + 12 * (1.0 - glint)), Vector2(0, -3), Kit.CREAM)
		Kit.glow(self, p + Vector2(0, -8), 10.0 * glint, Kit.CREAM, 1.2)
	_defeated(smoothstep(0.55, 0.7, t), "SHINE'S BACK", smoothstep(0.7, 0.9, t), 112.0)

## Scrapjack: the press stamps SCRAPPED across his portrait.
func _scrapped(t: float) -> void:
	var press := smoothstep(0.15, 0.3, t)
	var shake := _shake(smoothstep(0.3, 0.45, t))
	_portrait(shake, 0.0, Color.WHITE.lerp(Color(0.7, 0.7, 0.7), press))
	var plate_y := lerpf(-20.0, 30.0, press) - smoothstep(0.4, 0.6, t) * 46.0
	Kit.rect(self, 14, plate_y, 68, 10, Kit.STEEL)
	Kit.hazard_frame(self, Rect2(14, plate_y, 68, 10), 2.0)
	if press >= 1.0:
		draw_set_transform(Vector2(48, 44), -0.25, Vector2.ONE)
		draw_rect(Rect2(-30, -7, 60, 14), Color(Kit.RUST, 0.9), false, 2.0)
		Kit.word(self, "SCRAPPED", Rect2(-30, -6, 60, 12), 11, Kit.RUST, 1.0)
		draw_set_transform(Vector2.ZERO)
	_name()
	_defeated(smoothstep(0.5, 0.65, t), "STRIPPED BARE", smoothstep(0.65, 0.85, t))

## Scrapjack: the rust flakes off his frame and drifts down, leaving bright steel.
func _rust(t: float) -> void:
	var clean := smoothstep(0.2, 0.6, t)
	_portrait(Vector2.ZERO, 0.0, Color.WHITE, Kit.RUST.lerp(Kit.STEEL, clean))
	for i in 14:
		var start := Vector2(18 + (i * 13) % 60, 14 + (i * 7) % 8 + (54 if i % 2 else 0))
		var fall := smoothstep(0.2 + (i % 5) * 0.06, 0.8, t)
		var drift := 0.0 if _steady() else sin(_clock * 4.0 + i) * 3.0
		var p := start + Vector2(drift, fall * 40.0)
		if fall < 1.0: draw_rect(Rect2(p, Vector2(2, 1)), Color(Kit.RUST, 1.0 - fall))
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "RUST OFF", smoothstep(0.7, 0.9, t))

## The champion: a crown welded together from scrap above his portrait, then gilded.
func _crowned(t: float) -> void:
	_portrait()
	var crown := Vector2(48, 24)
	var built := smoothstep(0.15, 0.55, t)
	var gild := smoothstep(0.55, 0.7, t)
	var points := [Vector2(-14, 4), Vector2(-14, -4), Vector2(-7, 0), Vector2(0, -7), Vector2(7, 0), Vector2(14, -4), Vector2(14, 4)]
	var shown := int(ceilf(built * (points.size() - 1)))
	var color := Kit.STEEL.lerp(Kit.GOLD, gild)
	for i in shown:
		draw_line(crown + (points[i] as Vector2), crown + (points[i + 1] as Vector2), color, 2.0)
	if shown > 0 and built < 1.0:
		Kit.sparks(self, crown + (points[shown] as Vector2), fposmod(_clock * 5.0, 1.0) if not _steady() else 0.5, 5, 10.0)
	if gild > 0.0:
		draw_line(crown + Vector2(-14, 4), crown + Vector2(14, 4), color, 2.0)
	_name(Kit.HAZARD)
	_defeated(smoothstep(0.55, 0.7, t), "CROWNED IN SCRAP", smoothstep(0.7, 0.9, t))
	_crown_flourish(t)

## The champion: the League's trophy rises out of the scrap heap and catches the lamp.
func _trophy(t: float) -> void:
	_portrait(Vector2.ZERO, 0.0, Color(0.85, 0.85, 0.85))
	var heap := Vector2(224, 81)
	var rise := smoothstep(0.15, 0.6, t)
	var cup := heap + Vector2(0, 14 - rise * 34)
	draw_rect(Rect2(cup + Vector2(-3, 0), Vector2(6, 8)), Kit.GOLD)
	draw_rect(Rect2(cup + Vector2(-8, 8), Vector2(16, 3)), Kit.GOLD)
	draw_colored_polygon(PackedVector2Array([cup + Vector2(-10, -14), cup + Vector2(10, -14), cup + Vector2(6, 0), cup + Vector2(-6, 0)]), Kit.GOLD)
	draw_arc(cup + Vector2(-10, -9), 4.0, PI * 0.5, PI * 1.5, 8, Kit.GOLD, 2.0)
	draw_arc(cup + Vector2(10, -9), 4.0, -PI * 0.5, PI * 0.5, 8, Kit.GOLD, 2.0)
	Kit.rect(self, cup.x - 6, cup.y - 12, 2, 8, Kit.CREAM)
	# The heap in front: the cup rises out of it.
	draw_colored_polygon(PackedVector2Array([heap + Vector2(-20, 3), heap + Vector2(-20, 0), heap + Vector2(-8, -8), heap + Vector2(8, -6), heap + Vector2(20, 0), heap + Vector2(20, 3)]), Kit.RUST_DARK)
	Kit.rect(self, heap.x - 20, heap.y + 2, 40, 4, Color("1d1713"))
	var glint := smoothstep(0.6, 0.75, t)
	Kit.glow(self, cup + Vector2(0, -8), 18.0 * glint, Kit.GOLD, 1.0)
	_name(Kit.HAZARD)
	_defeated(smoothstep(0.55, 0.7, t), "TITLE CLAIMED", smoothstep(0.7, 0.9, t), 112.0)
	_crown_flourish(t)
