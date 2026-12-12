extends Control
## W19-10a (Claude, 2026-12-12): the Spectral League's eighteen alley-screen
## storyboards on the UI-A9-H contract (play, skip, duration, finished; 252 x 90;
## reduced motion holds the final tableau; reduced flash keeps every light steady,
## with no shake). Five strikes and five spares from the haunted manor, and two
## endings per rival, each turning that rival's rule on them: the Hush's silent bell
## rings and his silence fills with echoes, the Winter Widow's ice thaws and lets her
## frozen Charm go, Wisp's lantern goes out and the faded pins shine on; the
## champion's winter crown falls and dawn comes. Names come from `context`.
signal finished
const Kit = preload("res://assets/ui/alley_screen/spectral/spectral_kit.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
@export var variant := "strike.poltergeist"
## Each storyboard and the method that draws it; spectral_celebration_journey checks
## every listed scene names one of these, so a misspelt variant cannot pass unseen.
const VARIANTS := {
	"strike.poltergeist": "_poltergeist",
	"strike.seance": "_seance",
	"strike.phase": "_phase",
	"strike.blizzard": "_blizzard",
	"strike.midnight": "_midnight",
	"spare.echo": "_echo",
	"spare.lantern": "_lantern",
	"spare.mirror": "_mirror",
	"spare.candles": "_candles",
	"spare.footsteps": "_footsteps",
	"boss.hush_bell": "_hush_bell",
	"boss.hush_echoes": "_hush_echoes",
	"boss.winter_widow_thaw": "_thaw",
	"boss.winter_widow_charm": "_charm",
	"boss.wisp_lantern": "_wisp_lantern",
	"boss.wisp_fade": "_wisp_fade",
	"boss.winter_widow_champion_crown": "_winter_crown",
	"boss.winter_widow_champion_dawn": "_dawn",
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
	Kit.stage(self, 0.0 if reduced else elapsed)
	if VARIANTS.has(variant): call(VARIANTS[variant], t) # an unknown variant draws only the hall
	Kit.frame(self)

# --- Shared pieces -----------------------------------------------------------------

func _steady() -> bool:
	return bool(context.get("reduced_flash", false)) or bool(context.get("reduced_motion", false))

func _shake(on: float) -> Vector2:
	if _steady() or on <= 0.0 or on >= 1.0: return Vector2.ZERO
	return Vector2(sin(_clock * 90.0), cos(_clock * 77.0)).round() * 2.0 * (1.0 - on)

## A gentle wave for things that drift (zero under reduced motion or flash).
func _drift(speed: float, phase: float, amount: float) -> float:
	return 0.0 if _steady() else sin(_clock * speed + phase) * amount

func _rack(i: int) -> Vector2: # pin i (0..9) of a small rack, head pin left
	var row := 0
	while (row + 1) * (row + 2) / 2 <= i: row += 1
	var k := i - row * (row + 1) / 2
	return Vector2(row * 10, (k - row * 0.5) * 11)

## The ball rolls in from the left to `home`, then the rack scatters by `scatter`,
## tipping over where it stood (within the card: home.x + 43 at most).
func _strike_rack(t: float, home: Vector2, hit: float = 0.3, body: Color = Kit.FROST) -> float:
	var scatter := smoothstep(hit, 0.5, t)
	for i in 10:
		var off := _rack(i)
		var p := home + off + Vector2(4 + (i % 4) * 3, -6 + (i % 3) * 6) * scatter
		Kit.pin(self, p, scatter * (i - 4.5) * 0.5, body, 1.0 - scatter * 0.15)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y), Vector2(22, 0))
	return scatter

## Two pins left; the second ball takes them (the spare's tableau).
func _spare_rack(t: float, home: Vector2, alpha: float = 1.0) -> float:
	var hit := 0.35
	var down := smoothstep(hit, 0.5, t)
	for k in 2:
		Kit.pin(self, home + Vector2(k * 12, k * 6) + Vector2(10, -12) * down, down * (1.2 + k * 0.4), Kit.FROST, (1.0 - down * 0.15) * alpha)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y + 4), Vector2(20, 0))
	return down

func _title(big: String, tag: String, lit: float, tag_lit: float, color: Color = Kit.ICE) -> void:
	Kit.word(self, big, Rect2(14, 24, 130, 30), 30, color, lit)
	Kit.word(self, tag, Rect2(16, 56, 126, 12), 10, Kit.FROST, tag_lit)

