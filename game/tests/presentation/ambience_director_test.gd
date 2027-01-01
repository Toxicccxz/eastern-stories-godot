extends RefCounted

## 环境声 (DECISIONS「环境声」): ambience.json mixes the world's sounds by the ground underfoot,
## the place, the hour, the room, rain and water; AmbienceDirector settles on a new kind of place
## only once the ground has held, fades its loops on the Ambience bus (the outside heard from a
## room on AmbienceMuffled) and drops a sprinkle in now and then; FootstepPlayer steps with the
## player on the Effects bus by the ground's set; the 环境 volume is kept with the settings
## (version 18); a real New Game in 饮风客栈 hears the room and the town through the walls.

const ShellTests := preload("res://tests/application/application_shell_test.gd")
const SHELL_SCENE: PackedScene = preload("res://scenes/application/application_shell.tscn")
const Fixtures := preload("res://tests/application/application_shell_phase10c1c_test.gd")
## Loaded when used, never preloaded: tileset_preload_errors in tools/ci/repository_checks.py.
const TILESET_PATH: String = "res://scenes/world/common/placeholder_terrain_tileset.tres"
## Atlas cells of the placeholder terrain: street, grass, path, water, cave floor.
const STREET := Vector2i(1, 0)
const GRASS := Vector2i(3, 1)
const PATH := Vector2i(2, 0)
const WATER := Vector2i(0, 2)
const CAVE := Vector2i(4, 2)

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_file()
	_test_rules()
	_test_settle()
	_test_settings()
	await _test_ground(tree)
	await _test_director(tree)
	await _test_footsteps(tree)
	await _test_new_game(tree)
	return {"assertions": _count, "failures": _failures}


## ambience.json reads clean; every loop is a long Ogg, every sprinkle and footstep loads.
func _test_file() -> void:
	var rules: AmbienceRules = AmbienceRules.load_default()
	_check(rules.problems.is_empty(), "ambience.json reads clean: %s" % ", ".join(rules.problems))
	_check(rules.sounds.size() >= 20, "a full set of sounds: %d" % rules.sounds.size())
	var once: Array[StringName] = [&"temple_bell", &"horse_cart", &"owl", &"hens"]
	for id: StringName in rules.sounds:
		var path: String = String(rules.sounds[id]["file"])
		var stream := load(path) as AudioStreamOggVorbis
		_check(stream != null and (once.has(id) or stream.get_length() >= 40.0), "%s loads as an Ogg%s: %s" % [id, "" if once.has(id) else " loop of 40 s or more", path])
	var sets: Dictionary = rules.footsteps.get("sets", {})
	_check(sets.size() == 4, "four footstep sets: stone, wood, grass, soft")
	for set_name: String in sets:
		for path: Variant in sets[set_name]:
			_check(load(str(path)) is AudioStreamOggVorbis, "footstep %s loads" % path)
	var catalog: ContentCatalog = GameContent.catalog()
	for place: Dictionary in rules._places:
		for map_id: Variant in place.get("maps", []):
			_check(catalog.map(StringName(str(map_id))) != null, "the place's map %s is the game's" % map_id)
		if place.has("region"):
			_check(catalog.region(StringName(str(place["region"]))) != null, "the place's region %s is the game's" % place["region"])
	var broken: AmbienceRules = AmbienceRules.from_text(JSON.stringify({"sounds": {"a": {"file": "res://a.ogg"}}, "settings": {"s": {"day": [{"sound": "nope"}]}}, "palette": {"town": "missing"}}))
	_check(broken.problems.has("no sound nope") and broken.problems.has("no setting missing"), "a file naming a sound or setting it does not have says so: %s" % ", ".join(broken.problems))


func _context(region: StringName, map: StringName, frame: String = "day") -> AmbienceContext:
	var context := AmbienceContext.new()
	context.screen = MusicContext.Screen.WORLD
	context.region_id = region
	context.map_id = map
	context.frame = frame
	return context


