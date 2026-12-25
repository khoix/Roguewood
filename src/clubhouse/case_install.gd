extends Control
## CASE-INSTALL (owner, 2026-12-25: "does anything happen to introduce them to their new
## case? ... Is there an animation installing it?", then "Build it" on a clip of this):
## the trophy case going up on the Trophies page. A gust takes the dust, the boards and
## the sign fall, the cabinet drops in behind the hovering trophies, the glass slides
## across, the lamps come on one by one, the title that won the case lights last, and then
## the names of everything still to win appear.
##
## It plays over the real page. The bare page steps back behind the pages (`_behind`)
## while the Clubhouse lays the cabinet out in its place, and copies of the trophies
## (`_ghosts`) travel from the one to the other. Everything is a function of `now`, the
## seconds since the tap, so a slow frame only skips ahead. finish() is the page as it
## stays, from any moment: a tap, a key, another tab or a turned phone.
## With Reduced Motion on nothing falls, flies or shakes: the bare page fades into the
## cabinet and its lamps come up together. With Reduced Flash on no lamp flickers and the
## title has no burst of light.
const Looks = preload("res://src/clubhouse/trophy_looks.gd")
const Art = preload("res://src/clubhouse/clubhouse_art.gd")
const GUST := 0.25
const FALL := 1.35
const DROP := 1.75
const LAND := 2.30
const SETTLE := 2.80
const STAND := 3.25 # the trophies are the cabinet's own from here
const GLASS := 3.35
const GLASS_IN := 4.15
const LAMPS := 4.75
const LAMP_GAP := 0.13 # between two lamps; less where there are many
const LAMPS_MOST := 1.7 # seconds all the lamps take, at most
const SKIP_FROM := 0.35 # a second tap of the button is no skip
const LONGEST_STEP := 0.05 # a hitch slows the scene rather than cutting it
const CALM := {"fade": 0.15, "faded": 0.85, "glass": 1.0, "glass_in": 1.5, "lamps": 1.6, "lit": 2.4, "title": 2.4, "names": 3.1}
const UNLIT := Color(0.60, 0.63, 0.68)
const AUDIO := "res://assets/audio/"

var now := 0.0
var calm := false
var soft := false
var hero := "" # the piece that lights last, by node name
var title_at := 0.0
var names_at := 0.0
var end_at := 0.0
var played := 0 # sounds, for tests
var _club: Control
var _scroll: ScrollContainer
var _body: Control
var _rest := Vector2.ZERO # the body's own place
var _behind: Control # the bare page, under the pages
var _old: Control
var _old_crown: Control
var _old_tiers: Array = [] # {board, dust, dust_x, webs: [[node, x]], number}
var _old_plates: Array = [] # [plate, its x across the page, 0..1]
var _ghosts: Array = [] # {node, key, won, from, to, column, index}
var _pieces: Array = [] # the cabinet's, on the first screen: {node, key, won, art, plate, tier, order, power}
var _tiers: Array = [] # shelves below the first screen, put away while it plays
var _fx: Node2D
var _skip: Label
var _glass: Control
var _view := Vector2.ZERO
var _case := Rect2() # the cabinet and its back, in this control's units
var _back := Rect2()
var _height := 0.0 # how far up the cabinet starts
var _title_spot := Vector2.ZERO
var _gap := LAMP_GAP
var _settling := 2 # frames the new page takes to lay out
var _keyed := false
var _over := false
var _specks: Array = []
var _streaks: Array = []
var _puffs: Array = []
var _chips: Array = []
var _sparks: Array = []
var _voices: Array[AudioStreamPlayer] = []
var _sounds: Array = [] # [time, file, decibels, pitch], in order

