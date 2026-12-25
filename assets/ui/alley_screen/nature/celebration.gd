extends Control
## W21-14 (Claude, 2026-12-25): the Nature League's twenty alley-screen storyboards on the
## UI-A9-H contract (play, skip, duration, finished; 252 x 90; reduced motion holds the
## final tableau; reduced flash keeps every light steady, with no shake or flash). Four of
## the five strikes are the year's seasons and the fifth a falling tree; the five spares
## are small things of the wood. Two endings for each of the four rivals and the champion
## turn that rival's rule on them: Wren's flock leaves without her, then her own pins move
## along; Briar is overgrown, then cut back; Queenie is stuck in her own honey, then her
## bees move out; Burl is out until spring, then rudely woken; the champion's crown of
## leaves falls, and the oak grows the player a trophy. Bees and honey keep to Queenie's
## two (owner, 2026-12-22: supplemental). Names come from `context`.
signal finished
const Kit = preload("res://assets/ui/alley_screen/nature/nature_kit.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
@export var variant := "strike.blossom"
## Each storyboard and the method that draws it; nature_celebration_journey checks every
## listed scene names one of these, so a misspelt variant cannot pass unseen.
const VARIANTS := {
	"strike.blossom": "_blossom",
	"strike.high_summer": "_high_summer",
	"strike.leaf_fall": "_leaf_fall",
	"strike.snowfall": "_snowfall",
	"strike.timber": "_timber",
	"spare.squirrel": "_squirrel",
	"spare.toadstools": "_toadstools",
	"spare.woodpecker": "_woodpecker",
	"spare.pond": "_pond",
	"spare.vine": "_vine",
	"boss.wren_flock": "_wren_flock",
	"boss.wren_shift": "_wren_shift",
	"boss.briar_overgrown": "_briar_overgrown",
	"boss.briar_shears": "_briar_shears",
	"boss.queenie_honey": "_queenie_honey",
	"boss.queenie_hive": "_queenie_hive",
	"boss.burl_asleep": "_burl_asleep",
	"boss.burl_alarm": "_burl_alarm",
	"boss.briar_champion_crown": "_champion_crown",
	"boss.briar_champion_oak": "_champion_oak",
}
## The season each is set in.
const SEASON := {
	"strike.blossom": "spring", "strike.high_summer": "summer", "strike.leaf_fall": "autumn", "strike.snowfall": "winter", "strike.timber": "summer",
	"spare.squirrel": "autumn", "spare.toadstools": "spring", "spare.woodpecker": "summer", "spare.pond": "spring", "spare.vine": "summer",
	"boss.wren_flock": "autumn", "boss.wren_shift": "autumn", "boss.briar_overgrown": "spring", "boss.briar_shears": "spring",
	"boss.queenie_honey": "summer", "boss.queenie_hive": "summer", "boss.burl_asleep": "winter", "boss.burl_alarm": "winter",
	"boss.briar_champion_crown": "autumn", "boss.briar_champion_oak": "autumn",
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
	var season: String = SEASON.get(variant, "summer")
	Kit.stage(self, 0.0 if reduced else elapsed, season, not variant.begins_with("boss."))
	if VARIANTS.has(variant): call(VARIANTS[variant], t) # an unknown variant draws only the clearing
	Kit.frame(self, season)

# --- Shared pieces -----------------------------------------------------------------

func _steady() -> bool:
	return bool(context.get("reduced_flash", false)) or bool(context.get("reduced_motion", false))

## A jolt that dies away over `on` 0..1 (zero under reduced motion or flash).
func _shake(on: float) -> Vector2:
	if _steady() or on <= 0.0 or on >= 1.0: return Vector2.ZERO
	return Vector2(sin(_clock * 90.0), cos(_clock * 77.0)).round() * 2.0 * (1.0 - on)

## A gentle wave for things that sway (zero under reduced motion or flash).
func _sway(speed: float, phase: float, amount: float) -> float:
	return 0.0 if _steady() else sin(_clock * speed + phase) * amount

## How far each pin of the rack turns as it falls (near a quarter turn: they end lying down).
const TURN := [-1.4, 1.3, -1.7, 1.7, -1.2, 1.5, 1.9, -1.5, 1.3, -1.8]

func _rack(i: int) -> Vector2: # pin i (0..9) of a small rack, head pin left
	var row := 0
	while (row + 1) * (row + 2) / 2 <= i: row += 1
	var k := i - row * (row + 1) / 2
	return Vector2(row * 10, (k - row * 0.5) * 11)

## Where pin i of the rack at `home` is: standing at `scatter` 0, up in the air on the way,
## and lying on the clearing's floor at 1.
func _fallen(i: int, home: Vector2, scatter: float = 1.0) -> Vector2:
	var rest := home + Vector2(_rack(i).x + 4 + (i % 4) * 3, 7 + _rack(i).y * 0.42 + (i % 3) * 2)
	return (home + _rack(i)).lerp(rest, scatter) - Vector2(0, sin(scatter * PI) * (10.0 + (i % 4) * 5.0))

func _roll_in(t: float, to: Vector2, hit: float) -> void:
	if t < hit + 0.05:
		var x := lerpf(-10.0, to.x, minf(t / hit, 1.0))
		Kit.ball(self, Vector2(x, to.y), Vector2(22, 0), x * 0.14)

## The ball rolls in from the left to `home`, then the rack scatters, tipping over where it
## stood (within the card: home.x + 43 at most).
func _strike_rack(t: float, home: Vector2, hit: float = 0.3) -> float:
	var scatter := smoothstep(hit, 0.5, t)
	for i in 10:
		Kit.pin(self, _fallen(i, home, scatter), scatter * TURN[i])
	_roll_in(t, home, hit)
	return scatter

## Two pins left; the second ball takes them, and they come to rest `rest` below where
## they stood.
func _spare_rack(t: float, home: Vector2, rest: float = 7.0) -> float:
	var hit := 0.35
	var down := smoothstep(hit, 0.5, t)
	for k in 2:
		Kit.pin(self, home + Vector2(k * 12, k * 6) + Vector2(10, rest) * down - Vector2(0, sin(down * PI) * 12.0), down * (1.3 + k * 0.4))
	_roll_in(t, home + Vector2(0, 4), hit)
	return down

func _title(big: String, tag: String, lit: float, tag_lit: float, color: Color = Kit.GOLD) -> void:
	Kit.word(self, big, Rect2(14, 24, 130, 30), 30, color, lit)
	Kit.word(self, tag, Rect2(16, 56, 126, 12), 10, Kit.CREAM, tag_lit)

func _strike(tag: String, t: float, color: Color = Kit.GOLD) -> void:
	_title("STRIKE!", tag, smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t), color)

func _spare(tag: String, t: float, color: Color = Kit.LEAF.lightened(0.25)) -> void:
	_title("SPARE!", tag, smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), color)