func _name(color: Color = Kit.ICE) -> void:
	var parts := String(context.get("rival_name", "")).to_upper().split(",", false, 1)
	if parts.is_empty(): parts = PackedStringArray(["RIVAL"])
	if parts.size() == 2:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 12), 11, color, 1.0)
		Kit.word(self, parts[1].strip_edges(), Rect2(92, 27, 144, 9), 8, Kit.FROST, 1.0)
	else:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 14), 13, color, 1.0)

func _big() -> Rect2:
	return Rect2(92, 40, 144, 22) if String(context.get("rival_name", "")).contains(",") else Rect2(92, 33, 144, 22)

func _defeated(lit: float, tag: String, tag_lit: float, width: float = 144.0) -> void:
	var big := _big()
	big.size.x = width
	Kit.word(self, "DEFEATED!", big, 22, Kit.ICE, lit)
	Kit.word(self, tag, Rect2(92, 64, width, 11), 10, Kit.FROST, tag_lit)

const PORTRAIT := Rect2(18, 14, 60, 60)

## The rival's portrait in a silver frame, moved, turned or tinted for the gag.
func _portrait(offset: Vector2 = Vector2.ZERO, angle: float = 0.0, tint: Color = Color.WHITE) -> void:
	var r := PORTRAIT
	draw_rect(r, Kit.SILVER_DARK)
	draw_rect(r.grow(-1), Kit.SILVER, false, 1.0)
	draw_rect(r.grow(-3), Kit.INK, false, 1.0)
	for p: Vector2 in [r.position + Vector2(3, 3), Vector2(r.end.x - 3, r.position.y + 3), r.end - Vector2(3, 3), Vector2(r.position.x + 3, r.end.y - 3)]:
		Kit.crystal(self, p, 2.0)
	if texture == null:
		Kit.word(self, "?", Rect2(r.position + Vector2(0, 18), Vector2(60, 24)), 22, Kit.SILVER_DARK, 1.0)
		return
	draw_set_transform(r.get_center() + offset, angle, Vector2.ONE)
	draw_texture_rect(texture, Rect2(-26, -26, 52, 52), false, tint)
	draw_set_transform(Vector2.ZERO)

## The champion's frost border: a silver line and snowflakes drifting down over the card.
func _frost_flourish(t: float) -> void:
	var on := smoothstep(0.55, 0.8, t)
	if on <= 0.0: return
	draw_rect(Rect2(10, 10, 232, 70), Color(Kit.SILVER, on), false, 1.0)
	for i in 7:
		var p := Vector2(96 + i * 21, 12 + fposmod(i * 9.0 + _clock * 14.0, 64.0))
		Kit.snowflake(self, p, 2.0, i * 0.4, 0.9 * on)

# --- Strikes -----------------------------------------------------------------------

