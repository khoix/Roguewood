extends SceneTree
## AV-S5 (Claude, 2026-12-06): the eight mastery items' cards and 44/72 px icons, in the real CardView.
const Assets = preload("res://src/presentation/item_assets.gd")
const IDS = ["pin.alloy", "charm.mixed_bag", "pin_mod.shared", "consumable.rebuild", "charm.full_kit", "charm.mended", "charm.rust_proof", "charm.scrap_pile"]
var destination := ""
var failed := false
func _initialize() -> void: call_deferred("run")
func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): destination = arg.trim_prefix("--artifact-dir=")
	root.size = Vector2i(960, 540)
	root.content_scale_size = root.size
	for group in ceili(IDS.size() / 3.0):
		var bg := ColorRect.new()
		bg.color = Color("101820")
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		root.add_child(bg)
		for index in mini(3, IDS.size() - group * 3):
			var id: String = IDS[group * 3 + index]
			var card := preload("res://src/presentation/card_view.gd").new()
			bg.add_child(card)
			card.position = Vector2(35 + index * 310, 22)
			card.size = Vector2(270, 386)
			card.set_item(id)
			if card.art_pending: failed = true; push_error("Missing card " + id)
			for pixels in [44, 72]:
				var icon := TextureRect.new()
				icon.texture = Assets.slot(id, "icon") as Texture2D
				if icon.texture == null: failed = true
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				bg.add_child(icon)
				icon.position = Vector2(60 + index * 310 + (90 if pixels == 72 else 0), 435)
				icon.size = Vector2(pixels, pixels)
		for i in 20: await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(destination.path_join("identities_%d.png" % group)) != OK: failed = true
		root.remove_child(bg)
		bg.queue_free()
	if not failed: print("ROGUEWOOD_SALVAGE_S5_CONTACT_OK")
	quit(1 if failed else 0)
