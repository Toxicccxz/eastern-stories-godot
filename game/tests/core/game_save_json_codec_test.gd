extends RefCounted

const Fixture := preload("res://tests/support/game_save_test_fixture.gd")

var _assertion_count: int = 0
var _failures: Array[String] = []


func run_all() -> Dictionary[String, Variant]:
	_test_decimal_int64_contract()
	_test_substantial_round_trip_and_determinism()
	_test_equivalent_input_order_is_canonical()
	_test_strict_shape_and_security_failures()
	_test_finite_position_and_duplicate_failures()
	_test_known_condition_payload_compatibility()
	_test_input_arrays_are_defensive()
	_test_adopted_parts()
	_test_npc_memory()
	_test_player_temps()
	_test_counters_and_chant()
	_test_journal_and_known_items()
	_test_busy()
	_test_day_seconds()
	_test_sky()
	return {"assertions": _assertion_count, "failures": _failures.duplicate()}


## The time of day (DECISIONS「昼夜」): schema 3's root `day_seconds`, always written, a time of
## day; a schema 2 file (no such key) is refused.
func _test_day_seconds() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	_assert_eq(source.day_seconds, DayClock.NEW_GAME_SECONDS, "a snapshot starts in the morning")
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(source.with_day_seconds(40000))
	_assert_true(encoded.text.contains("\"day_seconds\": \"40000\""), "written as a decimal int64")
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(decoded.succeeded() and decoded.snapshot.day_seconds == 40000, "read back")
	var root: Dictionary = JSON.parse_string(encoded.text)
	root.erase("day_seconds")
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.MISSING_FIELD, "a save without the time of day is refused")
	root["day_seconds"] = "86400"
	_assert_false(_decode_root(root).succeeded(), "a day has 86400 seconds: 86400 is not a time of day")
	root["day_seconds"] = "-1"
	_assert_false(_decode_root(root).succeeded(), "nor is -1")
	root["day_seconds"] = "0"
	root["metadata"]["schema_version"] = 2
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.UNSUPPORTED_GAME_SCHEMA, "a schema 2 save is refused (fail closed)")
	_assert_false(GameSaveSnapshotValidator.validate(Fixture.substantial().with_day_seconds(90000)).succeeded(), "the validator refuses a time past the day")


## The cloud (DECISIONS「天气」): schema 4's root `sky_level` and `sky_minutes_left`, always
## written, a level and a wait; a schema 3 file (without them) is refused.
func _test_sky() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	_assert_true(source.sky_level == SkyState.NEW_GAME_LEVEL and source.sky_minutes_left == SkyState.NEW_GAME_MINUTES, "a snapshot starts with a few clouds")
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(source.with_sky(3, 77))
	_assert_true(encoded.text.contains("\"sky_level\": \"3\"") and encoded.text.contains("\"sky_minutes_left\": \"77\""), "written as decimal ints")
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(decoded.succeeded() and decoded.snapshot.sky_level == 3 and decoded.snapshot.sky_minutes_left == 77, "read back")
	_assert_true(decoded.snapshot.duplicate_snapshot().sky_level == 3 and decoded.snapshot.duplicate_snapshot().sky_minutes_left == 77, "and copied")
	var root: Dictionary = JSON.parse_string(encoded.text)
	root.erase("sky_level")
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.MISSING_FIELD, "a save without the cloud is refused")
	root = JSON.parse_string(encoded.text)
	root["sky_level"] = "5"
	_assert_false(_decode_root(root).succeeded(), "five levels: 5 is not one")
	root = JSON.parse_string(encoded.text)
	root["sky_minutes_left"] = "241"
	_assert_false(_decode_root(root).succeeded(), "a wait is at most 240 minutes")
	root = JSON.parse_string(encoded.text)
	root["sky_minutes_left"] = "0"
	_assert_true(_decode_root(root).succeeded(), "a wait of 0 (a change due) is read")
	root = JSON.parse_string(encoded.text)
	root.erase("sky_level")
	root.erase("sky_minutes_left")
	root["metadata"]["schema_version"] = 3
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.UNSUPPORTED_GAME_SCHEMA, "a schema 3 save is refused (fail closed)")
	_assert_false(GameSaveSnapshotValidator.validate(Fixture.substantial().with_sky(7, 0)).succeeded(), "the validator refuses a level past the five")
	_assert_false(GameSaveSnapshotValidator.validate(Fixture.substantial().with_sky(0, 300)).succeeded(), "and a wait past four hours")