func _name(color: Color = Kit.GOLD) -> void:
	var parts := String(context.get("rival_name", "")).to_upper().split(",", false, 1)
	if parts.is_empty(): parts = PackedStringArray(["RIVAL"])
	if parts.size() == 2:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 12), 11, color, 1.0)
		Kit.word(self, parts[1].strip_edges(), Rect2(92, 27, 144, 9), 8, Kit.CREAM, 1.0)
	else:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 14), 13, color, 1.0)

## The name, the verdict and the gag's own line, in the right-hand part of the card.
func _defeated(t: float, tag: String, width: float = 144.0) -> void:
	_name()
	var y := 40.0 if String(context.get("rival_name", "")).contains(",") else 33.0
	Kit.word(self, "DEFEATED!", Rect2(92, y, width, 22), 22, Kit.GOLD, smoothstep(0.55, 0.7, t))
	Kit.word(self, tag, Rect2(92, 64, width, 11), 10, Kit.CREAM, smoothstep(0.72, 0.9, t))

const PORTRAIT := Rect2(18, 14, 60, 60)

## The rival's portrait in a frame of split logs, moved or tinted for the gag.
func _portrait(offset: Vector2 = Vector2.ZERO, tint: Color = Color.WHITE) -> void:
	var r := PORTRAIT
	draw_rect(r, Color("1c2a22"))
	if texture == null:
		Kit.word(self, "?", Rect2(r.position + Vector2(0, 18), Vector2(60, 24)), 22, Kit.STONE, 1.0)
	else:
		draw_texture_rect(texture, Rect2(r.position + Vector2(4, 4) + offset, Vector2(52, 52)), false, tint)
	_logs()

func _logs() -> void:
	var r := PORTRAIT
	for k in 4: # four logs, their sawn ends crossing at the corners
		var flat := k < 2
		var log_ := Rect2(r.position + (Vector2(-3, -1 + k * 58) if flat else Vector2(-1 + (k - 2) * 58, -3)), Vector2(66, 4) if flat else Vector2(4, 66))
		draw_rect(log_, Kit.BARK)
		draw_rect(Rect2(log_.position, Vector2(log_.size.x, 1) if flat else Vector2(1, log_.size.y)), Kit.BARK_LIGHT)
		draw_rect(log_, Kit.INK, false, 1.0)

## The champion's flourish: a gold line, and golden leaves turning down over the card.
func _oak_flourish(t: float) -> void:
	var on := smoothstep(0.55, 0.8, t)
	if on <= 0.0: return
	draw_rect(Rect2(10, 10, 232, 70), Color(Kit.GOLD, on), false, 1.0)
	for i in 8:
		var y := 14.0 + fposmod(i * 23.0 + _clock * 13.0, 60.0)
		Kit.leaf(self, Vector2(90 + i * 20 + _sway(2.0, i, 3.0), y), i * 0.9 + _sway(2.4, i * 1.7, 0.7), Color(Kit.GOLD if i % 2 else Color("e8792c"), 0.9 * on), 0.8)

# --- Strikes: the year, and a tree ----------------------------------------------------

## Spring: the pins fall, and a flower comes up through every one.
func _blossom(t: float) -> void:
	var home := Vector2(176, 60)
	var colors := [Kit.PETAL, Kit.WHITE, Color("f7d35c"), Color("c79bf0")]
	_strike_rack(t, home)
	for i in 10:
		var up := smoothstep(0.42 + i * 0.028, 0.62 + i * 0.028, t)
		var at := _fallen(i, home) + Vector2((i % 3) * 4 - 6, 5)
		Kit.flower(self, at + Vector2(_sway(2.0, i, 0.6), 0), up, colors[i % 4], 13.0 + (i * 5) % 9, 3.4)
	var burst := smoothstep(0.45, 0.8, t)
	if burst > 0.0 and burst < 1.0:
		for i in 14:
			var d := Vector2.from_angle(-PI * (0.05 + 0.9 * Kit.noise(i)))
			var p := home + Vector2(18, -6) + d * 40.0 * burst + Vector2(0, 16.0 * burst * burst)
			Kit.rect(self, p.x, p.y, 2, 1, Color(Kit.PETAL, 1.0 - burst * 0.5))
	_strike("IN FULL BLOOM", t, Kit.PETAL)

