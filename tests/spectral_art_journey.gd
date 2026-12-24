extends "res://tests/backdrop_journey.gd"
## J22L05ART (E22-L05, W19-11, shard: art): Spectral's art in the real game, as J22L04ART
## shows Royal's. With the Spectral League's content (--content=spectral):
## - every stage (Divisions 1-8 and the Championship): the painted room (Nano) on the
##   back wall, Spectral's own sign, the silver-and-indigo alley around the lane, the
##   manor flank following the room; no collision in the dressing; portrait and landscape;
## - the lane finishes for House Oil, the Mirror Line and the Ghost Line;
## - the pins and balls in play: the Frost, Phantom and Bell Pins racked on the lane (a
##   close capture) and the Revenant, Spectre and Wraith Balls armed from the hand (each
##   takes its own material);
## - the items' icons and cards at game sizes (the shop's 64 px tile, the inspector's
##   160 px card) in their frames: pack 1's six, pack 2's other 22 (W19-13) and the
##   Spectral and Séance Kits (G8);
## - the eighteen celebrations (their final tableaux), the four rivals in six poses
##   (Wisp from Codex's one-off sheet, owner 2026-12-14), the plaques, the trophy and
##   the three mastery ribbons (W19-13).
## Captures are for the owner and are never committed.
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const PinIdentity = preload("res://src/presentation/pin_identity.gd")
const Assets = preload("res://src/presentation/item_assets.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
const Deck = preload("res://src/rules/card_deck.gd")
const ITEMS := ["ball.revenant", "ball.spectre", "charm.requiem", "pin.frost", "pin.phantom", "pin.bell"]
# W19-13 (AV-SP2): pack 2, the mastery ribbons and the kits (G8).
const ITEMS_2 := ["ball.wraith", "ball_mod.phase_coat", "ball_mod.second_echo", "consumable.ghost_step",
	"consumable.echo_call", "consumable.changeling", "consumable.still_air", "consumable.apparition",
	"charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight",
	"charm.vigil", "charm.ouija_ball", "shop_upgrade.clairvoyance", "shop_upgrade.wake_the_dead",
	"charm.choir", "charm.bell_tower", "charm.vow_of_silence", "charm.stillness", "charm.ember", "charm.wick"]
const RIBBONS := ["echo_chamber", "unbroken_silence", "last_light"]
const KITS := ["kit.spectral", "kit.seance"]
const RIVALS := ["rival.hush", "rival.winter_widow", "rival.wisp", "rival.winter_widow_champion"]
const MOODS := ["entrance", "confident", "impressed", "threatened", "defeated", "victorious"]
var lab: Node

func _run() -> void:
	root.size = Vector2i(540, 960)
	var scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait(func(): return scene.get("enter") != null and scene.enter.is_visible_in_tree())
	for i in 5: await process_frame
	_check(scene.content.id == "spectral", "the Spectral League's content (%s)" % scene.content.id)
	scene._begin_attempt(1)
	_check(await _wait(func(): return scene.lab != null and scene.lab.state == "aim"), "spectral: the match reaches aim")
	lab = scene.lab
	_check(lab.league_theme != null and lab.league_theme.manifest.league_id == "league.spectral", "spectral: the Spectral theme is on")
	for i in 45: await process_frame
	await _stages()
	await _lanes()
	await _in_play()
	await _sheets()
	if failures.is_empty(): print("ROGUEWOOD_SPECTRAL_ART_OK")
	quit(0 if failures.is_empty() else 1)

func _capture(label: String) -> void:
	var image := await _shot()
	if artifact_dir.is_empty() or not _rendered(): return
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "cannot capture " + label)

