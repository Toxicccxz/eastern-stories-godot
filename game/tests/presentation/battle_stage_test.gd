extends RefCounted

## 战斗观感 A (DECISIONS「战斗观感 A」): a fight fought where it stands. Where its middle is set
## down (every place on free ground and reached over free ground, a wall's or a table's cells
## left alone, the nearest such middle, the same each time; where none holds everyone, the one
## that frees the most); the ring round the places and what it blows outward by the ground;
## which opening a fight gets (全程 first few of a run, then 简短; 简短 / 关 by the setting; 自动
## short; a feel with no times is instant); the setting's round trip; and one real fight on a
## built map — the camera staged lower and nearer, the exit arrows and the quest marker away, the
## panel's lines waiting, the fighters' figures stepping to their places on the ground (the
## player left, the other right) while their 2D bodies stay put, the ring drawn round them, the
## map dimmed away from it, what stands before them giving way, one who joins seated and the
## ring wider, a ripple and a flare, the ring restained, the panel back in place, a key putting
## the next opening in place at once, and at the end the ring gone, every figure back on its
## body and the camera given back. Rules are untouched.
## 战斗演出 E (DECISIONS「战斗演出 E」): the two sides — the player's card a side panel on the left
## with their bust, the target's on the right, each on a voxel banner let down as the panel opens
## and flapping when its side strikes; a name plate under each fighter's feet in their side's
## colour (a back rank's over the head), clicked to pick a target.
const Work := preload("res://tests/runtime/snow_work_income_test.gd")
const ShellTests := preload("res://tests/application/application_shell_test.gd")

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_settle()
	_ring()
	_formation()
	_ranks()
	_plates_apart()
	_kinds()
	_setting()
	_weapon_sounds()
	_stage_lights(tree)
	await _voices(tree)
	await _fight(tree)
	BattlePace.opening = BattlePace.Opening.OFF
	BattlePace.manual_turns = false
	BattleStageOpening.fights_opened = 0
	TestFeel.restore()
	return {"assertions": _count, "failures": _failures}


func _settle() -> void:
	# A duel's places, 38 px either side of the fight's middle.
	var local: Array[Vector2] = [Vector2(-38, 0), Vector2(38, 0)]
	var open := func(_point: Vector2) -> bool: return true
	_check(BattleArena.settle_on(open, Vector2(100, 100), 0.0, local, 6) == Vector2(100, 100), "open ground: the fight stays at its middle")
	_check(BattleArena.on_map(Vector2(100, 100), 0.0, Vector2(38, 0)) == Vector2(138, 100) and BattleArena.on_map(Vector2.ZERO, PI / 2.0, Vector2(10, 0)).is_equal_approx(Vector2(0, -10)), "a place turns with the camera")
	# A wall east of x = 120: the right-hand place would stand in it.
	var wall := func(point: Vector2) -> bool: return point.x < 120.0
	var moved: Vector2 = BattleArena.settle_on(wall, Vector2(100, 100), 0.0, local, 6)
	_check(BattleArena.standing(wall, Vector2(100, 100), 0.0, local) == 1 and BattleArena.standing(wall, moved, 0.0, local) == 2, "a wall where a place would be: the fight is set down where both stand free")
	_check(moved == Vector2(68, 100), "the nearest such middle: two cells west (%s)" % moved)
	_check(BattleArena.settle_on(wall, Vector2(100, 100), 0.0, local, 6) == moved, "the same place, the same middle")
	# A table on the way to a place: nobody is set down across it.
	var table := func(point: Vector2) -> bool: return not Rect2(110, 90, 12, 20).has_point(point)
	_check(table.call(Vector2(138, 100)) and BattleArena.standing(table, Vector2(100, 100), 0.0, local) == 1, "a table between the middle and a place: that place does not count")
	_check(BattleArena.standing(table, BattleArena.settle_on(table, Vector2(100, 100), 0.0, local, 6), 0.0, local) == 2, "the fight moves clear of the table")
	# A lane too narrow for both places side by side: the middle that frees the most, nearest.
	var lane := func(point: Vector2) -> bool: return absf(point.x - 100.0) < 30.0
	var best: Vector2 = BattleArena.settle_on(lane, Vector2(100, 100), 0.0, local, 6)
	_check(BattleArena.standing(lane, best, 0.0, local) == 1 and best.distance_to(Vector2(100, 100)) <= BattleArena.CELL, "nowhere holds both: the nearest middle that frees one (%s)" % best)
	_check(BattleArena.settle_on(lane, Vector2(100, 100), PI / 2.0, local, 6) == Vector2(100, 100), "seen from the side the places run along the lane: both stand")
	_check(BattleArena.standing(func(_point: Vector2) -> bool: return false, Vector2(100, 100), 0.0, local) == 0, "a middle in a wall frees nobody")


## The ring: round every place with room to spare, never smaller than its least; what it blows
## outward is the ground's; its look the mode's; one who joins widens it.
func _ring() -> void:
	var ring: Dictionary = BattleArena.data()["ring"]
	var unit: float = VoxelMapGeometry.UNIT
	var arena := BattleArena.new()
	var laid: Array[bool] = []
	arena.laid.connect(func() -> void: laid.append(true))
	arena.lay([Vector2(-1.2, 0) * unit, Vector2(1.2, 0) * unit], CombatEncounterMode.Value.LETHAL, 0.0, 0.0, 7, "grass")
	_check(laid == [true] and not arena.laying() and is_equal_approx(arena.backdrop.ring_drawn, 1.0), "no time to draw it: the ring whole at once")
	_check(is_equal_approx(arena.radius(), maxf(float(ring["min_radius"]), 1.2 + float(ring["margin"]))) and arena.footprint(0.0).get_center().is_zero_approx(), "a duel's ring: round both places with the margin to spare (%.2f)" % arena.radius())
	_check(is_equal_approx(float(arena.backdrop.parameter("ring_radius")), arena.radius()) and arena.standing_box(0.0).size.is_equal_approx(Vector2(2.4, 0.0)), "the pass over the screen draws it; the places' box inside it")
	var lethal: Dictionary = BattleArena.data()["looks"]["lethal"]
	_check((arena.backdrop.parameter("ring_colour") as Color).is_equal_approx(Color(String(lethal["ink"]))) and is_equal_approx(float(arena.backdrop.parameter("veil_strength")), float(lethal["backdrop"]["strength"])), "a 死斗's ink and veil")
	var grass: Dictionary = BattleArena.ring_for("grass")
	var wood: Dictionary = BattleArena.ring_for("floor_wood")
	_check(grass["colour"] != wood["colour"] and float(grass["specks"]) > float(wood["specks"]) and (arena.backdrop.parameter("speck_colour") as Color).is_equal_approx(Color(String(grass["colour"]))), "what the stroke blows outward is the ground's: leaves on grass, less on a floor")
	_check(BattleArena.ring_for("no such ground")["colour"] == String(ring["colour"]), "ground the table does not name: the ring's own")
	var before: float = arena.radius()
	arena.grow_to([Vector2(-1.2, 0) * unit, Vector2(1.2, 0) * unit, Vector2(3.6, 0) * unit])
	_check(arena.radius() > before and is_equal_approx(arena.footprint(0.0).get_center().x, 1.2), "one who joins: the ring wider, its middle between the outermost (%.2f)" % arena.radius())
	arena.restyle(CombatEncounterMode.Value.SPAR, 0.0)
	_check(arena.look_key == "spar" and (arena.backdrop.parameter("ring_colour") as Color).is_equal_approx(Color(String(BattleArena.data()["looks"]["spar"]["ink"]))), "restained: a 切磋's ink")
	arena.shade(0.3, 0.0)
	var spar: Dictionary = BattleArena.data()["looks"]["spar"]["backdrop"]
	_check(is_equal_approx(float(arena.backdrop.parameter("veil_strength")), float(spar["strength"]) + 0.3), "a special's dark: the veil that much deeper")
	arena.free()


