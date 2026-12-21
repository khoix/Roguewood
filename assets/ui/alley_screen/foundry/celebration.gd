extends Control
## W20-11 (Claude, 2026-12-21): the Foundry League's twenty alley-screen storyboards on
## the UI-A9-H contract (play, skip, duration, finished; 252 x 90; reduced motion holds
## the final tableau; reduced flash keeps every light steady, with no shake or flash).
## Five strikes and five spares from the foundry floor, and two endings for each of the
## four rivals and the champion, each turning that rival's rule on them: Gauge's needle
## runs off the dial, then never moves at all; Iron Mae is outweighed, and her own heavy
## pin is too heavy to hold; Glassjaw's glass pin shatters, then cools into plain Wood;
## Foreman Kole's blast door shuts him out, and he fails his own inspection; the champion's
## iron crown melts, and the player is cast as champion. Names come from `context`.
signal finished
const Kit = preload("res://assets/ui/alley_screen/foundry/foundry_kit.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
@export var variant := "strike.drop_forge"
## Each storyboard and the method that draws it; foundry_celebration_journey checks every
## listed scene names one of these, so a misspelt variant cannot pass unseen.
const VARIANTS := {
	"strike.drop_forge": "_drop_forge",
	"strike.white_hot": "_white_hot",
	"strike.rolling_mill": "_rolling_mill",
	"strike.steam_whistle": "_steam_whistle",
	"strike.blast": "_blast",
	"spare.sparks": "_sparks",
	"spare.quench": "_quench",
	"spare.anvil": "_anvil",
	"spare.time_clock": "_time_clock",
	"spare.fuse": "_fuse",
	"boss.gauge_redline": "_gauge_redline",
	"boss.gauge_needle": "_gauge_needle",
	"boss.iron_mae_scale": "_iron_mae_scale",
	"boss.iron_mae_drop": "_iron_mae_drop",
	"boss.glassjaw_shatter": "_glassjaw_shatter",
	"boss.glassjaw_wood": "_glassjaw_wood",
	"boss.foreman_kole_door": "_kole_door",
	"boss.foreman_kole_inspection": "_kole_inspection",
	"boss.iron_mae_champion_crown": "_champion_crown",
	"boss.iron_mae_champion_cast": "_champion_cast",
}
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
	clip_contents = true # nothing is drawn outside the 252 x 90 card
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
	Kit.stage(self, 0.0 if reduced else elapsed, not variant.begins_with("boss."))
	if VARIANTS.has(variant): call(VARIANTS[variant], t) # an unknown variant draws only the floor
	Kit.frame(self)

# --- Shared pieces -----------------------------------------------------------------

func _steady() -> bool:
	return bool(context.get("reduced_flash", false)) or bool(context.get("reduced_motion", false))

## A jolt that dies away over `on` 0..1 (zero under reduced motion or flash).
func _shake(on: float) -> Vector2:
	if _steady() or on <= 0.0 or on >= 1.0: return Vector2.ZERO
	return Vector2(sin(_clock * 90.0), cos(_clock * 77.0)).round() * 2.0 * (1.0 - on)

## A gentle wave for things that drift (zero under reduced motion or flash).
func _drift(speed: float, phase: float, amount: float) -> float:
	return 0.0 if _steady() else sin(_clock * speed + phase) * amount

## A steady 0..1 cycle for things that keep moving (a fixed 0.5 under reduced motion or flash).
func _cycle(speed: float, phase: float = 0.0) -> float:
	return 0.5 if _steady() else fposmod(_clock * speed + phase, 1.0)

func _rack(i: int) -> Vector2: # pin i (0..9) of a small rack, head pin left
	var row := 0
	while (row + 1) * (row + 2) / 2 <= i: row += 1
	var k := i - row * (row + 1) / 2
	return Vector2(row * 10, (k - row * 0.5) * 11)

## The ball rolls in from the left to `home`, then the rack scatters by `scatter`,
## tipping over where it stood (within the card: home.x + 43 at most).
func _strike_rack(t: float, home: Vector2, hit: float = 0.3, body: Color = Kit.PIN, heat: float = 0.0) -> float:
	var scatter := smoothstep(hit, 0.5, t)
	for i in 10:
		var p := home + _rack(i) + Vector2(4 + (i % 4) * 3, -6 + (i % 3) * 6) * scatter
		Kit.pin(self, p, scatter * (i - 4.5) * 0.5, body, 1.0 - scatter * 0.15)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y), Vector2(22, 0), 1.0, heat)
	return scatter