## Takes the bare page aside and has the Clubhouse lay the cabinet out. `club` has
## already recorded the install.
func begin(club: Control) -> void:
	_club = club
	name = "CaseInstall"
	calm = bool(club.settings.get("reduced_motion", false))
	soft = calm or bool(club.settings.get("reduced_flash", false))
	_keyed = Input.is_action_just_pressed("ui_accept") or Input.is_action_just_released("ui_accept")
	_body = club.pages.trophies
	_scroll = _body.get_parent()
	var pages: Control = _scroll
	while pages.get_parent() != club: pages = pages.get_parent()
	var area := Rect2(_scroll.global_position - club.global_position, _scroll.size)
	_view = area.size
	_behind = Control.new()
	_behind.name = "BarePage"
	_behind.clip_contents = true
	_behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	club.add_child(_behind)
	club.move_child(_behind, pages.get_index())
	_behind.position = area.position
	_behind.size = area.size
	_old = Control.new()
	_old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_behind.add_child(_old)
	_old.position = _body.global_position - _scroll.global_position
	_old.size = _body.size
	_old_crown = club.trophy_crown
	var grid: Control = club.trophy_grid
	for part in [_old_crown, _body.get_node("CaseHolder")]:
		var at: Rect2 = part.get_rect()
		_body.remove_child(part)
		_old.add_child(part)
		part.position = at.position
		part.size = at.size
	_quiet(_old)
	_take_apart(grid)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	club.add_child(self)
	club.move_child(self, pages.get_index() + 1)
	position = area.position
	size = area.size
	_scroll.scroll_vertical = 0
	_body.modulate.a = 0.0 # until it is laid out
	club._build_trophies()
	club._lay_trophies()
	grab_focus()
	club.visibility_changed.connect(_on_away)
	club.resized.connect(finish)

