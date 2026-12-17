extends "res://tests/salvage_c24_journey.gd"
## JAVSP2B (W19-13, AV-SP2; as JAVS4B): Spectral's art pack 2 in the Clubhouse Binder,
## through the real Clubhouse controls, with no inventory fixture. Every pack-2 item and
## both Spectral kits show their painted card (not the "art to come" mark); four open
## in the Binder's preview, which fits the screen, in portrait and landscape.
const Assets = preload("res://src/presentation/item_assets.gd")
const PACK2 := ["ball.wraith", "ball_mod.phase_coat", "ball_mod.second_echo", "consumable.ghost_step",
	"consumable.echo_call", "consumable.changeling", "consumable.still_air", "consumable.apparition",
	"charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight",
	"charm.vigil", "charm.ouija_ball", "shop_upgrade.clairvoyance", "shop_upgrade.wake_the_dead",
	"charm.choir", "charm.bell_tower", "charm.vow_of_silence", "charm.stillness", "charm.ember", "charm.wick",
	"kit.spectral", "kit.seance"]
const OPENED := ["kit.spectral", "kit.seance", "ball.wraith", "consumable.still_air"]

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
			await _binder_capture("sp2_binder_" + id.replace(".", "_") + ("_portrait" if portrait else "_landscape"))
			await _focus_accept(scene.clubhouse.preview_close)
			_check(not scene.clubhouse.binder_preview.visible, "Close returns to the Binder: " + id)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_SPECTRAL_PACK2_BINDER_OK")
	quit(0 if failures.is_empty() else 1)

func _binder_capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(artifact_dir.path_join(label + ".png")) == OK, "capture " + label)
