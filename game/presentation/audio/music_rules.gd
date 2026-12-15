class_name MusicRules
extends RefCounted

## 声音底座 (DECISIONS「声音底座」): music.json — which track plays where, and how loud. Pure:
## pick() turns a MusicContext into a MusicCue; MusicDirector plays it. A place names maps or a
## region: the first place naming the player's map wins, else the first naming the region. Its
## day track plays at the dawn / day / dusk frames, its night track at night_frames (null: no
## music). A fight with a track of its own (battle.<mode>) plays that; one without keeps the
## place's track, battle.duck_db quieter. Indoors the music is quieter and muffled; under a
## shell page quieter again (menu_db).

const PATH: String = "res://data/common/music.json"
const BATTLE_KEYS: Dictionary[int, String] = {
	CombatEncounterMode.Value.SPAR: "spar",
	CombatEncounterMode.Value.LETHAL: "lethal",
	CombatEncounterMode.Value.SCRIPTED: "scripted",
	CombatEncounterMode.Value.LESSON: "lesson",
}

## Track id → {"file": String, "db": float}.
var tracks: Dictionary[StringName, Dictionary] = {}
var _places: Array[Dictionary] = []
var _night_frames: PackedStringArray = []
var _title: StringName = &""
var _epilogue: StringName = &""
var _battle: Dictionary[String, StringName] = {}
var _battle_duck_db: float = 0.0
var _indoors_db: float = 0.0
var _indoors_low_pass_hz: float = AudioBuses.MUSIC_OPEN_HZ
var _menu_db: float = 0.0
var fade_seconds: float = 2.0
var battle_fade_seconds: float = 0.8
## What was wrong with the file (empty: nothing).
var problems: PackedStringArray = []


static func load_default() -> MusicRules:
	return from_text(FileAccess.get_file_as_string(PATH))


static func from_text(text: String) -> MusicRules:
	var rules := MusicRules.new()
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		rules.problems.append("music.json is not an object")
		return rules
	rules._read(data as Dictionary)
	return rules


func _read(data: Dictionary) -> void:
	var listed: Variant = data.get("tracks", {})
	if typeof(listed) == TYPE_DICTIONARY:
		for key: Variant in (listed as Dictionary):
			var record: Variant = (listed as Dictionary)[key]
			if typeof(record) != TYPE_DICTIONARY or typeof((record as Dictionary).get("file")) != TYPE_STRING:
				problems.append("track %s has no file" % key)
				continue
			tracks[StringName(str(key))] = {"file": String(record["file"]), "db": float((record as Dictionary).get("db", 0.0))}
	var places: Variant = data.get("places", [])
	if typeof(places) == TYPE_ARRAY:
		for place: Variant in (places as Array):
			if typeof(place) == TYPE_DICTIONARY:
				_places.append(place as Dictionary)
	for frame: Variant in data.get("night_frames", []):
		_night_frames.append(str(frame))
	_title = _track(data.get("title"))
	_epilogue = _track(data.get("epilogue"))
	var battle: Variant = data.get("battle", {})
	if typeof(battle) == TYPE_DICTIONARY:
		for key: String in BATTLE_KEYS.values():
			_battle[key] = _track((battle as Dictionary).get(key))
		_battle_duck_db = float((battle as Dictionary).get("duck_db", 0.0))
	var indoors: Variant = data.get("indoors", {})
	if typeof(indoors) == TYPE_DICTIONARY:
		_indoors_db = float((indoors as Dictionary).get("db", 0.0))
		_indoors_low_pass_hz = float((indoors as Dictionary).get("low_pass_hz", AudioBuses.MUSIC_OPEN_HZ))
	_menu_db = float(data.get("menu_db", 0.0))
	fade_seconds = float(data.get("fade_seconds", fade_seconds))
	battle_fade_seconds = float(data.get("battle_fade_seconds", battle_fade_seconds))
	for place: Dictionary in _places:
		for key: String in ["day", "night"]:
			_track(place.get(key))


## A track id named in the file: empty for null, a problem noted for one not in `tracks`.
func _track(value: Variant) -> StringName:
	if value == null:
		return &""
	var id := StringName(str(value))
	if not tracks.has(id):
		problems.append("no track %s" % id)
		return &""
	return id


## A track id named in the file, empty for null or one not in `tracks` (_read() noted it).
func _known(value: Variant) -> StringName:
	if value == null or not tracks.has(StringName(str(value))):
		return &""
	return StringName(str(value))


## The place whose tracks play at `map_id` in `region_id`, or an empty Dictionary.
func place_for(region_id: StringName, map_id: StringName) -> Dictionary:
	for place: Dictionary in _places:
		if place.has("maps") and (place["maps"] as Array).has(String(map_id)):
			return place
	for place: Dictionary in _places:
		if not place.has("maps") and String(place.get("region", "")) == String(region_id):
			return place
	return {}


func pick(context: MusicContext) -> MusicCue:
	var cue := MusicCue.new()
	cue.fade_seconds = fade_seconds
	match context.screen:
		MusicContext.Screen.TITLE:
			cue.track_id = _title
		MusicContext.Screen.LOADING:
			cue.track_id = &""
		_:
			if context.epilogue:
				cue.track_id = _epilogue
			else:
				_pick_world(context, cue)
	if cue.track_id != &"":
		cue.db += float(tracks[cue.track_id]["db"])
	if context.paused:
		cue.db += _menu_db
	return cue


func _pick_world(context: MusicContext, cue: MusicCue) -> void:
	var place: Dictionary = place_for(context.region_id, context.map_id)
	var key: String = "night" if _night_frames.has(context.frame) else "day"
	cue.track_id = _known(place.get(key))
	if context.battle_mode >= 0:
		cue.fade_seconds = battle_fade_seconds
		var own: StringName = _battle.get(BATTLE_KEYS.get(context.battle_mode, ""), &"")
		if own != &"":
			cue.track_id = own
			return
		cue.db += _battle_duck_db
	if context.indoors:
		cue.db += _indoors_db
		cue.low_pass_hz = _indoors_low_pass_hz