func _formation() -> void:
	var data: Dictionary = BattleArena.data().get("formation", {})
	var gap: float = float(data.get("gap", 2.4)) * VoxelMapGeometry.UNIT
	var duel: Dictionary[StringName, Vector2] = BattleArena.formation([&"p"], [&"n"], data)
	_check(duel[&"p"].x < 0.0 and duel[&"n"].x > 0.0 and is_equal_approx(duel[&"n"].x - duel[&"p"].x, gap) and is_zero_approx(duel[&"p"].y), "a duel: the player left, the foe right, the gap between: %s" % [duel])
	var foes: Array[StringName] = [&"a", &"b", &"c", &"d", &"e", &"f"]
	var crowd: Dictionary[StringName, Vector2] = BattleArena.formation([&"p", &"helper"], foes, data)
	_check(crowd[&"helper"].x < crowd[&"p"].x, "a helper stands behind the player")
	_check(foes.all(func(id: StringName) -> bool: return crowd[id].x > 0.0), "every foe on the right")
	var column: float = float(data.get("column", 1.15)) * VoxelMapGeometry.UNIT
	var pair: Dictionary[StringName, Vector2] = BattleArena.formation([&"p"], [&"a", &"b"], data)
	_check(absf(pair[&"a"].x - pair[&"b"].x) >= float(data.get("stagger", 0.45)) * 2.0 * VoxelMapGeometry.UNIT - 0.01, "two side by side: apart across the screen too")
	_check(is_equal_approx(crowd[&"a"].x, gap / 2.0) and is_equal_approx(crowd[&"d"].x, gap / 2.0 + column) and is_zero_approx(crowd[&"a"].y) and is_zero_approx(crowd[&"d"].y), "six foes in two ranks of three, each led from the middle")
	_check(crowd[&"b"].x > crowd[&"a"].x and crowd[&"b"].y < crowd[&"a"].y, "a rank's back row further out")
	var places: Dictionary = {}
	for id: StringName in crowd:
		places[crowd[id]] = true
	_check(places.size() == crowd.size(), "no two in one place")


## 战斗演出 E: who stands in a back rank (their plate over their head): in each column of three,
## the two behind the nearest; the player and a lone helper never.
func _ranks() -> void:
	var opening := BattleStageOpening.new()
	opening._player_id = &"p"
	opening._mine = [&"p", &"h"]
	opening._theirs = [&"a", &"b", &"c", &"d"]
	opening._local = BattleArena.formation(opening._mine, opening._theirs, BattleArena.data().get("formation", {}))
	_check(not opening.back_rank(&"p") and not opening.back_rank(&"h"), "the player and a lone helper: front")
	_check(not opening.back_rank(&"c") and opening.back_rank(&"a") and opening.back_rank(&"b") and not opening.back_rank(&"d"), "three in a column: the nearest in front, the two behind it back; one alone in the next: front")
	opening.free()


## A crowd's plates (owner 2026-11-11: five 黑冠巨蟒, their plates on one another): one against
## five, as formation() stands them and a camera from the south-front sees them (narrow, a
## column's depth a little up the screen), every plate clear of every other; a lone plate, and
## two far apart, stay where they are.
func _plates_apart() -> void:
	var opening := BattleStageOpening.new()
	opening._player_id = &"p"
	opening._mine = [&"p"]
	opening._theirs = [&"a", &"b", &"c", &"d", &"e"]
	opening._local = BattleArena.formation(opening._mine, opening._theirs, BattleArena.data().get("formation", {}))
	for scale: float in [40.0, 26.0, 16.0]:
		var boxes: Array[Rect2] = []
		var backs: Array[bool] = []
		for id: StringName in opening._local:
			var at: Vector2 = opening._local[id] / VoxelMapGeometry.UNIT
			var feet := Vector2(640.0 + at.x * scale, 360.0 + at.y * scale * 0.45)
			var back: bool = opening.back_rank(id)
			var plate_size: Vector2 = BattleNameplates.BACK_SIZE if back else BattleNameplates.FRONT_SIZE
			if back:
				boxes.append(Rect2(feet - Vector2(plate_size.x * 0.5, plate_size.y + 2.15 * scale), plate_size))
			else:
				boxes.append(Rect2(feet + Vector2(-plate_size.x * 0.5, BattleNameplates.UNDER_PX), plate_size))
			backs.append(back)
		var laid: Array[Rect2] = BattleNameplates.lay_out(boxes, backs)
		var overlaps: Array[String] = []
		for one: int in laid.size():
			for other: int in range(one + 1, laid.size()):
				if laid[one].intersects(laid[other]):
					overlaps.append("%s/%s" % [laid[one], laid[other]])
		_check(laid.size() == 6 and overlaps.is_empty(), "one against five at %d px a unit: no two plates overlap: %s" % [scale, overlaps])
		var narrowest: float = INF
		for box: Rect2 in laid:
			narrowest = minf(narrowest, box.size.x)
		_check(narrowest >= BattleNameplates.MIN_WIDTH - 0.5, "each still wide enough for its name: %.0f" % narrowest)
	opening.free()
	var lone: Array[Rect2] = [Rect2(100, 100, 124, 30)]
	_check(BattleNameplates.lay_out(lone, [false]) == lone, "a lone plate stays")
	var pair: Array[Rect2] = [Rect2(100, 100, 124, 30), Rect2(400, 100, 124, 30)]
	_check(BattleNameplates.lay_out(pair, [false, false]) == pair, "two far apart stay")
	var small := Rect2(10, 90, 820, 195)
	var crowded: Array[Rect2] = [Rect2(320, 248, 142, 34), Rect2(407, 272, 142, 34), Rect2(480, 78, 138, 32)]
	var placed: Array[Rect2] = BattleNameplates.lay_out(crowded, [false, false, true], small)
	_check(small.encloses(placed[0]) and small.encloses(placed[1]) and small.encloses(placed[2]) and not placed[0].intersects(placed[1]), "a short field sends the front plate sideways, clear of both the controls and the player's plate")
	var stage := Rect2(194, 86, 466, 205)
	var ranks: Array[Rect2] = []
	var behind: Array[bool] = []
	for back: bool in [false, true]:
		for x: int in [275, 396, 472, 605]:
			ranks.append(Rect2(x - 62, 111 if back else 260, 124, 32))
			behind.append(back)
	var tight: Array[Rect2] = BattleNameplates.lay_out(ranks, behind, stage)
	for i: int in tight.size():
		var row_y: float = minf(ranks[i].position.y, stage.end.y - ranks[i].size.y)
		var clear: bool = i % 4 == 0 or tight[i - 1].end.x < tight[i].position.x
		_check(stage.encloses(tight[i]) and tight[i].size.x >= BattleNameplates.COMPACT_WIDTH and tight[i].position.y == row_y and clear, "3 against 5 on a short screen: off the banners, faces and other plates: %s" % tight[i])
	var stacked: Array[Rect2] = BattleNameplates.lay_out([Rect2(100, 100, 124, 30), Rect2(100, 100, 124, 30), Rect2(100, 100, 124, 30)], [false, false, false])
	_check(not stacked[0].intersects(stacked[1]) and not stacked[1].intersects(stacked[2]) and not stacked[0].intersects(stacked[2]), "three on one spot: apart " + str(stacked))


