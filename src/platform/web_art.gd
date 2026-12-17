extends RefCounted
## Baked on export by addons/league_pack. Native and editor builds keep the
## ordinary resources, as does a Web build made without the export plugin.
static func preview(path: String) -> ImageTexture:
	var file := "res://league_previews/" + path.get_file() + ".webp"
	if not FileAccess.file_exists(file): return null
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) != OK: return null
	return ImageTexture.create_from_image(image)
