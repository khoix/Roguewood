extends "res://tests/salvage_c23_journey.gd"
## AV-S1 collection evidence through real Clubhouse controls; no inventory fixture.
const Assets = preload("res://src/presentation/item_assets.gd")
func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _focus_accept(scene.clubhouse.tab_buttons.binder)
	for id in SPINE:
		await _focus_accept(scene.clubhouse.filter_button(id.get_slice(".", 0)))
		var card = scene.clubhouse.entry_button(id)
		_check(card != null, "Binder entry exists: " + id)
		if card == null: continue
		_check(not card.art_pending and card.art.texture == Assets.slot(id, "card"), "Binder card displays resolved identity: " + id)
		await _focus_accept(card)
		for i in 8: await process_frame
		_check(scene.clubhouse.selected_item == id and scene.clubhouse.binder_preview.visible, "native Binder selects " + id)
		_check(Assets.slot(id, "card") is Texture2D, "resolved painted card: " + id)
		await _binder_capture("s1_binder_" + id.replace(".", "_"))
		await _focus_accept(scene.clubhouse.preview_close)
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S1_BINDER_OK")
	quit(0 if failures.is_empty() else 1)

func _binder_capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(artifact_dir.path_join(label + ".png")) == OK, "capture " + label)