func _kinds() -> void:
	TestFeel.use()
	var full: int = GameContent.catalog().pacing().feel.opening_full_fights
	_check(full == 3, "pacing.json: the first three fights of a run open in full")
	BattlePace.opening = BattlePace.Opening.FULL
	BattleStageOpening.fights_opened = 0
	_check(BattleStageOpening.next_kind(false) == BattleStageOpening.Kind.FULL and BattleStageOpening.next_kind(true) == BattleStageOpening.Kind.SHORT, "the first: in full; under 自动, short")
	BattleStageOpening.fights_opened = full
	_check(BattleStageOpening.next_kind(false) == BattleStageOpening.Kind.SHORT, "after the first three: short")
	BattlePace.opening = BattlePace.Opening.SHORT
	BattleStageOpening.fights_opened = 0
	_check(BattleStageOpening.next_kind(false) == BattleStageOpening.Kind.SHORT, "简短: always short")
	BattlePace.opening = BattlePace.Opening.OFF
	_check(BattleStageOpening.next_kind(false) == BattleStageOpening.Kind.OFF and BattleStageOpening.next_instant(false), "关: off, at once")
	BattlePace.opening = BattlePace.Opening.FULL
	_check(not BattleStageOpening.next_instant(false), "全程 with the feel's times: not at once")
	TestFeel.restore()
	_check(BattleStageOpening.next_instant(false), "the suites' feel (no times): at once")
	var feel: FeelDefinition = TestFeel.production
	_check(feel.arena_draw_seconds > 0.0 and feel.opening_step_seconds > 0.0 and feel.opening_camera_seconds > 0.0 and feel.opening_slide_seconds > 0.0 and feel.arena_take_down_seconds > 0.0 and feel.arena_restyle_seconds > 0.0, "pacing.json carries the opening's times")


func _setting() -> void:
	var files := ShellTests.MemoryFiles.new()
	var repository := ApplicationSettingsRepository.new(files)
	var written: ApplicationSettingsResult = repository.write(ApplicationSettingsSnapshot.defaults().with_battle_opening(BattlePace.Opening.SHORT))
	var back: ApplicationSettingsResult = repository.load()
	_check(written.succeeded() and back.succeeded() and back.snapshot().battle_opening() == BattlePace.Opening.SHORT, "简短 round-trips")
	_check(ApplicationSettingsSnapshot.defaults().battle_opening() == BattlePace.Opening.FULL, "the default: 全程")
	var text: String = files.files[ApplicationSettingsRepository.SETTINGS_PATH].get_string_from_utf8()
	var older: String = text.replace("schema_version=%d" % ApplicationSettingsSnapshot.SCHEMA_VERSION, "schema_version=10")
	var lines := PackedStringArray()
	for line: String in older.split("\n"):
		if not line.begins_with("battle_opening=") and not line.begins_with("graphics_quality=") and not line.begins_with("quality_hint_told=") and not line.begins_with("pause_on_focus_loss=") and not line.begins_with("dialogue_auto=") and not line.begins_with("martial_chart=") and not line.begins_with("newcomer_tips=") and not line.begins_with("tips_learned=") and not line.begins_with("music_volume=") and not line.begins_with("effects_volume=") and not line.begins_with("ambience_volume="):
			lines.append(line)
	files.files[ApplicationSettingsRepository.SETTINGS_PATH] = "\n".join(lines).to_utf8_buffer()
	var old: ApplicationSettingsResult = repository.load()
	_check(old.succeeded() and old.snapshot().battle_opening() == BattlePace.Opening.FULL, "a version 10 file reads as 全程")
	_check(not ApplicationSettingsSnapshot.defaults().with_battle_opening(9).is_valid(), "no such opening: invalid")


## 手机稳 30 帧 (DECISIONS「手机画质」): a fight's ring drawn whole — on the desktop its lamp
## lights the fighters and they stand in a rim; on a phone's 低 there is no light and no rim, the
## ring and the veil still there; a phone's 高 as the desktop.
func _stage_lights(tree: SceneTree) -> void:
	var was_phone: bool = GraphicsQuality.phone
	var was_level: int = GraphicsQuality.level
	var lights: Dictionary[String, int] = {}
	var rims: Dictionary[String, bool] = {}
	var rings: Dictionary[String, bool] = {}
	for case: Array in [["desktop", false, GraphicsQuality.Value.LOW], ["phone 低", true, GraphicsQuality.Value.LOW], ["phone 高", true, GraphicsQuality.Value.HIGH]]:
		GraphicsQuality.phone = case[1]
		GraphicsQuality.level = case[2] # the level as the settings left it (apply() would change the renderer)
		var arena := BattleArena.new()
		tree.root.add_child(arena)
		arena.lay([Vector2(-48, 0), Vector2(48, 0)], CombatEncounterMode.Value.LETHAL, 1.0, 0.0, 7)
		arena.skip()
		lights[case[0]] = arena.find_children("*", "OmniLight3D", true, false).size()
		rims[case[0]] = (arena.backdrop.parameter("rim_half") as Vector2).x > 0.0
		rings[case[0]] = float(arena.backdrop.parameter("ring_radius")) > 0.0 and is_equal_approx(arena.backdrop.ring_drawn, 1.0)
		arena.free()
	GraphicsQuality.phone = was_phone
	GraphicsQuality.level = was_level
	_check(lights["desktop"] == 1 and lights["phone 高"] == 1 and rims["desktop"] and rims["phone 高"], "the desktop's and a phone's 高 fight: its lamp and the fighters' rim (%d, %d)" % [lights["desktop"], lights["phone 高"]])
	_check(lights["phone 低"] == 0 and not rims["phone 低"] and rings["phone 低"] and rings["desktop"], "a phone's 低: no light of the fight's own (%d) and no rim, the ring still drawn" % lights["phone 低"])