## The bare page takes no more taps or focus.
func _quiet(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
			child.focus_mode = Control.FOCUS_NONE
		_quiet(child)

## The bare page in parts that move on their own: each shelf's board, dust and webs, the
## trophies, and the names. Each part is drawn once and then only moved.
func _take_apart(grid: Control) -> void:
	var number := 0
	for tier in grid.get_children():
		if not tier is VBoxContainer: continue
		number += 1
		var row: Control = tier.get_node("Row")
		for piece in row.get_children():
			var art: Control = piece.get_node_or_null("Stage/Art")
			var plate: Control = piece.get_node("Plate")
			_old_plates.append([plate, (_local(plate).get_center().x) / _view.x])
			if calm or art == null or _local(art).position.y > _view.y: continue
			var ghost := TextureRect.new()
			for key in ["texture", "texture_filter", "expand_mode", "stretch_mode", "size", "modulate"]: ghost.set(key, art.get(key))
			ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ghost.pivot_offset = art.size / 2
			ghost.position = _local(art).position
			add_child(ghost)
			art.modulate.a = 0.0
			_ghosts.append({"node": ghost, "key": String(piece.name), "won": piece.get_meta("earned"), "from": ghost.position, "to": ghost.position,
				"column": piece.get_index(), "index": _ghosts.size()})
		if calm or _local(tier).position.y > _view.y: continue
		var width: float = tier.size.x
		var foot: float = row.get_child(0).get_node("Ledge").position.y + row.position.y
		tier.set_meta("loose", true)
		tier.queue_redraw()
		var board := Node2D.new()
		board.position = Vector2(width / 2, foot)
		board.rotation = Looks.tilt(number)
		board.draw.connect(Looks.draw_loose_board.bind(board, number, width))
		tier.add_child(board)
		tier.move_child(board, 0)
		# The gust uncovers the board from the left: the dust's window slides off it.
		var dust := Control.new()
		dust.clip_contents = true
		dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dust.position = Vector2(-width / 2 - 12, -8)
		dust.size = Vector2(width + 24, 16)
		var heap := Node2D.new()
		heap.position = -dust.position
		heap.draw.connect(Looks.draw_dust.bind(heap, number, width))
		dust.add_child(heap)
		board.add_child(dust)
		var webs: Array = []
		for web in Looks.webs(foot, number, width):
			var threads := Node2D.new()
			threads.draw.connect(Looks.draw_web.bind(threads, web[0], web[1], web[2]))
			tier.add_child(threads)
			tier.move_child(threads, 1) # over the board, under the names
			webs.append([threads, web[0].x / width])
		_old_tiers.append({"board": board, "at": board.position, "dust": dust, "heap": heap, "webs": webs, "number": number, "top": _local(tier).position.y + foot, "left": _local(tier).position.x, "width": width})

## A control's place in this one's units (the pages' first screen).
func _local(control: Control) -> Rect2:
	return Rect2(control.global_position - _scroll.global_position, control.size)

## The cabinet is laid out: where everything goes, and when.
func _measure() -> void:
	_rest = _body.position
	hero = _hero()
	var grid: Control = _club.trophy_grid
	var past := false
	for part in grid.get_children():
		past = past or _local(part).position.y >= _view.y + 160.0 # its foot stays out of sight
		if past:
			part.hide()
			_tiers.append(part)
			continue
		_height = _local(part).end.y + 60.0
		if not part is VBoxContainer: continue
		for piece in part.get_node("Row").get_children():
			_pieces.append({"node": piece, "key": String(piece.name), "won": piece.get_meta("earned"), "art": piece.get_node("Stage").get_child(0),
				"plate": piece.get_node("Plate"), "tier": part, "order": 0, "power": -1.0})
	var order := 0
	for piece in _pieces:
		if piece.key != hero:
			piece.order = order
			order += 1
		piece.node.set_meta("power", 0.0)
		piece.plate.modulate.a = 0.0
		piece.plate.pivot_offset = piece.plate.size / 2
		if piece.key == hero: _title_spot = _local(piece.art).get_center()
	if not _pieces.any(func(p): return p.key == hero): hero = ""
	for ghost in _ghosts:
		for piece in _pieces:
			if piece.key == ghost.key:
				ghost.to = _local(piece.art).position
				ghost.lands = true
	_gap = minf(LAMP_GAP, LAMPS_MOST / maxf(order, 1.0))
	title_at = CALM.title if calm else LAMPS + _gap * order + 0.45
	names_at = CALM.names if calm else title_at + 1.25
	if hero.is_empty(): names_at = title_at
	end_at = names_at + 0.075 * order + 0.6
	var frame: Control = _body.get_node("CaseHolder/TrophyCase")
	_case = _local(frame)
	_back = _local(frame.get_node("CaseBack"))
	_back.end.y = minf(_back.end.y, _view.y)
	_glass = frame.get_node("CaseBack/CaseGlass")
	_scatter()
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	for ghost in _ghosts:
		if ghost.key == hero: move_child(ghost.node, -1) # over its own light
	_skip = Label.new()
	_skip.name = "TapToSkip"
	_skip.text = "Tap to Skip"
	_skip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip.modulate.a = 0.0
	_skip.add_theme_font_size_override("font_size", 18)
	_skip.add_theme_color_override("font_color", Color("e8e0cc"))
	var plate := Looks.panel(Color(0.03, 0.07, 0.09, 0.82), Color(0.5, 0.45, 0.3, 0.6), 1, 8, 14, 3, 5)
	_skip.add_theme_stylebox_override("normal", plate)
	add_child(_skip)
	_score()

## The title that won the case: the first one won, among those on the first screen.
func _hero() -> String:
	var best := ""
	var first := INF
	for id in _club.career.championships:
		var key := "Trophy_" + String(id).replace(".", "_")
		var piece: Control = _club.trophy_grid.find_child(key, true, false)
		var run := float(_club.career.championships[id].get("first_attempt", 0))
		if piece == null or run >= first or _local(piece).get_center().y > _view.y: continue
		best = key
		first = run
	return best

func _process(delta: float) -> void:
	if _over: return
	if _settling > 0:
		_settling -= 1
		if _settling > 0: return
		_measure()
	else:
		now += minf(delta, LONGEST_STEP)
	_apply()
	while not _sounds.is_empty() and _sounds[0][0] <= now: _play(_sounds.pop_front())
	if now >= end_at: finish()

## A tap or a key jumps to the end.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventScreenDrag or event is InputEventScreenTouch: return # a touch comes as a click too
	accept_event()
	var tap: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT
	if not event.is_pressed() or event.is_echo() or (event is InputEventMouseButton and not tap) or now < SKIP_FROM: return
	_keyed = not event is InputEventMouseButton
	finish()

func _on_away() -> void:
	if not _club.is_visible_in_tree(): finish()

## The page as it stays: the cabinet lit, every shelf and name in place.
func finish() -> void:
	if _over: return
	_over = true
	_club.installing = null
	_club.visibility_changed.disconnect(_on_away)
	_club.resized.disconnect(finish)
	_behind.queue_free()
	_club.position.y = 0.0
	_body.modulate = Color.WHITE
	if _settling == 0:
		_body.position = _rest
		for tier in _tiers: tier.show()
		for piece in _pieces:
			piece.node.remove_meta("power")
			piece.art.modulate = Looks.art_tint(piece.won, true)
			piece.plate.modulate = Color.WHITE
			piece.plate.scale = Vector2.ONE
			piece.tier.queue_redraw()
		_glass.modulate.a = 1.0
		_glass.show()
		var back: Container = _glass.get_parent()
		back.clip_contents = false
		back.queue_sort()
		if _keyed and not hero.is_empty() and _body.is_visible_in_tree(): # the keys go on from the new trophy
			for piece in _pieces:
				if piece.key == hero: piece.node.grab_focus()
	hide()
	queue_free()
	_club.settled.emit()

func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null

# ---- The scene at `now`

func _span(a: float, b: float) -> float:
	return clampf((now - a) / (b - a), 0.0, 1.0)

static func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3)