func _stages() -> void:
	var pictures := {}
	for spec in [[1, false], [2, false], [3, false], [4, false], [5, false], [6, false], [7, false], [8, false], [8, true]]:
		lab.dress_stage(spec[0], spec[1])
		var key := "d%d%s" % [spec[0], "c" if spec[1] else ""]
		var expected := "environment.league.spectral." + ("championship" if spec[1] else "division_%02d" % spec[0])
		var room: Node3D = lab.league_theme.environment
		_check(room != null and room.get_meta("environment_id", "") == expected and room.get_node_or_null("SpectralBackdrop") != null, "spectral %s: the painted room %s" % [key, expected])
		var sign: MeshInstance3D = room.get_node_or_null("DivisionSign") if room != null else null
		_check(sign != null and int((sign.material_override as ShaderMaterial).get_shader_parameter("style")) == 4, "spectral %s: Spectral's own sign" % key)
		_check(lab.alley != null and lab.alley.league == "spectral" and lab.alley.get_child_count() > 0
			and lab.alley.find_children("*", "CollisionObject3D", true, false).is_empty(), "spectral %s: the alley is Spectral's, with no collision" % key)
		_check(lab.backdrop.get_meta("backdrop_id", "") == "backdrop.ui.spectral.normal" and lab.backdrop.division == spec[0] and lab.backdrop.championship == spec[1],
			"spectral %s: the manor flank follows the room" % key)
		lab.backdrop.phase = 7.0
		for size in [Vector2i(540, 960), Vector2i(1280, 720)]:
			root.size = size
			for i in 6: await process_frame
			var image := await _shot()
			if size.x == 540: pictures[key] = image
			if _rendered() and not artifact_dir.is_empty(): image.save_png(artifact_dir.path_join("spectral_%s_%s.png" % [key, "portrait" if size.x == 540 else "landscape"]))
	root.size = Vector2i(540, 960)
	if _rendered():
		_check(_changed_share(pictures.d1, pictures.d8c) > 0.02, "spectral: Division 1 and the Championship look different")

func _lanes() -> void:
	for condition in ["lane_condition.house_oil", "lane_condition.mirror", "lane_condition.ghost_line"]:
		var visual: String = lab.league_theme.dress_lane(lab.lane, condition)
		_check(visual == "lane_visual." + condition, "spectral: %s wears its finish (%s)" % [condition, visual])
		for i in 4: await process_frame
		await _capture("spectral_lane_" + condition.trim_prefix("lane_condition."))

func _in_play() -> void:
	lab.dress_stage(3, false)
	for i in 6: await process_frame
	var racked := {1: "pin.bell", 2: "pin.frost", 3: "pin.phantom", 5: "pin.frost", 6: "pin.phantom"}
	for position in racked:
		var pin: RigidBody3D = lab.lane.pins.get(position)
		_check(pin != null and PinIdentity.dress(pin, racked[position]) and pin.get_meta("art_item_id", "") == racked[position], "spectral: the %s takes its in-play look" % racked[position])
	# A close look at the rack: the camera moves in for the capture and goes back.
	if _rendered():
		var camera: Transform3D = lab._camera.transform
		var head: Vector3 = lab.lane.pins[1].global_position
		lab._camera.position = head + Vector3(0.0, 0.35, 1.1)
		lab._camera.look_at(head + Vector3(0, 0.1, -0.3))
		for i in 6: await process_frame
		await _capture("spectral_in_play_pins")
		lab._camera.transform = camera
	# Each ball arms from the hand (its card's own button), as a player arms it, and the
	# aim ball takes its in-play look. Fixture (logged): the deck is that one ball card.
	for ball_id in ["ball.revenant", "ball.spectre", "ball.wraith", "ball.ghost"]:
		for key in lab.run.cards.keys(): lab.run.cards.erase(key)
		_check(lab.run.place(ball_id, 0, "card:new").is_empty(), "spectral: a %s card joins the deck" % ball_id)
		var uid: String = lab.run.cards.keys()[0]
		lab.equipment = Deck.create_with(lab.run.deck_cards(), 1)
		lab.equipment.start_frame()
		lab.armed_ball = ""
		lab._refresh_hand()
		print("J22L05ART fixture: the hand is one %s card (%s)" % [ball_id, uid])
		var button = lab.card_hand.button_for(uid)
		_check(button != null, "spectral: the %s card is in the hand" % ball_id)
		if button == null: continue
		button.pressed.emit()
		for i in 8: await process_frame
		_check(lab.armed_ball == uid and lab.lane.aim_ball.get_meta("art_item_id", "") == ball_id, "spectral: the armed %s dresses the aim ball (%s)" % [ball_id, lab.lane.aim_ball.get_meta("art_item_id", "")])
		var mesh: MeshInstance3D = null
		for child in lab.lane.aim_ball.get_children():
			if child is MeshInstance3D: mesh = child; break
		_check(mesh != null and mesh.material_override == Assets.slot(ball_id, "in_play"), "spectral: the %s takes its in-play look" % ball_id)
		await _capture("spectral_in_play_" + ball_id.trim_prefix("ball."))

## Sheets of 2D art drawn over the game (a CanvasLayer on top), each captured.
func _sheets() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var sheet := ColorRect.new()
	sheet.color = Color("0c1424")
	sheet.size = Vector2(root.size)
	layer.add_child(sheet)
	# The items at game sizes: the shop tile (64) and the inspector card (160), framed;
	# one sheet per art pack.
	await _item_sheet(sheet, ITEMS, "spectral_items_game_sizes")
	await _item_sheet(sheet, ITEMS_2.slice(0, 12), "spectral_items_game_sizes_2")
	await _item_sheet(sheet, ITEMS_2.slice(12) + KITS, "spectral_items_game_sizes_3")
	await _sheet_rest(sheet, layer)

