extends Control
## E22-L04 (Claude, 2026-12-08): the Royal League's eighteen alley-screen storyboards
## on the UI-A9-H contract (play, skip, duration, finished; 252 x 90; reduced motion
## holds the final tableau; reduced flash keeps every light steady, with no shake).
## Five strikes and five spares from the court, and two endings per rival, each
## turning that rival's rule on them: Lord Tally's ledger overruns its cap, the
## Herald's trumpet sounds out of order, the Duchess's single audience ends; the
## champion's two crown the player. Names come from `context`.
signal finished
const Kit = preload("res://assets/ui/alley_screen/royal/royal_kit.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
@export var variant := "strike.fanfare"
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
	match variant:
		"strike.fanfare": _fanfare(t)
		"strike.coronation": _coronation(t)
		"strike.knighted": _knighted(t)
		"strike.fireworks": _fireworks(t)
		"strike.procession": _procession(t)
		"spare.decree": _decree(t)
		"spare.seal": _seal(t)
		"spare.guard": _guard(t)
		"spare.chime": _chime(t)
		"spare.gauntlet": _gauntlet(t)
		"boss.lord_tally_ledger": _ledger(t)
		"boss.lord_tally_uncapped": _uncapped(t)
		"boss.herald_trumpet": _trumpet(t)
		"boss.herald_out_of_order": _out_of_order(t)
		"boss.duchess_curtain": _curtain(t)
		"boss.duchess_fan": _fan(t)
		"boss.duchess_champion_crowned": _crowned(t)
		_: _throne(t) # boss.duchess_champion_throne
	Kit.frame(self)

# --- Shared pieces -----------------------------------------------------------------

func _steady() -> bool:
	return bool(context.get("reduced_flash", false)) or bool(context.get("reduced_motion", false))

func _shake(on: float) -> Vector2:
	if _steady() or on <= 0.0 or on >= 1.0: return Vector2.ZERO
	return Vector2(sin(_clock * 90.0), cos(_clock * 77.0)).round() * 2.0 * (1.0 - on)

func _rack(i: int) -> Vector2: # pin i (0..9) of a small rack, head pin left
	var row := 0
	while (row + 1) * (row + 2) / 2 <= i: row += 1
	var k := i - row * (row + 1) / 2
	return Vector2(row * 10, (k - row * 0.5) * 11)

## The ball rolls in from the left to `home`, then the rack scatters by `scatter`,
## tipping over where it stood (within the card: home.x + 43 at most).
func _strike_rack(t: float, home: Vector2, hit: float = 0.3) -> float:
	var scatter := smoothstep(hit, 0.5, t)
	for i in 10:
		var off := _rack(i)
		var p := home + off + Vector2(4 + (i % 4) * 3, -6 + (i % 3) * 6) * scatter
		Kit.pin(self, p, scatter * (i - 4.5) * 0.5, Kit.IVORY, 1.0 - scatter * 0.15)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y), Vector2(22, 0))
	return scatter

## Two pins left; the second ball takes them (the spare's tableau).
func _spare_rack(t: float, home: Vector2) -> float:
	var hit := 0.35
	var down := smoothstep(hit, 0.5, t)
	for k in 2:
		Kit.pin(self, home + Vector2(k * 12, k * 6) + Vector2(10, -12) * down, down * (1.2 + k * 0.4), Kit.IVORY, 1.0 - down * 0.15)
	if t < hit + 0.05: Kit.ball(self, Vector2(lerpf(-10.0, home.x, minf(t / hit, 1.0)), home.y + 4), Vector2(20, 0))
	return down

func _title(big: String, tag: String, lit: float, tag_lit: float, color: Color = Kit.GOLD) -> void:
	Kit.word(self, big, Rect2(14, 24, 130, 30), 30, color, lit)
	Kit.word(self, tag, Rect2(16, 56, 126, 12), 10, Kit.IVORY, tag_lit)

func _name(color: Color = Kit.GOLD) -> void:
	var parts := String(context.get("rival_name", "")).to_upper().split(",", false, 1)
	if parts.is_empty(): parts = PackedStringArray(["RIVAL"])
	if parts.size() == 2:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 12), 11, color, 1.0)
		Kit.word(self, parts[1].strip_edges(), Rect2(92, 27, 144, 9), 8, Kit.IVORY, 1.0)
	else:
		Kit.word(self, parts[0], Rect2(92, 15, 144, 14), 13, color, 1.0)