## Two pins left; the second ball takes them (the spare's tableau).
func _spare_rack(t: float, home: Vector2, body: Color = Kit.PIN) -> float:
	var hit := 0.35
	var down := smoothstep(hit, 0.5, t)
	for k in 2:
		Kit.pin(self, home + Vector2(k * 12, k * 6) + Vector2(10, -12) * down, down * (1.2 + k * 0.4), body, 1.0 - down * 0.15)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y + 4), Vector2(20, 0))
	return down

func _title(big: String, tag: String, lit: float, tag_lit: float, color: Color = Kit.MOLTEN) -> void:
	Kit.word(self, big, Rect2(14, 24, 130, 30), 30, color, lit)
	Kit.word(self, tag, Rect2(16, 56, 126, 12), 10, Kit.STEEL_LIGHT, tag_lit)

func _name(color: Color = Kit.MOLTEN) -> void:
	var parts := String(context.get("rival_name", "")).to_upper().split(",", false, 1)
	if parts.is_empty(): parts = PackedStringArray(["RIVAL"])
	if parts.size() == 2:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 12), 11, color, 1.0)
		Kit.word(self, parts[1].strip_edges(), Rect2(92, 27, 144, 9), 8, Kit.STEEL_LIGHT, 1.0)
	else:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 14), 13, color, 1.0)

func _big() -> Rect2:
	return Rect2(92, 40, 144, 22) if String(context.get("rival_name", "")).contains(",") else Rect2(92, 33, 144, 22)

func _defeated(lit: float, tag: String, tag_lit: float, width: float = 144.0) -> void:
	var big := _big()
	big.size.x = width
	Kit.word(self, "DEFEATED!", big, 22, Kit.MOLTEN, lit)
	Kit.word(self, tag, Rect2(92, 64, width, 11), 10, Kit.STEEL_LIGHT, tag_lit)

const PORTRAIT := Rect2(18, 14, 60, 60)

## The rival's portrait in a bolted steel frame, moved, turned or tinted for the gag.
func _portrait(offset: Vector2 = Vector2.ZERO, angle: float = 0.0, tint: Color = Color.WHITE) -> void:
	var r := PORTRAIT
	draw_rect(r, Kit.STEEL_DARK)
	draw_rect(r.grow(-1), Kit.STEEL, false, 1.0)
	draw_rect(r.grow(-3), Kit.INK, false, 1.0)
	for p: Vector2 in [r.position + Vector2(2, 2), Vector2(r.end.x - 3, r.position.y + 2), r.end - Vector2(3, 3), Vector2(r.position.x + 2, r.end.y - 3)]:
		Kit.rect(self, p.x, p.y, 1, 1, Kit.STEEL_LIGHT)
	if texture == null:
		Kit.word(self, "?", Rect2(r.position + Vector2(0, 18), Vector2(60, 24)), 22, Kit.STEEL, 1.0)
		return
	draw_set_transform(r.get_center() + offset, angle, Vector2.ONE)
	draw_texture_rect(texture, Rect2(-26, -26, 52, 52), false, tint)
	draw_set_transform(Vector2.ZERO)

## The champion's molten border: a gold line, and embers rising over the card.
func _molten_flourish(t: float) -> void:
	var on := smoothstep(0.55, 0.8, t)
	if on <= 0.0: return
	draw_rect(Rect2(10, 10, 232, 70), Color(Kit.MOLTEN, on), false, 1.0)
	for i in 7:
		var p := Vector2(96 + i * 21, 76 - fposmod(i * 9.0 + _clock * 14.0, 62.0))
		Kit.rect(self, p.x, p.y, 2, 2, Color(Kit.MOLTEN if i % 2 else Kit.EMBER, 0.9 * on))

# --- Strikes -----------------------------------------------------------------------

## The ball strikes as the drop hammer's ram slams down on the rack between its rails,
## throwing sparks; then the ram lifts again.
func _drop_forge(t: float) -> void:
	var home := Vector2(176, 60)
	var drop := smoothstep(0.26, 0.31, t)
	var jolt := _shake(smoothstep(0.31, 0.6, t))
	var ram_y := lerpf(13.0, 33.0, drop) - 9.0 * smoothstep(0.62, 1.0, t)
	for x in [home.x - 13.0, home.x + 49.0]:
		Kit.rect(self, x, 12, 3, 50, Kit.STEEL_DARK)
		Kit.rect(self, x, 12, 1, 50, Kit.STEEL)
	_strike_rack(t, home)
	Kit.plate(self, Rect2(home.x - 10 + jolt.x, ram_y + jolt.y, 59, 12), 4.0)
	Kit.sparks(self, home + Vector2(18, -8), smoothstep(0.31, 0.62, t), 12, 30.0)
	_title("STRIKE!", "DROP FORGED", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## The ball comes in white hot; the pins it scatters glow orange, then cool and smoke.
func _white_hot(t: float) -> void:
	var home := Vector2(182, 58)
	var heat := smoothstep(0.3, 0.42, t) * (1.0 - 0.55 * smoothstep(0.55, 1.0, t))
	if heat > 0.0: Kit.glow(self, home + Vector2(20, -6), 34.0, Kit.EMBER, heat)
	_strike_rack(t, home, 0.3, Kit.PIN.lerp(Kit.MOLTEN, heat), 1.0)
	var smoke := smoothstep(0.5, 1.0, t)
	for k in 3:
		Kit.steam(self, home + Vector2(8 + k * 14, -20 + (k % 2) * 4), smoke * 0.7, smoke, 0.6, 4)
	_title("STRIKE!", "WHITE HOT", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t), Kit.WHITE_HOT)