static func _smooth(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)

func _apply() -> void:
	_behind.visible = now < (CALM.faded if calm else STAND)
	if _behind.visible: _bare()
	_cabinet()
	if not calm:
		_move_ghosts()
		var after := now - LAND
		_club.position.y = sin(after * 70.0) * 7.0 * exp(-after * 10.0) if after > 0.0 and after < 0.6 else 0.0
	_skip.position = Vector2((_view.x - _skip.size.x) / 2, _view.y - _skip.size.y - 12)
	_skip.modulate.a = _span(GUST, GUST + 0.3) * (1.0 - _span(names_at - 0.1, names_at + 0.2))
	_fx.queue_redraw()

func _bare() -> void:
	var install: Button = _old_crown.find_child("InstallCase", true, false)
	var gone := _span(0.10, 0.32)
	if install != null:
		install.pivot_offset = install.size / 2
		install.scale = Vector2.ONE * (1.0 + (0.0 if calm else 0.12 * gone))
		install.modulate.a = 1.0 - gone
	var column: Control = _old_crown.get_child(0)
	column.get_node("CaseHint").modulate.a = 1.0 - gone
	if calm:
		_old.modulate.a = 1.0 - _span(CALM.fade, CALM.faded)
		return
	var sweep := (now - GUST) / 0.95 # how far across the gust is
	for plate in _old_plates: plate[0].modulate.a = 1.0 - clampf((sweep - plate[1]) * 5.0, 0.0, 1.0)
	for tier in _old_tiers:
		var swept: float = clampf(sweep, 0.0, 1.05) * (tier.width + 24)
		tier.dust.position.x = -tier.width / 2 - 12 + swept
		tier.dust.size.x = maxf(tier.width + 24 - swept, 0.0)
		tier.heap.position.x = -tier.dust.position.x
		for web in tier.webs: web[0].modulate.a = 1.0 - clampf((sweep - web[1]) * 8.0, 0.0, 1.0)
		var loose := maxf(0.0, now - FALL - tier.number * 0.06)
		tier.board.position.y = tier.at.y + 1500.0 * loose * loose
		tier.board.rotation = Looks.tilt(tier.number) + loose * [0.5, -0.65, 0.4, -0.45, 0.6][tier.number % 5]
	var falling := maxf(0.0, now - FALL)
	for part in _old.get_node("CaseHolder/TrophyCase/CaseBack/TrophyGrid").get_children():
		if not part is VBoxContainer: part.modulate.a = 1.0 - _span(FALL, FALL + 0.25)
	var sign_board: Control = column.get_node("CrownPlate")
	sign_board.position.y = 1500.0 * falling * falling
	sign_board.rotation = minf(falling * 3.0, 0.5)