func _test_rules() -> void:
	var rules: AmbienceRules = AmbienceRules.load_default()
	_check(rules.category_for("street") == "town" and rules.category_for("grass") == "open" and rules.category_for("forest_floor") == "forest" and rules.category_for("cave_floor") == "cave", "the ground says the kind of place")
	_check(rules.category_for("path") == "" and rules.category_for("water") == "" and rules.category_for("floor_wood") == "", "a path, water or a wooden floor keeps the last")
	var town: AmbienceMix = rules.mix(_context(&"snow", &"snow.outdoor"), "town")
	_check(town.layers.has(&"birds_river") and town.layers.has(&"town_crowd") and town.layers[&"birds_river"] > town.layers[&"town_crowd"], "雪亭镇's streets by day: birds, the town's voices further off")
	var night: AmbienceMix = rules.mix(_context(&"snow", &"snow.outdoor", "night"), "town")
	_check(night.layers.keys() == [&"night_backyard"], "at night: crickets and a far dog, no voices")
	_check(rules.mix(_context(&"snow", &"snow.outdoor", "dusk"), "town").layers.has(&"town_crowd"), "dusk is still day")
	var market: AmbienceMix = rules.mix(_context(&"cloud", &"cloud.outdoor"), "town")
	_check(market.layers.has(&"town_crowd") and market.layers[&"town_crowd"] > town.layers[&"town_crowd"], "绮云镇 is a market town: the voices in front")
	_check(rules.mix(_context(&"snow", &"snow.outdoor"), "open").layers.has(&"dawn_chorus"), "雪亭镇's fields are open hills")
	_check(rules.mix(_context(&"snow", &"snow.highway"), "town").layers.has(&"dawn_chorus"), "the road out of town: even its paving is the hills")
	var forest: AmbienceMix = rules.mix(_context(&"oldpine", &"oldpine.outdoor"), "forest")
	_check(forest.layers.has(&"leaves") and forest.layers.has(&"birds_river"), "老松林: leaves and birds")
	var dead: AmbienceMix = rules.mix(_context(&"death", &"death.realm"), "open")
	_check(dead.layers.has(&"wind_howl") and not dead.layers.has(&"dawn_chorus"), "阴间 is the nether whatever the ground")
	var inn := _context(&"snow", &"snow.inn")
	inn.indoors = true
	inn.room_use = "inn_hall"
	var hall: AmbienceMix = rules.mix(inn, "town")
	_check(hall.layers.has(&"inn_murmur") and hall.layers.has(AmbienceMix.key(&"birds_river", true)) and not hall.layers.has(&"birds_river"), "the inn's hall: its voices, and the town only through the walls")
	_check(hall.layers[AmbienceMix.key(&"birds_river", true)] < town.layers[&"birds_river"] - 10.0, "through the walls: much quieter")
	inn.room_use = "study"
	var study: AmbienceMix = rules.mix(inn, "town")
	_check(study.layers.keys().all(func(key: StringName) -> bool: return AmbienceMix.is_muffled(key)) and not study.layers.is_empty(), "a quiet room: only the muffled outside")
	inn.room_use = "smithy"
	_check(rules.mix(inn, "town").layers.has(&"smithy"), "a smithy rings")
	var cave := _context(&"oldpine", &"oldpine.cave")
	cave.indoors = true
	var drips: AmbienceMix = rules.mix(cave, "cave")
	_check(drips.layers.has(&"cave_drips") and drips.layers.has(&"waterfall") and not drips.layers.keys().any(func(key: StringName) -> bool: return AmbienceMix.is_muffled(key)), "a cave is its own place, not a room: drips and the falls, open")
	var rain := _context(&"snow", &"snow.outdoor")
	rain.raining = true
	rain.rain_here = true
	var wet: AmbienceMix = rules.mix(rain, "town")
	_check(wet.layers.has(&"rain") and wet.layers[&"birds_river"] < town.layers[&"birds_river"] - 5.0, "rain: its loop, the birds quieter")
	inn.room_use = "inn_hall"
	inn.rain_here = true
	_check(rules.mix(inn, "town").layers.has(&"rain_roof") and not rules.mix(inn, "town").layers.has(&"rain"), "indoors in rain: it drums on the roof")
	var brook := _context(&"oldpine", &"oldpine.outdoor")
	brook.water_near = 1.0
	var beside: float = rules.mix(brook, "forest").layers.get(&"stream", -INF)
	brook.water_near = 0.5
	var nearer: float = rules.mix(brook, "forest").layers.get(&"stream", -INF)
	_check(beside > -10.0 and is_equal_approx(nearer, beside + linear_to_db(0.5)), "water: a stream, louder as one nears it (%.1f, %.1f dB)" % [beside, nearer])
	brook.water_near = 0.0
	_check(not rules.mix(brook, "forest").layers.has(&"stream"), "out of reach: none")
	var lake := _context(&"village", &"village.main")
	lake.water_near = 1.0
	var lake_db: float = rules.mix(lake, "town").layers.get(&"stream", 0.0)
	_check(lake_db < beside - 5.0, "a lake laps more quietly than a stream")
	_check(rules.mix(_context(&"oldpine", &"oldpine.gorge"), "mountain").layers.has(&"waterfall"), "the gorge has its falls")
	var fight := _context(&"snow", &"snow.outdoor")
	fight.battle_mode = CombatEncounterMode.Value.LETHAL
	_check(is_equal_approx(rules.mix(fight, "town").layers[&"birds_river"], town.layers[&"birds_river"] - 6.0), "a fight: everything a little quieter")
	var paused := _context(&"snow", &"snow.outdoor")
	paused.paused = true
	_check(rules.mix(paused, "town").layers[&"birds_river"] < town.layers[&"birds_river"], "under the 系统 page: quieter")
	var title := AmbienceContext.new()
	_check(rules.mix(title, "town").layers.is_empty(), "the title stays quiet until the road is visible")
	title.title_scene = &"trail"
	var breeze: AmbienceMix = rules.mix(title, "town")
	var hills: AmbienceMix = rules.mix(_context(&"snow", &"snow.outdoor"), "open")
	hills.shift(-10.0)
	_check(breeze.layers == hills.layers and breeze.layers.has(&"dawn_chorus") and breeze.layers.has(&"wind_forest"), "the title hillside borrows the daytime birds and wind, 10 dB softer")
	_check(breeze.sprinkles.is_empty() and is_equal_approx(breeze.fade_seconds, 1.25), "the title eases in without incidental sounds")
	title.title_scene = &"market"
	var bazaar := rules.mix(title, "open")
	_check(bazaar.layers.size() == 2 and bazaar.layers.has(&"night_village") and bazaar.layers.has(&"town_crowd"), "the night market carries voices and night sounds")
	_check(bazaar.layers[&"town_crowd"] < market.layers[&"town_crowd"] and bazaar.sprinkles.is_empty(), "the market stays soft under the theme")
	title.title_scene = &"skiff"
	var skiff := rules.mix(title, "town")
	_check(skiff.layers.size() == 2 and skiff.layers.has(&"night_still") and is_equal_approx(skiff.layers.get(&"stream", 0.0), lake_db - 6.0), "the boat carries still night air and the lake 6 dB softer")
	title.title_scene = &"egret"
	var egret := rules.mix(title, "town")
	var marsh := rules.mix(_context(&"choyin_east", &"choyin.east", "dusk"), "town")
	marsh.shift(-12.0)
	_check(egret.layers == marsh.layers and egret.layers.has(&"birds_river"), "dusk at 云梦大泽 carries the riverside birds of 乔阴东郊, 12 dB softer")
	title.title_scene = &"harbor"
	var harbor := rules.mix(title, "town")
	var dock := _context(&"fanfang", &"fanfang.port", "dawn")
	dock.water_near = 1.0
	var port := rules.mix(dock, "town")
	port.shift(-12.0)
	_check(harbor.layers == port.layers and harbor.layers.has(&"river") and harbor.layers.has(&"town_crowd"), "番坊码头 carries the river and morning voices, 12 dB softer")
	title.title_scene = &"camp"
	var camp := rules.mix(title, "town")
	var steppe := rules.mix(_context(&"guanbei", &"guanbei.yurt_camp", "night"), "open")
	steppe.shift(-12.0)
	_check(camp.layers == steppe.layers and camp.layers.has(&"wind_howl") and camp.layers.has(&"night_still"), "关北毡帐 carries the steppe's night wind and still air, 12 dB softer")
	title.title_scene = &"hearth"
	var hearth := rules.mix(title, "town")
	var kitchen := _context(&"guanbei", &"guanbei.inn", "night")
	kitchen.indoors = true
	kitchen.room_use = "kitchen"
	var stove_db: float = rules.mix(kitchen, "town").layers[&"stove"]
	_check(hearth.layers.keys() == [&"stove"] and is_equal_approx(hearth.layers[&"stove"], stove_db - 12.0), "塞外酒肆 carries only the kitchen fire, 12 dB softer")
	title.title_scene = &"maples"
	var maples := rules.mix(title, "town")
	_check(maples.layers.size() == 2 and maples.layers.has(&"wind_forest") and maples.layers.get(&"leaves", INF) < forest.layers[&"leaves"], "the maple steps carry soft leaves and wind")
	title.title_scene = &"pavilion"
	var pavilion := rules.mix(title, "town")
	_check(pavilion.layers.keys() == [&"wind_forest"] and pavilion.layers[&"wind_forest"] > maples.layers[&"wind_forest"], "only the wind carries from the maple steps to the open pavilion")
	title.title_scene = &"inn"
	var tea := rules.mix(title, "town")
	_check(tea.layers.keys() == [&"inn_murmur"] and tea.layers[&"inn_murmur"] < hall.layers[&"inn_murmur"], "only the inn's low voices reach the tea table")
	for shot: AmbienceMix in [maples, pavilion, tea, bazaar, skiff, egret, harbor, camp, hearth]:
		_check(shot.sprinkles.is_empty() and is_equal_approx(shot.fade_seconds, breeze.fade_seconds), "the close-ups use the same short fade without incidental sounds")
	title.screen = MusicContext.Screen.LOADING
	_check(rules.mix(title, "town").layers.is_empty(), "loading leaves the title landscape behind")
	var arrival := _context(&"snow", &"snow.outdoor")
	arrival.title_scene = &"market"
	_check(rules.mix(arrival, "town").layers == town.layers, "the world takes over even if the title is still fading")
	var ending := _context(&"snow", &"snow.outdoor")
	ending.epilogue = true
	_check(rules.mix(ending, "town").layers.is_empty(), "the ending: none")
	var owls: AmbienceMix = rules.mix(_context(&"oldpine", &"oldpine.outdoor", "night"), "forest")
	_check(owls.sprinkles.size() == 1 and owls.sprinkles[0]["sound"] == &"owl", "a forest at night: an owl now and then")
	_check(forest.sprinkles.is_empty(), "not by day")
	_check(rules.mix(_context(&"temple", &"temple.grounds"), "town").sprinkles.any(func(s: Dictionary) -> bool: return s["sound"] == &"temple_bell"), "the temple's grounds: its bell")
	var cell := _context(&"temple", &"temple.grounds")
	cell.indoors = true
	_check(rules.mix(cell, "town").sprinkles.is_empty(), "not heard in a room")