## The rack falls, then the pins rise off the floor and hang in the air, turning.
func _poltergeist(t: float) -> void:
	var home := Vector2(186, 60)
	var scatter := smoothstep(0.3, 0.5, t)
	var lift := smoothstep(0.5, 0.8, t)
	for i in 10:
		var p := home + _rack(i) + Vector2(4 + (i % 4) * 3, -6 + (i % 3) * 6) * scatter
		p.y -= lift * (14.0 + (i % 3) * 3.0) - _drift(4.0, i, 2.0 * lift)
		var angle := scatter * (i - 4.5) * 0.5 + _drift(3.0, i * 1.3, 0.5 * lift)
		Kit.pin(self, p, angle, Kit.FROST.lerp(Kit.TEAL, lift * 0.25), 1.0 - scatter * 0.15)
	if lift > 0.0 and not _steady(): Kit.glow(self, home + Vector2(18, -18), 30.0, Kit.TEAL, lift)
	if t < 0.35: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / 0.3, 1.0)), home.y), Vector2(22, 0))
	_title("STRIKE!", "POLTERGEIST", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## The rack falls inside a ring of candles; their flames turn teal and the pins'
## spirits rise out of them.
func _seance(t: float) -> void:
	var home := Vector2(184, 58)
	var flare := smoothstep(0.45, 0.6, t)
	for k in 5:
		Kit.candle(self, Vector2(160 + k * 18, 82 - (k % 2) * 2), 1.0, flare, _drift(14.0, k, 0.8))
	_strike_rack(t, home)
	var rise := smoothstep(0.5, 0.95, t)
	if rise > 0.0:
		for k in 4:
			var p := Vector2(176 + k * 13, lerpf(52.0, 22.0 - (k % 2) * 4.0, rise)) + Vector2(_drift(5.0, k, 2.0), 0)
			Kit.ghost(self, p, (1.0 - rise * 0.35) * minf(rise * 3.0, 1.0), _clock * 6.0)
	_title("STRIKE!", "THE SPIRITS ANSWER", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## The ball turns to mist and passes straight through the standing rack; only once it
## is gone do all ten pins drop together.
func _phase(t: float) -> void:
	var home := Vector2(178, 58)
	var go := minf(t / 0.55, 1.0)
	var drop := smoothstep(0.55, 0.7, t)
	for i in 10:
		var p := home + _rack(i) + Vector2(4 + (i % 4) * 3, 2 + (i % 3) * 3) * drop
		Kit.pin(self, p, drop * (i - 4.5) * 0.45, Kit.FROST, 1.0 - drop * 0.15)
	if go < 1.0:
		var x := lerpf(-10.0, 262.0, go)
		var ghostly := 0.45 if x > home.x - 8.0 and x < home.x + 40.0 else 0.85
		Kit.ball(self, Vector2(x, home.y), Vector2(24, 0), ghostly)
	if drop > 0.0 and drop < 1.0 and not _steady(): Kit.sparks(self, home + Vector2(15, 0), drop, 8, 22.0)
	_title("STRIKE!", "STRAIGHT THROUGH", smoothstep(0.58, 0.72, t), smoothstep(0.72, 0.9, t))

## The rack falls and a gust of snow sweeps across the card, frosting the pins.
func _blizzard(t: float) -> void:
	var home := Vector2(186, 58)
	var frost := smoothstep(0.5, 0.8, t)
	_strike_rack(t, home, 0.3, Kit.FROST.lerp(Kit.ICE, frost))
	var gust := smoothstep(0.4, 0.85, t)
	for i in 16:
		var y := 14.0 + fposmod(i * 23.0, 64.0)
		var x := fposmod(i * 37.0, 240.0) + (gust * 120.0 if not _steady() else 0.0)
		if gust > 0.0 and x < 246.0:
			draw_line(Vector2(x, y), Vector2(x - 8.0 * gust, y + 1), Color(Kit.FROST, 0.55 * gust), 1.0)
	for p: Vector2 in [Vector2(146, 16), Vector2(236, 18), Vector2(150, 76), Vector2(232, 74)]:
		Kit.snowflake(self, p, 4.0 * frost, frost, frost)
	_title("STRIKE!", "WHITEOUT", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## The clock strikes twelve: its hands meet at the top and a third of the rack falls
## on each chime.
func _midnight(t: float) -> void:
	var home := Vector2(150, 56)
	var at := Vector2(226, 26)
	draw_circle(at, 13.0, Kit.SILVER_DARK)
	draw_circle(at, 11.0, Color("e8eefc"))
	for k in 12:
		var d := Vector2.from_angle(k * TAU / 12.0)
		draw_line(at + d * 9.0, at + d * 10.5, Kit.INK, 1.0)
	var meet := smoothstep(0.0, 0.35, t)
	draw_line(at, at + Vector2.from_angle(lerpf(-PI * 0.5 - 1.2, -PI * 0.5, meet)) * 6.0, Kit.INK, 2.0)
	draw_line(at, at + Vector2.from_angle(lerpf(-PI * 0.5 - 4.0, -PI * 0.5, meet)) * 9.0, Kit.INK, 1.0)
	for k in 3:
		var chime := 0.35 + k * 0.12
		var ring := smoothstep(chime, chime + 0.15, t)
		if ring > 0.0 and ring < 1.0 and not _steady():
			draw_arc(at, 14.0 + ring * 10.0, 0.0, TAU, 24, Color(Kit.FROST, 0.6 * (1.0 - ring)), 1.0)
	for i in 10:
		var start := 0.35 + (i % 3) * 0.12
		var fall := smoothstep(start, start + 0.1, t)
		Kit.pin(self, home + _rack(i) + Vector2(3 + (i % 4) * 2, 4) * fall, fall * (1.1 + (i % 2) * 0.4), Kit.FROST, 1.0 - fall * 0.15)
	if t < 0.35: Kit.ball(self, Vector2(lerpf(-10.0, home.x - 4.0, minf(t / 0.33, 1.0)), home.y), Vector2(22, 0))
	_title("STRIKE!", "THE STROKE OF MIDNIGHT", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

# --- Spares ------------------------------------------------------------------------

## The last pins fall, and their echoes fall after them while rings spread out.
func _echo(t: float) -> void:
	var home := Vector2(190, 58)
	var echo := smoothstep(0.55, 0.75, t)
	if echo > 0.0:
		for k in 2:
			Kit.pin(self, home + Vector2(k * 12 + 8, k * 6 - 4) + Vector2(10, -12) * echo, echo * (1.2 + k * 0.4), Kit.TEAL, 0.45)
	_spare_rack(t, home)
	var ring := smoothstep(0.5, 1.0, t)
	for k in 3:
		var r := 8.0 + k * 9.0 + (ring * 6.0 if not _steady() else 6.0)
		if ring > 0.0: draw_arc(home + Vector2(14, -8), r, -PI * 0.9, PI * 0.1, 18, Color(Kit.TEAL, 0.5 * ring * (1.0 - k * 0.25)), 1.0)
	_title("SPARE!", "AN ECHO ANSWERS", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.TEAL)

## A will-o'-the-wisp's lantern drifts in over the last pins, and they fall in its light.
func _lantern(t: float) -> void:
	var home := Vector2(196, 58)
	var come := smoothstep(0.05, 0.4, t)
	var at := Vector2(lerpf(150.0, 202.0, come), 18 + _drift(5.0, 0.0, 2.0) + sin(come * PI) * -4.0)
	Kit.lantern(self, at, 1.0)
	_spare_rack(t, home)
	_title("SPARE!", "LIGHT THE WAY", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.TEAL)

## The last pins fall; in a hall mirror beside them, their reflection falls the other way.
func _mirror(t: float) -> void:
	var home := Vector2(198, 58)
	var down := _spare_rack(t, home)
	var m := Rect2(150, 16, 34, 52)
	draw_rect(m.grow(2), Kit.SILVER_DARK)
	draw_rect(m, Color("22305c"))
	draw_rect(m.grow(1), Kit.SILVER, false, 1.0)
	draw_line(m.position + Vector2(4, 40), m.position + Vector2(24, 6), Color(Kit.FROST, 0.15), 3.0) # the glass's sheen
	for k in 2:
		var p := Vector2(m.end.x - 8 - k * 10, 58 - 6 + k * 6) + Vector2(-8, -10) * down
		Kit.pin(self, p, -down * (1.2 + k * 0.4), Kit.ICE, 0.75)
	draw_rect(Rect2(m.position.x, m.end.y - 2, m.size.x, 2), Kit.SILVER_DARK)
	_title("SPARE!", "MIRRORED", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

## Two candles stand by the last pins; as the pins fall, the flames go out in curls of smoke.
func _candles(t: float) -> void:
	var home := Vector2(194, 58)
	var out := smoothstep(0.45, 0.6, t)
	for k in 2:
		var at := Vector2(170 + k * 64, 80)
		Kit.candle(self, at, 1.0 - out, 0.0, _drift(16.0, k, 0.8))
		var smoke := smoothstep(0.45, 1.0, t)
		if smoke > 0.0:
			for j in 4:
				var y := at.y - 12 - j * 5 - (smoke * 6.0 if not _steady() else 6.0)
				Kit.rect(self, at.x + sin(j * 1.7 + (_clock * 3.0 if not _steady() else 0.0)) * 2.0, y, 2, 2, Color(Kit.SILVER, 0.5 * (1.0 - j * 0.2)))
	_spare_rack(t, home)
	_title("SPARE!", "SNUFFED OUT", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

## Ghostly footprints appear one by one across the floor to the last pins, then they fall.
func _footsteps(t: float) -> void:
	var home := Vector2(198, 58)
	for k in 6:
		var on := smoothstep(k * 0.06, k * 0.06 + 0.08, t)
		if on <= 0.0: continue
		var p := Vector2(136 + k * 10, 74 + (k % 2) * 5)
		draw_circle(p, 1.8, Color(Kit.TEAL, 0.7 * on))
		Kit.rect(self, p.x - 1, p.y - 4, 3, 2, Color(Kit.TEAL, 0.6 * on))
	_spare_rack(t, home)
	_title("SPARE!", "FOLLOWED THROUGH", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.TEAL)

# --- Rivals ------------------------------------------------------------------------

## The Hush's bell: the felt slips off its clapper and it rings out over his portrait.
func _hush_bell(t: float) -> void:
	_portrait()
	var slip := smoothstep(0.2, 0.45, t)
	var ring := smoothstep(0.45, 0.6, t)
	var at := Vector2(62, 40)
	Kit.bell(self, at, _drift(12.0, 0.0, 0.45 * ring) + (0.3 * ring if _steady() else 0.0), 1.0 - slip, 1.3)
	if slip > 0.0 and slip < 1.0: # the felt falling away
		Kit.rect(self, at.x - 3, at.y + 22 + slip * 24.0, 5, 4, Color("7d7f8c"))
	if ring > 0.0:
		for k in 3:
			var r := 12.0 + k * 7.0 + (fposmod(_clock * 18.0, 7.0) if not _steady() else 0.0)
			draw_arc(at + Vector2(0, 14), r, -PI * 0.45, PI * 0.45, 12, Color(Kit.FROST, 0.6 * ring * (1.0 - k * 0.25)), 1.0)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "THE SILENCE BREAKS", smoothstep(0.72, 0.9, t))

## The Hush's silence fills: echo after echo of his frame spreads out around him.
func _hush_echoes(t: float) -> void:
	for k in 3:
		var start := 0.15 + k * 0.15
		var grow := smoothstep(start, start + 0.35, t)
		if grow <= 0.0: continue
		var reach := (3.0 + k * 3.5) * grow # each echo settles a little further out
		draw_rect(PORTRAIT.grow(reach), Color(Kit.TEAL, 0.8 - k * 0.2), false, 1.0)
	_portrait()
	var shh := 1.0 - smoothstep(0.1, 0.45, t)
	if shh > 0.0: Kit.word(self, "SHH...", Rect2(22, 58, 52, 10), 8, Kit.FROST, shh)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "ECHOES EVERYWHERE", smoothstep(0.72, 0.9, t))

## The Winter Widow's ice over her portrait cracks, then melts away in drips.
func _thaw(t: float) -> void:
	_portrait()
	var crack := smoothstep(0.15, 0.4, t)
	var melt := smoothstep(0.4, 0.8, t)
	var ice := PORTRAIT.grow(-4)
	var left := ice.size.y * (1.0 - melt)
	if left > 0.5:
		draw_rect(Rect2(ice.position.x, ice.end.y - left, ice.size.x, left), Color(Kit.ICE, 0.45))
		for k in 4:
			var a := ice.get_center() + Vector2(-6 + k * 4, -4)
			var b := a + Vector2.from_angle(k * 1.4 + 0.3) * 18.0 * crack
			if b.y > ice.end.y - left: draw_line(a, b, Color(Kit.FROST, 0.9), 1.0)
	if melt > 0.0:
		for k in 5:
			var fall := fposmod(melt * 1.6 + k * 0.21, 1.0) if not _steady() else 0.5
			Kit.rect(self, ice.position.x + 6 + k * 10, ice.end.y + fall * 8.0, 1, 2, Color(Kit.ICE, 1.0 - fall))
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "THE THAW COMES", smoothstep(0.72, 0.9, t))

## The Charm she froze breaks out of its ice and shines again.
func _charm(t: float) -> void:
	_portrait()
	var at := Vector2(64, 58)
	var burst := smoothstep(0.35, 0.55, t)
	draw_circle(at, 7.0, Color("e6b84a"))
	draw_circle(at, 4.0, Color("fff1b8"))
	draw_arc(at, 7.0, 0.0, TAU, 16, Kit.INK, 1.0)
	if burst < 1.0: # the cube of ice around it
		draw_rect(Rect2(at - Vector2(10, 10), Vector2(20, 20)), Color(Kit.ICE, 0.55 * (1.0 - burst)))
		draw_rect(Rect2(at - Vector2(10, 10), Vector2(20, 20)), Color(Kit.FROST, 1.0 - burst), false, 1.0)
	if burst > 0.0:
		for k in 6: # shards flying off
			var d := Vector2.from_angle(k * TAU / 6.0 + 0.3)
			var p := at + d * (12.0 + 16.0 * burst)
			if burst < 1.0: Kit.rect(self, p.x, p.y, 2, 2, Color(Kit.ICE, 1.0 - burst))
		if not _steady(): Kit.glow(self, at, 16.0, Color("e6b84a"), burst)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "THE CHARM BREAKS FREE", smoothstep(0.72, 0.9, t))

## Wisp's lantern gutters and goes out in a puff of smoke.
func _wisp_lantern(t: float) -> void:
	_portrait()
	var gutter := 1.0 - smoothstep(0.2, 0.5, t)
	var flicker := 0.0 if _steady() else (0.25 * absf(sin(_clock * 31.0)) if gutter > 0.0 and gutter < 1.0 else 0.0)
	var at := Vector2(68, 22)
	Kit.lantern(self, at, maxf(gutter - flicker, 0.0), Vector2(-14, 50))
	var puff := smoothstep(0.5, 0.9, t)
	if puff > 0.0:
		for k in 4:
			var p := at + Vector2(k * 3 - 4, -4 - puff * (6.0 + k * 3))
			draw_circle(p, 2.0 + k * 0.5, Color(Kit.SILVER, 0.45 * (1.0 - puff * 0.5)))
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "LIGHTS OUT", smoothstep(0.72, 0.9, t))

## Wisp fades instead: her portrait dims while the pins she faded shine back.
func _wisp_fade(t: float) -> void:
	var fade := smoothstep(0.25, 0.6, t)
	_portrait(Vector2.ZERO, 0.0, Color(1, 1, 1, 1.0 - fade * 0.65))
	for k in 3:
		var p := Vector2(34 + k * 14, 70)
		Kit.pin(self, p, 0.0, Kit.FROST, 0.3 + fade * 0.7)
		if fade >= 1.0 and not _steady(): Kit.glow(self, p + Vector2(0, -6), 10.0, Kit.FROST, 1.0)
	Kit.sparks(self, Vector2(48, 60), smoothstep(0.55, 0.85, t), 8, 18.0)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "THE PINS SHINE ON", smoothstep(0.72, 0.9, t))

