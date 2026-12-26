@tool
extends EditorExportPlugin
## The board needs a thumbnail of every League, even when a room is in a
## separate pack. Keep shared card art, trophies and plaques in the base.
## Rival sheets are drawn at 240 px per face at most. The Web export keeps
## 320 px cells instead of 512 px. Native exports are unchanged.
const LEAGUES := ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"]
const EXCLUSIVE := [
	"res://assets/leagues/neon/source.environment.png",
	"res://assets/rivals/slick.png",
	"res://assets/rivals/laser_lena.png",
	"res://assets/rivals/dj_flicker.png",
	"res://assets/rivals/dj_flicker_champion.png",
]
var split := false

func _get_name() -> String:
	return "LeaguePreviews"

func _export_begin(features: PackedStringArray, _debug: bool, path: String, _flags: int) -> void:
	split = false
	if "web" not in features: return
	var total := 0
	for league in LEAGUES:
		var room := "res://assets/leagues/%s/backdrop.league.%s.division_01.tres" % [league, league]
		var trophy := "res://assets/clubhouse/trophy.%s.png" % league
		var backdrop := _bake(room, 416)
		var cup := _bake(trophy, 288)
		if backdrop == 0 or cup == 0:
			push_error("Could not bake " + league + " carousel previews")
			return
		total += backdrop + cup
	print("League previews: %d bytes" % total)
	if OS.get_environment("ROGUEWOOD_NEON_PACK") != "1": return
	var manifest := _neon_pack(path.get_base_dir().path_join("packs"))
	if manifest.is_empty():
		push_error("Could not build the Neon pack. Keeping its textures in the base.")
		return
	add_file("res://league_previews/neon.json", JSON.stringify(manifest).to_utf8_buffer(), false)
	print("Neon pack: " + str(manifest))
	split = true

func _bake(path: String, size: int, portrait := false) -> int:
	var image: Image
	if portrait:
		# Use the source to avoid a second lossy encode. Unknown formats
		# keep their original resource, including their authored regions.
		image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if image == null or image.get_size() != Vector2i(1536, 1024): return 0
		image.fix_alpha_edges()
	else:
		var texture := load(path) as Texture2D
		if texture == null: return 0
		image = texture.get_image()
	if image == null or image.is_empty(): return 0
	if image.is_compressed() and image.decompress() != OK: return 0
	var scale := float(size) / maxf(image.get_width(), image.get_height())
	if scale < 1.0:
		image.resize(roundi(image.get_width() * scale), roundi(image.get_height() * scale), Image.INTERPOLATE_LANCZOS)
	var data := image.save_webp_to_buffer(true, 0.9)
	if data.is_empty(): return 0
	add_file("res://league_previews/" + path.get_file() + ".webp", data, false)
	return data.size()

## Include Godot's imported textures with their remaps. No scripts, sounds,
## shared cards, scenes or UID cache belong to this pack.
func _neon_pack(folder: String) -> Dictionary:
	if DirAccess.make_dir_recursive_absolute(folder) != OK: return {}
	var tmp := folder.path_join("neon.tmp")
	var pack := PCKPacker.new()
	if pack.pck_start(tmp) != OK: return {}
	for path in EXCLUSIVE:
		var remap: String = path + ".import"
		var cfg := ConfigFile.new()
		if cfg.load(remap) != OK: return {}
		var texture := String(cfg.get_value("remap", "path", ""))
		if not texture.begins_with("res://.godot/imported/") or not texture.ends_with(".ctex"): return {}
		if pack.add_file(remap, remap) != OK or pack.add_file(texture, texture) != OK: return {}
	if pack.flush() != OK: return {}
	var sha := FileAccess.get_sha256(tmp)
	if sha.is_empty(): return {}
	var file := folder.path_join("neon." + sha + ".pck")
	if DirAccess.rename_absolute(tmp, file) != OK: return {}
	return {"sha256": sha, "bytes": FileAccess.open(file, FileAccess.READ).get_length()}

func _export_file(path: String, _type: String, features: PackedStringArray) -> void:
	if split and path in EXCLUSIVE:
		skip()
	elif "web" in features and path.get_base_dir() == "res://assets/rivals" and path.ends_with(".png"):
		if _bake(path, 960, true) > 0: skip()
