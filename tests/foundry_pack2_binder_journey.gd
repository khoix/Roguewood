extends "res://tests/salvage_c24_journey.gd"
## JAVFO2B (W20-15, AV-FO2; as JAVSP2B): Foundry's art pack 2 in the Clubhouse Binder,
## through the real Clubhouse controls, with no inventory fixture. Every pack-2 item and
## both Foundry kits show their painted card (not the "art to come" mark); four open
## in the Binder's preview, which fits the screen, in portrait and landscape.
const Assets = preload("res://src/presentation/item_assets.gd")
const PACK2 := ["ball.wrecking", "ball.cannonball", "ball_mod.lead_core", "ball_mod.hot_iron", "ball_mod.flux_coat", "ball_mod.shrapnel_coat",
	"pin_mod.lead_weight", "pin_mod.rivet", "pin_mod.heat_sink", "pin_mod.hairline_crack", "consumable.powder_keg", "consumable.quench",
	"consumable.hard_hat", "consumable.blowdown", "shop_upgrade.smelter", "shop_upgrade.pattern_shop", "charm.blast_radius", "charm.dead_weight",
	"charm.clean_hit", "charm.safety_valve", "charm.momentum", "charm.heavy_duty", "charm.chain_reaction", "charm.powder_room",
	"charm.redline", "charm.pressure_cooker", "charm.overtime_shift", "kit.foundry", "kit.forge"]
const OPENED := ["kit.foundry", "kit.forge", "ball.wrecking", "charm.powder_room"]

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _focus_accept(scene.clubhouse.tab_buttons.binder)
	for id in PACK2:
		await _focus_accept(scene.clubhouse.filter_button(id.get_slice(".", 0)))
		var card = scene.clubhouse.entry_button(id)
		_check(card != null and not card.art_pending and card.art.texture == Assets.slot(id, "card"), "the Binder shows %s's painted card" % id)
	for portrait in [true, false]:
		root.size = PORTRAIT if portrait else Vector2i(1280, 720)
		for i in 8: await process_frame
		for id in OPENED:
			await _focus_accept(scene.clubhouse.filter_button(id.get_slice(".", 0)))
			var card = scene.clubhouse.entry_button(id)
			if card == null: continue
			await _focus_accept(card)
			for i in 8: await process_frame
			_check(scene.clubhouse.selected_item == id and scene.clubhouse.binder_preview.visible, "the Binder opens " + id)
			var bounds: Rect2 = scene.clubhouse.preview_panel.get_global_rect()
			_check(scene.get_viewport_rect().grow(1).encloses(bounds), "the preview fits the screen: " + id)
			await _binder_capture("fo2_binder_" + id.replace(".", "_") + ("_portrait" if portrait else "_landscape"))
			await _focus_accept(scene.clubhouse.preview_close)
			_check(not scene.clubhouse.binder_preview.visible, "Close returns to the Binder: " + id)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_FOUNDRY_PACK2_BINDER_OK")
	quit(0 if failures.is_empty() else 1)

func _binder_capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(artifact_dir.path_join(label + ".png")) == OK, "capture " + label)