## The player's set_temp() flags (owner): written only when there are some, read back exactly.
func _test_player_temps() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	_assert_false(GameSaveJsonCodec.encode(source).text.contains("\"temps\""), "no flags, no temps written")
	var player: GameSaveValueTypes.PlayerRuntimeSnapshot = source.player
	player.temps = {"moon/问题二": 1, "latemoon/茶": 1}
	var with_temps := GameSaveSnapshot.new(source.metadata, source.session_kind, source.item_id_allocator, player, source.npc_spawn_states, source.corpses, source.items, source.combat_rng, source.npc_initialization_rng, source.world_interaction_rng)
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(with_temps)
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(encoded.succeeded() and decoded.succeeded(), "a save with temps encodes and decodes")
	if not decoded.succeeded():
		return
	_assert_eq(decoded.snapshot.player.temps, {"latemoon/茶": 1, "moon/问题二": 1}, "the flags come back")
	_assert_eq(GameSaveJsonCodec.encode(decoded.snapshot).text, encoded.text, "temps re-encode the same")
	var root: Dictionary = JSON.parse_string(encoded.text)
	root["player"]["temps"] = {}
	_assert_false(_decode_root(root).succeeded(), "empty temps are refused (never written)")


## A busy that stands (owner, 2026-10-17: Save never waits on it): the player's and an
## NPC's, written only while they stand, read back exactly, a spent busy whose interrupt
## value still stands and a negative one included; a free one written is refused.
func _test_busy() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	var plain: String = GameSaveJsonCodec.encode(source).text
	_assert_false(plain.contains("\"busy\""), "nobody busy: no busy is written")
	var player: GameSaveValueTypes.PlayerRuntimeSnapshot = source.player
	player.busy_value = 0
	player.busy_interrupt = 3
	var npc: GameSaveValueTypes.NpcSpawnStateSnapshot = source.npc_spawn_states[0]
	npc.busy_value = 5
	var busy := GameSaveSnapshot.new(source.metadata, source.session_kind, source.item_id_allocator, player, [npc], source.corpses, source.items, source.combat_rng, source.npc_initialization_rng, source.world_interaction_rng)
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(busy)
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(encoded.succeeded() and decoded.succeeded(), "a save with busy encodes and decodes")
	if not decoded.succeeded():
		return
	_assert_eq([decoded.snapshot.player.busy_value, decoded.snapshot.player.busy_interrupt], [0, 3], "the player's spent busy keeps its interrupt value")
	_assert_eq([decoded.snapshot.npc_spawn_states[0].busy_value, decoded.snapshot.npc_spawn_states[0].busy_interrupt], [5, 0], "the NPC's busy comes back")
	_assert_eq(GameSaveJsonCodec.encode(decoded.snapshot).text, encoded.text, "busy re-encodes the same")
	var old: GameSaveResult = GameSaveJsonCodec.decode(plain)
	_assert_true(old.succeeded() and old.snapshot.player.busy_value == 0 and old.snapshot.npc_spawn_states[0].busy_value == 0, "a save without busy loads everyone free")
	var root: Dictionary = JSON.parse_string(encoded.text)
	root["npc_spawn_states"][0]["busy"] = {"value": "-2", "interrupt": "0"}
	var negative: GameSaveResult = _decode_root(root)
	_assert_true(negative.succeeded() and negative.snapshot.npc_spawn_states[0].busy_value == -2, "a negative busy (action.c allows it) comes back")
	root["npc_spawn_states"][0]["busy"] = {"value": "0", "interrupt": "0"}
	_assert_false(_decode_root(root).succeeded(), "a free busy is refused (never written)")
	root["npc_spawn_states"][0]["busy"] = {"value": "1"}
	_assert_false(_decode_root(root).succeeded(), "a busy without its interrupt value is refused")