func _test_settle() -> void:
	var director := AmbienceDirector.new()
	var context := _context(&"snow", &"snow.outdoor")
	context.ground = "street"
	_check(director.settle(context, 0.25) == "town", "a new map: the ground at once")
	context.ground = "grass"
	_check(director.settle(context, 0.25) == "town", "a step on grass: not yet")
	_check(director.settle(context, 1.0) == "town" and director.settle(context, 0.5) == "open", "held 1.5 s: the hills")
	context.ground = "path"
	_check(director.settle(context, 5.0) == "open", "a path keeps it")
	context.ground = "street"
	director.settle(context, 1.0)
	context.ground = "grass"
	_check(director.settle(context, 1.0) == "open", "back and forth: the clock starts again")
	context.map_id = &"snow.inn"
	context.ground = "floor_wood"
	_check(director.settle(context, 0.25) == "town", "a new map whose ground keeps: its place's start")
	director.free()


func _test_settings() -> void:
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	var defaults := ApplicationSettingsSnapshot.defaults()
	_check(defaults.version() == 18 and defaults.ambience_volume() == 80 and defaults.ambience_volume() > defaults.music_volume(), "first start: the world's sounds above the music")
	repository.write(defaults.with_ambience_volume(55).with_music_volume(30))
	var text: String = files.files[ApplicationSettingsRepository.SETTINGS_PATH].get_string_from_utf8()
	_check(text.contains("schema_version=18") and text.contains("ambience_volume=55"), "stored as version 18")
	var back: ApplicationSettingsResult = repository.load()
	_check(back.succeeded() and back.snapshot().ambience_volume() == 55 and back.snapshot().music_volume() == 30, "read back")
	_check(back.snapshot().with_effects_volume(10).ambience_volume() == 55 and back.snapshot().with_master_volume(10).ambience_volume() == 55, "another setting keeps it")
	var older: String = ""
	for line: String in text.replace("schema_version=18", "schema_version=17").split("\n"):
		if not line.begins_with("ambience_volume="):
			older += line + "\n"
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = older.to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().ambience_volume() == 80 and old.snapshot().music_volume() == 30, "a version 17 file: the default, the rest kept (%s)" % old.outcome())
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = older.replace("schema_version=17", "schema_version=18").to_utf8_buffer()
	_check(repository.load().outcome() == ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "a version 18 file without it is refused")
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = text.replace("ambience_volume=55", "ambience_volume=-1").to_utf8_buffer()
	_check(repository.load().outcome() == ApplicationSettingsResult.Outcome.INVALID_SETTINGS, "out of range is refused")
	var service := ApplicationSettingsService.new(repository, Fixtures.FakeWindowCapability.new())
	var tuned: ApplicationSettingsServiceResult = service.apply_and_persist_ambience_volume(40)
	_check(tuned.outcome() == ApplicationSettingsServiceResult.Outcome.SUCCESS and service.committed_snapshot().ambience_volume() == 40, "the 环境 slider kept")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.AMBIENCE)), linear_to_db(0.4)), "and the Ambience bus at 40%")
	_check(service.apply_and_persist_ambience_volume(101).outcome() == ApplicationSettingsServiceResult.Outcome.APPLY_FAILURE, "101 is refused")
	var muffled: int = AudioServer.get_bus_index(AudioBuses.AMBIENCE_MUFFLED)
	_check(muffled > AudioServer.get_bus_index(AudioBuses.AMBIENCE) and AudioServer.get_bus_send(muffled) == AudioBuses.AMBIENCE and AudioServer.get_bus_effect(muffled, 0) is AudioEffectLowPassFilter, "AmbienceMuffled: a low pass into Ambience")
	ApplicationSettingsService._apply_battle(ApplicationSettingsSnapshot.defaults())