## Summer: the sun comes up behind the falling rack, and the sunflowers turn to it.
func _high_summer(t: float) -> void:
	var home := Vector2(172, 64)
	var up := smoothstep(0.3, 0.62, t)
	var sun := Vector2(194, lerpf(76.0, 36.0, up))
	if up > 0.0:
		for k in 10: # its rays, slowly turning
			var a := k * TAU / 10.0 + (_clock * 0.35 if not _steady() else 0.0)
			var d := Vector2.from_angle(a)
			draw_colored_polygon(PackedVector2Array([sun + d * 17.0, sun + d.rotated(0.13) * 34.0, sun + d.rotated(-0.13) * 34.0]), Color(Kit.HONEY_LIGHT, 0.45 * up))
		Kit.glow(self, sun, 34.0, Kit.HONEY_LIGHT, 1.2 * up)
		draw_circle(sun, 15.0, Kit.GOLD)
		draw_circle(sun + Vector2(-1, -1), 12.0, Kit.HONEY_LIGHT)
		Kit.rect(self, 158, 61, 86, 23, Kit.SEASONS.summer.floor) # it rises from behind the floor
		Kit.rect(self, 158, 61, 86, 1, Kit.SEASONS.summer.floor_lit)
	for side in 2: # two sunflowers, their heads turning to it
		var foot := Vector2(153 + side * 82, 78)
		var head := foot + Vector2(0, -30) + Vector2((4 if side == 0 else -4) * up, _sway(1.6, side, 0.7))
		draw_line(foot, head, Kit.LEAF_DARK.lightened(0.15), 2.0)
		Kit.leaf(self, foot + Vector2(0, -12), -0.5 if side else PI + 0.5, Kit.LEAF, 1.0)
		for k in 9:
			draw_circle(head + Vector2.from_angle(k * TAU / 9.0) * 5.5, 2.4, Kit.GOLD)
		draw_circle(head, 4.0, Kit.BARK_DARK)
		draw_circle(head + (sun - head).normalized() * 1.5 * up, 2.0, Kit.BARK)
	_strike_rack(t, home)
	_strike("HIGH SUMMER", t, Kit.HONEY_LIGHT)

## Autumn: a gust takes the falling pins, and a heap of leaves settles over them.
func _leaf_fall(t: float) -> void:
	var home := Vector2(172, 60)
	var hues := [Color("e8792c"), Color("c4482a"), Kit.GOLD, Color("9a4720")]
	var scatter := _strike_rack(t, home)
	var gust := smoothstep(0.36, 0.86, t)
	var heap := smoothstep(0.5, 0.85, t)
	Kit.mound(self, home + Vector2(24, 19), 78.0, 27.0 * heap, hues[3], hues[0])
	for i in 34: # the heap's own leaves
		var u := Kit.noise(i, 1.0) - 0.5
		var up := Kit.noise(i, 2.0) * cos(u * PI) * 27.0 * heap
		if heap > 0.1: Kit.leaf(self, home + Vector2(20 + u * 70.0, 18 - up), i * 1.7, hues[i % 4], 0.9)
	if heap > 0.5: # two pins still poke out of it
		Kit.pin(self, home + Vector2(9, 4), -0.5)
		Kit.pin(self, home + Vector2(38, 3), 0.6)
		for i in 6: Kit.leaf(self, home + Vector2(4 + i * 8, 10 + (i % 2) * 4), i * 2.1, hues[(i + 1) % 4], 1.0)
	if scatter > 0.0 and gust < 1.0:
		for i in 22: # and the ones the wind brings
			var p := Vector2(fposmod(i * 37.0 + gust * 300.0, 250.0), 16 + fposmod(i * 17.0, 56.0) + sin(gust * 12.0 + i) * 6.0)
			Kit.leaf(self, p, gust * 9.0 + i, Color(hues[i % 4], sin(gust * PI)), 0.9)
	_strike("SWEPT AWAY", t, Color("ffb04a"))

## Winter: the snow lets go of the branches overhead and buries the rack.
func _snowfall(t: float) -> void:
	var home := Vector2(174, 60)
	var slump := smoothstep(0.4, 0.58, t)
	var heap := smoothstep(0.52, 0.72, t)
	if slump <= 0.0: # the load waiting on the bough
		draw_line(Vector2(158, 14), Vector2(246, 18), Kit.BARK_DARK, 3.0)
	else:
		draw_line(Vector2(158, 14), Vector2(246, 18 - 3.0 * slump), Kit.BARK_DARK, 3.0) # it springs up, let go
	_strike_rack(t, home)
	var load_y := lerpf(13.0, 74.0, slump * slump)
	if heap < 1.0:
		for i in 9:
			draw_circle(Vector2(164 + i * 9, load_y + (i % 3) * 2 - 1), 6.0 - (i % 2), Kit.SNOW if i % 3 else Kit.SNOW_SHADE)
	Kit.mound(self, home + Vector2(24, 21), 84.0, 31.0 * heap, Kit.SNOW, Kit.SNOW_SHADE)
	if heap > 0.6: # a pin's head and the ball, dug out just enough to see
		draw_circle(home + Vector2(18, -6), 4.0, Kit.PIN)
		draw_arc(home + Vector2(18, -6), 4.0, PI, TAU, 8, Kit.INK, 1.0)
		Kit.rect(self, home.x + 14, home.y - 3, 9, 3, Kit.SNOW)
		Kit.pin(self, home + Vector2(44, 9), 1.0)
		Kit.mound(self, home + Vector2(40, 21), 40.0, 11.0, Kit.SNOW, Kit.SNOW_SHADE)
	var puff := smoothstep(0.55, 0.85, t)
	if puff > 0.0 and puff < 1.0:
		for i in 12:
			var d := Vector2.from_angle(-PI * (0.05 + 0.9 * Kit.noise(i, 3.0)))
			draw_circle(home + Vector2(24, 8) + d * (18.0 + 26.0 * puff), 2.5 * (1.0 - puff), Color(Kit.SNOW, 0.8))
	_strike("SNOWED UNDER", t, Kit.SNOW)