## The player's set("taolin_steps") (CharacterState.counters) and an NPC's chant under way
## (owner, 乔阴 C: its stage and the time left): written only when there are some, read back
## exactly; empty or negative ones are refused.
func _test_counters_and_chant() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	var plain: String = GameSaveJsonCodec.encode(source).text
	_assert_false(plain.contains("\"counters\"") or plain.contains("\"chant\""), "none set: neither is written")
	var player: GameSaveValueTypes.PlayerRuntimeSnapshot = source.player
	player.character.counters = {"taolin_steps": 6, QinggongRules.SPENT: 234567}
	var npc: GameSaveValueTypes.NpcSpawnStateSnapshot = source.npc_spawn_states[0]
	npc.chant_stage = 2
	npc.chant_left_ms = 12500
	var with_both := GameSaveSnapshot.new(source.metadata, source.session_kind, source.item_id_allocator, player, [npc], source.corpses, source.items, source.combat_rng, source.npc_initialization_rng, source.world_interaction_rng).with_maze_notes({&"choyin.taolin.landmark.note": 4})
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(with_both)
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(encoded.succeeded() and decoded.succeeded(), "a save with counters and a chant encodes and decodes")
	if not decoded.succeeded():
		return
	var back: GameSaveValueTypes.NpcSpawnStateSnapshot = decoded.snapshot.npc_spawn_states[0]
	_assert_eq(decoded.snapshot.player.character.counters, player.character.counters, "taolin_steps and precise stamina come back")
	_assert_eq([back.chant_stage, back.chant_left_ms], [2, 12500], "the chant's stage and time come back")
	_assert_eq(decoded.snapshot.maze_notes, {&"choyin.taolin.landmark.note": 4}, "the 字条's note comes back (默认)")
	_assert_false(plain.contains("\"maze_notes\""), "no note drawn: no maze_notes written")
	_assert_eq(GameSaveJsonCodec.encode(decoded.snapshot).text, encoded.text, "both re-encode the same")
	var root: Dictionary = JSON.parse_string(encoded.text)
	root["player"]["character"]["counters"] = {QinggongRules.RESERVE: "130000"}
	var rested := _decode_root(root)
	_assert_true(rested.succeeded() and rested.snapshot.player.character.counters[QinggongRules.RESERVE] == 130000, "partial rest reserve survives a save")
	root["player"]["character"]["counters"][QinggongRules.SPENT] = "1"
	_assert_false(_decode_root(root).succeeded(), "cannot retain a reserve with a depleted bar")
	root["player"]["character"]["counters"] = {QinggongRules.RESERVE: "200001"}
	_assert_false(_decode_root(root).succeeded(), "reserve cannot exceed the cap")
	root["player"]["character"]["counters"] = {QinggongRules.SPENT: "1000001"}
	_assert_false(_decode_root(root).succeeded(), "stamina cannot be overdrawn")
	root["player"]["character"]["counters"] = {}
	_assert_false(_decode_root(root).succeeded(), "empty counters are refused (never written)")
	root = JSON.parse_string(encoded.text)
	root["npc_spawn_states"][0]["memory"]["chant"] = {"stage": "-1", "left_ms": "0"}
	_assert_false(_decode_root(root).succeeded(), "a chant without a stage is refused")
	root["npc_spawn_states"][0]["memory"]["chant"] = {"stage": "1"}
	_assert_false(_decode_root(root).succeeded(), "a chant without its time is refused")
	root = JSON.parse_string(encoded.text)
	root["maze_notes"] = {"choyin.taolin.landmark.note": "-1"}
	_assert_false(_decode_root(root).succeeded(), "a negative note is refused")
	root["maze_notes"] = {}
	_assert_false(_decode_root(root).succeeded(), "empty maze_notes are refused (never written)")