## A ground layer (street, grass, path rows) and, as the painter puts it, the water that blocks on
## a structures layer of its own (row 3).
func _ground(tree: SceneTree) -> TileMapLayer:
	var tileset: TileSet = load(TILESET_PATH)
	var layer := TileMapLayer.new()
	layer.tile_set = tileset
	var structures := TileMapLayer.new()
	structures.name = "TerrainStructures"
	structures.tile_set = tileset
	for x: int in range(0, 20):
		layer.set_cell(Vector2i(x, 0), 0, STREET)
		layer.set_cell(Vector2i(x, 1), 0, GRASS)
		layer.set_cell(Vector2i(x, 2), 0, PATH)
		structures.set_cell(Vector2i(x, 3), 0, WATER)
	layer.add_child(structures)
	tree.root.add_child(layer)
	return layer


func _cell(cell: Vector2i) -> Vector2:
	return Vector2(cell) * 16.0 + Vector2(8.0, 8.0)


func _test_ground(tree: SceneTree) -> void:
	var layer: TileMapLayer = _ground(tree)
	await tree.process_frame
	_check(AmbienceDirector.ground_kind(layer, _cell(Vector2i(4, 0))) == "street" and AmbienceDirector.ground_kind(layer, _cell(Vector2i(4, 1))) == "grass", "the ground's kind under a point")
	_check(AmbienceDirector.ground_kind(layer, _cell(Vector2i(4, 9))) == "", "off the ground: none")
	var kinds := PackedStringArray(["water"])
	var both: Array[TileMapLayer] = [layer, layer.get_node("TerrainStructures") as TileMapLayer]
	_check(AmbienceDirector.water_near([layer] as Array[TileMapLayer], _cell(Vector2i(4, 0)), kinds, 8) == 0.0, "water is not on the ground layer")
	_check(is_equal_approx(AmbienceDirector.water_near(both, _cell(Vector2i(4, 3)), kinds, 8), 1.0), "on the water: 1")
	_check(is_equal_approx(AmbienceDirector.water_near(both, _cell(Vector2i(4, 0)), kinds, 8), 1.0 - 3.0 / 8.0), "three cells off: 5/8")
	_check(AmbienceDirector.water_near(both, _cell(Vector2i(4, 0)), kinds, 2) == 0.0, "out of reach: 0")
	layer.free()
	# A painted lake map: its open water is on TerrainStructures, and found there.
	var lake: Node = (load("res://scenes/world/village/village_midlake.tscn") as PackedScene).instantiate()
	var ground: TileMapLayer = lake.find_child("TerrainGround", true, false) as TileMapLayer
	var blocking: TileMapLayer = lake.find_child("TerrainStructures", true, false) as TileMapLayer
	var water_cell := Vector2i(-99999, -99999)
	if blocking != null:
		for cell: Vector2i in blocking.get_used_cells():
			var tile: TileData = blocking.get_cell_tile_data(cell)
			if tile != null and String(tile.get_custom_data("terrain")) in ["water", "deep_water"]:
				water_cell = cell
				break
	_check(ground != null and water_cell.x != -99999, "玉螺湖's water is painted on its structures layer")
	if ground != null and water_cell.x != -99999:
		var rules: AmbienceRules = AmbienceRules.load_default()
		var at: Vector2 = blocking.map_to_local(water_cell)
		_check(is_equal_approx(AmbienceDirector.water_near([ground, blocking] as Array[TileMapLayer], at, rules.water_grounds, rules.water_reach_cells), 1.0), "and heard there")
	lake.free()