## A tall fir comes down across the rack as the ball goes through it.
func _timber(t: float) -> void:
	var home := Vector2(168, 62)
	var fall := smoothstep(0.18, 0.44, t)
	var jolt := _shake(smoothstep(0.44, 0.7, t))
	_strike_rack(t, home, 0.3)
	var foot := Vector2(234, 74)
	Kit.rect(self, foot.x - 5, foot.y - 6, 11, 9, Kit.BARK) # the stump it leaves
	Kit.rect(self, foot.x - 5, foot.y - 7, 11, 2, Kit.HONEY_LIGHT.darkened(0.15))
	Kit.rect(self, foot.x - 2, foot.y - 7, 4, 1, Kit.BARK_LIGHT)
	draw_set_transform(foot + Vector2(-2, -8) + jolt, -fall * fall * 1.48, Vector2.ONE)
	draw_rect(Rect2(-3, -12, 6, 12), Kit.BARK)
	draw_rect(Rect2(-3, -12, 6, 12), Kit.INK, false, 1.0)
	for k in 4: # its skirts, widest at the foot
		var y := -10.0 - k * 14.0
		var w := 17.0 - k * 3.6
		var skirt := PackedVector2Array([Vector2(-w, y), Vector2(-w * 0.45, y - 8), Vector2(0, y - 22), Vector2(w * 0.45, y - 8), Vector2(w, y), Vector2(w * 0.5, y - 2), Vector2(0, y + 1), Vector2(-w * 0.5, y - 2)])
		draw_colored_polygon(skirt, Kit.LEAF_DARK if k % 2 else Kit.LEAF_DARK.darkened(0.2))
		draw_polyline(skirt + PackedVector2Array([skirt[0]]), Kit.INK, 1.0)
		draw_line(Vector2(-w * 0.5, y - 4), Vector2(-2, y - 14), Kit.LEAF, 1.0)
	draw_set_transform(Vector2.ZERO)
	var dust := smoothstep(0.42, 0.8, t)
	if dust > 0.0 and dust < 1.0:
		for i in 16: # needles and dust thrown up
			var d := Vector2.from_angle(-PI * (0.05 + 0.9 * Kit.noise(i, 4.0)))
			var p := Vector2(168 + i * 4, 72) + d * 24.0 * dust + Vector2(0, 18.0 * dust * dust)
			Kit.rect(self, p.x, p.y, 2, 1, Color(Kit.LEAF if i % 2 else Kit.CREAM, 1.0 - dust * 0.6))
	_strike("TIMBER!", t, Kit.LEAF.lightened(0.3))

# --- Spares: small things of the wood ---------------------------------------------------

## The last pins drop, and a squirrel hurries in to keep one for the winter.
func _squirrel(t: float) -> void:
	var home := Vector2(172, 58)
	var down := smoothstep(0.35, 0.5, t)
	var run := smoothstep(0.42, 0.64, t)
	var held := t >= 0.64
	Kit.pin(self, home + Vector2(6, 13) * down - Vector2(0, sin(down * PI) * 12.0), down * 1.4)
	var sits := Vector2(lerpf(262.0, 208.0, run), 78 - absf(sin(run * PI * 4.0)) * 5.0 * float(run < 1.0))
	if held: Kit.squirrel(self, sits, _sway(5.0, 0.0, 1.0))
	else:
		if run > 0.0: Kit.squirrel(self, sits, sin(run * 20.0) * 0.8 if not _steady() else 0.0)
	Kit.pin(self, (home + Vector2(12, 6) + Vector2(12, 12) * down).lerp(Vector2(197, 77), smoothstep(0.6, 0.68, t)), lerpf(down * 1.6, 0.0, smoothstep(0.6, 0.68, t)))
	if held: Kit.rect(self, sits.x - 8, sits.y - 8, 6, 2, Color("b8622a")) # its arms around it
	for k in 4: # the acorns it already had
		var p := Vector2(220 + k * 6, 81 - (k % 2) * 2)
		draw_circle(p, 2.0, Color("c98a3f"))
		Kit.rect(self, p.x - 2, p.y - 3, 4, 2, Kit.BARK_DARK)
	_roll_in(t, home + Vector2(0, 4), 0.35)
	_spare("SQUIRRELED AWAY", t, Color("ffb04a"))

## The last pins fall in the moss, and a ring of toadstools comes up around them.
func _toadstools(t: float) -> void:
	var home := Vector2(186, 60)
	for k in 3: # the ones behind
		Kit.toadstool(self, Vector2(172 + k * 24, 68 - (k % 2) * 3), _pop(t, 0.46 + k * 0.05), 0.9, Kit.RED if k % 2 else Kit.HONEY)
	_spare_rack(t, home, -4.0) # caught on the caps
	for k in 4: # and in front
		Kit.toadstool(self, Vector2(160 + k * 24, 80 + (k % 2) * 2), _pop(t, 0.5 + k * 0.05), 1.0 + (k % 2) * 0.25, Kit.HONEY if k % 2 else Kit.RED)
	_spare("SPRUNG UP", t)

## Grown 0..1 with a little overshoot, from `at` on.
func _pop(t: float, at: float) -> float:
	var u := clampf((t - at) / 0.16, 0.0, 1.0)
	return u if _steady() else u * (1.0 + 0.35 * sin(u * PI))

