class_name AmbienceRules
extends RefCounted

## 环境声 (DECISIONS「环境声」): ambience.json — which of the world's sounds play where, and how
## loud. Pure: mix() turns an AmbienceContext and the kind of place the player stands in (a
## category: town, open, forest, mountain, cave...) into an AmbienceMix; AmbienceDirector plays it.
##
## The category comes from the ground underfoot (grounds: street → town, grass → open...; a
## ground the file does not name keeps the last one); a place (maps, else a region, as in
## music.json) turns each category into a setting (palette: market, village, forest, steppe...),
## and a setting names its loops by day and by night. Indoors a room plays its own loops (rooms,
## by RoomLife use) over the outside heard through the walls; a cave is its own setting. Rain
## adds its loop and quiets the rest; water nearby adds the place's water loop, louder as the
## player nears it. A fight quiets everything (battle_db), a shell page more (menu_db).

const PATH: String = "res://data/common/ambience.json"

## Sound id → {"file": String, "db": float}.
var sounds: Dictionary[StringName, Dictionary] = {}
var _grounds: Dictionary[String, String] = {}
var _palette: Dictionary[String, String] = {}
var _places: Array[Dictionary] = []
var _settings: Dictionary[String, Dictionary] = {}
var _rooms: Dictionary[String, Dictionary] = {}
var _rain: Dictionary = {}
var _water: Dictionary = {}
var _sprinkles: Array[Dictionary] = []
var _night_frames: PackedStringArray = []
var _battle_db: float = 0.0
var _menu_db: float = 0.0
var fade_seconds: float = 2.0
## Water this many cells away or nearer is heard.
var water_reach_cells: int = 8
## The ground kinds that are water.
var water_grounds: PackedStringArray = []
## Seconds a new category must hold underfoot before the sounds follow it.
var settle_seconds: float = 1.5
## Footstep data, read by FootstepPlayer.
var footsteps: Dictionary = {}
## What was wrong with the file (empty: nothing).
var problems: PackedStringArray = []


static func load_default() -> AmbienceRules:
	return from_text(FileAccess.get_file_as_string(PATH))


static func from_text(text: String) -> AmbienceRules:
	var rules := AmbienceRules.new()
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		rules.problems.append("ambience.json is not an object")
		return rules
	rules._read(data as Dictionary)
	return rules


func _read(data: Dictionary) -> void:
	for id: Variant in _dict(data, "sounds"):
		var record: Variant = (data["sounds"] as Dictionary)[id]
		if typeof(record) != TYPE_DICTIONARY or typeof((record as Dictionary).get("file")) != TYPE_STRING:
			problems.append("sound %s has no file" % id)
			continue
		sounds[StringName(str(id))] = {"file": String(record["file"]), "db": float((record as Dictionary).get("db", 0.0))}
	for ground: Variant in _dict(data, "grounds"):
		_grounds[str(ground)] = str((data["grounds"] as Dictionary)[ground])
	for category: Variant in _dict(data, "palette"):
		_palette[str(category)] = str((data["palette"] as Dictionary)[category])
	for place: Variant in data.get("places", []):
		if typeof(place) == TYPE_DICTIONARY:
			_places.append(place as Dictionary)
	for setting: Variant in _dict(data, "settings"):
		_settings[str(setting)] = (data["settings"] as Dictionary)[setting]
	for use: Variant in _dict(data, "rooms"):
		_rooms[str(use)] = (data["rooms"] as Dictionary)[use]
	_rain = _dict(data, "rain")
	_water = _dict(data, "water")
	water_reach_cells = int(_water.get("reach_cells", water_reach_cells))
	for ground: Variant in _water.get("grounds", []):
		water_grounds.append(str(ground))
	for sprinkle: Variant in data.get("sprinkles", []):
		if typeof(sprinkle) == TYPE_DICTIONARY:
			_sprinkles.append(sprinkle as Dictionary)
	for frame: Variant in data.get("night_frames", []):
		_night_frames.append(str(frame))
	_battle_db = float(data.get("battle_db", 0.0))
	_menu_db = float(data.get("menu_db", 0.0))
	fade_seconds = float(data.get("fade_seconds", fade_seconds))
	settle_seconds = float(data.get("settle_seconds", settle_seconds))
	footsteps = _dict(data, "footsteps")
	_check()


func _dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key, {})
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


## Notes every sound a setting, room, place, rain, water or sprinkle names that is not in `sounds`,
## and every setting a palette names that is not in `settings`.
func _check() -> void:
	var named: Array[Array] = []
	for setting: Dictionary in _settings.values():
		for key: String in ["day", "night"]:
			named.append(setting.get(key, []))
	for room: Dictionary in _rooms.values():
		named.append(room.get("layers", []))
	for place: Dictionary in _places:
		named.append(place.get("layers", []))
		for category: String in (place.get("palette", {}) as Dictionary):
			_check_setting(String(place["palette"][category]))
	for category: String in _palette:
		_check_setting(_palette[category])
	named.append(_rain.values())
	named.append(_water.get("kinds", {}).values())
	named.append(_sprinkles)
	for layers: Array in named:
		for layer: Variant in layers:
			if typeof(layer) == TYPE_DICTIONARY and not sounds.has(StringName(str((layer as Dictionary).get("sound", "")))):
				problems.append("no sound %s" % (layer as Dictionary).get("sound", ""))


func _check_setting(setting: String) -> void:
	if setting != "" and not _settings.has(setting):
		problems.append("no setting %s" % setting)


## The category `ground` puts the player in, "" for one that keeps the last.
func category_for(ground: String) -> String:
	return _grounds.get(ground, "")