func _test_director(tree: SceneTree) -> void:
	var director := AmbienceDirector.new(AmbienceRules.load_default())
	tree.root.add_child(director)
	await tree.process_frame
	var mix := AmbienceMix.new()
	mix.fade_seconds = 0.0
	mix.add(&"birds_river", -8.0)
	mix.add(&"town_crowd", -14.0, true)
	director.apply(mix)
	var birds: AudioStreamPlayer = director._players.get(&"birds_river")
	var crowd: AudioStreamPlayer = director._players.get(AmbienceMix.key(&"town_crowd", true))
	_check(birds != null and birds.bus == AudioBuses.AMBIENCE and birds.playing and is_equal_approx(birds.volume_db, -8.0), "a loop on the Ambience bus at its loudness")
	_check(crowd != null and crowd.bus == AudioBuses.AMBIENCE_MUFFLED and crowd.playing, "the outside through the walls on AmbienceMuffled")
	_check(director.playing_layers().size() == 2, "both sounding")
	var next := AmbienceMix.new()
	next.fade_seconds = 0.3
	next.add(&"birds_river", -2.0)
	next.sprinkles.append({"sound": &"owl", "every": Vector2(0.1, 0.1), "db": -12.0})
	director.apply(next)
	_check(director._players.get(&"birds_river") == birds and birds.volume_db < -7.0, "the same loop moves its loudness over the fade, not restarted")
	_check(not director._players.has(AmbienceMix.key(&"town_crowd", true)) and is_instance_valid(crowd), "a loop gone fades out, still sounding a while")
	# The director polls every 0.25 s and asks for the same mix again: the fade goes on, not over.
	for i: int in 5:
		await tree.create_timer(0.1).timeout
		director.apply(next)
	_check(is_equal_approx(birds.volume_db, -2.0) and not is_instance_valid(crowd), "then, asked again and again: the loop at its loudness (%.1f dB), the other freed" % birds.volume_db)
	_check(director._sprinkle_player.playing and director._sprinkle_player.stream is AudioStreamOggVorbis and not (director._sprinkle_player.stream as AudioStreamOggVorbis).loop, "a sprinkle drops in, once, not looped")
	# Walking toward water: the target climbs a little every poll; the loop keeps up, not stuck low.
	var walk := AmbienceMix.new()
	walk.fade_seconds = 2.5
	walk.add(&"birds_river", -2.0)
	walk.add(&"stream", -20.0)
	director.apply(walk)
	for i: int in 6:
		await tree.create_timer(0.25).timeout
		var closer := AmbienceMix.new()
		closer.fade_seconds = 2.5
		closer.add(&"birds_river", -2.0)
		closer.add(&"stream", -20.0 + 2.0 * float(i + 1))
		director.apply(closer)
	await tree.create_timer(0.25).timeout
	var stream_db: float = (director._players[&"stream"] as AudioStreamPlayer).volume_db
	_check(stream_db > -22.0, "walking toward water for 1.75 s: the water is up near its loudness (%.1f dB, wanted -8)" % stream_db)
	director.apply(AmbienceMix.new())
	await tree.create_timer(2.8).timeout
	_check(director._players.is_empty() and director.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer and n != director._sprinkle_player and n.get_parent() == director and n.name != "Step").is_empty(), "nothing wanted: every loop fades and goes")
	director.queue_free()
	await tree.process_frame