## The 任务 page's entries and the items carried (界面重构 C): written only when there are
## some, read back exactly; a save without them (older ones) loads with none.
func _test_journal_and_known_items() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	var plain: String = GameSaveJsonCodec.encode(source).text
	_assert_false(plain.contains("\"journal\"") or plain.contains("\"known_items\""), "nothing recorded: neither is written")
	var player: GameSaveValueTypes.PlayerRuntimeSnapshot = source.player
	player.character.journal = {"snow.wei_wuji/paid": 2, "green.jade/elder": 1}
	player.character.known_items = {"es2:obj/cloth": 1}
	player.character.known_moves = {"es2:adm/daemons/race/beast/bite": 3}
	player.character.insights = {"lesson/liuh-ken": 2, "habit/snow.npc.girl/fonxansword/1/perform": 3}
	player.character.visited_maps = {"snow.outdoor": 1, "snow.inn": 2}
	player.character.asked_topics = {"snow.npc.waiter/官爷": 3, "snow.npc.waiter/老鼠": 4}
	player.character.waypoint_map = &"snow.inn"
	player.character.waypoint_zone = &"snow.inn"
	var with_both := GameSaveSnapshot.new(source.metadata, source.session_kind, source.item_id_allocator, player, source.npc_spawn_states, source.corpses, source.items, source.combat_rng, source.npc_initialization_rng, source.world_interaction_rng)
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(with_both)
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(encoded.succeeded() and decoded.succeeded(), "a save with journal entries and known items encodes and decodes")
	if not decoded.succeeded():
		return
	_assert_eq(decoded.snapshot.player.character.journal, {"green.jade/elder": 1, "snow.wei_wuji/paid": 2}, "the entries come back with their order")
	_assert_eq(decoded.snapshot.player.character.known_items, {"es2:obj/cloth": 1}, "the known items come back")
	_assert_eq(decoded.snapshot.player.character.known_moves, {"es2:adm/daemons/race/beast/bite": 3}, "the moves watched (识招) come back with their counts")
	_assert_eq(decoded.snapshot.player.character.insights, {"habit/snow.npc.girl/fonxansword/1/perform": 3, "lesson/liuh-ken": 2}, "the 见识录's notes (战斗拍数 D) come back")
	_assert_eq(decoded.snapshot.player.character.visited_maps, {"snow.inn": 2, "snow.outdoor": 1}, "the maps stood on come back with their order")
	_assert_eq(decoded.snapshot.player.character.asked_topics, {"snow.npc.waiter/官爷": 3, "snow.npc.waiter/老鼠": 4}, "the 打听 topics heard come back with which answer (DECISIONS「打听话题」)")
	_assert_eq(decoded.snapshot.player.character.waypoint_map, &"snow.inn", "the 指路 comes back")
	_assert_eq(decoded.snapshot.player.character.waypoint_zone, &"snow.inn", "with its zone")
	_assert_eq(GameSaveJsonCodec.encode(decoded.snapshot).text, encoded.text, "both re-encode the same")
	var old: GameSaveResult = GameSaveJsonCodec.decode(plain)
	_assert_true(old.succeeded() and old.snapshot.player.character.visited_maps.is_empty() and old.snapshot.player.character.waypoint_map.is_empty() and not plain.contains("waypoint"), "a save without the 地图 fields loads with none (never written when empty)")
	_assert_true(old.succeeded() and old.snapshot.player.character.journal.is_empty() and old.snapshot.player.character.known_items.is_empty() and old.snapshot.player.character.known_moves.is_empty() and not plain.contains("known_moves"), "a save without them loads with none (known_moves never written when empty)")
	_assert_true(old.snapshot.player.character.insights.is_empty() and not plain.contains("insights"), "insights never written when empty, none when missing")
	var root: Dictionary = JSON.parse_string(encoded.text)
	root["player"]["character"]["waypoint"] = {"map": "", "zone": ""}
	_assert_false(_decode_root(root).succeeded(), "a 指路 to no map is refused (never written)")
	root = JSON.parse_string(encoded.text)
	root["player"]["character"]["journal"] = {}
	_assert_false(_decode_root(root).succeeded(), "an empty journal is refused (never written)")
	root = JSON.parse_string(encoded.text)
	root["player"]["character"]["known_items"] = {"es2:obj/cloth": "0"}
	_assert_false(_decode_root(root).succeeded(), "an order below 1 is refused")


## An NPC's memory (owner, 乔阴 B): written only when it has some, its flags in name order,
## a false flag kept (drunk.c's has_alcohol drunk dry), and read back exactly.
func _test_npc_memory() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	var plain: String = GameSaveJsonCodec.encode(source).text
	_assert_false(plain.contains("\"memory\""), "an NPC that remembers nothing writes no memory")
	var npc: GameSaveValueTypes.NpcSpawnStateSnapshot = source.npc_spawn_states[0]
	npc.flags = {&"inquiry_deleted/桃木箱子": true, &"chest_found": true, &"has_alcohol": false}
	npc.combat_chat_chance = 10
	npc.pills_left = 3
	npc.times_caught = 2
	var remembering := GameSaveSnapshot.new(source.metadata, source.session_kind, source.item_id_allocator, source.player, [npc], source.corpses, source.items, source.combat_rng, source.npc_initialization_rng, source.world_interaction_rng)
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(remembering)
	_assert_true(encoded.succeeded() and encoded.text.contains("\"memory\"") and encoded.text.find("chest_found") < encoded.text.find("has_alcohol"), "the memory is written, flags in name order")
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(decoded.succeeded(), "a save with memory decodes")
	if not decoded.succeeded():
		return
	var back: GameSaveValueTypes.NpcSpawnStateSnapshot = decoded.snapshot.npc_spawn_states[0]
	_assert_eq(back.flags, {&"chest_found": true, &"has_alcohol": false, &"inquiry_deleted/桃木箱子": true}, "flags come back, the false one too")
	_assert_eq([back.combat_chat_chance, back.pills_left, back.times_caught], [10, 3, 2], "the chat chance, the pills and times caught come back")
	_assert_eq(GameSaveJsonCodec.encode(decoded.snapshot).text, encoded.text, "memory re-encodes the same")
	var root: Dictionary = JSON.parse_string(encoded.text)
	root["npc_spawn_states"][0]["memory"] = {}
	_assert_false(_decode_root(root).succeeded(), "an empty memory is refused (it is never written)")
	root["npc_spawn_states"][0]["memory"] = {"pills_left": "-2"}
	_assert_false(_decode_root(root).succeeded(), "a negative count is refused")