## 战斗演出 C: a blow's sounds by what it was struck with — the player's own: the weapon's layer
## over a hit (a sword's slice, a hammer's thock, a whip's crack) and, quieter, over a parry; a
## whip's miss at its own pitch; a bare-handed 抓伤 the claw's slice; a blow between two others:
## the thud alone, its miss quieter.
func _weapon_sounds() -> void:
	var sword: BattleNarrationLine = _blow(&"p", &"n", CombatAttackResult.Outcome.HIT, &"sword", "刺伤")
	var cues: Array[Array] = BattleSounds.for_line(sword, false, false)
	_check(cues[0][0] == BattleSounds.SLICE and is_equal_approx(float(cues[0][1]), 1.0) and cues.any(func(cue: Array) -> bool: return cue[0] == BattleSounds.THUD), "a sword's hit: the slice over the thud: %s" % [cues])
	var hammer: Array[Array] = BattleSounds.for_line(_blow(&"p", &"n", CombatAttackResult.Outcome.HIT, &"hammer", "瘀伤"), false, false)
	_check(hammer[0][0] == BattleSounds.THOCK and is_equal_approx(float(hammer[0][1]), 0.8), "a hammer's: the thock, low")
	var whip_miss: Array[Array] = BattleSounds.for_line(_blow(&"p", &"n", CombatAttackResult.Outcome.DODGE, &"whip", "鞭伤"), false, false)
	_check(whip_miss == [[BattleSounds.WHOOSH, 1.5, 0.0]], "a whip's miss: its own whistle: %s" % [whip_miss])
	var parry: Array[Array] = BattleSounds.for_line(_blow(&"p", &"n", CombatAttackResult.Outcome.PARRY, &"blade", "割伤"), false, false)
	_check(parry.size() == 2 and parry[1][0] == BattleSounds.SLICE and float(parry[1][2]) < -6.0, "a blade parried: the clang and a quiet slice")
	var claw: Array[Array] = BattleSounds.for_line(_blow(&"p", &"n", CombatAttackResult.Outcome.HIT, &"", "抓伤"), false, false)
	_check(claw[0][0] == BattleSounds.SLICE and is_equal_approx(float(claw[0][1]), 1.3), "a bare-handed claw: a high slice")
	var fist: Array[Array] = BattleSounds.for_line(_blow(&"p", &"n", CombatAttackResult.Outcome.HIT, &"", "瘀伤"), false, false)
	_check(not fist.any(func(cue: Array) -> bool: return cue[0] in [BattleSounds.SLICE, BattleSounds.THOCK]), "a fist: no layer")
	var theirs: BattleNarrationLine = _blow(&"a", &"b", CombatAttackResult.Outcome.HIT, &"sword", "刺伤")
	_check(not BattleSounds.mine(theirs, &"p") and BattleSounds.for_line(theirs, false, false, false) == [[BattleSounds.THUD, 1.0, BattleSounds.PLAIN_HIT_DB]], "a blow between two others: the thud alone")
	_check(BattleSounds.for_line(_blow(&"a", &"b", CombatAttackResult.Outcome.DODGE, &"", ""), false, false, false)[0][2] == BattleSounds.OTHERS_MISS_DB, "their miss quieter")
	_check(BattleSounds.priority_of(theirs, false, &"p") == BattleSounds.PRIORITY_OTHERS and BattleSounds.priority_of(sword, false, &"p") == BattleSounds.PRIORITY_MINE and BattleSounds.priority_of(theirs, true, &"p") == BattleSounds.PRIORITY_KEPT, "priorities: theirs, mine, a felling blow kept")
	_check(sword.weapon_skill == &"sword" and sword.damage_type == "刺伤", "the line carries what it was struck with")


## The voices: a sound of theirs never takes the player's voice; the player's takes theirs.
func _voices(tree: SceneTree) -> void:
	var sounds := BattleSounds.new()
	tree.root.add_child(sounds)
	await tree.process_frame
	for index: int in BattleSounds.VOICES:
		sounds.play(BattleSounds.GONG, 1.0, -30.0, BattleSounds.PRIORITY_MINE)
	var busy: bool = sounds._players.all(func(player: AudioStreamPlayer) -> bool: return player.playing)
	if busy:
		var before: int = sounds.played.size()
		sounds.play(BattleSounds.THUD, 1.0, -30.0, BattleSounds.PRIORITY_OTHERS)
		_check(sounds.played.size() == before, "every voice the player's: a sound of theirs is not played")
		sounds.play(BattleSounds.DRUM, 1.0, -30.0, BattleSounds.PRIORITY_KEPT)
		_check(sounds.played.size() == before + 1 and sounds._voice_priority.has(BattleSounds.PRIORITY_KEPT), "a felling blow's drum takes the oldest of them")
	else:
		_check(sounds._voice_for(BattleSounds.PRIORITY_IDLE) >= 0, "the audio driver plays nothing: a free voice is always there")
	sounds.free()


static func _blow(actor: StringName, target: StringName, outcome: int, weapon: StringName, wound: String) -> BattleNarrationLine:
	return BattleNarrationLine.new("x").with_blow(actor, target, "金光泻地", outcome, -1).with_ring(CombatMoveTags.QUICK, 0).with_arms(weapon, wound)