## A woodpecker drums on the trunk, and on its last knock the pins go down.
func _woodpecker(t: float) -> void:
	var home := Vector2(176, 62)
	Kit.rect(self, 222, 6, 18, 74, Kit.BARK)
	Kit.rect(self, 222, 6, 2, 74, Kit.BARK_LIGHT)
	Kit.rect(self, 238, 6, 2, 74, Kit.BARK_DARK)
	for k in 9: Kit.rect(self, 226 + (k * 5) % 11, 12 + k * 8, 2, 4, Kit.BARK_DARK)
	draw_circle(Vector2(224, 30), 3.0, Kit.INK) # the hole it has made
	var drumming := t < 0.62
	var peck := absf(sin(t * 46.0)) if drumming and not _steady() else 0.0
	Kit.woodpecker(self, Vector2(219, 38), peck)
	if drumming:
		for k in 5: # chips
			var u := fposmod(t * 5.0 + k * 0.2, 1.0)
			Kit.rect(self, 220 - u * (8 + k * 3), 30 + u * u * 34 - k, 2, 1, Color(Kit.HONEY_LIGHT, 1.0 - u))
	for k in 3: # the knocks, ringing
		var lit := smoothstep(0.12 + k * 0.14, 0.2 + k * 0.14, t)
		draw_arc(Vector2(222, 30), 9.0 + k * 5.0, PI * 0.8, PI * 1.2, 6, Color(Kit.CREAM, 0.7 * lit), 1.0)
	_spare_rack(t, home)
	_spare("KNOCK ON WOOD", t, Kit.HONEY_LIGHT)

## The last pins are knocked into the pond, and the frog moves over.
func _pond(t: float) -> void:
	var pond := Vector2(202, 74)
	draw_set_transform(pond, 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, 41.0, Kit.INK)
	draw_circle(Vector2.ZERO, 39.5, Kit.WATER)
	draw_circle(Vector2(-4, -6), 30.0, Kit.WATER.lightened(0.12))
	draw_set_transform(Vector2.ZERO)
	var sink := smoothstep(0.5, 0.62, t)
	for k in 2: # they float after, heads up
		var from := Vector2(168 + k * 9, 62 + k * 5)
		var to := Vector2(194 + k * 15, 78 - k * 3)
		var fly := smoothstep(0.35, 0.55, t)
		var p := from.lerp(to, fly) - Vector2(0, sin(fly * PI) * 22.0) + Vector2(0, _sway(3.0, k * 2.0, 0.8) * sink)
		Kit.pin(self, p, fly * (0.5 if k else -0.4))
		if sink > 0.0: # the water over the feet
			draw_set_transform(to + Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
			draw_circle(Vector2.ZERO, 8.0 * sink, Kit.WATER)
			draw_arc(Vector2.ZERO, 8.0 * sink, 0.0, TAU, 14, Color(Kit.SNOW, 0.7), 1.0)
			draw_set_transform(Vector2.ZERO)
	var ring := smoothstep(0.5, 0.95, t)
	if ring > 0.0 and ring < 1.0:
		draw_set_transform(pond, 0.0, Vector2(1.0, 0.26))
		for k in 2: draw_arc(Vector2.ZERO, 10.0 + (22.0 + k * 6.0) * ring, 0.0, TAU, 24, Color(Kit.SNOW, 0.8 * (1.0 - ring)), 2.0)
		draw_set_transform(Vector2.ZERO)
		for k in 9:
			var d := Vector2.from_angle(-PI * (0.15 + 0.08 * k))
			var p := pond + d * 26.0 * ring + Vector2(0, 28.0 * ring * ring)
			Kit.rect(self, p.x, p.y, 1, 2, Color(Kit.SNOW, 1.0 - ring))
	for k in 2: # two lily pads; the frog leaps from the near one to the far
		var pad := Vector2(182 if k == 0 else 228, 80 if k == 0 else 72)
		draw_set_transform(pad, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 8.0, Kit.LEAF_DARK)
		draw_circle(Vector2(0, -1), 7.0, Kit.LEAF)
		draw_set_transform(Vector2.ZERO)
	var hop := smoothstep(0.42, 0.66, t)
	Kit.frog(self, Vector2(182, 78).lerp(Vector2(228, 70), hop) - Vector2(0, sin(hop * PI) * 34.0), sin(hop * PI))
	_roll_in(t, Vector2(166, 66), 0.35)
	_spare("MADE A SPLASH", t, Color("a5dcf0"))

## Two pins far apart, tied by a vine: the ball takes one and the vine brings the other.
func _vine(t: float) -> void:
	var near := Vector2(164, 74)
	var far := Vector2(230, 70)
	var down := smoothstep(0.35, 0.48, t)
	var pull := smoothstep(0.46, 0.62, t)
	var a := near + Vector2(10, 2) * down
	var b := far + Vector2(-20, 4) * pull
	Kit.pin(self, a, down * 1.45)
	Kit.pin(self, b, -pull * 1.45)
	var from := a + Vector2(0, -8).rotated(down * 1.45)
	var to := b + Vector2(0, -8).rotated(-pull * 1.45)
	var taut := smoothstep(0.36, 0.46, t) * (1.0 - pull)
	var line := PackedVector2Array()
	for k in 9:
		var u := k / 8.0
		line.append(from.lerp(to, u) + Vector2(0, sin(u * PI) * lerpf(9.0, -1.0, taut) * (1.0 - pull * 0.4)) + Vector2(0, _sway(30.0, k, 1.0) * taut))
	Kit.vine(self, line, 1.0, 1.0, 0.7)
	for k in 2: # wound twice around each neck
		var turn := down * 1.45 if k == 0 else -pull * 1.45
		draw_set_transform(from if k == 0 else to, turn, Vector2.ONE)
		for j in 2: draw_line(Vector2(-4, 1 - j * 3), Vector2(4, -1 - j * 3), Kit.INK, 3.0)
		for j in 2: draw_line(Vector2(-4, 1 - j * 3), Vector2(4, -1 - j * 3), Kit.LEAF, 1.5)
		draw_set_transform(Vector2.ZERO)
		Kit.leaf(self, from if k == 0 else to, -0.9 if k == 0 else -2.2, Kit.LEAF, 0.9)
	_roll_in(t, near + Vector2(-4, -4), 0.35)
	_spare("TIED TOGETHER", t)

# --- Rivals ------------------------------------------------------------------------

## Wren's flock leaves for the south, and takes one of the pins along.
func _wren_flock(t: float) -> void:
	_portrait()
	var skein := [Vector2(93, 26), Vector2(70, 19), Vector2(68, 45), Vector2(42, 16)]
	for k in 4: # a skein of geese, up across the frame, still flying at the end
		var to: Vector2 = skein[k]
		var p := (to + Vector2(-104, 56)).lerp(to, smoothstep(0.06 + k * 0.03, 0.62 + k * 0.03, t))
		Kit.goose(self, p + Vector2(0, _sway(4.0, k, 1.0)), sin(_clock * 13.0 + k) if not _steady() else 0.8, k == 2)
	_defeated(t, "FLOWN SOUTH")

## Wren's own rule: the row of pins moves one spot along, and along, and the last goes over
## the edge.
func _wren_shift(t: float) -> void:
	_portrait()
	Kit.rect(self, 12, 77, 72, 4, Kit.BARK)
	Kit.rect(self, 12, 77, 72, 1, Kit.BARK_LIGHT)
	var step := 0.0
	for k in 3: step += smoothstep(0.12 + k * 0.16, 0.2 + k * 0.16, t) # three moves
	for k in 4:
		var x := 20.0 + k * 15.0 + step * 15.0
		var hop := absf(sin(step * PI)) * 3.0
		var over := clampf((x - 78.0) / 14.0, 0.0, 1.0)
		if x < 94.0: Kit.pin(self, Vector2(minf(x, 86.0), 73 - hop * float(over == 0.0) + over * over * 26.0), over * 1.8)
	for k in 3: # which way they went
		var lit := smoothstep(0.12 + k * 0.16, 0.2 + k * 0.16, t)
		var p := Vector2(22 + k * 12, 68)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(0, 8), p + Vector2(6, 4)]), Color(Kit.GOLD, lit))
	_defeated(t, "MOVED ALONG")

