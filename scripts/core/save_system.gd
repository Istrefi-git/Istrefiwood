extends RefCounted
## Reads and writes the save (JSON).
## Desktop / app builds: a file in user:// (the user's data folder).
## Web build: the browser's localStorage, which is written immediately. (Godot's
## user:// on the web lives in IndexedDB and is only synced in the background,
## which proved unreliable for repeated saves.) The file is written on the web
## too, as a fallback.
## Starting a new game never deletes the old save directly: it is copied to a
## backup first.

const SAVE_PATH := "user://everfall_save.json"
const BACKUP_PATH := "user://everfall_save_backup.json"
const WEB_SAVE_KEY := "everfall_save"
const WEB_BACKUP_KEY := "everfall_save_backup"
const FORMAT_VERSION := 1


static func has_save() -> bool:
	return not load_game().is_empty()


static func save_game(data: Dictionary) -> bool:
	var payload := data.duplicate(true)
	payload["format_version"] = FORMAT_VERSION
	payload["saved_at"] = Time.get_datetime_string_from_system()
	var text := JSON.stringify(payload, "\t")
	var web_ok := _web_write(WEB_SAVE_KEY, text)
	var file_ok := _write_file(SAVE_PATH, text)
	if not (web_ok or file_ok):
		push_error("Kunne ikke lagre spillet: %s" % error_string(FileAccess.get_open_error()))
	return web_ok or file_ok


## Returns the saved data, or an empty dictionary if there is no valid save.
static func load_game() -> Dictionary:
	var text := _read(WEB_SAVE_KEY, SAVE_PATH)
	if text == "":
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Lagringsfilen er ugyldig og ble ignorert.")
		return {}
	var data: Dictionary = parsed
	if not data.has("character") or typeof(data["character"]) != TYPE_DICTIONARY:
		return {}
	return data


## Copies the current save to the backup file (used before a new game
## replaces it). Returns true if there was something to back up.
static func backup_current_save() -> bool:
	var text := _read(WEB_SAVE_KEY, SAVE_PATH)
	if text == "":
		return false
	var web_ok := _web_write(WEB_BACKUP_KEY, text)
	return _write_file(BACKUP_PATH, text) or web_ok


# -----------------------------------------------------------------------------
# Storage helpers
# -----------------------------------------------------------------------------

static func _is_web() -> bool:
	return OS.has_feature("web")


## Reads from localStorage on the web, falling back to the file.
static func _read(web_key: String, path: String) -> String:
	if _is_web():
		var value: Variant = JavaScriptBridge.eval(
			"(function(){try{return localStorage.getItem(%s)}catch(e){return null}})()" % JSON.stringify(web_key), true)
		if typeof(value) == TYPE_STRING and value != "":
			return value
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_string(path)
	return ""


static func _web_write(web_key: String, text: String) -> bool:
	if not _is_web():
		return false
	var result: Variant = JavaScriptBridge.eval(
		"(function(){try{localStorage.setItem(%s,%s);return true}catch(e){return false}})()" \
			% [JSON.stringify(web_key), JSON.stringify(text)], true)
	return result == true


static func _write_file(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	return true