## The place at `map_id` in `region_id` (maps first, then the region), or an empty Dictionary.
func place_for(region_id: StringName, map_id: StringName) -> Dictionary:
	for place: Dictionary in _places:
		if place.has("maps") and (place["maps"] as Array).has(String(map_id)):
			return place
	for place: Dictionary in _places:
		if not place.has("maps") and String(place.get("region", "")) == String(region_id):
			return place
	return {}


## The category a map starts in before the ground has said (its place's "start", else open).
func start_category(region_id: StringName, map_id: StringName) -> String:
	return String(place_for(region_id, map_id).get("start", "open"))


## The setting `category` is at this place: its palette, else the file's.
func setting_for(place: Dictionary, category: String) -> String:
	var own: Dictionary = place.get("palette", {})
	return String(own.get(category, _palette.get(category, "")))


func mix(context: AmbienceContext, category: String) -> AmbienceMix:
	var out := AmbienceMix.new()
	out.fade_seconds = fade_seconds
	if context.epilogue:
		return out
	if context.screen != MusicContext.Screen.WORLD:
		if context.screen == MusicContext.Screen.TITLE and context.title_scene != &"":
			_title(out, context.title_scene)
		return out
	var place: Dictionary = place_for(context.region_id, context.map_id)
	var night: bool = _night_frames.has(context.frame)
	var frame_key: String = "night" if night else "day"
	var setting: String = setting_for(place, category)
	var cave: bool = category == "cave"
	if context.indoors and not cave:
		var room: Dictionary = _rooms.get(context.room_use, _rooms.get("default", {}))
		_add_layers(out, room.get("layers", []), 0.0, false, frame_key)
		var outside_db: float = float(room.get("outside_db", -8.0))
		_add_layers(out, _settings.get(setting, {}).get(frame_key, []), outside_db, true, frame_key)
		if context.rain_here:
			_add(out, _rain.get("inside", {}), 0.0, false)
	else:
		_add_layers(out, _settings.get(setting, {}).get(frame_key, []), 0.0, false, frame_key)
		_add_layers(out, place.get("layers", []), 0.0, false, frame_key)
		if context.raining:
			out.shift(float(_rain.get("others_db", 0.0)))
			_add(out, _rain.get("outside", {}), 0.0, false)
		var water: Dictionary = _water.get("kinds", {}).get(String(place.get("water", _water.get("default", ""))), {})
		if context.water_near > 0.0 and not water.is_empty():
			_add(out, water, linear_to_db(clampf(context.water_near, 0.001, 1.0)), false)
	for sprinkle: Dictionary in _sprinkles:
		# A sprinkle names its settings and, if it is a time-of-day sound, the frames it is heard at.
		if (sprinkle.get("settings", []) as Array).has(setting) and (not sprinkle.has("frames") or (sprinkle["frames"] as Array).has(context.frame)):
			if context.indoors and not cave and not bool(sprinkle.get("indoors", false)):
				continue
			var every: Array = sprinkle.get("every", [30, 90])
			out.sprinkles.append({"sound": StringName(str(sprinkle["sound"])), "every": Vector2(float(every[0]), float(every[1])), "db": float(sprinkle.get("db", 0.0)) + _sound_db(StringName(str(sprinkle["sound"])))})
	if context.battle_mode >= 0:
		out.shift(_battle_db)
	if context.paused:
		out.shift(_menu_db)
	return out


## Borrow the world's loops beneath the theme, without incidental calls or bells.
func _title(out: AmbienceMix, scene: StringName) -> void:
	out.fade_seconds = 1.25
	match scene:
		&"trail":
			var hills: Dictionary = _settings.get(setting_for({}, "open"), {})
			_add_layers(out, hills.get("day", []), -10.0, false, "day")
		&"market":
			_add_layers(out, _settings.get("market", {}).get("night", []), -12.0, false, "night")
			_add(out, {"sound": "town_crowd"}, -16.0, false)
		&"skiff":
			_add(out, _water.get("kinds", {}).get("lake", {}), -6.0, false)
			_add(out, {"sound": "night_still"}, -22.0, false)
		&"egret":
			_add_layers(out, _settings.get("village", {}).get("day", []), -12.0, false, "day")
		&"harbor":
			_add_layers(out, _settings.get("harbor", {}).get("day", []), -12.0, false, "day")
			_add(out, _water.get("kinds", {}).get("river", {}), -12.0, false)
		&"camp":
			_add_layers(out, _settings.get("steppe", {}).get("night", []), -12.0, false, "night")
		&"hearth":
			_add_layers(out, _rooms.get("kitchen", {}).get("layers", []), -12.0, false, "night")
		&"maples":
			_add(out, {"sound": "leaves"}, -18.0, false)
			_add(out, {"sound": "wind_forest"}, -22.0, false)
		&"pavilion":
			_add(out, {"sound": "wind_forest"}, -15.0, false)
		&"inn":
			_add_layers(out, _rooms.get("inn_hall", {}).get("layers", []), -12.0, false, "day")


func _add_layers(out: AmbienceMix, layers: Variant, db: float, muffled: bool, frame_key: String) -> void:
	if typeof(layers) != TYPE_ARRAY:
		return
	for layer: Variant in layers:
		if typeof(layer) == TYPE_DICTIONARY and (not (layer as Dictionary).has("at") or String(layer["at"]) == frame_key):
			_add(out, layer as Dictionary, db, muffled)


func _add(out: AmbienceMix, layer: Dictionary, db: float, muffled: bool) -> void:
	var sound := StringName(str(layer.get("sound", "")))
	if not sounds.has(sound):
		return
	out.add(sound, float(layer.get("db", 0.0)) + _sound_db(sound) + db, muffled)


func _sound_db(sound: StringName) -> float:
	return float(sounds[sound]["db"]) if sounds.has(sound) else 0.0
