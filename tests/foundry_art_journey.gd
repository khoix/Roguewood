extends "res://tests/backdrop_journey.gd"
## J22L06ART (E22-L06, W20-12, shard: art): Foundry's art in the real game, as J22L05ART
## shows Spectral's. With the Foundry League's content (--content=foundry):
## - every stage (Divisions 1-8 and the Championship): the painted room (Nano) on the
##   back wall, Foundry's own sign, the soot-and-ember alley around the lane, the foundry
##   flank following the room; no collision in the dressing; portrait and landscape;
## - the lane finishes for House Oil, the Rolling Mill and the Slag Heap (with lumps);
## - the pins and balls in play: the Boiler, Tempered, Detonator and Crucible Pins racked
##   on the lane (a close capture), and the Counterweight, the Wrecking Ball and the
##   Cannonball armed from the hand (each takes its own material; a close capture), the
##   last with Hot Iron's brand glowing on a House Ball;
## - the items' icons and cards at game sizes (the shop's 64 px tile, the inspector's
##   160 px card) in their frames: pack 1's six, pack 2's other 27 (W20-15) and the
##   Foundry and Forge Kits (G8);
## - the twenty celebrations (their final tableaux), the five rivals in six poses, the
##   plaques, the trophy and the three mastery ribbons (W20-15).
## Captures are for the owner and are never committed.
const LeagueTheme = preload("res://src/presentation/league_theme.gd")
const PinIdentity = preload("res://src/presentation/pin_identity.gd")
const Assets = preload("res://src/presentation/item_assets.gd")
const RivalArt = preload("res://src/presentation/rival_art.gd")
const Deck = preload("res://src/rules/card_deck.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const ITEMS := ["ball.counterweight", "pin.tempered", "pin.detonator", "pin.boiler", "charm.molten_core", "pin.crucible"]
# W20-15 (AV-FO2): pack 2, the mastery ribbons and the kits (G8).
const ITEMS_2 := ["ball.wrecking", "ball.cannonball", "ball_mod.lead_core", "ball_mod.hot_iron", "ball_mod.flux_coat", "ball_mod.shrapnel_coat",
	"pin_mod.lead_weight", "pin_mod.rivet", "pin_mod.heat_sink", "pin_mod.hairline_crack", "consumable.powder_keg", "consumable.quench",
	"consumable.hard_hat", "consumable.blowdown", "shop_upgrade.smelter", "shop_upgrade.pattern_shop", "charm.blast_radius", "charm.dead_weight",
	"charm.clean_hit", "charm.safety_valve", "charm.momentum", "charm.heavy_duty", "charm.chain_reaction", "charm.powder_room",
	"charm.redline", "charm.pressure_cooker", "charm.overtime_shift"]
const RIBBONS := ["heavy_hitter", "demolition", "under_pressure"]
const KITS := ["kit.foundry", "kit.forge"]
const RIVALS := ["rival.gauge", "rival.iron_mae", "rival.glassjaw", "rival.foreman_kole", "rival.iron_mae_champion"]
const MOODS := ["entrance", "confident", "impressed", "threatened", "defeated", "victorious"]
var lab: Node

func _run() -> void:
	root.size = Vector2i(540, 960)
	var scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait(func(): return scene.get("enter") != null and scene.enter.is_visible_in_tree())
	for i in 5: await process_frame
	_check(scene.content.id == "foundry", "the Foundry League's content (%s)" % scene.content.id)
	scene._begin_attempt(1)
	_check(await _wait(func(): return scene.lab != null and scene.lab.state == "aim"), "foundry: the match reaches aim")
	lab = scene.lab
	_check(lab.league_theme != null and lab.league_theme.manifest.league_id == "league.foundry", "foundry: the Foundry theme is on")
	for i in 45: await process_frame
	await _stages()
	await _lanes()
	await _in_play()
	await _sheets()
	if failures.is_empty(): print("ROGUEWOOD_FOUNDRY_ART_OK")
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
		var expected := "environment.league.foundry." + ("championship" if spec[1] else "division_%02d" % spec[0])
		var room: Node3D = lab.league_theme.environment
		_check(room != null and room.get_meta("environment_id", "") == expected and room.get_node_or_null("FoundryBackdrop") != null, "foundry %s: the painted room %s" % [key, expected])
		var sign: MeshInstance3D = room.get_node_or_null("DivisionSign") if room != null else null
		_check(sign != null and int((sign.material_override as ShaderMaterial).get_shader_parameter("style")) == 5, "foundry %s: Foundry's own sign" % key)
		_check(lab.alley != null and lab.alley.league == "foundry" and lab.alley.get_child_count() > 0
			and lab.alley.find_children("*", "CollisionObject3D", true, false).is_empty(), "foundry %s: the alley is Foundry's, with no collision" % key)
		_check(lab.backdrop.get_meta("backdrop_id", "") == "backdrop.ui.foundry.normal" and lab.backdrop.division == spec[0] and lab.backdrop.championship == spec[1],
			"foundry %s: the foundry flank follows the room" % key)
		lab.backdrop.phase = 7.0
		for size in [Vector2i(540, 960), Vector2i(1280, 720)]:
			root.size = size
			for i in 6: await process_frame
			var image := await _shot()
			if size.x == 540: pictures[key] = image
			if _rendered() and not artifact_dir.is_empty(): image.save_png(artifact_dir.path_join("foundry_%s_%s.png" % [key, "portrait" if size.x == 540 else "landscape"]))
	root.size = Vector2i(540, 960)
	if _rendered():
		_check(_changed_share(pictures.d1, pictures.d8c) > 0.02, "foundry: Division 1 and the Championship look different")

func _lanes() -> void:
	for condition in ["lane_condition.house_oil", "lane_condition.rolling_mill", "lane_condition.slag_heap"]:
		var visual: String = lab.league_theme.dress_lane(lab.lane, condition)
		_check(visual == "lane_visual." + condition, "foundry: %s wears its finish (%s)" % [condition, visual])
		if condition == "lane_condition.slag_heap": # this match's lumps, as a Slag Heap match lays them
			LeagueTheme.show_slag(lab.lane, Lane.slag_lumps(hash([lab.equipment_seed, "match.foundry_d3_feature"])))
		for i in 4: await process_frame
		await _capture("foundry_lane_" + condition.trim_prefix("lane_condition."))

func _in_play() -> void:
	lab.dress_stage(3, false)
	for i in 6: await process_frame
	var racked := {1: "pin.boiler", 2: "pin.tempered", 3: "pin.detonator", 5: "pin.crucible", 6: "pin.tempered"}
	for position in racked:
		var pin: RigidBody3D = lab.lane.pins.get(position)
		_check(pin != null and PinIdentity.dress(pin, racked[position]) and pin.get_meta("art_item_id", "") == racked[position], "foundry: the %s takes its in-play look" % racked[position])
	# A close look at the rack: the camera moves in for the capture and goes back.
	if _rendered():
		var camera: Transform3D = lab._camera.transform
		var head: Vector3 = lab.lane.pins[1].global_position
		lab._camera.position = head + Vector3(0.0, 0.35, 1.1)
		lab._camera.look_at(head + Vector3(0, 0.1, -0.3))
		for i in 6: await process_frame
		await _capture("foundry_in_play_pins")
		lab._camera.transform = camera
	# Each ball arms from the hand (its card's own button), as a player arms it, and the
	# aim ball takes its in-play look. Fixture (logged): the deck is that one ball card.
	for ball_id in ["ball.counterweight", "ball.wrecking", "ball.cannonball", "ball.splitter", "ball.spark"]:
		for key in lab.run.cards.keys(): lab.run.cards.erase(key)
		_check(lab.run.place(ball_id, 0, "card:new").is_empty(), "foundry: a %s card joins the deck" % ball_id)
		var uid: String = lab.run.cards.keys()[0]
		lab.equipment = Deck.create_with(lab.run.deck_cards(), 1)
		lab.equipment.start_frame()
		lab.armed_ball = ""
		lab._refresh_hand()
		print("J22L06ART fixture: the hand is one %s card (%s)" % [ball_id, uid])
		var button = lab.card_hand.button_for(uid)
		_check(button != null, "foundry: the %s card is in the hand" % ball_id)
		if button == null: continue
		button.pressed.emit()
		for i in 8: await process_frame
		_check(lab.armed_ball == uid and lab.lane.aim_ball.get_meta("art_item_id", "") == ball_id, "foundry: the armed %s dresses the aim ball (%s)" % [ball_id, lab.lane.aim_ball.get_meta("art_item_id", "")])
		var mesh: MeshInstance3D = null
		for child in lab.lane.aim_ball.get_children():
			if child is MeshInstance3D: mesh = child; break
		_check(mesh != null and mesh.material_override == Assets.slot(ball_id, "in_play"), "foundry: the %s takes its in-play look" % ball_id)
		await _ball_capture("foundry_in_play_" + ball_id.trim_prefix("ball."))
	await _capture("foundry_spark_armed") # BALL-LOOKS: the Spark Ball as the player sees it, over its card
	# Hot Iron on a House Ball: its card's modification puts the brand on the ball.
	for key in lab.run.cards.keys(): lab.run.cards.erase(key)
	_check(lab.run.place("ball.house", 0, "card:new").is_empty(), "foundry: a House Ball card joins the deck")
	var branded: String = lab.run.cards.keys()[0]
	lab.run.cards[branded].mod = "ball_mod.hot_iron"
	lab.equipment = Deck.create_with(lab.run.deck_cards(), 1)
	lab.equipment.start_frame()
	lab.armed_ball = ""
	lab._refresh_hand()
	print("J22L06ART fixture: the hand is one House Ball card with Hot Iron (%s)" % branded)
	lab.card_hand.button_for(branded).pressed.emit()
	for i in 8: await process_frame
	var brand: Node3D = lab.lane.aim_ball.get_node_or_null("ModificationOverlay")
	_check(brand != null and brand.item_id == "ball_mod.hot_iron" and brand.get_node_or_null("Brand") != null, "foundry: Hot Iron's brand glows on its ball")
	await _ball_capture("foundry_in_play_hot_iron")

## The armed ball close to, as the rack above: the camera moves in for the capture and goes back.
func _ball_capture(label: String) -> void:
	if not _rendered(): return
	var camera: Transform3D = lab._camera.transform
	var ball: Vector3 = lab.lane.aim_ball.global_position
	lab._camera.position = ball + Vector3(0.0, 0.16, 0.52)
	lab._camera.look_at(ball + Vector3(0, 0.02, 0))
	for i in 6: await process_frame
	await _capture(label)
	lab._camera.transform = camera

## Sheets of 2D art drawn over the game (a CanvasLayer on top), each captured.
func _sheets() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var sheet := ColorRect.new()
	sheet.color = Color("1a1210")
	sheet.size = Vector2(root.size)
	layer.add_child(sheet)
	# The items at game sizes: the shop tile (64) and the inspector card (160), framed;
	# one sheet per art pack.
	await _item_sheet(sheet, ITEMS, "foundry_items_game_sizes")
	await _item_sheet(sheet, ITEMS_2.slice(0, 15), "foundry_items_game_sizes_2")
	await _item_sheet(sheet, ITEMS_2.slice(15) + KITS, "foundry_items_game_sizes_3")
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
		_check(card.texture != null and icon.texture != null and frame.get_theme_stylebox("panel") is StyleBoxFlat, "foundry: %s's card, icon and frame" % id)
	await _capture(capture)
	_clear(sheet)

func _sheet_rest(sheet: Control, layer: CanvasLayer) -> void:
	# The twenty celebrations, their final tableaux: the strikes and spares, then the rivals'.
	var paths: Array = lab.league_theme.manifest.celebrations.strike + lab.league_theme.manifest.celebrations.spare
	var bosses: Array = []
	for rival in RIVALS: bosses += lab.league_theme.manifest.celebrations.boss_defeated[rival]
	var names := {"rival.gauge": "Gauge", "rival.iron_mae": "Iron Mae", "rival.glassjaw": "Glassjaw", "rival.foreman_kole": "Foreman Kole",
		"rival.iron_mae_champion": "Iron Mae, Foundry Champion"}
	_check(paths.size() == 10 and bosses.size() == 10, "foundry: five strikes, five spares and two per rival (%d, %d)" % [paths.size(), bosses.size()])
	for set in [[paths, "foundry_celebrations", false], [bosses, "foundry_celebrations_2", true]]:
		for i in set[0].size():
			var node: Control = (load(set[0][i]) as PackedScene).instantiate()
			sheet.add_child(node)
			node.scale = Vector2(1, 1)
			node.position = Vector2(8 + (i % 2) * 262, 8 + (i / 2) * 100)
			var rival: String = RIVALS[i / 2] if set[2] else ""
			node.play({"rival_id": rival, "rival_name": names.get(rival, ""), "reduced_motion": true})
			_check(node.variant != "" and node.size == Vector2(252, 90), "foundry: %s plays" % String(set[0][i]).get_file())
		for i in 4: await process_frame
		await _capture(set[1])
		_clear(sheet)
	# The five rivals in their six poses, the plaques and the trophy.
	for r in RIVALS.size():
		for m in MOODS.size():
			var pose := TextureRect.new()
			pose.texture = RivalArt.portrait(RIVALS[r], MOODS[m])
			pose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pose.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pose.position = Vector2(8 + m * 86, 8 + r * 96)
			pose.size = Vector2(84, 84)
			sheet.add_child(pose)
			_check(pose.texture != null, "foundry: %s %s" % [RIVALS[r], MOODS[m]])
		var plaque := TextureRect.new()
		plaque.texture = load("res://assets/clubhouse/plaque.%s.png" % RIVALS[r].trim_prefix("rival."))
		plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plaque.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plaque.position = Vector2(8 + r * 106, 500)
		plaque.size = Vector2(100, 100)
		sheet.add_child(plaque)
		_check(plaque.texture != null, "foundry: %s's plaque" % RIVALS[r])
	var trophy := TextureRect.new()
	trophy.texture = load("res://assets/clubhouse/trophy.foundry.png")
	trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.position = Vector2(175, 605)
	trophy.size = Vector2(190, 190)
	sheet.add_child(trophy)
	_check(trophy.texture != null, "foundry: the trophy")
	# The mastery ribbons, as the Clubhouse loads them (ribbon.<goal>).
	for i in RIBBONS.size():
		var ribbon := TextureRect.new()
		ribbon.texture = load("res://assets/clubhouse/ribbon.%s.png" % RIBBONS[i])
		ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ribbon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ribbon.position = Vector2(20 + i * 176, 800)
		ribbon.size = Vector2(150, 150)
		sheet.add_child(ribbon)
		_check(ribbon.texture != null, "foundry: the %s ribbon" % RIBBONS[i])
	await _capture("foundry_rivals_plaques_trophy")
	layer.queue_free()

func _clear(sheet: Control) -> void:
	for child in sheet.get_children():
		sheet.remove_child(child)
		child.queue_free()