## The cabinet: dropped in unlit, then its glass, its lamps and its names.
func _cabinet() -> void:
	var lit := _span(CALM.lamps, CALM.lit) if calm else _span(LAMPS, title_at + 0.3)
	_body.modulate = UNLIT.lerp(Color.WHITE, lit)
	if calm:
		_body.modulate.a = _span(CALM.fade, CALM.faded)
	elif now < DROP:
		_body.modulate.a = 0.0
	var y := 0.0
	if not calm and now < LAND + 0.42:
		var drop := _span(DROP, LAND)
		var after := now - LAND
		y = -_height * (1.0 - drop * drop) if after <= 0.0 else -absf(sin(after / 0.21 * PI)) * 20.0 * exp(-after * 9.0)
	_body.position.y = _rest.y + y
	for piece in _pieces:
		var first: bool = piece.key == hero
		var power := _lamp(piece)
		if not is_equal_approx(power, piece.power):
			piece.power = power
			piece.node.set_meta("power", power)
			piece.tier.queue_redraw()
		piece.art.modulate = Looks.unlit_tint(piece.won).lerp(Looks.art_tint(piece.won, true), power)
		if not calm and (now < STAND or first): piece.art.modulate.a = 0.0 # its ghost shows it
		var at: float = names_at if calm else names_at + 0.075 * piece.order
		if piece.won: at = title_at + 0.15 if first or calm else LAMPS + _gap * piece.order + 0.08
		var u := clampf((now - at) / (0.4 if calm else 0.22), 0.0, 1.0)
		var shine := 0.0 if soft else 1.0 - u
		piece.plate.modulate = Color(1.0 + shine * 1.2, 1.0 + shine, 1.0 + shine * 0.5, u)
		piece.plate.scale = Vector2.ONE * (1.0 if calm else 0.8 + 0.2 * _ease_out(u) + 0.08 * sin(u * PI))
	var back: Control = _glass.get_parent()
	if calm:
		_glass.modulate.a = _span(CALM.glass, CALM.glass_in)
		return
	_glass.visible = now >= GLASS
	back.clip_contents = now < GLASS_IN
	_glass.position.x = 12.0 + _back.size.x * (1.0 - _slide())

func _slide() -> float:
	return _smooth(_span(GLASS, GLASS_IN))

## A lamp's power: it catches, drops and comes up, or only comes up with Reduced Flash.
func _lamp(piece: Dictionary) -> float:
	if calm: return _smooth(_span(CALM.title, CALM.names) if piece.key == hero else _span(CALM.lamps, CALM.lit))
	var u: float = now - (title_at if piece.key == hero else LAMPS + _gap * piece.order)
	if u < 0.0: return 0.0
	if soft: return minf(1.0, u * 3.0)
	if u < 0.05: return 0.8
	if u < 0.10: return 0.2
	return minf(1.0, 0.6 + (u - 0.10) * 3.0)