func _big() -> Rect2:
	return Rect2(92, 40, 144, 22) if String(context.get("rival_name", "")).contains(",") else Rect2(92, 33, 144, 22)

func _defeated(lit: float, tag: String, tag_lit: float, width: float = 144.0) -> void:
	var big := _big()
	big.size.x = width
	Kit.word(self, "DEFEATED!", big, 22, Kit.GOLD, lit)
	Kit.word(self, tag, Rect2(92, 64, width, 11), 10, Kit.IVORY, tag_lit)

## The rival's portrait in a gilt frame, moved, turned or tinted for the gag.
func _portrait(offset: Vector2 = Vector2.ZERO, angle: float = 0.0, tint: Color = Color.WHITE) -> void:
	var r := Rect2(18, 14, 60, 60)
	draw_rect(r, Kit.GOLD_DARK)
	draw_rect(r.grow(-1), Kit.GOLD, false, 1.0)
	draw_rect(r.grow(-3), Kit.INK, false, 1.0)
	for p: Vector2 in [r.position + Vector2(3, 3), Vector2(r.end.x - 3, r.position.y + 3), r.end - Vector2(3, 3), Vector2(r.position.x + 3, r.end.y - 3)]:
		Kit.jewel(self, p, Kit.RUBY, 1.4)
	if texture == null:
		Kit.word(self, "?", Rect2(r.position + Vector2(0, 18), Vector2(60, 24)), 22, Kit.GOLD_DARK, 1.0)
		return
	draw_set_transform(r.get_center() + offset, angle, Vector2.ONE)
	draw_texture_rect(texture, Rect2(-26, -26, 52, 52), false, tint)
	draw_set_transform(Vector2.ZERO)

func _crown_flourish(t: float) -> void:
	var on := smoothstep(0.55, 0.8, t)
	if on <= 0.0: return
	draw_rect(Rect2(10, 10, 232, 70), Color(Kit.GOLD, on), false, 1.0)
	for i in 7:
		var p := Vector2(96 + i * 21, 12 + fposmod(i * 9.0 + _clock * 18.0, 64.0))
		Kit.spark(self, p, Vector2(0, -3), Kit.GOLD if i % 2 else Kit.IVORY)

## A herald's trumpet at `p` (the mouthpiece), pointing right, `len` long, with a
## pennant; `angle` turns it.
func _horn(p: Vector2, length: float, angle: float = 0.0, pennant: Color = Kit.ROYAL_BLUE) -> void:
	draw_set_transform(p, angle, Vector2.ONE)
	draw_line(Vector2.ZERO, Vector2(length, 0), Kit.GOLD, 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(length - 6, -1), Vector2(length + 2, -5), Vector2(length + 2, 5), Vector2(length - 6, 1)]), Kit.GOLD)
	draw_rect(Rect2(length * 0.3, 1, length * 0.4, 8), pennant)
	draw_rect(Rect2(length * 0.3, 1, length * 0.4, 8), Kit.GOLD, false, 1.0)
	draw_set_transform(Vector2.ZERO)

# --- Strikes -----------------------------------------------------------------------