## The rack falls, then a mill roller rolls across it and leaves every pin rolled flat.
func _rolling_mill(t: float) -> void:
	var home := Vector2(160, 58)
	var scatter := smoothstep(0.3, 0.5, t)
	var roll := smoothstep(0.45, 0.85, t)
	var x := lerpf(140.0, 234.0, roll)
	for i in 10:
		var p := home + _rack(i) + Vector2(4 + (i % 4) * 3, -6 + (i % 3) * 6) * scatter
		var flat := 1.0 if roll > 0.0 and p.x < x - 9.0 else 0.0
		Kit.pin(self, p, scatter * (i - 4.5) * 0.5, Kit.PIN, 1.0 - scatter * 0.15, flat)
	if t < 0.35: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / 0.3, 1.0)), home.y), Vector2(22, 0))
	if roll > 0.0:
		Kit.rect(self, x - 1, 12, 2, 22, Kit.IRON) # its yoke, hung from the girder
		Kit.rect(self, x - 8, 30, 16, 4, Kit.STEEL_DARK)
		Kit.rect(self, x - 7, 34, 14, 44, Kit.STEEL_DARK)
		Kit.rect(self, x - 3, 34, 3, 44, Kit.STEEL)
		for k in 3: # the drum turning
			var y := 36.0 + fposmod(k * 14.0 + roll * 60.0, 40.0)
			Kit.rect(self, x - 7, y, 14, 1, Kit.IRON)
		Kit.rect(self, x - 8, 78, 16, 2, Kit.IRON)
	_title("STRIKE!", "ROLLED FLAT", smoothstep(0.58, 0.72, t), smoothstep(0.72, 0.9, t))