func _item_sheet(sheet: Control, items: Array, capture: String) -> void:
	for i in items.size():
		var id: String = items[i]
		var frame := Panel.new()
		frame.add_theme_stylebox_override("panel", Assets.slot(id, "rarity_treatment") as StyleBox)
		frame.position = Vector2(8 + (i % 3) * 176, 8 + (i / 3) * 186)
		frame.size = Vector2(170, 180)
		sheet.add_child(frame)
		var card := TextureRect.new()
		card.texture = Assets.slot(id, "card") as Texture2D
		card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.position = Vector2(6, 6)
		card.size = Vector2(110, 110)
		frame.add_child(card)
		var icon := TextureRect.new()
		icon.texture = Assets.slot(id, "icon") as Texture2D
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(104, 112)
		icon.size = Vector2(64, 64)
		frame.add_child(icon)
		_check(card.texture != null and icon.texture != null and frame.get_theme_stylebox("panel") is StyleBoxFlat, "spectral: %s's card, icon and frame" % id)
	await _capture(capture)
	_clear(sheet)

func _sheet_rest(sheet: Control, layer: CanvasLayer) -> void:
	# The eighteen celebrations, their final tableaux, at 2x.
	var paths: Array = lab.league_theme.manifest.celebrations.strike + lab.league_theme.manifest.celebrations.spare
	for rival in RIVALS: paths += lab.league_theme.manifest.celebrations.boss_defeated[rival]
	var names := {"rival.hush": "The Hush", "rival.winter_widow": "The Winter Widow", "rival.wisp": "Wisp", "rival.winter_widow_champion": "The Winter Widow, Spectral Champion"}
	for i in paths.size():
		var node: Control = (load(paths[i]) as PackedScene).instantiate()
		sheet.add_child(node)
		node.scale = Vector2(1, 1)
		node.position = Vector2(8 + (i % 2) * 262, 8 + (i / 2) * 100)
		var rival: String = RIVALS[(i - 10) / 2] if i >= 10 else ""
		node.play({"rival_id": rival, "rival_name": names.get(rival, ""), "reduced_motion": true})
		_check(node.variant != "" and node.size == Vector2(252, 90), "spectral: %s plays" % String(paths[i]).get_file())
	for i in 4: await process_frame
	await _capture("spectral_celebrations")
	_clear(sheet)
	# The four rivals in their six poses, the plaques and the trophy.
	for r in RIVALS.size():
		for m in MOODS.size():
			var pose := TextureRect.new()
			pose.texture = RivalArt.portrait(RIVALS[r], MOODS[m])
			pose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pose.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pose.position = Vector2(8 + m * 86, 8 + r * 96)
			pose.size = Vector2(84, 84)
			sheet.add_child(pose)
			_check(pose.texture != null, "spectral: %s %s" % [RIVALS[r], MOODS[m]])
		var plaque := TextureRect.new()
		plaque.texture = load("res://assets/clubhouse/plaque.%s.png" % RIVALS[r].trim_prefix("rival."))
		plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plaque.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plaque.position = Vector2(8 + r * 130, 400)
		plaque.size = Vector2(124, 124)
		sheet.add_child(plaque)
	var trophy := TextureRect.new()
	trophy.texture = load("res://assets/clubhouse/trophy.spectral.png")
	trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.position = Vector2(170, 540)
	trophy.size = Vector2(200, 200)
	sheet.add_child(trophy)
	_check(trophy.texture != null, "spectral: the trophy")
	# The mastery ribbons, as the Clubhouse loads them (ribbon.<goal>).
	for i in RIBBONS.size():
		var ribbon := TextureRect.new()
		ribbon.texture = load("res://assets/clubhouse/ribbon.%s.png" % RIBBONS[i])
		ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ribbon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ribbon.position = Vector2(20 + i * 176, 750)
		ribbon.size = Vector2(160, 160)
		sheet.add_child(ribbon)
		_check(ribbon.texture != null, "spectral: the %s ribbon" % RIBBONS[i])
	await _capture("spectral_rivals_plaques_trophy")
	layer.queue_free()

func _clear(sheet: Control) -> void:
	for child in sheet.get_children():
		sheet.remove_child(child)
		child.queue_free()