func _test_footsteps(tree: SceneTree) -> void:
	var rules: AmbienceRules = AmbienceRules.load_default()
	var steps := FootstepPlayer.new(rules.footsteps)
	tree.root.add_child(steps)
	var layer: TileMapLayer = _ground(tree)
	steps.ground_layer = layer
	await tree.process_frame
	var player: AudioStreamPlayer = steps.get_node("Step")
	_check(player.bus == AudioBuses.EFFECTS, "footsteps play on the Effects bus")
	_check(steps.set_for("street") == "stone" and steps.set_for("floor_wood") == "wood" and steps.set_for("grass") == "grass" and steps.set_for("path") == "soft" and steps.set_for("water") == "", "each ground its set; water none")
	var at: Vector2 = _cell(Vector2i(0, 0))
	steps.walk_to(at)
	for i: int in 7:
		at.x += 8.0
		steps.walk_to(at)
	_check(steps.steps == 1 and player.playing and player.stream is AudioStreamRandomizer, "56 px walked on the street: a step")
	steps.walk_to(at + Vector2(0.0, 16.0 * 3.0 + 20.0))
	for i: int in 9:
		at.x += 8.0
		steps.walk_to(Vector2(at.x, _cell(Vector2i(0, 3)).y))
	_check(steps.steps == 1, "jumped onto the water and walked a stride there: no step")
	steps.walk_to(_cell(Vector2i(0, 1)))
	for i: int in 8:
		steps.walk_to(_cell(Vector2i(0, 1)) + Vector2(8.0 * (i + 1), 0.0))
	_check(steps.steps == 2, "placed on grass (a jump, not a step), then a stride: one step")
	var walker := WorldCharacterBody2D.new()
	walker.running = true
	steps.follow(walker)
	var walk_db := player.volume_db
	at = _cell(Vector2i(0, 2))
	steps.walk_to(at)
	for i: int in 8:
		at.x += 8.0
		steps.walk_to(at)
	_check(steps.steps == 2, "a running stride is longer than the walk's 56 px")
	at.x += 8.0
	steps.walk_to(at)
	_check(steps.steps == 3 and player.volume_db > walk_db, "running: a heavier step at 72 px")
	for i: int in 8:
		at.x += 8.0
		steps.walk_to(at)
	walker.running = false
	steps.walk_to(at)
	_check(steps.steps == 3, "releasing run does not sound a step")
	steps.walk_to(at + Vector2.RIGHT * 8.0)
	_check(steps.steps == 4 and player.volume_db == walk_db, "walking resumes in stride at its own volume")
	walker.free()
	layer.free()
	steps.free()