func _test_decimal_int64_contract() -> void:
	var valid: Array[int] = [0, 1, -1, 42, 9223372036854775807, -9223372036854775807 - 1]
	for value: int in valid:
		var encoded: String = DecimalInt64Codec.encode(value)
		var decoded: GameSaveResult = DecimalInt64Codec.decode(encoded, "integer")
		_assert_true(decoded.succeeded(), "canonical int64 decodes: %s" % encoded)
		_assert_eq(DecimalInt64Codec.integer_value(decoded), value, "canonical int64 round-trips: %s" % encoded)
	var invalid: Array[Variant] = ["", " ", "\t1", "+1", "01", "-0", "-01", "1.0", "1e3", "0x10", "１２", "١", "9223372036854775808", "-9223372036854775809", 1]
	for value: Variant in invalid:
		var result: GameSaveResult = DecimalInt64Codec.decode(value, "integer")
		_assert_false(result.succeeded(), "invalid decimal rejects: %s" % str(value))
	_assert_eq(DecimalInt64Codec.decode("9223372036854775808").outcome, GameSaveResult.Outcome.INTEGER_OUT_OF_RANGE, "positive overflow is typed")
	_assert_eq(DecimalInt64Codec.decode("-9223372036854775809").outcome, GameSaveResult.Outcome.INTEGER_OUT_OF_RANGE, "negative overflow is typed")


func _test_substantial_round_trip_and_determinism() -> void:
	var source: GameSaveSnapshot = Fixture.substantial()
	var encoded: GameSaveResult = GameSaveJsonCodec.encode(source)
	_assert_true(encoded.succeeded(), "nontrivial typed snapshot encodes")
	_assert_true(encoded.text.contains("\"9223372036854775807\""), "gameplay int64 is encoded as a JSON string")
	_assert_true(encoded.text.contains("\"-9223372036854775808\""), "INT64_MIN is encoded losslessly")
	_assert_false(encoded.text.contains("script"), "save has no serialized script field")
	var decoded: GameSaveResult = GameSaveJsonCodec.decode(encoded.text)
	_assert_true(decoded.succeeded(), "nontrivial JSON decodes to typed snapshot")
	var reencoded: GameSaveResult = GameSaveJsonCodec.encode(decoded.snapshot)
	_assert_eq(reencoded.text, encoded.text, "typed round-trip has canonical deterministic JSON")
	_assert_eq(decoded.snapshot.player.character.kee.current, 82, "player resource value survives")
	_assert_eq(decoded.snapshot.player.character.skills.raw_levels[0].skill_id, &"force", "skill records sort by stable ID")
	_assert_eq(decoded.snapshot.player.character.conditions[1].legacy_message, "毒性仍在。", "typed poison payload survives UTF-8")
	_assert_eq(decoded.snapshot.player.world_location.zone_id, &"zone:pine", "zone survives independently")
	_assert_eq(decoded.snapshot.player.world_location.combat_location_id, &"combat:pine", "combat location survives independently")
	_assert_eq(decoded.snapshot.items.schema_version, 3, "embedded item schema stays independently versioned")
	_assert_eq(decoded.snapshot.items.item_records.size(), 4, "existing native item records are directly embedded")
	_assert_eq(decoded.snapshot.npc_spawn_states.size(), 1, "typed NPC structural record survives")
	_assert_eq(decoded.snapshot.corpses.size(), 1, "typed corpse structural record survives")
	var detached_player = decoded.snapshot.player
	detached_player.character.kee.current = -1
	_assert_eq(decoded.snapshot.player.character.kee.current, 82, "root snapshot returns defensive nested values")
	var detached_items: NativeItemStateSnapshot = decoded.snapshot.items
	detached_items._schema_version = 99
	_assert_eq(decoded.snapshot.items.schema_version, 3, "embedded item snapshot getter is defensive")