## The trophies: lifted as the boards go, across to their places, and set down. The
## title's stays, over its own light, to the end.
func _move_ghosts() -> void:
	for ghost in _ghosts:
		var node: TextureRect = ghost.node
		var title: bool = ghost.key == hero
		node.visible = now < STAND or title
		if not node.visible: continue
		var late: float = 0.04 * ghost.column
		var lift := _span(FALL - 0.15 + late, FALL + 0.25 + late)
		var at: Vector2 = ghost.from.lerp(ghost.to, _smooth(_span(FALL + 0.1, DROP + 0.35)))
		var set_from: float = SETTLE + 0.05 * ghost.column
		var settle := _span(set_from, set_from + 0.16)
		at.y -= 16.0 * _ease_out(lift) * (1.0 - settle * settle) + 3.0 * sin(now * 7.0 + ghost.index) * lift * (1.0 - settle)
		var bump := now - set_from - 0.16
		if bump > 0.0 and bump < 0.12: at.y -= 4.0 * sin(bump / 0.12 * PI)
		node.position = at
		node.modulate = Looks.art_tint(ghost.won, false).lerp(Looks.unlit_tint(ghost.won), _span(DROP, LAND))
		if not ghost.has("lands"): node.modulate.a *= 1.0 - _span(FALL, DROP) # its shelf is further down the cabinet
		if not title or now < STAND: continue
		var u := now - title_at
		node.modulate = Looks.unlit_tint(true).lerp(Looks.art_tint(true, true), _lamp(ghost))
		if u <= 0.0: continue
		var flash := 0.0 if soft else exp(-u * 5.0)
		node.modulate += Color(flash * 1.1, flash, flash * 0.7, 0.0)
		node.scale = Vector2.ONE * (1.0 + 0.24 * exp(-u * 4.5) * cos(u * 13.0))

# ---- What flies

## Every speck, streak, puff and spark, thrown once at the start and only placed after.
func _scatter() -> void:
	if calm: return
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 26:
		_streaks.append({"at": GUST + r.randf() * 0.75, "y": r.randf_range(60, maxf(_view.y - 20, 80)), "length": r.randf_range(90, 230), "bend": r.randf_range(-26, 14)})
	for tier in _old_tiers:
		for i in int(110.0 * tier.width / 508.0):
			var x := r.randf()
			_specks.append([GUST + x * 0.95 + r.randf() * 0.10, r.randf_range(0.55, 1.35), Vector2(tier.left + x * tier.width, tier.top),
				r.randf_range(130, 520), r.randf_range(20, 150), r.randf_range(1.5, 5.5), r.randf() * TAU, i % 5 == 0])
	r.seed = 9
	var crown := _case.position.y - 10.0
	for i in 110:
		var side := -1.0 if i % 2 else 1.0
		var reach := r.randf_range(8, 62)
		if i % 3 == 0:
			_puffs.append([Vector2(r.randf_range(_case.position.x + 8, _case.end.x - 8), crown), Vector2(0, -r.randf_range(0, 60)), 0.0, r.randf_range(5, 17)])
		else:
			_puffs.append([Vector2(_case.position.x + 4 if side < 0 else _case.end.x - 4, r.randf_range(40, _view.y)), Vector2(side * reach * 0.6, 0), 34.0, r.randf_range(5, 17)])
	for i in 70:
		_chips.append([Vector2(r.randf_range(_case.position.x + 8, _case.end.x - 8), crown), Vector2(r.randf_range(-190, 190), -r.randf_range(60, 260))])
	r.seed = 21
	for i in 90:
		_sparks.append([Vector2.from_angle(r.randf() * TAU) * r.randf_range(110, 430), r.randf_range(0.6, 1.5), r.randf_range(2, 5.5), [Color(1.0, 0.82, 0.35), Color(1.0, 0.93, 0.72), Color(0.98, 0.66, 0.25)][i % 3]])

func _draw_fx() -> void:
	if calm:
		_draw_glow(_span(CALM.title, CALM.names) * (1.0 - _span(CALM.names, end_at)))
		return
	if now < FALL + 1.6: _draw_gust()
	if now >= LAND and now < LAND + 0.95: _draw_landing()
	if now >= GLASS and now < GLASS_IN + 0.55: _draw_glazing()
	if not hero.is_empty() and now > title_at: _draw_title(now - title_at)