## Briar let it all grow, and it has grown over Briar.
func _briar_overgrown(t: float) -> void:
	_portrait()
	var r := PORTRAIT
	for k in 4: # vines from the foot of the frame, winding up and over
		var side := 1.0 if k % 2 else -1.0
		var line := PackedVector2Array()
		for j in 10:
			var u := j / 9.0
			line.append(Vector2(r.get_center().x + side * lerpf(34.0 - k * 2.0, 8.0 - k * 5.0, u) + sin(u * 9.0 + k * 1.3) * 5.0, lerpf(80.0, 20.0 + k * 9.0, u)))
		Kit.vine(self, line, smoothstep(0.06 + k * 0.05, 0.52 + k * 0.05, t), 2.0, 1.1)
	for k in 6: # and it flowers
		var at := Vector2(24 + (k * 23) % 50, 30 + (k * 17) % 44)
		var open := smoothstep(0.5 + k * 0.03, 0.62 + k * 0.03, t)
		if open > 0.0:
			for j in 5: draw_circle(at + Vector2.from_angle(j * TAU / 5.0) * 2.6 * open, 1.9 * open, Kit.WHITE)
			draw_circle(at, 1.3 * open, Kit.GOLD)
	_defeated(t, "OVERGROWN")

## Briar's pin grows back once too often: the old shears cut it down.
func _briar_shears(t: float) -> void:
	_portrait()
	var grow := smoothstep(0.05, 0.3, t)
	var cut := smoothstep(0.42, 0.48, t)
	var drop := smoothstep(0.48, 0.66, t)
	var foot := Vector2(66, 80)
	var stem := PackedVector2Array([foot, foot + Vector2(-2, -5), foot + Vector2(1, -10), foot + Vector2(-1, -15)])
	Kit.vine(self, stem if drop <= 0.0 else stem.slice(0, 2), grow, 2.0, 0.8)
	draw_set_transform(foot + Vector2(-1, -16) + Vector2(14.0 * drop, 14.0 * drop), drop * 1.5, Vector2.ONE * maxf(grow, 0.05))
	Kit.pin(self, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)
	var come := smoothstep(0.24, 0.4, t)
	var open := (1.0 - cut) * 0.55 + smoothstep(0.6, 0.75, t) * 0.3
	var hinge := Vector2(lerpf(-20.0, 38.0, come), 72)
	for side: float in [-1.0, 1.0]: # the shears: a blade ahead of the hinge, a handle behind
		draw_set_transform(hinge, side * open, Vector2.ONE)
		var blade := PackedVector2Array([Vector2(0, -2 * side), Vector2(27, 0), Vector2(20, 4 * side), Vector2(0, 3 * side)])
		draw_colored_polygon(blade, Color("dfe6e8") if side < 0 else Color("a9b4ba"))
		draw_polyline(blade + PackedVector2Array([blade[0]]), Kit.INK, 1.0)
		draw_line(Vector2(0, 0), Vector2(-20, 4 * -side), Kit.INK, 5.0)
		draw_line(Vector2(0, 0), Vector2(-20, 4 * -side), Kit.RED, 3.0)
	draw_set_transform(Vector2.ZERO)
	draw_circle(hinge, 2.0, Kit.BARK_DARK)
	_defeated(t, "CUT BACK")