func _test_equivalent_input_order_is_canonical() -> void:
	var root: Dictionary = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["skills"]["mappings"].append({"use_id": "unarmed", "skill_id": "unarmed"})
	var second_npc: Dictionary = root["npc_spawn_states"][0].duplicate(true)
	second_npc["spawn_id"] = "spawn:fat"
	second_npc["spawn_point_id"] = "spawn-point:fat"
	second_npc["character_id"] = "character:fat"
	root["npc_spawn_states"].append(second_npc)
	var second_corpse: Dictionary = root["corpses"][0].duplicate(true)
	second_corpse["corpse_item_instance_id"] = "corpse:fat"
	second_corpse["victim_character_id"] = "character:fat"
	root["corpses"].append(second_corpse)
	var second_equipment: Dictionary = root["items"]["equipment"][0].duplicate(true)
	second_equipment["character_id"] = "character:tall"
	root["items"]["equipment"].append(second_equipment)
	var second_armor: Dictionary = root["items"]["armor"][0].duplicate(true)
	second_armor["character_id"] = "character:tall"
	root["items"]["armor"].append(second_armor)
	var canonical: GameSaveResult = _decode_root(root)
	_assert_true(canonical.succeeded(), "multi-record ordering fixture is structurally valid")
	var canonical_text: String = GameSaveJsonCodec.encode(canonical.snapshot).text
	for values: Array in [
		root["player"]["character"]["skills"]["raw_levels"],
		root["player"]["character"]["skills"]["learned_progress"],
		root["player"]["character"]["skills"]["mappings"],
		root["player"]["character"]["conditions"],
		root["npc_spawn_states"],
		root["corpses"],
		root["items"]["records"],
		root["items"]["equipment"],
		root["items"]["armor"],
	]:
		values.reverse()
	var reordered: GameSaveResult = _decode_root(root)
	_assert_true(reordered.succeeded(), "equivalent reversed collections decode")
	_assert_eq(GameSaveJsonCodec.encode(reordered.snapshot).text, canonical_text, "ID-addressed collection ordering is canonical")


func _test_strict_shape_and_security_failures() -> void:
	_assert_eq(GameSaveJsonCodec.decode("").outcome, GameSaveResult.Outcome.MALFORMED_JSON, "empty JSON is malformed")
	_assert_eq(GameSaveJsonCodec.decode("{\"metadata\":").outcome, GameSaveResult.Outcome.MALFORMED_JSON, "truncated JSON is malformed")
	_assert_eq(GameSaveJsonCodec.decode("[]").outcome, GameSaveResult.Outcome.INVALID_ROOT, "wrong root type is typed")
	var root: Dictionary = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root.erase("player")
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.MISSING_FIELD, "missing root field rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["unknown"] = {"script": "res://evil.gd", "callable": "Callable", "node": "NodePath"}
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_ROOT, "unknown object-bearing field rejects without loading")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["metadata"]["format_id"] = "another-format"
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_FORMAT_ID, "wrong format ID rejects distinctly")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["metadata"]["schema_version"] = 5
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.UNSUPPORTED_GAME_SCHEMA, "unsupported game schema rejects distinctly")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["items"]["schema_version"] = 4
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.UNSUPPORTED_ITEM_SCHEMA, "unsupported item schema rejects distinctly")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["resources"]["kee"]["current"] = 82
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_FIELD_TYPE, "numeric gameplay integer rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["attributes"]["strength"] = "01"
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_INTEGER, "noncanonical gameplay integer rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["rng"]["combat"]["adapter_id"] = "future-rng"
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_RANDOM_STREAM, "incompatible RNG adapter rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["conditions"][0]["damage"] = "1"
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_ROOT, "known duration payload rejects poison field")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["resources"]["kee"]["typo"] = "1"
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_ROOT, "nested unknown field rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["resources"]["kee"].erase("effective")
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.MISSING_FIELD, "nested missing field rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["family"]["family_id"] = "res://evil.gd"
	_assert_true(_decode_root(root).succeeded(), "path-like gameplay text remains inert data")


