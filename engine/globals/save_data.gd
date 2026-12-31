extends Node


var had_core_save: bool

var _saves: Dictionary[StringName, Dictionary] = {}
var _default_saves: Dictionary[StringName, Dictionary] = {}

signal save_changed(file: StringName, key: Variant)
signal save_loaded(file: StringName)
signal save_saved(file: StringName)

signal defaults_changed(file: StringName)


func _ready() -> void:
	had_core_save = has_save(&"core")
	set_default_save(&"core", _get_core_defaults())
	load_save(&"core")


func get_saves_path(file: StringName) -> String:
	return "user://%s_save.json" % [file]


func has_save(file: StringName) -> bool:
	var path := get_saves_path(file)
	return FileAccess.file_exists(path)


func load_save(file: StringName) -> void:
	# A copy, so the stored defaults stay untouched and can be used to check what is loaded.
	var defaults := get_default_save(file)
	_saves[file] = defaults.duplicate(true)

	var path := get_saves_path(file)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		save_loaded.emit(file)
		save(file)
		return

	var data: Variant = _read_save(path)
	if data == null and FileAccess.file_exists(path + ".bak"):
		# The save was cut short (the game was killed while writing it): go back to the last good one.
		push_warning("Saves '%s' could not be read; restoring the previous copy." % file)
		data = _read_save(path + ".bak")
		if FileAccess.file_exists(path):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".broken"))

	if data == null:
		# Nothing readable: carry on with the defaults instead of leaving listeners waiting.
		save_loaded.emit(file)
		return

	var saves: Dictionary = data as Dictionary
	for key: Variant in saves.keys():
		# A value of the wrong kind (a hand-edited or damaged file) would crash whoever reads it: keep the default.
		if defaults.has(key) and defaults[key] != null and not _same_kind(defaults[key], saves[key]):
			push_warning("Save value '%s' in '%s' has the wrong type; using the default." % [key, file])
			continue
		set_save_value(file, key, saves[key], false)

	save(file)
	save_loaded.emit(file)


func _read_save(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		printerr("Failed to parse saves at '%s' (line %d: %s)." % [path, json.get_error_line(), json.get_error_message()])
		return null
	if json.data is not Dictionary:
		push_warning("Cannot load saves of a type other than Dictionary (or one that is null).")
		return null
	return json.data


func _same_kind(a: Variant, b: Variant) -> bool:
	var numbers: Array[int] = [TYPE_INT, TYPE_FLOAT]
	return typeof(a) == typeof(b) or (typeof(a) in numbers and typeof(b) in numbers)


func set_save_value(file: StringName, key: Variant, value: Variant, save_: bool = true) -> void:
	var saves := get_save(file)
	saves[key] = value
	save_changed.emit(file, key)

	if save_:
		save(file)


func get_save_value(file: StringName, key: Variant, default: Variant = null) -> Variant:
	var saves := get_save(file)
	return saves.get(key, default)


func save(file: StringName) -> void:
	var path := get_saves_path(file)
	var saves := get_save(file)
	# Written to a side file and then swapped in, keeping the previous save as ".bak":
	# if the game is killed halfway (phones do that), there is always one whole file to load.
	var file_access := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file_access == null:
		printerr("saves at path '%s' failed to open with error code %s!" % [path, FileAccess.get_open_error()])
		return

	var saved := file_access.store_string(JSON.stringify(saves, "    "))
	var error := file_access.get_error()
	file_access.close()
	if not saved:
		printerr("saves at path '%s' failed to save with error code %s!" % [
			path,
			error,
		])
		return

	var real := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(real, real + ".bak")
	if DirAccess.rename_absolute(real + ".tmp", real) != OK:
		printerr("saves at path '%s' could not be put in place!" % path)
		return

	save_saved.emit(file)


func get_save(file: StringName) -> Dictionary:
	assert(_saves.has(file), "saves must exist to access them.")
	return _saves[file]


func set_default_save(file: StringName, saves: Dictionary) -> void:
	_default_saves[file] = saves
	defaults_changed.emit(file)


func get_default_save(file: StringName) -> Dictionary:
	assert(_default_saves.has(file), "Default saves must exist to access them.")
	return _default_saves[file]


func _get_core_defaults() -> Dictionary:
	var core_defaults := {
		"volume": {
			"Master": 0.8,
			"Music": 1.0,
			"SFX": 1.0,
		},

		"controls_keybinds": {
			"note_left": [KEY_LEFT, KEY_D],
			"note_down": [KEY_DOWN, KEY_F],
			"note_up": [KEY_UP, KEY_J],
			"note_right": [KEY_RIGHT, KEY_K],

			"menu_left": [KEY_LEFT, KEY_A],
			"menu_down": [KEY_DOWN, KEY_S],
			"menu_up": [KEY_UP, KEY_W],
			"menu_right": [KEY_RIGHT, KEY_D],

			"menu_cancel": [KEY_ESCAPE, KEY_BACKSPACE],
			"menu_accept": [KEY_ENTER, KEY_SPACE],

			"menu_fullscreen": [KEY_F11],
			"mod_switch": [KEY_F9],

			"game_pause": [KEY_ENTER, KEY_ESCAPE],
		},

		"downscroll": false,
		"middlescroll": false,

		"note_offset": 0.0,
		"note_scroll_method": "chart_multiplier",
		"note_scroll_value": 1.0,
		"note_underlay_alpha": 0.0,
		"note_splash_alpha": 0.8,

		"rating_alpha": 1.0,
		"time_bar_show": true,
		"ms_label_show": true,
		"skip_scene_transitions": false,

		"performance_mode": false,
		"pause_when_unfocused": true,
		"max_fps": 0.0,
		"vsync_enabled": true,
		"scale_with_dpi": true,

		"overlay_visible": false,
		# TODO: add more options / customization to this
		"overlay_mode": "minimal",

		"flashing_lights": true,

		# TODO: actually implement this
		"language": "en_US",
	}

	# Non desktop platforms generally don't work so well
	# with vsync disabled, *and* usually have their own
	# way of scaling the screen (often fullscreen too).
	if not OS.has_feature("pc"):
		core_defaults["scale_with_dpi"] = false
		core_defaults["vsync_enabled"] = true
	else:
		# 240 is a fairly okay framerate for most systems and if you have
		# a higher refresh rate than it then you can probably handle a lot more
		# lol.
		var refresh_rate: float = DisplayServer.screen_get_refresh_rate()
		if refresh_rate > 240.0:
			core_defaults["max_fps"] = refresh_rate
		else:
			core_defaults["max_fps"] = 240.0

	return core_defaults