func _draw_gust() -> void:
	for streak in _streaks:
		var u: float = (now - streak.at) / 0.62
		if u <= 0.0 or u >= 1.0: continue
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var head := lerpf(-60, _view.x + 300, u)
		for j in 12:
			var x: float = head - streak.length * j / 11.0
			points.append(Vector2(x, streak.y + streak.bend * sin(x * 0.011)))
			colors.append(Color(0.88, 0.94, 0.95, 0.30 * (1.0 - j / 11.0) * sin(u * PI)))
		_fx.draw_polyline_colors(points, colors, 2.0, true)
	for speck in _specks:
		var u: float = (now - speck[0]) / speck[1]
		if u <= 0.0 or u >= 1.0: continue
		var s: float = u * speck[1]
		var at: Vector2 = speck[2] + Vector2(speck[3] * s * (0.35 + 0.65 * u), 22 * sin(speck[6] + s * 7.0) * u - speck[4] * s)
		var alpha := (1.0 - u) * minf(1.0, u * 9.0)
		_fx.draw_rect(Rect2(at, Vector2(speck[5], speck[5])), Color(0.78, 0.73, 0.63, 0.75 * alpha))
		if speck[7]: _fx.draw_circle(at, 10 + 30 * u, Color(0.70, 0.66, 0.58, 0.055 * alpha))

## Dust squeezed out along both sides and off the top, and chips off the landing.
func _draw_landing() -> void:
	var u := (now - LAND) / 0.95
	var s := u * 0.95
	for puff in _puffs:
		var at: Vector2 = puff[0] + puff[1] * _ease_out(u) - Vector2(0, puff[2] * u)
		for ring in 4: _fx.draw_circle(at, puff[3] * (1.0 + 1.6 * u) * (1.0 - ring * 0.22), Color(0.76, 0.71, 0.61, 0.048 * (1.0 - u)))
	for chip in _chips:
		_fx.draw_rect(Rect2(chip[0] + chip[1] * s + Vector2(0, 420 * s * s), Vector2(3, 3)), Color(0.85, 0.78, 0.62, 0.9 * (1.0 - u)))

## The glass's leading edge, then a shine across it as it locks.
func _draw_glazing() -> void:
	if now < GLASS_IN:
		var x := _back.position.x + _back.size.x * (1.0 - _slide())
		_fx.draw_rect(Rect2(x, _back.position.y, 3, _back.size.y), Color(0.9, 1, 1, 0.85))
		_fx.draw_rect(Rect2(x + 3, _back.position.y, minf(10, _back.end.x - x - 3), _back.size.y), Color(0.8, 1, 1, 0.16))
		return
	var u := (now - GLASS_IN) / 0.55
	var slant := _back.size.y
	var inside := PackedVector2Array([_back.position, Vector2(_back.end.x, _back.position.y), _back.end, Vector2(_back.position.x, _back.end.y)])
	var x := lerpf(_back.position.x - 150, _back.end.x + slant, u)
	for band in [[0.0, 90.0, 0.22], [120.0, 26.0, 0.32]]:
		var from: float = x + band[0]
		var shine := PackedVector2Array([Vector2(from, _back.position.y), Vector2(from + band[1], _back.position.y), Vector2(from + band[1] - slant, _back.end.y), Vector2(from - slant, _back.end.y)])
		for piece in Geometry2D.intersect_polygons(shine, inside): _fx.draw_colored_polygon(piece, Color(0.92, 1, 1, band[2] * sin(u * PI)))

func _draw_glow(amount: float) -> void:
	if hero.is_empty() or amount <= 0.0: return
	for i in 8: _fx.draw_circle(_title_spot, 96.0 - i * 10.0, Color(1, 0.88, 0.5, 0.035 * amount))