## The rack falls and the works' steam whistle blows, a plume rising from it.
func _steam_whistle(t: float) -> void:
	var home := Vector2(162, 58)
	_strike_rack(t, home)
	var blow := smoothstep(0.42, 0.55, t)
	Kit.rect(self, 226, 22, 4, 40, Kit.STEEL_DARK) # the pipe and its flange
	Kit.rect(self, 226, 22, 1, 40, Kit.STEEL)
	Kit.rect(self, 222, 60, 12, 3, Kit.IRON)
	Kit.rect(self, 223, 14, 10, 9, Kit.BRASS) # the whistle's bell
	Kit.rect(self, 223, 14, 2, 9, Kit.MOLTEN)
	Kit.rect(self, 225, 11, 6, 3, Kit.BRASS.darkened(0.25))
	Kit.rect(self, 222, 22, 12, 2, Kit.BRASS.darkened(0.35))
	var lever := Vector2(234, 24)
	draw_line(lever, lever + Vector2(8, -3 + 7 * blow), Kit.IRON, 2.0) # pulled down
	if blow > 0.0:
		for j in 3:
			Kit.steam(self, Vector2(220 - j * 5, 17 + j * 3), blow * (1.5 - j * 0.3), _cycle(1.6, j * 0.33), -2.2, 6)
		for k in 3:
			var r := 12.0 + k * 6.0 + _cycle(3.0) * 6.0
			draw_arc(Vector2(228, 18), r, PI * 0.55, PI * 1.25, 10, Color(Kit.STEAM, 0.5 * blow * (1.0 - k * 0.25)), 1.0)
	_title("STRIKE!", "FULL STEAM", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## A powder keg sits behind the rack; the ball sets it off and the pins are blown clear,
## leaving a scorch and a hanging cloud of smoke.
func _blast(t: float) -> void:
	var home := Vector2(166, 58)
	var keg := Vector2(222, 64)
	var boom := smoothstep(0.32, 0.5, t)
	if boom > 0.0: # the scorch on the floor plates
		draw_set_transform(keg + Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 16.0 * boom, Color(Kit.INK, 0.55))
		draw_set_transform(Vector2.ZERO)
	if boom <= 0.0:
		Kit.rect(self, keg.x - 6, keg.y - 12, 12, 13, Color("7a4a26"))
		Kit.rect(self, keg.x - 6, keg.y - 10, 12, 1, Kit.IRON)
		Kit.rect(self, keg.x - 6, keg.y - 3, 12, 1, Kit.IRON)
		draw_line(keg + Vector2(2, -12), keg + Vector2(5, -16), Kit.IRON, 1.0)
		Kit.rect(self, keg.x + 5, keg.y - 17, 1, 1, Kit.SPARK)
	var scatter := smoothstep(0.32, 0.5, t)
	for i in 10:
		var p := home + _rack(i) + Vector2(4 + (i % 4) * 4, -12 + (i % 3) * 8) * scatter
		Kit.pin(self, p, scatter * (i - 4.5) * 0.7, Kit.PIN, 1.0 - scatter * 0.2)
	if t < 0.37: Kit.ball(self, Vector2(lerpf(-10.0, home.x + 10.0, minf(t / 0.32, 1.0)), home.y), Vector2(22, 0))
	if boom > 0.0:
		for k in 6: # the keg's staves flying
			var d := Vector2.from_angle(-PI * (0.15 + 0.14 * k))
			var p := keg + Vector2(0, -6) + d * (8.0 + 26.0 * boom) + Vector2(0, 20.0 * boom * boom)
			if boom < 1.0: Kit.rect(self, p.x, p.y, 3, 2, Color("7a4a26"))
		var ring := 6.0 + 22.0 * boom
		if boom < 1.0: draw_arc(keg + Vector2(0, -6), ring, 0.0, TAU, 28, Color(Kit.STEAM, 0.6 * (1.0 - boom)), 2.0)
		for k in 5: # the smoke left hanging
			var q := keg + Vector2(-14 + k * 7, -22 - (k % 2) * 5 + _drift(2.0, k, 1.5))
			draw_circle(q, 4.0 + (k % 3) * 1.5, Color(Color("6f6a66"), 0.55 * boom))
		Kit.sparks(self, keg + Vector2(0, -8), boom, 12, 30.0)
	if not _steady(): # the flash, never under reduced flash
		var flash := 1.0 - smoothstep(0.32, 0.42, t)
		if t >= 0.32 and flash > 0.0: draw_rect(Rect2(3, 3, 246, 84), Color(Kit.WHITE_HOT, 0.5 * flash))
	_title("STRIKE!", "BLASTED CLEAR", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

# --- Spares ------------------------------------------------------------------------

## The ball grinds in along the steel floor throwing a tail of sparks, and leaves a hot
## streak behind it.
func _sparks(t: float) -> void:
	var home := Vector2(196, 58)
	var x := lerpf(-10.0, home.x, minf(t / 0.35, 1.0))
	for s in range(150, int(x) - 8, 5): # the hot streak it leaves
		Kit.rect(self, s, 70, 3, 1, Color(Kit.EMBER, 0.55))
	if t < 0.4:
		for i in 8:
			var a := -PI * (0.62 + 0.3 * fposmod(i * 0.618 + _clock * 3.0, 1.0))
			var d := Vector2.from_angle(a)
			Kit.spark(self, Vector2(x - 5, 68) + d * (4.0 + fposmod(i * 3.7 + _clock * 40.0, 9.0)), d * 3.0)
	_spare_rack(t, home)
	Kit.sparks(self, home + Vector2(8, -4), smoothstep(0.35, 0.75, t), 12, 28.0)
	if t > 0.35: Kit.glow(self, Vector2(minf(x, home.x) - 4, 70), 8.0, Kit.EMBER, 1.0)
	_title("SPARE!", "SPARKS FLY", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.HAZARD)

## The last pins come in red hot; the ball knocks them into a water trough, where they
## hiss out in steam.
func _quench(t: float) -> void:
	var home := Vector2(184, 50)
	var trough := Rect2(170, 66, 60, 14)
	var down := smoothstep(0.35, 0.55, t)
	var sink := smoothstep(0.5, 0.72, t)
	var hot := 1.0 - smoothstep(0.5, 0.7, t)
	draw_rect(trough, Kit.IRON)
	Kit.rect(self, trough.position.x + 2, 69, trough.size.x - 4, 9, Kit.WATER.darkened(0.35))
	for k in 2:
		var p := home + Vector2(k * 14, k * 4) + Vector2(6 + k * 4, 14) * down + Vector2(0, 7) * sink
		if hot > 0.0: Kit.glow(self, p + Vector2(0, -8), 12.0, Kit.EMBER, hot)
		Kit.pin(self, p, down * (1.4 + k * 0.3), Kit.PIN.lerp(Kit.MOLTEN, hot))
	if t < 0.4: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / 0.35, 1.0)), home.y + 4), Vector2(20, 0))
	Kit.rect(self, trough.position.x + 2, 71, trough.size.x - 4, 7, Color(Kit.WATER, 0.8)) # the water, over the sunk pins
	Kit.rect(self, trough.position.x + 2, 70, trough.size.x - 4, 1, Color(Kit.STEEL_LIGHT, 0.6))
	Kit.rect(self, trough.position.x, trough.end.y - 2, trough.size.x, 2, Kit.STEEL_DARK)
	for k in 3:
		Kit.steam(self, Vector2(186 + k * 15, 67), sink * (1.0 - k * 0.2), _cycle(1.2, k * 0.33), 0.4, 4)
	_title("SPARE!", "QUENCHED", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Color("9fd0ff"))