## A real New Game: the shell has its AmbienceDirector; in 饮风客栈 (indoors) it hears the room
## and the town through the walls, and steps go with the player.
func _test_new_game(tree: SceneTree) -> void:
	var shell: ApplicationShellController = SHELL_SCENE.instantiate()
	shell.configure_before_start(GameSaveStorageProfile.isolated_test("ambience"), ShellTests.MemoryFiles.new())
	tree.root.add_child(shell)
	await _frames(tree, 2)
	_check(shell.ambience != null and shell.ambience.get_parent() == shell and shell.ambience.footsteps != null, "the shell has its ambience and footsteps")
	var director := shell.ambience
	var voice_count := director.get_child_count()
	var title := AmbienceContext.new()
	var birds: AudioStreamPlayer = director._players.get(&"dawn_chorus")
	for scene: StringName in [&"maples", &"pavilion", &"inn", &"market", &"skiff", &"egret", &"harbor", &"camp", &"hearth", &"trail", &"skiff", &"trail"]:
		title.title_scene = scene
		director.apply(director.rules.mix(title, ""))
		_check(director.get_child_count() == voice_count, "turning to %s keeps the same pool of title voices" % scene)
	await tree.create_timer(1.35).timeout
	_check(birds != null and director._players.get(&"dawn_chorus") == birds and birds.playing, "a quick return to the trail cancels the old stop")
	for sound: StringName in [&"town_crowd", &"night_village", &"stream", &"night_still", &"leaves", &"inn_murmur", &"birds_river", &"river", &"wind_howl", &"stove"]:
		_check(director._title_voices.has(sound) and not director._title_voices[sound].playing, "%s falls silent after returning to the trail" % sound)
	_check(PublicNewGameTestFixture.request(shell), "New Game")
	await _frames(tree, 4)
	await tree.create_timer(AmbienceDirector.POLL_SECONDS * 3.0).timeout
	var session: WorldSessionController = shell.runtime_host().current_session()
	var context := AmbienceContext.new()
	_check(MusicDirector.read_shell(shell, context) == session and context.indoors and context.region_id == &"snow", "read as 雪亭镇, indoors")
	var body: WorldCharacterBody2D = shell.ambience.read_ambience(session, context)
	_check(body != null and context.ground != "", "the player's body and the ground under it: %s" % context.ground)
	_check(not shell.ambience.mix.layers.is_empty() and shell.ambience.mix.layers.keys().any(func(key: StringName) -> bool: return AmbienceMix.is_muffled(key)), "the town heard through the walls: %s" % [shell.ambience.mix.layers.keys()])
	_check(shell.ambience.playing_layers().size() == shell.ambience.mix.layers.size(), "every loop wanted is sounding")
	shell.free()
	await tree.process_frame


func _frames(tree: SceneTree, count: int) -> void:
	for i: int in count:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