## The rack falls; two heralds raise their trumpets and the notes rise in gold.
func _fanfare(t: float) -> void:
	_strike_rack(t, Vector2(196, 56))
	var raise := smoothstep(0.45, 0.6, t)
	_horn(Vector2(150, 40), 30, lerpf(0.6, -0.35, raise))
	_horn(Vector2(232, 40), 30, PI - lerpf(0.6, -0.35, raise), Kit.CARPET)
	if raise >= 1.0:
		for i in 6:
			var rise := fposmod(_clock * 0.9 + i * 0.17, 1.0)
			Kit.rect(self, 170 + i * 8, 30 - rise * 20, 2, 3, Color(Kit.GOLD, 1.0 - rise))
	_title("STRIKE!", "A ROYAL FANFARE", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## The pins fall, and a crown floats down onto the spot where the head pin stood.
func _coronation(t: float) -> void:
	_strike_rack(t, Vector2(186, 56))
	var down := smoothstep(0.45, 0.75, t)
	var at := Vector2(190, lerpf(4.0, 52.0, down))
	Kit.crown(self, at, 26)
	if down >= 1.0 and not _steady(): Kit.glow(self, at + Vector2(0, -6), 20.0, Kit.GOLD, 1.0)
	Kit.sparks(self, at, smoothstep(0.72, 0.95, t), 10, 24.0)
	_title("STRIKE!", "CROWNED", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

## A sword comes down on the fallen rack: once on each shoulder.
func _knighted(t: float) -> void:
	_strike_rack(t, Vector2(190, 58))
	var tap := smoothstep(0.45, 0.6, t) - smoothstep(0.62, 0.72, t) + smoothstep(0.74, 0.86, t)
	var tip := Vector2(lerpf(200.0, 214.0, clampf(tap, 0.0, 1.0)), lerpf(14.0, 46.0, clampf(tap, 0.0, 1.0))) + _shake(smoothstep(0.86, 1.0, t))
	var hilt := tip + Vector2(-30, -26)
	draw_line(hilt, tip, Color("dfe6ea"), 3.0)
	draw_line(hilt + Vector2(-5, 6), hilt + Vector2(6, -5), Kit.GOLD, 3.0)
	Kit.jewel(self, hilt - Vector2(4, 3), Kit.RUBY, 1.6)
	_title("STRIKE!", "ARISE, SIR BOWLER", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

## The pins fall and fireworks burst over the palace: gold, ruby and blue.
func _fireworks(t: float) -> void:
	_strike_rack(t, Vector2(196, 58))
	for k in 3:
		var start := 0.4 + k * 0.12
		var at := Vector2(160 + k * 30, 22 + (k % 2) * 10)
		var up := smoothstep(start, start + 0.12, t)
		if up < 1.0 and up > 0.0:
			Kit.rect(self, at.x, lerpf(70.0, at.y, up), 1, 3, Kit.SPARK)
		var burst := smoothstep(start + 0.12, start + 0.4, t)
		if burst > 0.0:
			var color: Color = [Kit.GOLD, Kit.RUBY, Kit.ROYAL_BLUE.lightened(0.3)][k]
			for i in 10:
				var dir := Vector2.from_angle(i * TAU / 10.0)
				Kit.spark(self, at + dir * 16.0 * burst + Vector2(0, 6 * burst * burst), dir * 3.0, color if _steady() or burst < 1.0 else Color(color, 0.6))
	_title("STRIKE!", "THE PALACE CELEBRATES", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

## The pins fall, then march off in a procession along the carpet, a banner ahead.
func _procession(t: float) -> void:
	var march := smoothstep(0.5, 1.0, t)
	if t < 0.5:
		_strike_rack(t, Vector2(190, 56))
	else:
		for i in 10:
			var x := 140.0 + i * 10.0 + march * 60.0
			var step := 0.0 if _steady() else absf(sin(_clock * 12.0 + i)) * 2.0
			Kit.pin(self, Vector2(x, 70 - step), 0.0)
		Kit.banner(self, 238 + march * 60.0 - 50.0, 40, 12, 18, 1.0, Kit.ROYAL_BLUE)
	_title("STRIKE!", "A ROYAL PROCESSION", smoothstep(0.55, 0.7, t), smoothstep(0.7, 0.88, t))

# --- Spares ------------------------------------------------------------------------

## The last pins fall; a scroll unrolls and the decree writes itself.
func _decree(t: float) -> void:
	_spare_rack(t, Vector2(214, 58))
	var open := smoothstep(0.4, 0.6, t)
	Kit.scroll(self, Vector2(16, 18), 120, maxf(4.0, 52.0 * open))
	if open >= 1.0:
		var at := Kit.letters(self, "SPARE!", Rect2(20, 26, 112, 26), 26, Kit.CARPET, smoothstep(0.6, 0.85, t))
		if t < 0.86: draw_line(at, at + Vector2(8, -12), Kit.INK, 1.0) # the quill
		Kit.word(self, "BY ROYAL DECREE", Rect2(20, 52, 112, 10), 9, Kit.GOLD_DARK, smoothstep(0.8, 0.95, t))

## The pins fall; a wax seal stamps "SPARE" closed.
func _seal(t: float) -> void:
	_spare_rack(t, Vector2(210, 58))
	var press := smoothstep(0.5, 0.65, t)
	var at := Vector2(176, lerpf(8.0, 40.0, press)) + _shake(smoothstep(0.65, 0.8, t))
	Kit.seal(self, at, 10.0)
	_title("SPARE!", "SIGNED AND SEALED", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t), Kit.RUBY.lightened(0.2))

## The pins fall; two guards cross their halberds over the empty deck.
func _guard(t: float) -> void:
	_spare_rack(t, Vector2(196, 58))
	var cross := smoothstep(0.45, 0.65, t)
	for side in [-1, 1]:
		var base := Vector2(196 + side * 26, 76)
		var top := base + Vector2(-side * lerpf(0.0, 34.0, cross), -60)
		draw_line(base, top, Kit.GOLD_DARK, 2.0)
		draw_colored_polygon(PackedVector2Array([top, top + Vector2(side * 6, 6), top + Vector2(0, 10)]), Color("dfe6ea"))
	_title("SPARE!", "THE GUARD HOLDS", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

## The pins fall; the palace bells swing and ring.
func _chime(t: float) -> void:
	_spare_rack(t, Vector2(214, 58))
	for k in 3:
		var at := Vector2(160 + k * 22, 18)
		var swing := 0.0 if _steady() else sin(_clock * 9.0 + k) * 0.4 * smoothstep(0.45, 0.6, t)
		draw_set_transform(at, swing, Vector2.ONE)
		draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(7, 14), Vector2(-7, 14)]), Kit.GOLD)
		draw_circle(Vector2(0, 15), 2.0, Kit.GOLD_DARK)
		draw_set_transform(Vector2.ZERO)
	_title("SPARE!", "THE BELLS RING", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

## The pins fall; a gauntlet drops onto the carpet: the challenge met.
func _gauntlet(t: float) -> void:
	_spare_rack(t, Vector2(214, 56))
	var drop := smoothstep(0.45, 0.7, t)
	var at := Vector2(176, lerpf(0.0, 64.0, drop)) + _shake(smoothstep(0.7, 0.85, t))
	draw_set_transform(at, lerpf(-0.6, 0.2, drop), Vector2.ONE)
	draw_rect(Rect2(-8, -6, 14, 10), Color("b9c2c7"))
	for k in 4: draw_rect(Rect2(6, -6 + k * 2.5, 6, 2), Color("dfe6ea"))
	draw_rect(Rect2(-12, -5, 4, 9), Kit.GOLD)
	draw_set_transform(Vector2.ZERO)
	_title("SPARE!", "CHALLENGE ANSWERED", smoothstep(0.6, 0.72, t), smoothstep(0.72, 0.9, t))

# --- Rivals ------------------------------------------------------------------------

## Lord Tally's ledger: the column of figures runs past his line of twenty and the
## book slams shut on him.
func _ledger(t: float) -> void:
	var shut := smoothstep(0.55, 0.7, t)
	_portrait(_shake(smoothstep(0.7, 0.85, t)), 0.0, Color(1, 1, 1, 1.0 - shut * 0.5))
	if shut < 1.0: # the open ledger over him, figures climbing
		Kit.scroll(self, Vector2(22, 18), 52, 52)
		for i in int(8 * smoothstep(0.1, 0.5, t)):
			Kit.word(self, str(20 + i * 35), Rect2(24, 20 + i * 6, 48, 6), 6, Kit.INK if i < 1 else Kit.CARPET, 1.0)
		draw_line(Vector2(24, 27), Vector2(72, 27), Kit.RUBY, 1.0)
	else:
		Kit.rect(self, 20, 20, 56, 50, Kit.CARPET)
		Kit.rect(self, 20, 20, 4, 50, Kit.GOLD_DARK)
		Kit.word(self, "CLOSED", Rect2(24, 40, 52, 10), 9, Kit.GOLD, 1.0)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "THE BOOKS ARE BALANCED", smoothstep(0.72, 0.9, t))

## Lord Tally's cap pops off: the twenty stamped over him cracks and the score runs on.
func _uncapped(t: float) -> void:
	_portrait()
	var crack := smoothstep(0.35, 0.55, t)
	var fly := smoothstep(0.55, 0.85, t)
	var cap := Vector2(48, 44) + Vector2(fly * 30.0, -fly * 40.0)
	if fly < 1.0:
		draw_set_transform(cap, fly * 2.0, Vector2.ONE)
		draw_rect(Rect2(-18, -9, 36, 18), Color(Kit.RUBY, 0.9))
		Kit.word(self, "MAX 20", Rect2(-18, -6, 36, 12), 9, Kit.IVORY, 1.0)
		if crack > 0.0: draw_line(Vector2(-4, -9), Vector2(3, 9) * crack, Kit.INK, 1.0)
		draw_set_transform(Vector2.ZERO)
	Kit.sparks(self, Vector2(48, 44), smoothstep(0.55, 0.8, t), 8, 24.0)
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "NO LIMIT TODAY", smoothstep(0.72, 0.9, t))