## A sledgehammer rings twice on the anvil, the second blow as the ball takes the last
## pins; then it is laid down on the anvil's face.
func _anvil(t: float) -> void:
	var home := Vector2(204, 56)
	Kit.anvil(self, Vector2(160, 66))
	var swing := 0.0
	for b in [0.2, 0.35]:
		swing = maxf(swing, 1.0 - absf(t - b) / 0.07)
	var angle := lerpf(-0.3, -1.2, clampf(swing, 0.0, 1.0))
	if t > 0.45: angle = lerpf(-0.3, -1.25, smoothstep(0.5, 0.65, t))
	Kit.hammer(self, Vector2(184, 70), angle)
	for b in [0.2, 0.35]:
		Kit.sparks(self, Vector2(160, 64), smoothstep(b, b + 0.22, t), 10, 18.0)
	_spare_rack(t, home)
	_title("SPARE!", "HAMMERED HOME", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.HAZARD)

## A punch card drops into the time clock, ka-chunk, stamped; the last pins clock out too.
func _time_clock(t: float) -> void:
	var home := Vector2(200, 58)
	var at := Vector2(150, 16)
	var punch := smoothstep(0.08, 0.28, t)
	var chunk := _shake(smoothstep(0.28, 0.45, t))
	var lift := smoothstep(0.3, 0.42, t)
	var card_y := lerpf(-4.0, 24.0, punch) - 10.0 * lift
	draw_rect(Rect2(at.x + 9, card_y, 9, 16), Color("e9dfc3")) # the card, behind the slot
	for k in 3:
		Kit.rect(self, at.x + 10, card_y + 3 + k * 3, 7, 1, Color(Kit.INK, 0.35))
	if t >= 0.28: draw_rect(Rect2(at.x + 10, card_y + 1, 5, 2), Kit.RED)
	var box := Rect2(at + chunk + Vector2(0, 20), Vector2(27, 30))
	draw_rect(box, Kit.STEEL_DARK)
	draw_rect(box, Kit.STEEL, false, 1.0)
	Kit.rect(self, box.position.x + 7, box.position.y + 3, 13, 2, Kit.INK) # the slot
	var face := box.position + Vector2(13.5, 17)
	draw_circle(face, 7.0, Color("efe6cf"))
	draw_arc(face, 7.0, 0.0, TAU, 16, Kit.INK, 1.0)
	draw_line(face, face + Vector2.from_angle(-PI * 0.5) * 5.5, Kit.INK, 1.0) # five o'clock
	draw_line(face, face + Vector2.from_angle(-PI * 0.5 + TAU * 5.0 / 12.0) * 3.5, Kit.INK, 1.0)
	_spare_rack(t, home)
	_title("SPARE!", "CLOCKED OUT", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.HAZARD)

## A fuse burns along the floor to the last pins and pops as the ball arrives.
func _fuse(t: float) -> void:
	var home := Vector2(198, 56)
	var burn := smoothstep(0.02, 0.35, t)
	var head := lerpf(150.0, 200.0, burn)
	for x in range(150, 200, 2):
		var y := 76.0 - (x - 150) * 0.16 + sin(x * 0.35) * 1.5
		Kit.rect(self, x, y, 2, 1, Color("7d746b") if x < head else Color("2a211a"))
	if burn < 1.0:
		var hy := 76.0 - (head - 150.0) * 0.16 + sin(head * 0.35) * 1.5
		Kit.glow(self, Vector2(head, hy), 7.0, Kit.MOLTEN, 1.0)
		for i in 5:
			var d := Vector2.from_angle(i * 1.3 + _cycle(4.0) * TAU)
			Kit.spark(self, Vector2(head, hy) + d * 3.0, d * 2.0)
	var pop := smoothstep(0.35, 0.6, t)
	if pop > 0.0:
		Kit.steam(self, home + Vector2(6, 6), pop * 0.8, pop, 0.0, 4)
		Kit.sparks(self, home + Vector2(4, 0), pop, 10, 22.0)
	_spare_rack(t, home)
	_title("SPARE!", "SHORT FUSE", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.HAZARD)