func _test_finite_position_and_duplicate_failures() -> void:
	var invalid_snapshot: GameSaveSnapshot = Fixture.substantial()
	var invalid_player = invalid_snapshot.player
	invalid_player.map_position.x = NAN
	invalid_snapshot = GameSaveSnapshot.new(invalid_snapshot.metadata, invalid_snapshot.session_kind, invalid_snapshot.item_id_allocator, invalid_player, invalid_snapshot.npc_spawn_states, invalid_snapshot.corpses, invalid_snapshot.items, invalid_snapshot.combat_rng, invalid_snapshot.npc_initialization_rng, invalid_snapshot.world_interaction_rng)
	_assert_eq(GameSaveJsonCodec.encode(invalid_snapshot).outcome, GameSaveResult.Outcome.INVALID_FINITE_NUMBER, "NaN position rejects before encode")
	invalid_snapshot = Fixture.substantial()
	invalid_player = invalid_snapshot.player
	invalid_player.map_position.y = INF
	invalid_snapshot = GameSaveSnapshot.new(invalid_snapshot.metadata, invalid_snapshot.session_kind, invalid_snapshot.item_id_allocator, invalid_player, invalid_snapshot.npc_spawn_states, invalid_snapshot.corpses, invalid_snapshot.items, invalid_snapshot.combat_rng, invalid_snapshot.npc_initialization_rng, invalid_snapshot.world_interaction_rng)
	_assert_eq(GameSaveJsonCodec.encode(invalid_snapshot).outcome, GameSaveResult.Outcome.INVALID_FINITE_NUMBER, "infinite position rejects before encode")
	var root: Dictionary = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["map_position"]["x"] = "12.5"
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_FIELD_TYPE, "numeric string position rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["skills"]["raw_levels"].append(root["player"]["character"]["skills"]["raw_levels"][0].duplicate(true))
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.DUPLICATE_ID, "duplicate raw skill ID rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["items"]["records"].append(root["items"]["records"][0].duplicate(true))
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.DUPLICATE_ID, "duplicate item ID rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["npc_spawn_states"].append(root["npc_spawn_states"][0].duplicate(true))
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.DUPLICATE_ID, "duplicate NPC spawn-point ID rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	var same_spawn_slot: Dictionary = root["npc_spawn_states"][0].duplicate(true)
	same_spawn_slot["spawn_point_id"] = "spawn-point:second"
	same_spawn_slot["character_id"] = "character:second"
	root["npc_spawn_states"].append(same_spawn_slot)
	_assert_true(_decode_root(root).succeeded(), "one authored spawn may own multiple stable spawn-point slots")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["npc_spawn_states"][0]["character_id"] = root["player"]["character_id"]
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.DUPLICATE_ID, "player and NPC character IDs must be unique")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	var another_npc: Dictionary = root["npc_spawn_states"][0].duplicate(true)
	another_npc["spawn_id"] = "spawn:second"
	root["npc_spawn_states"].append(another_npc)
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.DUPLICATE_ID, "NPC character IDs must be unique across spawn records")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["conditions"].append(root["player"]["character"]["conditions"][0].duplicate(true))
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.DUPLICATE_ID, "duplicate condition ID rejects")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["items"]["equipment"].append(root["items"]["equipment"][0].duplicate(true))
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.DUPLICATE_ID, "duplicate equipment authority rejects")


func _test_known_condition_payload_compatibility() -> void:
	var root: Dictionary = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["conditions"][0] = {
		"condition_id": "bandaged",
		"payload_kind": "poison",
		"damage": "1",
		"remaining": "2",
		"legacy_message": "",
	}
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_SNAPSHOT, "known duration condition rejects poison payload")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["conditions"][0] = {
		"condition_id": "poison",
		"payload_kind": "duration",
		"remaining": "2",
	}
	_assert_eq(_decode_root(root).outcome, GameSaveResult.Outcome.INVALID_SNAPSHOT, "known poison condition rejects duration payload")
	root = JSON.parse_string(GameSaveJsonCodec.encode(Fixture.substantial()).text)
	root["player"]["character"]["conditions"][0]["condition_id"] = "open-duration"
	_assert_true(_decode_root(root).succeeded(), "open condition ID accepts represented typed duration payload")


func _test_input_arrays_are_defensive() -> void:
	var raw: Array[GameSaveValueTypes.SkillValueSnapshot] = [
		GameSaveValueTypes.SkillValueSnapshot.new(&"force", 9),
	]
	var skills := GameSaveValueTypes.SkillStateSnapshot.new(true, false, raw)
	raw[0].value = 99
	raw.append(GameSaveValueTypes.SkillValueSnapshot.new(&"unarmed", 8))
	_assert_eq(skills.raw_levels.size(), 1, "skill snapshot copies caller array")
	_assert_eq(skills.raw_levels[0].value, 9, "skill snapshot copies caller record")
	var conditions: Array[GameSaveValueTypes.ConditionSnapshot] = [
		GameSaveValueTypes.ConditionSnapshot.duration(&"bandaged", 3),
	]
	var character := GameSaveValueTypes.CharacterStateSnapshot.new(
		&"女性", null, null, null, null, null, null, null, conditions,
	)
	conditions[0].remaining = 99
	conditions.clear()
	_assert_eq(character.conditions.size(), 1, "character snapshot copies caller condition array")
	_assert_eq(character.conditions[0].remaining, 3, "character snapshot copies caller condition payload")