## The champion's winter crown lifts off and shatters into snow over the card.
func _winter_crown(t: float) -> void:
	_portrait()
	var lift := smoothstep(0.2, 0.45, t)
	var shatter := smoothstep(0.45, 0.65, t)
	var at := Vector2(48, lerpf(22.0, 8.0, lift))
	if shatter < 1.0:
		for k in 5: # a crown of ice spikes
			var x := at.x - 12 + k * 6
			var h := 7.0 + (3.0 if k % 2 == 0 else 0.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 3, at.y), Vector2(x + 3, at.y), Vector2(x, at.y - h)]), Color(Kit.ICE, 1.0 - shatter))
		Kit.rect(self, at.x - 15, at.y, 30, 3, Color(Kit.SILVER, 1.0 - shatter))
	if shatter > 0.0:
		for k in 9:
			var fall := shatter if not _steady() else 1.0
			var x := at.x + (k - 4) * 6.0 * (0.4 + 0.6 * fall) # spreading over the portrait (x 24..72)
			Kit.snowflake(self, Vector2(x, at.y + 4.0 + fall * (24.0 + (k % 3) * 12.0)), 2.0, k * 0.5, 0.9)
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "WINTER'S CROWN FALLS", smoothstep(0.72, 0.9, t))
	_frost_flourish(t)

## Dawn breaks: the sun rises at the card's edge and warms the hall; the snow stops.
func _dawn(t: float) -> void:
	var rise := smoothstep(0.25, 0.7, t)
	if rise > 0.0:
		for k in 4: # the warm light washing over the hall
			draw_rect(Rect2(8, 60 - k * 12, 236, 12), Color(Kit.DAWN, 0.05 * rise * (4 - k)))
		var sun := Vector2(226, lerpf(96.0, 64.0, rise))
		draw_circle(sun, 12.0, Color(Kit.DAWN, 0.9))
		draw_circle(sun, 8.0, Color("ffd9a6"))
		for k in 7:
			var d := Vector2.from_angle(-PI * 0.15 - k * PI * 0.12)
			draw_line(sun + d * 15.0, sun + d * (19.0 + rise * 4.0), Color(Kit.DAWN, 0.7 * rise), 1.0)
	_portrait(Vector2.ZERO, 0.0, Color(1, 1, 1, 1.0).lerp(Color(1.0, 0.85, 0.75), rise * 0.5))
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "DAWN AT LAST", smoothstep(0.72, 0.9, t), 120.0)
	_frost_flourish(t)