## The Herald lifts his trumpet and it bleats out of tune; a bent note wobbles off.
func _trumpet(t: float) -> void:
	_portrait()
	var raise := smoothstep(0.2, 0.4, t)
	_horn(Vector2(58, 60), 30, lerpf(0.5, -0.5, raise), Kit.ROYAL_BLUE)
	var note := smoothstep(0.4, 0.8, t)
	if note > 0.0 and note < 1.0:
		var p := Vector2(84 + note * 30, 40 - note * 20 + (0.0 if _steady() else sin(_clock * 20.0) * 3.0))
		draw_circle(p, 2.0, Kit.GOLD)
		draw_line(p + Vector2(2, 0), p + Vector2(2, -7), Kit.GOLD, 1.0)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "A SOUR NOTE", smoothstep(0.72, 0.9, t))

## The Herald's court order: the roll of precedence tumbles, pins out of order.
func _out_of_order(t: float) -> void:
	_portrait()
	var fall := smoothstep(0.25, 0.6, t)
	for i in 5:
		var p := Vector2(30 + i * 9, 20) + Vector2((i - 2) * 6.0, 50.0 + i * 3.0) * fall
		Kit.pin(self, p, fall * (i - 2) * 0.9, Kit.IVORY)
		Kit.word(self, str([3, 1, 5, 2, 4][i]), Rect2(p.x - 4, p.y - 26, 8, 8), 7, Kit.GOLD, 1.0 - fall)
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "COURT DISMISSED", smoothstep(0.72, 0.9, t))