## Queenie's honey comes down over her own portrait, and holds it.
func _queenie_honey(t: float) -> void:
	_portrait()
	var r := PORTRAIT
	var pour := smoothstep(0.08, 0.6, t)
	if pour > 0.0:
		var body := PackedVector2Array([Vector2(r.position.x - 2, 12), Vector2(r.end.x + 2, 12)])
		var ends: Array = []
		for k in 9: # its lower edge, a drip under every other step
			var x := r.end.x + 2 - k * 8.0
			var long := 10.0 + (26.0 * Kit.noise(k, 11.0) if k % 2 else 4.0)
			body.append(Vector2(x, 14 + long * pour))
			if k % 2: ends.append(Vector2(x, 14 + long * pour))
		draw_colored_polygon(body, Kit.HONEY)
		for e: Vector2 in ends:
			Kit.rect(self, e.x - 2, 16, 5, e.y - 16 + 3, Kit.HONEY)
			draw_circle(e + Vector2(0, 3), 3.4, Kit.HONEY)
			Kit.rect(self, e.x - 1, e.y - 6, 1, 6, Kit.HONEY_LIGHT)
		Kit.rect(self, r.position.x + 4, 14, 40, 2, Kit.HONEY_LIGHT)
	var pool := smoothstep(0.5, 0.8, t)
	if pool > 0.0:
		draw_set_transform(Vector2(48, 79), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, 34.0 * pool, Kit.HONEY)
		draw_circle(Vector2(-6, -6), 18.0 * pool, Kit.HONEY_LIGHT)
		draw_set_transform(Vector2.ZERO)
		for x: float in [28.0, 48.0, 64.0]: Kit.rect(self, x, 70, 3, 9.0 * pool, Kit.HONEY)
	_defeated(t, "STUCK FAST")