func _fight(tree: SceneTree) -> void:
	var session: WorldSessionController = Work.create_session(tree)
	await tree.process_frame
	session.set_process(false)
	var map: WorldMapController = MapPlaces.enter(session, &"snow.school2", &"snow.school2.trainee.2")
	_check(map != null, "beside a trainee in the 武馆")
	if map == null:
		session.free()
		return
	await tree.physics_frame
	var view := map.get_node_or_null("MapView") as WorldVoxelView
	for _frame: int in 600:
		if view != null and view._built:
			break
		await tree.process_frame
	_check(view != null and view._built, "the map's voxel world is built")
	var ui: BattlePresentationController = session.get_node("BattlePresentationLayer/BattleSurface")
	TestFeel.use()
	BattlePace.opening = BattlePace.Opening.FULL
	BattlePace.manual_turns = true
	BattleStageOpening.fights_opened = 0
	var trainee: NpcRuntimeState = MapPlaces.npc_at(session, &"snow.school2.trainee.2")
	for state: CharacterState in [session.player_runtime().state, trainee.character_state]:
		state.vitality = CharacterResourceState.new(100000, 100000, 100000) # TEST-ONLY: nobody falls
	var trainee_body: WorldCharacterBody2D = map.runtime_body_for_character(trainee.character_id)
	map.select_npc(trainee.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "an attack starts")
	await tree.process_frame
	await tree.process_frame
	await tree.process_frame
	var opening: BattleStageOpening = ui.opening
	_check(opening.running() and opening.kind == BattleStageOpening.Kind.FULL, "the first fight opens in full")
	var arena: BattleArena = opening.arena
	_check(arena != null and arena.get_parent() == view.world and arena.laying() and arena.backdrop.ring_drawn < 1.0, "the ring is being drawn in the map's voxel world")
	var player_at: Vector2 = map.player_body.global_position
	var trainee_at: Vector2 = trainee_body.global_position
	_check(opening.backdrop != null and opening.backdrop == arena.backdrop and opening.stepped() < 1.0, "the veil is there and the fighters still stepping to their places")
	_check(view.staged, "the camera is staged")
	var frame: Array = opening.frame()
	var pitch: float = rad_to_deg(atan(float(frame[1]) / WorldVoxelView.VIEW_RADIUS))
	var camera_data: Dictionary = BattleArena.data()["camera"]
	_check((is_equal_approx(snappedf(pitch, 0.1), float(camera_data["pitch_degrees"])) or is_equal_approx(snappedf(pitch, 0.1), float(camera_data["small_pitch_degrees"]))) and pitch < 41.0 and float(frame[2]) * view.base_size() >= float(camera_data["size"]) - 0.001 and float(frame[2]) < 0.5, "lower (%.1f°) and much nearer (%.2f: %.1f units down the screen)" % [pitch, float(frame[2]), float(frame[2]) * view.base_size()])
	await tree.process_frame # The view hides them on its next frame.
	var quest_hidden: bool = view.quest_marker == null or not view.quest_marker.visible
	var arrows_hidden: bool = view.arrows.values().all(func(arrow: Node3D) -> bool: return not arrow.visible)
	_check(quest_hidden and arrows_hidden, "the quest marker and the exit arrows away: marker hidden %s, arrows shown %s" % [quest_hidden, view.arrows.keys().filter(func(id: StringName) -> bool: return view.arrows[id].visible)])
	_check(is_zero_approx(ui._head.modulate.a) or ui._head.modulate.a < 1.0, "the panel waits hidden")
	var told: int = ui._told.size()
	ui._queue_lines([BattleNarrationLine.new("等开场")])
	_check(ui._told.size() == told, "a line waits while the opening runs")
	for _frame: int in 240:
		if not opening.running():
			break
		await tree.process_frame
	_check(not opening.running() and not arena.laying(), "the opening is done in time")
	_check(ui._told.size() == told + 1, "the waiting line told once it is done")
	_check(is_equal_approx(arena.backdrop.ring_drawn, 1.0) and arena.radius() >= float(BattleArena.data()["ring"]["min_radius"]), "the ring drawn whole (radius %.2f)" % arena.radius())
	var player_id: StringName = session.player_runtime().character_id
	var trainee_id: StringName = trainee.character_id
	_check(_in_place(opening, view, arena, map, [player_at, trainee_at]), "the fight on the ground, square to the camera, every place inside the ring on free ground")
	await tree.process_frame
	_check(_on_stage(opening, view, [player_id, trainee_id]), "the figures stand in their places")
	_check(map.player_body.global_position == player_at and trainee_body.global_position == trainee_at, "the 2D bodies have not moved")
	_check(view.camera.unproject_position(opening.spots()[player_id]).x < view.camera.unproject_position(opening.spots()[trainee_id]).x, "the player on the left, the trainee on the right")
	_check(opening.backdrop.visible and is_equal_approx(opening.backdrop.amount, 1.0) and float(opening.backdrop.parameter("veil_strength")) > 0.0 and _holds_ring(opening.backdrop, arena), "the map dims away from the ring; nothing round the fighters")
	_check(ui._shade.modulate.a < 1.0, "the panel's shade lighter: the veil dims the map instead")
	_check(_clears_front(view, arena, opening), "what stands before the fighters gives way, the grass and what lies low stay: %s" % [view.occlusion.show])
	# The ground answers a blow: a ripple out from the ring, the ring lit.
	arena.ripple(0.2)
	arena.flare(1.3, 0.2)
	_check(arena.rippling() and arena.flaring() and arena.backdrop.ring_glow > 0.0, "a ripple goes out and the ring is lit")
	for _frame: int in 30:
		await tree.process_frame
	_check(not arena.rippling() and not arena.flaring() and is_zero_approx(arena.backdrop.ring_wave) and is_zero_approx(arena.backdrop.ring_glow), "and it is at rest again")
	# One who joins (a 天将 summoned) gets a place at the back of their side; the ring widens round them.
	var radius_before: float = arena.radius()
	var joined: Dictionary[StringName, Vector2] = {player_id: player_at, trainee_id: trainee_at, &"test.joiner": trainee_at}
	opening.seat(joined, [trainee_id, &"test.joiner"])
	_check(opening.spots().has(&"test.joiner") and arena.radius() > radius_before and view.placed_at(&"test.joiner") != null and arena.footprint(0.0).has_point(Vector2(arena.to_local(opening.spots()[&"test.joiner"]).x, arena.to_local(opening.spots()[&"test.joiner"]).z)), "one who joins: a place at the back, the ring wide enough")
	var others_named: bool = view.labels.keys().any(func(id: StringName) -> bool: return id != player_id and id != trainee_id and view.labels[id].visible)
	_check(not others_named, "no name shown over those left on the map")
	# 战斗演出 E: the side panels, the name plates.
	var left: BattleParticipantCard = _panel_of(ui, 0)
	var right: BattleParticipantCard = _panel_of(ui, 1)
	_check(left != null and left.participant_id() == player_id and left.panel_style() == BattlePresentationController.PANEL_STYLE and left._portrait.texture != null and String(left._portrait.texture.resource_path).contains("player."), "the player's card the left panel, their bust chosen (shown where a whole multiple of its pixels fits)")
	_check(right != null and right.participant_id() == trainee_id and right.get_global_rect().position.x > left.get_global_rect().end.x, "the trainee's the right panel")
	# The rows' height is the same with the bust up and without it: a bust that just fits is not
	# put up and taken down without end (the screen froze at 1600 × 900).
	var bust: Vector2 = left._portrait.custom_minimum_size
	var bust_shown: bool = left._portrait.visible
	left.fit_portrait(Vector2(102.4, 102.4))
	var rows_with: float = left.rows_height()
	left.fit_portrait(Vector2.ZERO)
	_check(is_equal_approx(left.rows_height(), rows_with) and is_zero_approx(left.portrait_size().y), "the panel's rows are as tall with its bust as without (%.1f, %.1f)" % [rows_with, left.rows_height()])
	left.fit_portrait(bust if bust_shown else Vector2.ZERO)
	await tree.process_frame
	var plates: Dictionary = ui.nameplates.shown()
	_check(plates.has(player_id) and plates.has(trainee_id), "a name plate for each: %s" % [plates.keys()])
	if plates.has(player_id) and plates.has(trainee_id):
		var mine: Rect2 = plates[player_id][0]
		var theirs: Rect2 = plates[trainee_id][0]
		var feet: Vector2 = view.camera.unproject_position(view.actors[player_id].global_position)
		_check(mine.end.x < theirs.position.x and not plates[player_id][1] and mine.position.y >= feet.y - 1.0, "the player's plate on the left, under their feet; the trainee's on the right")
	var picked: Array[StringName] = []
	ui.nameplates.target_requested.connect(func(id: StringName) -> void: picked.append(id))
	var plate: Control = ui.nameplates.plate(trainee_id)
	if plate != null:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		plate._gui_input(press)
	_check(picked == [trainee_id], "a click on the trainee's plate picks them")
	# The banners: voxel cloth on a pole, the target's ends gold; a strike flaps its side's.
	var mine_banner: BattleVoxelBanner = left.banner()
	var theirs_banner: BattleVoxelBanner = right.banner()
	_check(mine_banner.cloth_rows > 0 and mine_banner._mesh.multimesh.instance_count > BattleVoxelBanner.COLUMNS * mine_banner.cloth_rows and theirs_banner.current == (ui.current_projection().focused_target_id == trainee_id) and not mine_banner.current, "voxel banners, the target's (when there is one) marked: rows %d bricks %s current %s/%s" % [mine_banner.cloth_rows, mine_banner._mesh.multimesh.instance_count if mine_banner._mesh.multimesh != null else -1, mine_banner.current, theirs_banner.current])
	_check(is_equal_approx(mine_banner.unfurled(), 1.0) and is_equal_approx(theirs_banner.unfurled(), 1.0), "let down by the time the opening is over")
	mine_banner.gust_now = 0.0
	theirs_banner.gust_now = 0.0
	ui._show_line(_blow(trainee_id, player_id, CombatAttackResult.Outcome.DODGE, &"", "瘀伤"))
	_check(theirs_banner.gust_now > 0.0 and is_zero_approx(mine_banner.gust_now), "the trainee strikes: their banner flaps, the player's still: %.2f / %.2f" % [theirs_banner.gust_now, mine_banner.gust_now])
	# owner 2026-11-11 (the words stood still on a flapping banner): the rows ride the cloth — the
	# card turns and stretches about the pole as the cloth's middle does (the shader's sums at the
	# banner's own clock), the picture drawn through the inverse so the banner stays where it hangs.
	theirs_banner.clock = 0.9
	right._process(0.0)
	var motion: Array = right._chrome.cloth_motion()
	var turn: float = clampf(float(motion[1]), -BattleParticipantCard.RIDE_MAX_ANGLE, BattleParticipantCard.RIDE_MAX_ANGLE)
	_check(absf(turn) > 0.001 and is_equal_approx(right.rotation, turn) and right.pivot_offset == motion[0] and is_equal_approx(right.scale.y, clampf(float(motion[2]), 1.0 - BattleParticipantCard.RIDE_MAX_STRETCH, 1.0 + BattleParticipantCard.RIDE_MAX_STRETCH)) and not right._chrome._ride.is_equal_approx(Transform2D.IDENTITY), "the flapping banner's card turns with its cloth: %.4f about %s, stretch %.3f" % [right.rotation, right.pivot_offset, right.scale.y])
	theirs_banner.clock = 1.4
	right._process(0.0)
	_check(not is_equal_approx(right.rotation, turn), "and goes on moving with it: %.4f → %.4f" % [turn, right.rotation])
	ui.move_titles.clear()
	_check(is_equal_approx(ui._head.modulate.a, 1.0) and is_equal_approx(ui.action_panel.modulate.a, 1.0), "the panel in place")
	# (战斗观感 B: the blow shown above drew the camera near and the panel away; both come back.)
	for wait: int in 240:
		if not ui.given_way() and view.stage_settled():
			break
		await tree.process_frame
	frame = opening.frame()
	_check(not ui.given_way() and is_equal_approx(view.view_height(), float(frame[1])) and is_equal_approx(view.zoom(), float(frame[2])), "the camera where the opening holds it (height %.3f / %.3f, zoom %.4f / %.4f)" % [view.view_height(), float(frame[1]), view.zoom(), float(frame[2])])
	# 战斗观感 B: framed near while the blows are told (the fighters the picture: lower, the ring's
	# ends no longer kept in, a taller band to stand in), and back to the whole ring for the
	# player's choice — as the panel stands laid out now.
	var band: Rect2 = ui._stage_band()
	opening.focus(band, false, 0.0)
	var rest: Array = opening.frame()
	opening.focus(Rect2(band.position.x, 0.1, band.size.x, 0.8), true, 0.0)
	var near: Array = opening.frame()
	var near_pitch: float = rad_to_deg(atan(float(near[1]) / WorldVoxelView.VIEW_RADIUS))
	_check(opening.near() and float(near[2]) <= float(rest[2]) + 0.0001 and float(near[2]) * view.base_size() >= float(camera_data["near_size"]) - 0.001 and near_pitch <= pitch + 0.01 and is_equal_approx(view.zoom(), float(near[2])) and is_equal_approx(view.view_height(), float(near[1])), "near: %.1f units down the screen at %.1f° (from %.1f at %.1f°)" % [float(near[2]) * view.base_size(), near_pitch, float(rest[2]) * view.base_size(), pitch])
	_check(ui._show_band().end.y >= band.end.y and ui._show_band().position.y <= band.position.y and ui._show_band().end.y * ui.get_viewport_rect().size.y <= ui.action_panel.get_global_rect().position.y + 0.5, "the band the fighters have while the panel gives way reaches no less low and no less high, never under the action panel: %s from %s" % [ui._show_band(), band])
	opening.focus(band, false, 0.0)
	_check(not opening.near() and is_equal_approx(view.zoom(), float(rest[2])) and (opening.frame()[0] as Vector3).is_equal_approx(rest[0]), "and back for the choice (%.3f)" % float(opening.frame()[2]))
	frame = opening.frame()
	# The moment a blow lands with weight, on the panel (BattleSceneShow.impact): ink flung from the
	# one struck and the wound's figure; a felling blow's name down the strip as well, on the side
	# of the one who struck it; all of it gone when cleared.
	ui.impact_burst.clear()
	var struck: BattleNarrationLine = BattleNarrationLine.new("x", 205).with_blow(player_id, trainee_id, "空山鸟语", CombatAttackResult.Outcome.HIT, -1).with_ring(CombatMoveTags.HEAVY, 0)
	ui._show_impact(struck, 1.0, false)
	_check(ui.impact_burst.shown() == [1, 1, false] and ui.impact_burst.showing() and ui.impact_burst._numbers[0]["text"] == "205", "a 重 lands: its ink and its figure: %s" % [ui.impact_burst.shown()])
	ui._show_impact(struck, 1.6, true)
	_check(ui.impact_burst.shown() == [2, 2, true] and ui.impact_burst._strip["text"] == "空山鸟语" and ui.impact_burst._strip["right"] == false and ui.impact_burst._strip["seal"] == BattleImpactBurst.FELL_SEAL, "a felling blow: its name down the strip at the player's side, sealed: %s" % [ui.impact_burst.shown()])
	ui._show_impact(BattleNarrationLine.new("x", 30).with_blow(trainee_id, player_id, "黑虎掏心", CombatAttackResult.Outcome.HIT, -1), 1.6, true)
	_check(ui.impact_burst._strip["right"] == true, "the trainee's: at theirs")
	var hand_before: bool = GameTheme.brush_hand
	GameTheme.brush_hand = false # TEST-ONLY: a language whose words do not stand upright
	_check(not ui.impact_burst.strip("x", true, "y", 1.0, 1), "no strip in a language without the brush hand")
	GameTheme.brush_hand = hand_before
	ui.impact_burst.clear()
	_check(ui.impact_burst.shown() == [0, 0, false] and not ui.impact_burst.showing(), "cleared: nothing left")
	# 战斗观感 B, the second round: the scene a painting for the freeze and, after a felling blow,
	# black and white but for the red — drawn under every control of the fight (the buttons stay
	# as they are); gone when cleared.
	ui._show_impact(struck, 1.6, true)
	await tree.create_timer(0.1).timeout
	var painting: ColorRect = ui.impact_burst.get_node("Painting") as ColorRect
	_check(painting.z_index < 0 and not painting.z_as_relative and (not GraphicsQuality.stage_lights() or (painting.visible and ui.impact_burst.painted()[1] > 0.0)), "a felling blow: the scene repainted under the fight's controls, going black and white: %s" % [ui.impact_burst.painted()])
	_check(not BattlePace.hit_flash or not GraphicsQuality.stage_lights() or ui.impact_burst.painted()[0] > 0.0, "and a painting for the freeze: %s" % [ui.impact_burst.painted()])
	ui.impact_burst.clear()
	_check(ui.impact_burst.painted() == [0.0, 0.0] and not painting.visible and not ui.impact_burst.showing(), "cleared: the scene as it is")
	# A special's owner cut in: a band from their own side with their bust, the name's place in it;
	# nothing without a bust.
	var cut: BattleCutIn = ui.cut_in
	_check(not cut.present(null, true, Color.WHITE, 1.0, {}) and not cut.showing(), "no bust: nobody cut in")
	var face: ImageTexture = ImageTexture.create_from_image(Image.create(128, 128, false, Image.FORMAT_RGBA8))
	_check(cut.present(face, true, Color.WHITE, 0.3, {}) and cut.showing() and is_zero_approx(cut.band().position.x) and cut.band().has_point(cut.name_place()) and cut.bust_size().y >= cut.band().size.y and cut.bust_size().y <= cut.band().size.y * 1.7, "cut in from the left: the band at that edge, the name's place in it, the bust taller than the band (%s, %s, %s, %s)" % [cut.size, cut.band(), cut.name_place(), cut.bust_size()])
	_check(cut.present(face, false, Color.WHITE, 0.3, {}) and is_equal_approx(cut.band().end.x, cut.size.x) and cut.band().has_point(cut.name_place()), "from the right: at that edge")
	_check(is_zero_approx(cut.slide()), "not in yet as it starts")
	await tree.create_timer(0.15).timeout
	_check(cut.slide() > 0.9, "shot in (%.2f)" % cut.slide())
	await tree.create_timer(0.3).timeout
	_check(not cut.showing(), "and gone when its time is up")
	# A 死斗's ring restained into a 切磋's look (the arena's restyle; the fight here is a 死斗).
	arena.restyle(CombatEncounterMode.Value.SPAR, 0.0)
	_check(arena.look_key == "spar" and (arena.backdrop.parameter("ring_colour") as Color).is_equal_approx(Color(String(BattleArena.data()["looks"]["spar"]["ink"]))), "restained")
	# 战斗演出 C: the player's blow named over their head (a sword: pale gold); the trainee's at
	# the player too; a blow between two others named nowhere; never more than three.
	var titles: BattleMoveTitles = ui.move_titles
	ui._show_line(_blow(player_id, trainee_id, CombatAttackResult.Outcome.HIT, &"sword", "刺伤"))
	_check(titles.shown().size() == 1 and titles.shown()[0] == ["金光泻地", player_id], "the player's move over their head: %s" % [titles.shown()])
	var label: Label = titles.get_child(titles.get_child_count() - 1) as Label
	_check(label != null and label.get_theme_color("font_color") == Color("efc77b"), "a thrust's name pale gold")
	_check(label.get_theme_font("font") == GameTheme.pixel_font(), "ordinary moves use the readable pixel face")
	_check(label.get_theme_font_size("font_size") == int(BattleSounds.weapon_look(&"sword")["size"]), "the weapon still sets the size of an ordinary move")
	var player_card: BattleParticipantCard = ui._cards[0]
	_check(not player_card.stage.title.visible, "and not on the card")
	ui._show_line(_blow(trainee_id, &"someone.else", CombatAttackResult.Outcome.HIT, &"", "瘀伤"))
	_check(titles.shown().size() == 1, "a blow between two others: no name over a head")
	for index: int in 4:
		ui._show_line(_blow(trainee_id, player_id, CombatAttackResult.Outcome.DODGE, &"", "瘀伤"))
	_check(titles.shown().size() == 3, "three names at most: %d" % titles.shown().size())
	titles.clear()
	var blow := _blow(player_id, trainee_id, CombatAttackResult.Outcome.HIT, &"sword", "刺伤")
	var answer := _blow(trainee_id, player_id, CombatAttackResult.Outcome.HIT, &"", "瘀伤")
	titles.show_title(view, blow, "Willows Dark, Flowers Bright", false, true)
	var first := titles.get_child(-1) as Label
	titles.show_title(view, answer, "Great Heaven's Net", false, false)
	var second := titles.get_child(-1) as Label
	var stage := titles._field().grow(1)
	_check(stage.encloses(first.get_global_rect()) and stage.encloses(second.get_global_rect()), "translated names stay between both banners, even on entry")
	_check(not first.get_global_rect().intersects(second.get_global_rect()), "simultaneous long moves read separately")
	titles.show_title(view, blow, "金光泻地", false, true)
	var third := (titles.get_child(-1) as Label).get_global_rect()
	_check(stage.encloses(third) and not first.get_global_rect().intersects(third) and not second.get_global_rect().intersects(third), "a third name does not land on the first")
	titles.clear()
	# The fight ends: the ring fades and the camera goes back.
	_check(Multi.finish(session), "the fight ends")
	for _frame: int in 200:
		ui.refresh_projection()
		if not is_instance_valid(arena) and not view.staged and is_equal_approx(view.view_height(), WorldVoxelView.VIEW_HEIGHT):
			break
		await tree.process_frame
	_check(not is_instance_valid(arena), "the ring gone")
	_check(not view.staged and is_equal_approx(view.view_height(), WorldVoxelView.VIEW_HEIGHT) and is_equal_approx(view.zoom(), 1.0), "the camera given back (height %.2f, zoom %.2f)" % [view.view_height(), view.zoom()])
	# A phone's camera rests nearer (the feel's phone_view_percent): a show starts from the
	# layout's size and gives it back to that rest, not to the layout's.
	view.rest_zoom = 0.75 # TEST-ONLY: what device_rest_zoom() gives on a phone
	view.stage(view.camera_offset(), WorldVoxelView.VIEW_HEIGHT, 0.5, 0.0)
	view.unstage(0.0)
	_check(is_equal_approx(view.zoom(), 0.75) and is_equal_approx(view.camera.size, view.base_size() * 0.75), "a phone's camera given back to its own rest (zoom %.2f)" % view.zoom())
	view.rest_zoom = 1.0
	view.set_zoom(1.0)
	_check(is_equal_approx(WorldVoxelView.device_rest_zoom(), 1.0), "a desktop's camera rests at the layout's size")
	for _frame: int in 60:
		if not ui.opening.landing():
			break
		await tree.process_frame
	await tree.process_frame
	_check(view.occlusion.show.is_empty() and _show_on(view) == [0.0], "everyone down: the map whole again: %s" % [_show_on(view)])
	_check(not ui.opening.landing() and not view.placing() and view.placed_at(player_id) == null, "everyone down again")
	_check(view.actors[player_id].position.is_equal_approx(VoxelMapGeometry.point(map.player_body.global_position, 0.02)) and view.actors[trainee_id].position.is_equal_approx(VoxelMapGeometry.point(trainee_body.global_position, 0.02)), "each figure back where its body stands")
	_check(view.world.find_children("*", "VoxelBackdrop", true, false).all(func(node: Node) -> bool: return node.is_queued_for_deletion()), "the veil gone")
	_check(is_equal_approx(ui._shade.modulate.a, 1.0), "the shade its own again")
	# Later fights open short; a key puts one in place at once.
	BattleStageOpening.fights_opened = GameContent.catalog().pacing().feel.opening_full_fights
	for _frame: int in 60:
		await tree.process_frame
	map.select_npc(trainee.character_id)
	_check(map.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "a second fight")
	for _frame: int in 3:
		await tree.process_frame
	_check(ui.opening.running() and ui.opening.kind == BattleStageOpening.Kind.SHORT, "the fourth fight of the run opens short")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	ui.opening._input(key)
	_check(not ui.opening.running() and ui.opening.arena != null and not ui.opening.arena.laying() and is_equal_approx(ui._head.modulate.a, 1.0), "a key: everything in place at once")
	_check(is_equal_approx(ui.opening.stepped(), 1.0) and is_equal_approx(ui.opening.backdrop.ring_drawn, 1.0) and is_equal_approx(ui.opening.backdrop.amount, 1.0), "a key: the fighters in their places, the ring whole and the veil in at once")
	Multi.finish(session)
	for _frame: int in 60:
		ui.refresh_projection()
		await tree.process_frame
	session.free()
	await tree.process_frame