## The Duchess's one audience ends: a curtain falls over her portrait.
func _curtain(t: float) -> void:
	_portrait()
	var fall := smoothstep(0.3, 0.6, t)
	var h := 64.0 * fall
	for k in 6:
		Kit.rect(self, 16 + k * 11, 12, 10, h, Kit.PLUM if k % 2 else Kit.CARPET)
	if fall > 0.0: Kit.rect(self, 14, 12 + h - 2, 66, 3, Kit.GOLD)
	_name()
	_defeated(smoothstep(0.55, 0.7, t), "THE AUDIENCE IS OVER", smoothstep(0.72, 0.9, t))

## The Duchess drops her fan; it snaps shut on the carpet.
func _fan(t: float) -> void:
	_portrait()
	var drop := smoothstep(0.25, 0.55, t)
	var at := Vector2(lerpf(64.0, 80.0, drop), lerpf(30.0, 72.0, drop))
	var spread := lerpf(1.2, 0.1, smoothstep(0.55, 0.7, t))
	for k in 7:
		var a := -PI * 0.5 + (k - 3) * spread * 0.25
		draw_line(at, at + Vector2.from_angle(a) * 14.0, Kit.ROYAL_BLUE.lightened(0.2) if k % 2 else Kit.IVORY, 3.0)
	Kit.jewel(self, at, Kit.GOLD, 1.4)
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "SHE CONCEDES", smoothstep(0.72, 0.9, t))

## The champion lays down her crown: it floats across, above her name, and comes to rest
## on her portrait's gilt frame.
func _crowned(t: float) -> void:
	_portrait()
	var go := smoothstep(0.3, 0.7, t)
	# The crown arcs in from the right and comes to rest on the portrait's gilt frame,
	# clear of the name and DEFEATED!.
	var at := Vector2(214, 14).lerp(Vector2(48, 14), go) # above the name, never over it
	_name()
	Kit.crown(self, at, 22)
	_defeated(smoothstep(0.6, 0.72, t), "LONG LIVE THE CHAMPION", smoothstep(0.72, 0.9, t))
	_crown_flourish(t)

## The champion's throne turns to the player: a gilt chair with the trophy on it.
func _throne(t: float) -> void:
	_portrait(Vector2.ZERO, 0.0, Color(1, 1, 1, 1.0 - smoothstep(0.3, 0.5, t) * 0.4))
	var rise := smoothstep(0.3, 0.6, t)
	var base := Vector2(226, 78)
	Kit.rect(self, base.x - 10, base.y - 40 * rise, 20, 40 * rise, Kit.CARPET)
	Kit.rect(self, base.x - 12, base.y - 40 * rise - 4, 24, 4, Kit.GOLD)
	if rise >= 1.0: Kit.crown(self, base + Vector2(0, -44), 16)
	_name()
	_defeated(smoothstep(0.6, 0.72, t), "THE THRONE IS YOURS", smoothstep(0.72, 0.9, t), 120.0)
	_crown_flourish(t)