# --- Rivals ------------------------------------------------------------------------

## Gauge's gauge climbs past the red, the glass cracks and it vents steam.
func _gauge_redline(t: float) -> void:
	_portrait()
	var climb := smoothstep(0.1, 0.45, t)
	var crack := smoothstep(0.45, 0.55, t)
	var at := Vector2(66, 60)
	var needle := lerpf(0.3, 1.08, climb) + (_drift(45.0, 0.0, 0.04) if climb > 0.6 else 0.0)
	Kit.gauge(self, at, 11.0, needle, crack)
	if crack > 0.0:
		Kit.steam(self, at + Vector2(4, -10), crack, _cycle(1.4), 1.2, 5)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "OFF THE DIAL", smoothstep(0.72, 0.9, t))

## Gauge's own rule turned on him: his needle twitches, then falls back to nothing.
func _gauge_needle(t: float) -> void:
	_portrait()
	var at := Vector2(60, 58)
	var twitch := smoothstep(0.1, 0.25, t) * (1.0 - smoothstep(0.3, 0.5, t))
	Kit.gauge(self, at, 14.0, 0.28 * twitch + _drift(30.0, 0.0, 0.02 * twitch))
	var sputter := smoothstep(0.3, 0.55, t) * (1.0 - smoothstep(0.7, 1.0, t))
	Kit.rect(self, at.x - 1, at.y - 20, 3, 4, Kit.BRASS.darkened(0.3)) # a valve on top
	Kit.steam(self, at + Vector2(0, -22), sputter * 0.5, _cycle(1.0), 0.8, 3)
	Kit.word(self, "0", Rect2(at.x - 6, at.y + 2, 12, 9), 8, Kit.RED, smoothstep(0.5, 0.7, t))
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "DIDN'T MOVE THE NEEDLE", smoothstep(0.72, 0.9, t))

## A balance by Iron Mae: her heavy pin on one pan, then the ball drops on the other and
## outweighs it.
func _iron_mae_scale(t: float) -> void:
	_portrait()
	var pivot := Vector2(48, 50)
	var land := smoothstep(0.25, 0.4, t)
	var angle := lerpf(-0.28, 0.3, smoothstep(0.38, 0.55, t)) + _drift(9.0, 0.0, 0.05 * (1.0 - smoothstep(0.55, 0.9, t)) * land)
	Kit.rect(self, pivot.x - 1, pivot.y, 3, 24, Kit.BRASS.darkened(0.3))
	Kit.rect(self, pivot.x - 8, pivot.y + 22, 17, 3, Kit.BRASS.darkened(0.3))
	var left := pivot + Vector2(-20, 0).rotated(angle)
	var right := pivot + Vector2(20, 0).rotated(angle)
	draw_line(left, right, Kit.BRASS, 2.0)
	draw_circle(pivot, 2.0, Kit.BRASS)
	for end: Vector2 in [left, right]:
		draw_line(end, end + Vector2(0, 8), Color(Kit.BRASS, 0.8), 1.0)
		Kit.rect(self, end.x - 7, end.y + 8, 15, 2, Kit.BRASS)
	Kit.pin(self, left + Vector2(0, 7), 0.0, Kit.STEEL)
	var ball_y := lerpf(2.0, right.y + 1.0, smoothstep(0.25, 0.4, t)) if t < 0.4 else right.y + 1.0
	Kit.ball(self, Vector2(right.x, ball_y))
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "OUTWEIGHED", smoothstep(0.72, 0.9, t))

## Iron Mae's own heavy pin slips from above and lands with a thud that cracks the floor,
## then topples.
func _iron_mae_drop(t: float) -> void:
	var land := smoothstep(0.15, 0.35, t)
	var jolt := _shake(smoothstep(0.35, 0.6, t))
	_portrait(jolt)
	var at := Vector2(66, lerpf(-12.0, 76.0, land * land))
	var tip := smoothstep(0.45, 0.65, t)
	if land >= 1.0:
		for k in 4: # the cracks in the floor
			var d := Vector2.from_angle(PI + 0.25 + k * 0.85 * (1.0 if k % 2 else -0.4))
			draw_line(Vector2(66, 77), Vector2(66, 77) + Vector2(d.x * 12.0, absf(d.y) * 3.0) * smoothstep(0.35, 0.5, t), Kit.INK, 1.0)
		Kit.steam(self, Vector2(60, 74), (1.0 - smoothstep(0.5, 1.0, t)) * 0.9 + 0.1, smoothstep(0.35, 1.0, t), -1.0, 4)
	draw_set_transform(at + Vector2(6.0 * tip, 0), tip * 1.45, Vector2.ONE * 1.5)
	Kit.pin(self, Vector2.ZERO, 0.0, Kit.STEEL)
	draw_set_transform(Vector2.ZERO)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "TOO HEAVY TO HOLD", smoothstep(0.72, 0.9, t))