## Queenie's bees pack up and go; the hive they leave has a sign on it.
func _queenie_hive(t: float) -> void:
	_portrait()
	var hive := Vector2(64, 80)
	for k in 5: # a skep of coiled straw
		var w: float = [26.0, 27.0, 24.0, 18.0, 9.0][k]
		Kit.rect(self, hive.x - w * 0.5 - 1, hive.y - 6 - k * 5, w + 2, 6, Kit.INK)
		Kit.rect(self, hive.x - w * 0.5, hive.y - 5 - k * 5, w, 4, Color("d9a54a"))
		Kit.rect(self, hive.x - w * 0.5, hive.y - 5 - k * 5, w, 1, Kit.HONEY_LIGHT)
	Kit.rect(self, hive.x - 3, hive.y - 6, 6, 5, Kit.INK)
	for k in 9: # out in a line, over the frame and away
		var u := clampf((t - 0.04 - k * 0.035) / 0.46, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0: continue
		var p := hive + Vector2(0, -5) + Vector2(u * 190.0, -34.0 * sin(u * 2.2) + sin(u * 22.0 + k) * 4.0)
		Kit.bee(self, p, absf(sin(_clock * 40.0 + k)))
	var sign_ := smoothstep(0.55, 0.68, t)
	if sign_ > 0.0:
		draw_set_transform(hive + Vector2(0, -7 - 10.0 * (1.0 - sign_)), -0.12, Vector2.ONE)
		draw_rect(Rect2(-20, -6, 40, 12), Color(Kit.CREAM, sign_))
		draw_rect(Rect2(-20, -6, 40, 12), Color(Kit.INK, sign_), false, 1.0)
		draw_string(Kit.FONT, Vector2(-19, 4), "VACANT", HORIZONTAL_ALIGNMENT_CENTER, 38, 9, Color(Kit.RED.darkened(0.2), sign_))
		draw_set_transform(Vector2.ZERO)
	_defeated(t, "THE BEES MOVED OUT")

## Burl nods off, and the snow settles in for the winter.
func _burl_asleep(t: float) -> void:
	var dim := smoothstep(0.1, 0.45, t)
	_portrait(Vector2(0, 5.0 * dim), Color.WHITE.lerp(Color("6f7fa8"), dim))
	var snow := smoothstep(0.2, 0.75, t)
	Kit.mound(self, Vector2(48, 14), 66.0, 9.0 * snow, Kit.SNOW, Kit.SNOW_SHADE) # on the frame
	Kit.mound(self, Vector2(48, 80), 80.0, 17.0 * snow, Kit.SNOW, Kit.SNOW_SHADE) # and against it
	for k in 3: # Z z z, climbing
		var lit := smoothstep(0.22 + k * 0.12, 0.32 + k * 0.12, t)
		var size_ := 5.0 + k * 2.0
		var p := Vector2(60 + k * 9, 46 - k * 11 + _sway(2.0, k, 1.0)).round()
		var z := PackedVector2Array([p, p + Vector2(size_, 0), p + Vector2(0, size_), p + Vector2(size_, size_)])
		draw_polyline(z, Color(Kit.INK, lit), 4.0)
		draw_polyline(z, Color(Kit.SNOW, lit), 2.0)
	_defeated(t, "OUT UNTIL SPRING")

## Burl's alarm clock goes off in the middle of the winter.
func _burl_alarm(t: float) -> void:
	var ring := smoothstep(0.25, 0.32, t)
	var rattle := Vector2(_sway(60.0, 0.0, 1.5), 0) * ring * (1.0 - smoothstep(0.8, 1.0, t))
	_portrait(rattle)
	var at := Vector2(64, 66) + rattle * 1.5
	for side: float in [-1.0, 1.0]: # its bells and feet
		draw_circle(at + Vector2(side * 7, -12), 5.0, Kit.INK)
		draw_circle(at + Vector2(side * 7, -12), 4.0, Kit.GOLD)
		draw_line(at + Vector2(side * 6, 9), at + Vector2(side * 9, 14), Kit.INK, 3.0)
	draw_line(at + Vector2(0, -11), at + Vector2(_sway(60.0, 1.0, 3.0) * ring, -17), Kit.INK, 2.0)
	draw_circle(at, 12.5, Kit.INK)
	draw_circle(at, 11.5, Kit.RED)
	draw_circle(at, 9.0, Kit.CREAM)
	for k in 12:
		var d := Vector2.from_angle(k * TAU / 12.0)
		Kit.rect(self, at.x + d.x * 7.0, at.y + d.y * 7.0, 1, 1, Kit.INK)
	draw_line(at, at + Vector2(0, -6), Kit.INK, 1.0)
	draw_line(at, at + Vector2(4, 2), Kit.INK, 2.0)
	for k in 3: # its din
		for side: float in [-1.0, 1.0]:
			var a := -PI * 0.5 + side * 0.95
			draw_arc(at + Vector2(0, -4), 19.0 + k * 5.0, a - 0.3, a + 0.3, 5, Color(Kit.HONEY_LIGHT, ring * (0.9 - k * 0.25)), 1.0)
	var shed := smoothstep(0.3, 0.6, t)
	if shed > 0.0 and shed < 1.0:
		for i in 10: Kit.rect(self, 20 + i * 6, 14 + shed * shed * 62.0 * (0.6 + 0.4 * Kit.noise(i)), 2, 2, Color(Kit.SNOW, 1.0 - shed * 0.6))
	else:
		Kit.mound(self, Vector2(48, 14), 60.0, 6.0 * (1.0 - shed), Kit.SNOW, Kit.SNOW_SHADE)
	_defeated(t, "RUDE AWAKENING")

## The champion's crown of oak leaves turns, and comes down a leaf at a time.
func _champion_crown(t: float) -> void:
	_portrait()
	var hues := [Kit.GOLD, Color("e8792c"), Color("c4482a")]
	var at := Vector2(48, 20)
	for side: float in [-1.0, 1.0]: # the bare twigs that are left
		draw_line(at + Vector2(side * 2, 0), at + Vector2(side * 22, -5), Kit.INK, 4.0)
		draw_line(at + Vector2(side * 2, 0), at + Vector2(side * 22, -5), Kit.BARK_LIGHT, 2.0)
		for k in 3:
			var p := at + Vector2(side * (6 + k * 7), -1 - k * 1.5)
			draw_line(p, p + Vector2(side * 3, -6), Kit.BARK_LIGHT, 1.0)
	for i in 12:
		var side := 1.0 if i % 2 else -1.0
		var on := at + Vector2(side * (3 + (i / 2) * 3.6), -2 - (i / 2) * 0.8)
		var go := 0.16 + Kit.noise(i, 12.0) * 0.36
		var fall := smoothstep(go, go + 0.26, t)
		var rest := Vector2(18 + i * 5.4, 78 + (i % 3) * 2)
		var p := on.lerp(rest, fall * fall) + Vector2(sin(fall * 9.0 + i) * 6.0 * sin(fall * PI), 0)
		var hue: Color = Kit.LEAF.lerp(hues[i % 3], smoothstep(0.02, 0.2, t))
		Kit.leaf(self, p, lerpf(-PI * 0.5 + side * 0.5, i * 1.1, fall) + sin(fall * 7.0) * sin(fall * PI), hue, 1.3)
	_oak_flourish(t)
	_defeated(t, "THE CROWN COMES DOWN")

## The great oak gives its own trophy: two boughs grow from the stump and lift a pin.
func _champion_oak(t: float) -> void:
	_portrait()
	var grow := smoothstep(0.12, 0.55, t)
	var foot := Vector2(222, 76)
	Kit.glow(self, foot + Vector2(0, -26), 26.0, Kit.GOLD, smoothstep(0.5, 0.75, t) * 1.6)
	Kit.rect(self, foot.x - 12, foot.y - 8, 24, 11, Kit.INK)
	Kit.rect(self, foot.x - 11, foot.y - 7, 22, 9, Kit.BARK)
	Kit.rect(self, foot.x - 11, foot.y - 7, 22, 2, Kit.BARK_LIGHT)
	Kit.rect(self, foot.x - 11, foot.y, 22, 2, Kit.MOSS)
	Kit.rect(self, foot.x - 1, foot.y - 4, 3, 3, Kit.HONEY)
	for side: float in [-1.0, 1.0]:
		var bough := PackedVector2Array([foot + Vector2(0, -7), foot + Vector2(side * 4, -13), foot + Vector2(side * 10, -19), foot + Vector2(side * 12, -27), foot + Vector2(side * 10, -35)])
		var reach: float = grow * 4.0
		for w in 2:
			for k in 4:
				if k >= reach: break
				draw_line(bough[k], bough[k].lerp(bough[k + 1], minf(reach - k, 1.0)), Kit.INK if w == 0 else Kit.BARK_LIGHT, 5.0 - k * 0.6 if w == 0 else 3.0 - k * 0.5)
		for k in 3:
			var open := smoothstep(0.45 + k * 0.05, 0.6 + k * 0.05, t)
			if open > 0.0: Kit.leaf(self, bough[k + 2], -PI * 0.5 + side * (0.5 + k * 0.5), Kit.GOLD if k % 2 else Kit.LEAF, 1.2 * open)
	var lift := smoothstep(0.35, 0.62, t)
	if lift > 0.0:
		Kit.pin(self, foot + Vector2(0, lerpf(-2.0, -14.0, lift)), 0.0, Kit.PIN.lerp(Kit.HONEY_LIGHT, 0.35), lift)
	_oak_flourish(t)
	_defeated(t, "THE WOOD IS YOURS", 112.0)
