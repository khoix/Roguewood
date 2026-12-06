extends RefCounted
## Read-only presentation adapter. Catalogue assets are paths, never gameplay data.
## Hand and shop views carry stable item_id (coordinator contract c611dea).
## Empty IDs intentionally have no artwork; display text is never an identifier.
static var _items: Dictionary = {}

static func _ensure() -> void:
	if not _items.is_empty(): return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue.json"))
	for item in data.get("items", []):
		_items[item.id] = item

static func identify(view: Dictionary) -> String:
	_ensure()
	return str(view.get("item_id", ""))

static func slot(item_id: String, name: String) -> Resource:
	_ensure()
	var path: String = _items.get(item_id, {}).get("assets", {}).get(name, "")
	if path.is_empty() or not ResourceLoader.exists(path): return null
	var copy := level_copy(path)
	return copy if copy != null else load(path)

## PERF-8: at Low (or High) texture detail, the copy Graphics already draws for the
## art at `path`, so its full-size sheet is not loaded again; null at Normal.
static func level_copy(path: String) -> Texture2D:
	var tree := Engine.get_main_loop() as SceneTree
	var gfx: Node = tree.root.get_node_or_null("Graphics") if tree != null else null
	return gfx.copy_for(path) if gfx != null and gfx.has_method("copy_for") else null

## A copy of `art` for the current texture detail, made now if need be (null at
## Normal, without Graphics, or when the art needs none).
static func copy_of(art: Texture2D) -> Texture2D:
	var tree := Engine.get_main_loop() as SceneTree
	var gfx: Node = tree.root.get_node_or_null("Graphics") if tree != null else null
	return gfx.copy_of(art) if art != null and gfx != null and gfx.has_method("copy_of") else null

## PERF-8: whether an item has art in a slot, without loading it (views ask this
## every frame; a load each time re-read a sheet whenever Low texture detail had
## let the full-size art go).
static var _has: Dictionary = {}
static func has_art(item_id: String, name: String) -> bool:
	var key := item_id + "|" + name
	if not _has.has(key):
		_ensure()
		var path: String = _items.get(item_id, {}).get("assets", {}).get(name, "")
		_has[key] = not path.is_empty() and ResourceLoader.exists(path)
	return _has[key]

## PERF-4 (the owner's phone log, 2026-11-24: a 180-300 ms frame at almost every new
## aim; its timed steps name dealing the hand): each card's art is a full-size sheet
## (about 1254 px), decoded again every time a card was dealt after leaving the screen
## (20-40 ms each on desktop, more on a phone). The run's own cards and Charms keep
## their art loaded while they are in the run, so dealing never decodes again.
## PERF-8 (the owner's phone log, 2026-12-06, at Low texture detail: 220-350 MB of
## textures and three lost graphics contexts): at Low, once Graphics has a run item's
## small copy, the run holds the copy and lets the full-size sheet (about 6 MB) go.
static var _held: Dictionary = {} # path -> art (or its level copy)
static var _held_ids: Array = []
static var _held_list: Array = [] # the run's art paths
static func hold(item_ids: Array) -> void:
	_ensure()
	var ids: Array = item_ids.duplicate()
	ids.sort()
	if ids != _held_ids:
		_held_ids = ids
		_held_list = []
		for id in ids:
			for slot_name in ["card", "icon"]:
				var path: String = _items.get(id, {}).get("assets", {}).get(slot_name, "")
				if not path.is_empty() and path not in _held_list: _held_list.append(path)
	var keep := {}
	for path in _held_list:
		var copy := level_copy(path)
		if copy != null:
			keep[path] = copy
			continue
		var held = _held.get(path)
		var art = held if held != null and String(held.resource_path) == path else (load(path) if ResourceLoader.exists(path) else null)
		# A card not yet drawn has no copy: one is made now (a region of a sheet
		# already copied costs nothing), so its sheet is not held for the run.
		copy = copy_of(art as Texture2D)
		keep[path] = copy if copy != null else art
	_held = keep # art no longer in the run is released

## The paths held for the run (tests read them).
static func held_paths() -> Array:
	return _held.keys()

## PERF-8 (the owner's phone log, 2026-12-06: the browser lost the game's graphics
## three times in one run, with 220-350 MB of textures at Low detail): views that
## draw an item's icon small (status rows, lane notes) take a small copy, made once,
## instead of holding the item's full-size sheet (about 6 MB) for the whole session.
## Call it from _process or a setup step, not from _draw (the copy reads the sheet).
const SMALL_SIDE := 96
static var _small: Dictionary = {}
static func small_icon(item_id: String) -> Texture2D:
	if _small.has(item_id): return _small[item_id]
	var made := shrink(slot(item_id, "icon") as Texture2D, SMALL_SIDE)
	_small[item_id] = made
	return made

## A copy of `art` no larger than `side` (halving steps, then one last step); art
## already that small is returned as it is, unless it is a region of a larger sheet
## (which it would keep loaded).
static func shrink(art: Texture2D, side: int) -> Texture2D:
	if art == null: return null
	var sheet: Texture2D = (art as AtlasTexture).atlas if art is AtlasTexture else art
	if sheet != null and maxi(sheet.get_width(), sheet.get_height()) <= side: return art
	var image := art.get_image()
	if image == null or image.is_empty(): return art
	if image.is_compressed() and image.decompress() != OK: return art
	var scale := minf(1.0, float(side) / maxf(image.get_width(), image.get_height()))
	var target := Vector2i(maxi(1, roundi(image.get_width() * scale)), maxi(1, roundi(image.get_height() * scale)))
	while image.get_width() >= target.x * 2 and image.get_height() >= target.y * 2:
		image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	if image.get_size() != target: image.resize(target.x, target.y, Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(image)

static func rarity_mark(item_id: String) -> String:
	_ensure()
	var rarity: String = _items.get(item_id, {}).get("rarity", "common")
	return {"common": "■ Common", "uncommon": "Ⅱ Uncommon", "rare": "◆ Rare", "epic": "✦ Epic", "legendary": "♛ Legendary"}.get(rarity, rarity.capitalize())

static func dress_ball(body: Node3D, item_id: String) -> void:
	if not is_instance_valid(body) or body.get_meta("art_item_id", "") == item_id: return
	var material := slot(item_id, "in_play") as Material
	if material == null: return
	for child in body.get_children():
		if child is MeshInstance3D:
			child.material_override = material
			body.set_meta("art_item_id", item_id)
			return # holes retain their dark material; physics children are untouched