## Glassjaw's glowing glass pin cracks, then shatters into a glittering heap.
func _glassjaw_shatter(t: float) -> void:
	_portrait()
	var at := Vector2(64, 74)
	var crack := smoothstep(0.15, 0.4, t)
	var burst := smoothstep(0.42, 0.62, t)
	if burst < 1.0:
		Kit.glass_pin(self, at, 0.0, 1.0 - burst)
		for k in 4:
			var d := Vector2.from_angle(k * 1.6 + 0.5)
			var a := at + Vector2(0, -12)
			draw_line(a, a + d * 10.0 * crack, Color(Color.WHITE, 1.0 - burst), 1.0)
	if burst > 0.0:
		for k in 9: # the shards, flying then settling into a heap
			var d := Vector2.from_angle(-PI * (0.1 + 0.1 * k))
			var fly := at + Vector2(0, -12) + d * 20.0 * burst + Vector2(0, 30.0 * burst * burst)
			var rest := at + Vector2(-13 + k * 3, -1 - (k % 3) * 2)
			var p := fly.lerp(rest, smoothstep(0.62, 0.8, t))
			p.y = minf(p.y, at.y)
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(5, -1), p + Vector2(1, -5)]), Color(Kit.GLASS, 0.9))
			Kit.rect(self, p.x + 1, p.y - 2, 1, 1, Color.WHITE)
		if not _steady(): Kit.glow(self, at + Vector2(0, -12), 16.0, Kit.GLASS, 1.0 - burst)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "SHATTERED", smoothstep(0.72, 0.9, t))

## Glassjaw's rule turned on her: her glass pin cools into a plain Wood pin.
func _glassjaw_wood(t: float) -> void:
	_portrait()
	var wood := smoothstep(0.25, 0.6, t)
	Kit.glass_pin(self, Vector2(48, 76), wood, 1.0, 1.6)
	var puff := smoothstep(0.55, 0.9, t)
	if puff > 0.0 and puff < 1.0:
		Kit.steam(self, Vector2(48, 50), 0.6 * (1.0 - puff), puff, 0.0, 3)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "JUST WOOD NOW", smoothstep(0.72, 0.9, t))

## Foreman Kole's own blast door rises in front of him and his warning beacon turns.
func _kole_door(t: float) -> void:
	_portrait()
	var rise := smoothstep(0.15, 0.45, t)
	var top := lerpf(74.0, 50.0, rise)
	if top < 74.0:
		Kit.plate(self, Rect2(PORTRAIT.position.x + 3, top, PORTRAIT.size.x - 6, 74.0 - top), minf(6.0, 74.0 - top - 2.0), 0.0)
	var beacon := Vector2(70, 17) # on the frame's top corner
	var sweep := _cycle(1.5) * TAU
	if rise > 0.0:
		var d := Vector2.from_angle(sweep)
		draw_colored_polygon(PackedVector2Array([beacon, beacon + d.rotated(-0.3) * 24.0, beacon + d.rotated(0.3) * 24.0]), Color(Kit.EMBER, 0.35 * rise))
	Kit.rect(self, beacon.x - 5, beacon.y + 2, 10, 3, Kit.IRON)
	draw_circle(beacon, 4.0, Kit.EMBER)
	Kit.rect(self, beacon.x - 2, beacon.y - 2, 2, 2, Kit.MOLTEN)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "LOCKED OUT", smoothstep(0.72, 0.9, t))

## Foreman Kole fails his own inspection: his clipboard comes in and the stamp comes down.
func _kole_inspection(t: float) -> void:
	_portrait()
	var come := smoothstep(0.05, 0.3, t)
	var board := Rect2(Vector2(lerpf(-30.0, 50.0, come), 40), Vector2(26, 32))
	draw_rect(board, Color("8a6a44"))
	draw_rect(board.grow(-2), Color("efe9da"))
	Kit.rect(self, board.position.x + 8, board.position.y - 2, 10, 4, Kit.STEEL)
	for k in 4:
		Kit.rect(self, board.position.x + 5, board.position.y + 7 + k * 5, 16, 1, Color(Kit.INK, 0.35))
	var stamp := smoothstep(0.38, 0.45, t)
	if stamp > 0.0:
		var jolt := _shake(smoothstep(0.45, 0.6, t))
		draw_set_transform(board.get_center() + Vector2(0, 2) + jolt, -0.3, Vector2.ONE * lerpf(1.6, 1.0, stamp))
		draw_rect(Rect2(-15, -7, 30, 14), Color(Kit.RED, 0.95 * stamp), false, 1.0)
		Kit.word(self, "FAIL", Rect2(-14, -7, 28, 13), 11, Kit.RED, stamp)
		draw_set_transform(Vector2.ZERO)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "FAILED INSPECTION", smoothstep(0.72, 0.9, t))