## The title: rays, a ring and sparks.
func _draw_title(u: float) -> void:
	if u > 2.6: return
	var fade := minf(1.0, u * 8.0) * (1.0 - clampf((u - 1.2) / 1.4, 0.0, 1.0))
	if soft:
		_draw_glow(minf(1.0, u * 2.0) * fade)
	else:
		for i in 12:
			var angle := TAU * i / 12.0 + u * 0.55
			var half := 0.085 if i % 2 else 0.05
			var reach := (150.0 if i % 2 else 112.0) * _ease_out(u * 2.2)
			_fx.draw_polygon(PackedVector2Array([_title_spot, _title_spot + Vector2.from_angle(angle - half) * reach, _title_spot + Vector2.from_angle(angle + half) * reach]),
				PackedColorArray([Color(1, 0.88, 0.5, 0.55 * fade), Color(1, 0.8, 0.4, 0), Color(1, 0.8, 0.4, 0)]))
		if u < 0.6: _fx.draw_arc(_title_spot, 30 + 260 * _ease_out(u / 0.6), 0, TAU, 64, Color(1, 0.93, 0.7, 0.8 * (1 - u / 0.6)), 5.0 * (1 - u / 0.6) + 1, true)
	for spark in _sparks:
		var s: float = u / spark[1]
		if s >= 1.0: continue
		_fx.draw_rect(Rect2(_title_spot + spark[0] * (1 - exp(-2.4 * u)) / 2.4 + Vector2(0, 150 * u * u), Vector2(spark[2], spark[2])), Color(spark[3], 1.0 - s))

# ---- What is heard

## The scene's sounds, all the game's own, at the effects level.
func _score() -> void:
	if calm:
		_sounds = [[CALM.glass_in, "sound.ball_mod.title_weld", -9.0, 1.2], [CALM.lamps, "awards/goal_tick", -5.0, 1.0], [CALM.title, "awards/award_reveal", -4.0, 1.0]]
		if hero.is_empty(): _sounds.pop_back()
	else:
		_sounds = [[GUST - 0.03, "awards/award_whoosh", -4.0, 0.8], [0.72, "awards/award_whoosh", -8.0, 0.95],
			[1.42, "pin_wood", -6.0, 0.6], [1.50, "pin_wood", -6.0, 0.7], [1.60, "pin_wood", -6.0, 0.55], [1.70, "pin_wood", -6.0, 0.65],
			[1.80, "awards/award_whoosh", -3.0, 0.55], [LAND, "sound.ball.wrecking", 2.0, 0.55], [LAND, "pin_wood", 0.0, 0.4], [LAND + 0.21, "pin_wood", -9.0, 0.5]]
		for i in 3: _sounds.append([SETTLE + 0.16 + 0.05 * i, "pin_wood", -12.0, 1.1 + 0.1 * i])
		_sounds.append_array([[GLASS + 0.07, "awards/award_whoosh", -10.0, 1.35], [GLASS_IN, "sound.ball_mod.title_weld", -7.0, 1.2]])
		var first_won := true
		for piece in _pieces:
			if piece.key == hero: continue
			_sounds.append([LAMPS + _gap * piece.order, "awards/goal_tick", -5.0, 1.0 + 0.04 * piece.order])
			if piece.won and first_won: _sounds.append([LAMPS + _gap * piece.order, "sound.pin.bell", -12.0, 1.2])
			if piece.won: first_won = false
			else: _sounds.append([names_at + 0.075 * piece.order, "ui_select", -2.0, 1.0 + 0.02 * piece.order])
		if not hero.is_empty(): _sounds.append_array([[title_at - 0.03, "awards/award_reveal", -1.0, 1.0], [title_at, "awards/confetti_pop", -6.0, 1.0]])
		_sounds.sort_custom(func(a, b): return a[0] < b[0])
	for sound in _sounds: sound[1] = load(AUDIO + sound[1] + ".wav") # before the scene starts, not in it
	for i in 8:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)

func _play(sound: Array) -> void:
	played += 1
	var level := float(_club.settings.get("sound_volume", 0.65))
	if bool(_club.settings.get("sound_muted", false)) or level <= 0.0: return
	var voice: AudioStreamPlayer = _voices[played % _voices.size()]
	for other in _voices:
		if not other.playing: voice = other
	voice.stream = sound[1]
	voice.pitch_scale = sound[3]
	voice.volume_db = linear_to_db(maxf(level * 0.5, 0.0001)) + float(sound[2]) # as the award ceremony's effects
	voice.play()