const Multi := preload("res://tests/support/cxr7_session_fixture.gd")


## The card in the side panel (0 left, 1 right), or null.
static func _panel_of(ui: BattlePresentationController, side: int) -> BattleParticipantCard:
	for child: Node in ui._flank_slots[side].get_children():
		var card := child as BattleParticipantCard
		if card != null and card.visible:
			return card
	return null


## The fight on the ground at the camera's yaw: every place at ground height inside the ring,
## and (those of `bodies`' fighters) on free ground of `map`, reached from the fight's middle.
func _in_place(opening: BattleStageOpening, view: WorldVoxelView, arena: BattleArena, map: WorldMapController, bodies: Array) -> bool:
	var yaw: float = -WorldVoxelView.VIEW_SIDE_ANGLE if view.left_view else WorldVoxelView.VIEW_SIDE_ANGLE
	if not is_zero_approx(arena.position.y) or not is_equal_approx(arena.rotation.y, yaw):
		_failures.append("battle stage: on the ground at %.2f, turned %.2f (want %.2f)" % [arena.position.y, arena.rotation.y, yaw])
		return false
	var middle := Vector2(arena.position.x, arena.position.z) * VoxelMapGeometry.UNIT
	var free: Callable = BattleArena.free_ground(map, middle, 400.0)
	var places: Array[Vector2] = []
	for id: StringName in opening.spots():
		var local: Vector3 = arena.to_local(opening.spots()[id])
		if not is_equal_approx(local.y, BattleStageOpening.GROUND) or Vector2(local.x, local.z).distance_to(arena.footprint(0.0).get_center()) > arena.radius():
			_failures.append("battle stage: %s not on the ground inside the ring (%s)" % [id, local])
			return false
		places.append(Vector2(local.x, local.z) * VoxelMapGeometry.UNIT)
	if BattleArena.standing(free, middle, yaw, places) != places.size():
		_failures.append("battle stage: %d of %d places on free ground" % [BattleArena.standing(free, middle, yaw, places), places.size()])
		return false
	# Set down near where the bodies stand, not somewhere else on the map.
	var between := Vector2.ZERO
	for body: Vector2 in bodies:
		between += body / float(bodies.size())
	return middle.distance_to(between) <= float(int(BattleArena.data()["arena"]["search_cells"]) + 1) * BattleArena.CELL * 1.5