## `adopt` (the save capture's and the decoder's own parts): a snapshot takes them as they are,
## no copy, and still sorts them; without it the copies above stay. Every round trip here goes
## through it (the decoder builds with it).
func _test_adopted_parts() -> void:
	var raw: Array[GameSaveValueTypes.SkillValueSnapshot] = [
		GameSaveValueTypes.SkillValueSnapshot.new(&"unarmed", 8),
		GameSaveValueTypes.SkillValueSnapshot.new(&"force", 9),
	]
	var skills := GameSaveValueTypes.SkillStateSnapshot.new(true, false, raw, [], [], true)
	_assert_eq(skills.raw_levels[0].skill_id, &"force", "an adopted skill list is still sorted")
	var affiliation := CharacterAffiliationState.legacy(false)
	var character := GameSaveValueTypes.CharacterStateSnapshot.new(&"女性", null, null, null, null, null, null, skills, [], null, null, affiliation, true)
	_assert_true(character.skills == skills, "an adopted part is the snapshot's own, not a copy")
	_assert_true(character.affiliation != affiliation, "the affiliation, a live state, is copied either way")
	var location := GameSaveValueTypes.WorldLocationSnapshot.new(&"snow", &"snow.outdoor", &"snow.square", &"")
	var loadout: Array[StringName] = [&"b", &"a"]
	var npc := GameSaveValueTypes.NpcSpawnStateSnapshot.new(&"spawn", &"point", &"npc", &"npc#1", true, &"active", true, character, 20, 100, 1000, location, null, loadout, 0, true)
	_assert_true(npc.character == character and npc.world_location == location, "an adopted NPC record keeps its character and place")
	_assert_eq(npc.live_loadout_item_ids, [&"a", &"b"] as Array[StringName], "and still sorts its loadout")
	var copied := GameSaveValueTypes.NpcSpawnStateSnapshot.new(&"spawn", &"point", &"npc", &"npc#1", true, &"active", true, character, 20, 100, 1000, location)
	_assert_true(copied.character != character and copied.world_location != location, "without adopt the record copies them")
	var player := GameSaveValueTypes.PlayerRuntimeSnapshot.new(&"player", character, &"active", true, true, location, null, null, null, true)
	_assert_true(player.character == character and player.world_location == location, "an adopted player record keeps its parts")
	var later := GameSaveValueTypes.NpcSpawnStateSnapshot.new(&"spawn", &"point-2", &"npc", &"npc#2", true, &"active", true, null, 20, 100, 1000, null, null, [], 0, true)
	var records: Array[GameSaveValueTypes.NpcSpawnStateSnapshot] = [later, npc]
	var snapshot := GameSaveSnapshot.new(null, GameSaveSnapshot.SESSION_KIND_OLDPINE, null, player, records, [], null, null, null, null, WorldContentRevision.Value.LEGACY_OLDPINE_V1, true)
	_assert_eq(snapshot.npc_spawn_states[0].spawn_point_id, &"point", "an adopted save still sorts its NPC records")
	var items: Array[NativeItemRecord] = [NativeItemRecord.new(&"item-b", &"sword"), NativeItemRecord.new(&"item-a", &"sword")]
	var item_snapshot := NativeItemStateSnapshot.new(NativeItemStateSnapshot.CURRENT_SCHEMA_VERSION, items, [], [], [], [], [], true)
	_assert_eq(item_snapshot.item_records[0].item_instance_id, &"item-a", "an adopted item snapshot still sorts its records")


func _decode_root(root: Dictionary) -> GameSaveResult:
	return GameSaveJsonCodec.decode(JSON.stringify(root))


func _assert_true(value: bool, message: String) -> void:
	_assertion_count += 1
	if not value: _failures.append(message)


func _assert_false(value: bool, message: String) -> void:
	_assert_true(not value, message)


func _assert_eq(actual: Variant, expected: Variant, message: String) -> void:
	_assertion_count += 1
	if actual != expected: _failures.append("%s (expected %s, got %s)" % [message, str(expected), str(actual)])
