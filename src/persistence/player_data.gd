extends RefCounted
## DATA-1 (owner, 2026-12-04: "a way to export/import player data between games"):
## one file that carries a player's Career, the run in progress (if any) and the
## throw and sound settings from one game to another.
##
## The file is JSON: {format, version, exported, career, attempt, settings}, where
## career and attempt are {schema_version, payload} as the save store reads them,
## so an export from an older game is migrated on import by the same chains as a
## save. The runs still open (endless, seed) and the Top 10 kept on the device (boards,
## TOP10-LOCAL) travel the same way. Graphics (graphics.json) and the performance log stay with the device.
## Import checks the whole file before anything is written; a bad file changes
## nothing.
const FORMAT := "roguewood-player-data"
const VERSION := 1
const SettingsName := "settings.json"
const CareerProfile = preload("res://src/persistence/career_profile.gd")

## The export's text from `store` (SaveStore) and the settings beside the saves.
static func export_text(store: RefCounted, settings_dir: String) -> String:
	var data := {"format": FORMAT, "version": VERSION, "exported": Time.get_datetime_string_from_system(true) + "Z"}
	for kind in ["career", "attempt", "endless", "seed", "boards"]:
		var read: Dictionary = store.read(kind)
		if read.ok:
			data[kind] = {"schema_version": int(store.versions[kind]), "payload": read.payload}
	var settings_text := FileAccess.get_file_as_string(settings_dir.path_join(SettingsName))
	var settings = JSON.parse_string(settings_text) if not settings_text.is_empty() else null
	if settings is Dictionary:
		data["settings"] = settings
	return JSON.stringify(data, "\t")

## A file name for an export: roguewood-player-data-YYYY-MM-DD.json.
static func file_name() -> String:
	return "roguewood-player-data-%s.json" % Time.get_date_string_from_system()

## Reads an export: {ok, error, career, attempt (or null), settings (or null),
## summary}. Each part is migrated to this game's version.
static func parse(text: String, store: RefCounted) -> Dictionary:
	var parser := JSON.new()
	if text.strip_edges().is_empty() or parser.parse(text) != OK or not parser.data is Dictionary:
		return {"ok": false, "error": "This is not a Roguewood player data file."}
	var data: Dictionary = parser.data
	if data.get("format") != FORMAT:
		return {"ok": false, "error": "This is not a Roguewood player data file."}
	if int(data.get("version", 0)) > VERSION:
		return {"ok": false, "error": "This file is from a newer version of Roguewood. Update the game first."}
	var result := {"ok": true, "error": "", "career": null, "attempt": null, "endless": null, "seed": null, "boards": null, "settings": null}
	for kind in ["career", "attempt", "endless", "seed", "boards"]:
		var part = data.get(kind)
		if part == null: continue
		if not part is Dictionary or not part.get("payload") is Dictionary:
			return {"ok": false, "error": "The file's %s is damaged." % kind}
		var migrated: Dictionary = store.migrate(kind, int(part.get("schema_version", 0)), part.payload)
		if not migrated.ok:
			return {"ok": false, "error": "The file's %s cannot be used: %s." % [kind, migrated.error]}
		result[kind] = migrated.payload
	if result.career == null:
		return {"ok": false, "error": "The file holds no Career."}
	var problems: Array[String] = CareerProfile.validate(result.career)
	if not problems.is_empty():
		return {"ok": false, "error": "The file's Career is damaged (%s)." % problems[0]}
	result.career = CareerProfile.normalized(result.career)
	if data.get("settings") is Dictionary:
		result.settings = data.settings
	result["exported"] = String(data.get("exported", ""))
	return result

## Writes a parsed export over this game's data. Returns [] or what failed. The
## Career goes first; without a run in the file, any run here is cleared.
static func apply(parsed: Dictionary, store: RefCounted, settings_dir: String) -> Array[String]:
	var errors: Array[String] = store.write("career", parsed.career)
	if not errors.is_empty(): return errors
	if parsed.attempt != null:
		errors.append_array(store.write("attempt", parsed.attempt))
	else:
		store.clear("attempt")
	for kind in ["endless", "seed"]:
		if parsed.get(kind) != null:
			errors.append_array(store.write(kind, parsed[kind]))
		elif store.exists(kind):
			store.clear(kind)
	if parsed.get("boards") != null: # a file from before TOP10-LOCAL has none: this device's stay
		errors.append_array(store.write("boards", parsed.boards))
	if parsed.settings != null:
		DirAccess.make_dir_recursive_absolute(settings_dir)
		var file := FileAccess.open(settings_dir.path_join(SettingsName), FileAccess.WRITE)
		if file == null: errors.append("cannot write the settings")
		else: file.store_string(JSON.stringify(parsed.settings))
	return errors