## The champion's forged iron crown glows red, then melts down over her frame.
func _champion_crown(t: float) -> void:
	_portrait()
	var heat := smoothstep(0.15, 0.4, t)
	var melt := smoothstep(0.4, 0.75, t)
	var at := Vector2(48, 20)
	var metal := Kit.STEEL.lerp(Kit.EMBER, heat).lerp(Kit.MOLTEN, melt)
	if heat > 0.0 and not _steady(): Kit.glow(self, at, 18.0, Kit.EMBER, heat)
	for k in 5: # the crown's spikes, slumping
		var x := at.x - 14 + k * 7
		var h := (9.0 + (4.0 if k % 2 == 0 else 0.0)) * (1.0 - melt * 0.85)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4, at.y), Vector2(x + 4, at.y), Vector2(x, at.y - h)]), metal)
	Kit.rect(self, at.x - 18, at.y, 36, 4, metal)
	Kit.rect(self, at.x - 18, at.y, 36, 1, metal.lightened(0.3))
	for k in 3: # its rivets
		Kit.rect(self, at.x - 10 + k * 10, at.y + 2, 1, 1, Kit.INK)
	if melt > 0.0:
		for k in 6: # drips running down from it
			var x := at.x - 15 + k * 6
			Kit.rect(self, x, at.y + 4, 2, 2 + 22 * melt * (0.4 + 0.6 * fposmod(k * 0.37, 1.0)), Color(Kit.MOLTEN, 0.9))
		draw_rect(Rect2(at.x - 22 * melt, 74, 44 * melt, 3), Kit.MOLTEN) # the puddle below
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "THE IRON CROWN MELTS", smoothstep(0.72, 0.9, t))
	_molten_flourish(t)

## A ladle pours molten metal into a mould at the card's edge; the mould opens on a gold
## trophy: the player is cast as champion.
func _champion_cast(t: float) -> void:
	_portrait()
	var tilt := smoothstep(0.05, 0.2, t) * (1.0 - smoothstep(0.45, 0.6, t))
	var pour := smoothstep(0.15, 0.25, t) * (1.0 - smoothstep(0.42, 0.5, t))
	var open := smoothstep(0.55, 0.7, t)
	var ladle := Vector2(226, 12)
	Kit.rect(self, ladle.x - 1, 12, 2, 4, Kit.IRON)
	draw_set_transform(ladle + Vector2(0, 5), -0.9 * tilt, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(8, 13), Vector2(-8, 13)]), Kit.STEEL_DARK)
	draw_rect(Rect2(-10, 0, 20, 2), Kit.STEEL)
	draw_rect(Rect2(-8, 2, 16, 2), Kit.MOLTEN)
	draw_set_transform(Vector2.ZERO)
	if pour > 0.0:
		Kit.rect(self, ladle.x - 11, 17, 3, 45, Color(Kit.MOLTEN, pour))
		Kit.glow(self, Vector2(ladle.x - 10, 60), 10.0, Kit.EMBER, pour)
	var mould := Vector2(216, 74)
	var cup := Rect2(mould.x - 8, mould.y - 18, 16, 18)
	if open > 0.0: # the gold trophy
		var gold := Color("e6b84a")
		draw_colored_polygon(PackedVector2Array([cup.position, Vector2(cup.end.x, cup.position.y), Vector2(cup.end.x - 4, cup.position.y + 9), Vector2(cup.position.x + 4, cup.position.y + 9)]), gold)
		Kit.rect(self, mould.x - 1, cup.position.y + 9, 2, 5, gold)
		Kit.rect(self, mould.x - 5, cup.end.y - 4, 10, 4, gold.darkened(0.2))
		Kit.rect(self, cup.position.x + 2, cup.position.y + 1, 2, 5, Color("fff1b8"))
		if not _steady(): Kit.glow(self, mould + Vector2(0, -12), 16.0, gold, open)
	for k in 2: # the mould's halves falling away
		var side := -1.0 if k == 0 else 1.0
		var r := Rect2(Vector2(mould.x - 12 + k * 12 + side * 10.0 * open, cup.position.y - 2 + 6.0 * open), Vector2(12, 20))
		if open < 1.0:
			draw_rect(r, Color(Kit.IRON, 1.0 - open))
			draw_rect(r, Color(Kit.EMBER if pour > 0.0 else Kit.STEEL_DARK, 1.0 - open), false, 1.0)
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "CAST AS CHAMPION", smoothstep(0.72, 0.9, t), 116.0)
	_molten_flourish(t)