## The view's occluders (and its grass) give way before the fighters: their places' box, from a
## little over the ground (the grass and what lies low stay) to over their heads (owner,
## 2026-11-12: a gorge's walls hid the fight).
func _clears_front(view: WorldVoxelView, arena: BattleArena, opening: BattleStageOpening) -> bool:
	var show: Dictionary = view.occlusion.show
	if show.is_empty() or _show_on(view) != [1.0] or view.occlusion.materials.is_empty():
		return false
	var box: Vector4 = show["box"]
	var span: Vector2 = show["span"]
	var foot: Rect2 = arena.standing_box(0.0)
	var inverse: Projection = show["inverse"]
	var origin: Vector4 = inverse * Vector4(arena.global_position.x, arena.global_position.y, arena.global_position.z, 1.0)
	var heads: bool = true
	for id: StringName in opening.spots():
		heads = heads and opening.spots()[id].y - arena.global_position.y + 1.9 <= span.y
	return box.x < foot.position.x and box.y < foot.position.y and box.z > foot.end.x and box.w > foot.end.y and span.x > 0.0 and span.x < 0.5 and heads and Vector3(origin.x, origin.y, origin.z).is_zero_approx()


## The show_on of every material that gives way to a show (VoxelOcclusion), each value once.
func _show_on(view: WorldVoxelView) -> Array:
	var values: Array = []
	for material: ShaderMaterial in view.occlusion.materials.values() + view.occlusion._sharing:
		var on: float = float(material.get_shader_parameter("show_on"))
		if not values.has(on):
			values.append(on)
	return values


## The veil is held to the ring: none inside it, its middle the ring's, the ring drawn at the
## arena's radius.
func _holds_ring(backdrop: VoxelBackdrop, arena: BattleArena) -> bool:
	return (backdrop.parameter("centre") as Vector3).is_equal_approx(arena.centre()) and float(backdrop.parameter("inner")) >= arena.radius() and float(backdrop.parameter("outer")) > float(backdrop.parameter("inner")) and is_equal_approx(float(backdrop.parameter("ring_radius")), arena.radius()) and is_equal_approx(float(backdrop.parameter("turn")), arena.rotation.y)


## Each of `ids` drawn at its place (its actor node there; the model on it).
func _on_stage(opening: BattleStageOpening, view: WorldVoxelView, ids: Array) -> bool:
	for id: StringName in ids:
		var spot: Variant = view.placed_at(id)
		if spot == null or not opening.spots().has(id) or not view.actors[id].position.is_equal_approx(spot):
			_failures.append("battle stage: %s at %s, placed %s" % [id, view.actors[id].position, spot])
			return false
	return true


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append("battle stage: " + label)
