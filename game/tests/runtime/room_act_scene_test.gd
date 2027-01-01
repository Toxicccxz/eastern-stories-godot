extends RefCounted

## 过场演出 房间动作 (DECISIONS「房间动作当过场」): a room's own command told as a scene — the main
## story's five: 第八章 拔穿灵 / 留剑得羽 (封坛), 第十章 旋芒 (自己拔 / 请皇叔 / 让萧辟尘拔: 云台), 终章
## 侮天鬼成形 (拔出来 / 迎上去) and 钉灭.
## - Each is played twice from the same start, on the same seeds: with the feel off (the suites'
##   own: every line into 消息 at once, as before) and with the shipped feel read through press by
##   press. What the rule leaves is the same: the marks, what is carried and held, who stands in
##   the room, 消息 line for line, and the save, the random streams in it.
## - Told as a scene: the player held, the lines a page each in the dialogue box (what nobody
##   says under no name, a gift's line too), one press a line, the key words lit; whoever is to
##   leave still stands and whoever is summoned is unseen until its line; the picture's props
##   wait for the scene's last 主线场面; each 主线场面 plays once, its own trigger quiet.
## - The question before it is asked as ever and waits; refused, nothing happens.
## - Lines go on by themselves when the setting says so; the scene ends with no press.
## - Cut short — the box shut, a fight, a fall, the map left — the scene is over at once, nobody
##   is left held, and the rule's result is the whole one (it was settled before the first line).
## - The dialogue box on but no actions (scene_action_ms 0): read in the box, nothing staged.

const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
const ALTAR: StringName = &"village.seal_altar"
const WHIRL: StringName = &"lancheng.whirl"
const SWORD: StringName = &"native:village/soul_impaler"
const FEATHER: StringName = &"native:village/lihong_feather"
const XUANMANG: StringName = &"native:lancheng/xuanmang"
const BELL: StringName = &"native:lancheng/wind_bell"
const SHANG: StringName = &"native.npc.shang_jue_lake"
const LIHONG: StringName = &"native.npc.lihong"
const WEAK: StringName = &"native.npc.lihong_weak"
const DEMONS: Array[StringName] = [&"native.npc.wutian_gui", &"native.npc.wutian_gui_blazing", &"native.npc.wutian_gui_grown", &"native.npc.wutian_gui_grown_blazing"]
const CHAPTER8: Array[String] = ["下了湖底", "到了冰龙厅", "看过封坛", "见过璃虹", "璃虹说了封法", "商玦劝过你"]
const DEPTHS: Array[String] = ["商玦说过", "商玦倒了", "回到了湖底"]

const NAIL: Dictionary = {"zone": ALTAR, "service": &"village.seal_altar.nail", "asks": true, "fx": ["demon_slain"], "first": "焰又聚了起来", "last": "倒在你脚边"}

## Each scene: where it is played, the command, whether it asks first, the 主线场面 it names, and
## a word of its first and of its last line.
const PROTECTED: Dictionary = {"zone": ALTAR, "service": &"village.seal_altar.face", "asks": true, "fx": ["demon_formed"], "first": "你走上封坛", "last": "宝衣的下摆一展"}
const CASES: Dictionary[String, Dictionary] = {
	"pull8": {"zone": ALTAR, "service": &"village.seal_altar.pull", "asks": true, "fx": ["impaler_pulled"], "first": "你握住剑柄。霜化在手心里", "last": "带我上岸"},
	"keep8": {"zone": ALTAR, "service": &"village.seal_altar.keep", "asks": false, "fx": ["feather_given"], "first": "你围着封坛走了一圈", "last": "商玦化作一股黑烟"},
	"self": {"zone": WHIRL, "service": &"lancheng.whirl.self", "asks": false, "fx": ["xuanmang_out"], "first": "你走进旋风", "last": "云边有风"},
	"uncle": {"zone": WHIRL, "service": &"lancheng.whirl.uncle", "asks": true, "fx": ["xuanmang_out"], "first": "岚翁伸手往楼下一指", "last": "於兰天武不见了"},
	"xiao": {"zone": WHIRL, "service": &"lancheng.whirl.xiao", "asks": true, "fx": ["xuanmang_out"], "first": "岚翁接过风铃", "last": "萧辟尘不见了"},
	"pull_finale": {"zone": ALTAR, "service": &"village.seal_altar.pull", "asks": true, "fx": ["impaler_pulled", "demon_formed"], "first": "冰柱里的光只剩一线", "last": "宝衣的下摆一展"},
	"face": {"zone": ALTAR, "service": &"village.seal_altar.face", "asks": true, "fx": ["demon_formed"], "first": "你走上封坛", "last": "没有宝衣挡着"},
	"face_elon": PROTECTED,
	"face_player": PROTECTED,
	"nail": NAIL,
	"nail_bag": NAIL,
}

## Who goes as a line says so, and a word of that line.
const GONE: Dictionary[String, Array] = {
	"pull8": [SHANG, "商玦化作一股黑烟"],
	"keep8": [SHANG, "商玦化作一股黑烟"],
	"uncle": [&"native.npc.yulan_tianwu_wind", "於兰天武不见了"],
	"xiao": [&"native.npc.xiao_pichen_home", "萧辟尘不见了"],
}

var assertions: int = 0
var failures: Array[String] = []
## A session's own random name, in every item id of its save.
var _scope: RegEx = RegEx.create_from_string("oldpine-session-[0-9a-f]{32}")


func run_all(tree: SceneTree) -> Dictionary:
	for key: String in CASES:
		var plain: Dictionary = await _play(tree, key, "off")
		var told: Dictionary = await _play(tree, key, "on")
		_check_same(key, plain, told, "read through")
	await _check_question(tree)
	await _check_auto(tree)
	# Cut short, the rule's result is the whole one.
	var whole: Dictionary = await _play(tree, "pull8", "off")
	for cut: String in ["shut", "fall", "left"]:
		_check_same("pull8", whole, await _play(tree, "pull8", "on", cut), "cut short (%s)" % cut, cut == "shut")
	await _check_fight(tree)
	# The dialogue box alone (no actions shown): read in the box, nothing staged, the same result.
	_check_same("keep8", await _play(tree, "keep8", "off"), await _play(tree, "keep8", "box"), "the box without actions")
	TestFeel.restore()
	return {"assertions": assertions, "failures": failures}


# --- one scene, played ---


## The scene `key` played from its start; `feel` off (the suites'), on (the shipped one, each line
## taken on by a press) or box (the shipped one without actions); `cut`: how it is cut short on
## its first line ("" not: read through). What it left: {marks, carried, weapon, people, log, save}.
func _play(tree: SceneTree, key: String, feel: String, cut: String = "") -> Dictionary:
	var case: Dictionary = CASES[key]
	var label: String = "%s (%s%s)" % [key, feel, "" if cut.is_empty() else ", " + cut]
	TestFeel.restore()
	var session: WorldSessionController = await _session(tree)
	var map: WorldMapController = await _start(tree, session, key)
	var left: Dictionary = {}
	if map == null:
		_check(false, "%s: at its place" % label)
		session.free()
		return left
	var ui: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = ui.dialogue_box
	var stage: WorldMapStaging = map.staging
	var view: WorldVoxelView = map.get_node_or_null("MapView") as WorldVoxelView
	var me: StringName = session.player_runtime().character_id
	for _i: int in 600:
		if view != null and view.actors.has(me):
			break
		await tree.process_frame
	var service: ActService = map.service(case["service"]) as ActService
	var reached: bool = service != null and await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, case["service"])) and service.in_reach()
	_check(reached, "%s: within reach of %s" % [label, case["service"]])
	if not reached:
		session.free()
		return left
	await _settle(tree)
	var story: VoxelStoryFx = null if view == null else view.story_node()
	var logged: int = ui.log_lines().size()
	if feel == "on":
		TestFeel.use()
	elif feel == "box":
		GameContent.catalog().pacing().feel = TestFeel.production.but({"map_loading_slice_ms": 0, "session_start_slice_ms": 0, "dialogue_auto_ms": 0, "scene_action_ms": 0})
	service.interact()
	_check(ui.is_asking() == bool(case["asks"]), "%s: %s" % [label, "asked first" if bool(case["asks"]) else "nothing to ask"])
	if ui.is_asking():
		ui.confirm_prompt.confirm_button.pressed.emit()
	var telling: bool = feel != "off"
	_check(box.is_open() == telling and session.scene_held() == telling and map.scene_running() == telling and map.npc_life.act_scene == telling, "%s: %s" % [label, "told as a scene: the box open, the player held" if telling else "the feel off: nothing told, nobody held"])
	# Everything is settled already, whichever way it is told.
	var said: Array[String] = ui.log_lines().slice(logged)
	_check(said.any(func(line: String) -> bool: return line.contains(String(case["first"]))) and said.any(func(line: String) -> bool: return line.contains(String(case["last"]))), "%s: every line is in 消息 at once, the first to the last: %s" % [label, said])
	var pages: Array[Array] = []
	if telling:
		_check(box.speaker().is_empty() and box.line().contains(String(case["first"])) and not box.bust_shown(false), "%s: the first line, told by nobody: no name, no bust: '%s' %s" % [label, box.speaker(), box.line()])
		_check(stage.busy() == (feel == "on"), "%s: its actions and shots are staged only with the feel's scene actions" % label)
		if feel == "on":
			_check_first_page(label, key, session, map)
		match cut:
			"":
				pages = await _read_through(tree, session, map, label, key)
			"shut":
				box.close()
			"fall":
				# TEST-ONLY: struck down where they stand.
				ScriptedAct.resource_of(session.player_runtime().state, "kee").apply_damage(100000)
				map.player_fall_below_zero(true)
				await _settle(tree)
			"left":
				_check(MapPlaces.enter(session, &"village.lakebottom2", &"village.lakebottom2.pool_return") != null, "%s: TEST-ONLY handed to the hall above" % label)
				# (The way there fades in and out with the shipped feel.)
				for _i: int in 240:
					if not session.presentation_frozen():
						break
					await tree.process_frame
		for _i: int in 40:
			if not map.scene_running():
				break
			stage.advance(0.5)
			await tree.process_frame
		_check(not box.is_open() and not session.scene_held() and not map.scene_running() and not map.npc_life.act_scene and not stage.busy() and not stage.between() and not stage.props_wait() and not session.presentation_frozen(), "%s: the scene over: the box shut, nobody held, nothing waiting: %s" % [label, [box.is_open(), session.scene_held(), map.scene_running(), stage.busy(), stage.between(), stage.props_wait(), session.presentation_frozen()]])
		if cut.is_empty():
			_check(pages.size() >= 3 and String(pages[0][1]).contains(String(case["first"])) and String(pages[-1][1]).contains(String(case["last"])), "%s: read a page a line, the first to the last (%d)" % [label, pages.size()])
			_check(pages.size() == _pages_of(said), "%s: every line of 消息 was a page (%d of %d)" % [label, pages.size(), _pages_of(said)])
			_check_pages(label, key, pages)
	TestFeel.restore()
	await _settle(tree)
	# Each 主线场面 once, whichever way: named by its line, or by its own trigger.
	if story != null and cut.is_empty() and feel != "box":
		for _i: int in 50:
			await tree.process_frame
		for fx: String in case["fx"]:
			_check(story.played.count(fx) == 1, "%s: the 主线场面 %s played once: %s" % [label, fx, story.played])
	# Who walked up to someone walks back on the world's time (DECISIONS「过场动作」: a save taken on
	# the way keeps her where she is, as after any scene): what is compared is taken once she is back.
	for _i: int in 200:
		map.npc_life.npc_walker().advance(0.1)
	left = _left(session, MapPlaces.map_of(case["zone"]), case["zone"])
	left["log"] = ui.log_lines().slice(logged)
	left["pages"] = pages
	session.free()
	await tree.process_frame
	return left


## What stands at the scene's first page with everything settled behind it (the shipped feel).
func _check_first_page(label: String, key: String, session: WorldSessionController, map: WorldMapController) -> void:
	var stage: WorldMapStaging = map.staging
	var state: CharacterState = session.player_runtime().state
	match key:
		"pull8":
			var shang: NpcRuntimeState = _first(map, ALTAR, SHANG)
			var lihong: NpcRuntimeState = _first(map, ALTAR, LIHONG)
			var weak: NpcRuntimeState = _first(map, ALTAR, WEAK)
			_check(state.marks.get("拔了穿灵", 0) == 1 and not _carried(map, SWORD).is_empty(), "%s: the sword drawn and in the bag before the first line is read" % label)
			_check(shang != null and lihong != null, "%s: 商玦 and 璃虹 still stand: they leave when their line shows it" % label)
			_check(weak != null and stage.unseen(weak.character_id), "%s: the fallen 璃虹 summoned by the rule, unseen until her line" % label)
			_check(stage.fx_claimed().has("impaler_pulled"), "%s: its 主线场面 is the scene's to play" % label)
		"keep8":
			_check(state.marks.get("查清了封物", 0) == 1 and not _carried(map, FEATHER).is_empty() and _first(map, ALTAR, SHANG) != null, "%s: marked, the feather in the bag, 商玦 still standing" % label)
		"pull_finale", "face", "face_elon", "face_player":
			var demon: NpcRuntimeState = _demon(map)
			_check(state.marks.get("侮天鬼成形", 0) == 1 and demon != null and stage.unseen(demon.character_id), "%s: 侮天鬼 summoned by the rule, unseen until its line" % label)
			_check(stage.props_wait() and stage.fx_claimed().has("demon_formed"), "%s: the black flame over the 封坛 waits for its line" % label)
			_check(_staged_shown(map, "flames") == [false], "%s: no black flame in the picture yet: %s" % [label, _staged_shown(map, "flames")])
			_check(not session.combat_encounter_coordinator().has_active_encounter(), "%s: no fight while the lines are read" % label)
		"self", "uncle", "xiao":
			_check(stage.props_wait() and stage.fx_claimed().has("xuanmang_out"), "%s: the whirlwind stays in the picture until its line" % label)
			_check(_staged_shown(map, "whirl") == [true, false], "%s: the whirlwind still turns, the calm ring not yet there: %s" % [label, _staged_shown(map, "whirl")])


## Whether each staged prop of `kind` in the map's picture is shown now (in the order built).
func _staged_shown(map: WorldMapController, kind: String) -> Array[bool]:
	var shown: Array[bool] = []
	var view: WorldVoxelView = map.get_node_or_null("MapView") as WorldVoxelView
	if view == null or view.geometry == null:
		return shown
	for entry: Dictionary in view.geometry.staged_props:
		if String((entry["look"] as Dictionary).get("kind", "")) == kind:
			shown.append((entry["node"] as Node3D).visible)
	return shown


## What the pages of a scene read through showed.
func _check_pages(label: String, key: String, pages: Array[Array]) -> void:
	var names: Array[String] = []
	for page: Array in pages:
		if not String(page[0]).is_empty() and not names.has(String(page[0])):
			names.append(String(page[0]))
	match key:
		"pull8":
			_check(names == ["商玦", "璃虹"], "%s: who speaks has their name over the line: %s" % [label, names])
		"keep8":
			_check(names == ["璃虹", "商玦"], "%s: who speaks has their name over the line: %s" % [label, names])
			var lit: Array = pages.filter(func(page: Array) -> bool: return String(page[1]).contains("去京师"))
			_check(lit.size() == 1 and (lit[0][2] as Array).has("京师") and (lit[0][2] as Array).has("岚城"), "%s: where to go next is lit: %s" % [label, lit])
		"pull_finale":
			_check(pages.size() == 4 and String(pages[1][1]).contains("穿灵握在你手里"), "%s: four lines, the gift's own among them: %s" % [label, pages])
		"face", "face_elon", "face_player":
			_check(pages.size() == 3, "%s: three lines, then the fight: %s" % [label, pages])
		"self":
			_check(names == ["岚翁"], "%s: 岚翁 speaks: %s" % [label, names])
		"uncle":
			_check(names == ["於兰天武"], "%s: 於兰天武 speaks: %s" % [label, names])
		"xiao":
			_check(names == ["萧辟尘"], "%s: 萧辟尘 speaks: %s" % [label, names])
		"nail":
			_check(names == ["於兰天武"] and pages.any(func(page: Array) -> bool: return String(page[0]).is_empty() and String(page[1]).contains("瑷伦把宝衣的下摆一展")), "%s: the sword's bearer speaks under his name; what 瑷伦 does is told under none: %s" % [label, names])
		"nail_bag":
			_check(pages.any(func(page: Array) -> bool: return String(page[1]).contains("最后一口黑焰扑上来")), "the player unfolds the carried robe")


## Every page read on by a press, what the last line showed played out: [speaker, line, lit words] each.
func _read_through(tree: SceneTree, session: WorldSessionController, map: WorldMapController, label: String, key: String) -> Array[Array]:
	var box: WorldDialogueBox = session.shared_ui().dialogue_box
	var pages: Array[Array] = []
	var player: Vector2 = map.player_body.global_position
	var caught: bool = false
	while box.is_open() and pages.size() < 60:
		_check_quiet(session.scene_held() and map.scene_running(), "held while a page is open")
		pages.append([box.speaker(), box.line(), box.lit_words()])
		if GONE.has(key) and box.line().contains(String(GONE[key][1])) and map.staging.shot_frame() == &"near":
			# The line that sees him off, played out with the page still open: the picture stays
			# on where he stood (it does not swing off to the player in the middle of the line).
			var stood: Vector2 = map.view_anchor()
			_check(_first(map, CASES[key]["zone"], GONE[key][0]) != null and not stood.is_equal_approx(player), "%s: the shot is on the one leaving as his line begins" % label)
			map.staging.advance(4.0)
			await tree.process_frame
			_check(_first(map, CASES[key]["zone"], GONE[key][0]) == null and box.is_open(), "%s: gone as his line says so, the line still being read" % label)
			_check(map.view_anchor().is_equal_approx(stood), "%s: the shot stays where he stood: %s (was %s, the player %s)" % [label, map.view_anchor(), stood, player])
		if key in ["uncle", "xiao"] and box.line().contains("走进旋风"):
			# He walked up to the whirl, where the player stands: beside them, not through them.
			var walker: NpcRuntimeState = _first(map, WHIRL, GONE[key][0])
			var body: WorldCharacterBody2D = null if walker == null else map.npcs.runtime_body_for_character(walker.character_id)
			_check(body != null and body.global_position.distance_to(player) >= 40.0, "%s: who walks up to the whirl stops beside the player: %s" % [label, "" if body == null else str(body.global_position.distance_to(player))])
			var whirl: Vector2 = map.staging._spot(&"lancheng.whirl.landmark.whirl", WHIRL)
			# Sent to the whirl itself: beside the player where they stand on that spot (请皇叔's own
			# place before it), on the spot where they stand clear of it (让萧辟尘拔's).
			var on_it: bool = player.distance_to(whirl) < 32.0
			_check(on_it == (key == "uncle"), "%s: the player stands %s px from the whirl's own spot" % [label, player.distance_to(whirl)])
			if on_it:
				_check(map.staging._stood_on(whirl, body).is_equal_approx(player) and body.global_position.distance_to(whirl) > 2.0, "%s: the spot is the player's, he stands off it: %s" % [label, body.global_position.distance_to(whirl)])
			else:
				_check(not map.staging._stood_on(whirl, body).is_finite() and body.global_position.distance_to(whirl) < 2.0, "%s: the spot is free, he stands on it: %s" % [label, body.global_position.distance_to(whirl)])
		var blade: Node3D
		if CASES[key]["zone"] == WHIRL and box.line().contains("落进"):
			# Halfway through the reach the old whirlwind has gone, the hilt is in this taker's hand.
			map.staging.advance(SceneStage.seconds(&"reach") * 0.45)
			await _settle(tree)
			var view := map.get_node("MapView") as WorldVoxelView
			var show: VoxelStaging = view.staging_show
			blade = show.get_node_or_null("Takeable") as Node3D if show != null else null
			var taker: StringName = session.player_runtime().character_id if key == "self" else _first(map, WHIRL, GONE[key][0]).character_id
			if blade != null and blade.visible and blade.get_child_count() > 0:
				var grip: Vector3 = blade.get_meta(&"grip")
				caught = (blade.transform * grip).distance_to(show._hand(view, taker, 0)) < 0.08
		if key == "pull_finale" and pages.size() <= 2:
			if pages.size() == 1:
				map.staging.advance(SceneStage.seconds(&"reach") * 0.45)
			await _settle(tree)
			var view := map.get_node("MapView") as WorldVoxelView
			_check(_staged_shown(map, "seal_altar") == [false, true, false, false] and _staged_shown(map, "flames") == [false], "the broken ice has no hilt, but no demon yet on page %d" % pages.size())
			if pages.size() == 1:
				blade = view.staging_show.get_node_or_null("Takeable") as Node3D
				_check(blade != null and (blade.transform * Vector3(blade.get_meta(&"grip"))).distance_to(view.staging_show._hand(view, map.player_body.character_id, 0)) < 0.08, "穿灵 reaches the player's hand")
		if key in ["face", "face_elon", "face_player", "pull_finale"] and box.line().contains("卷到跟前"):
			var bearer := map.player_body.character_id
			if key != "face_player":
				var npc := _first(map, ALTAR, &"native.npc.elon_altar" if key == "face_elon" else &"native.npc.annie_altar")
				bearer = npc.character_id if npc != null else &""
			var ward := map.staging.mantle
			_check(ward != null and ward.id == bearer and ward.action.look == &"parry", "%s steps in before the fight" % key)
			map.staging.advance(1.6)
			await _settle(tree)
			var view := map.get_node("MapView") as WorldVoxelView
			var mantle := view.staging_show.motion.mantle
			var cloth := mantle.get_node_or_null("Cloth") as MultiMeshInstance3D
			_check(mantle.focus.is_finite() and cloth != null and cloth.multimesh.visible_instance_count == cloth.multimesh.instance_count, "the first blast meets the intact hem in frame")
			map.staging.advance(2.0)
			await _settle(tree)
			var ash := mantle.get_node_or_null("Ash") as MultiMeshInstance3D
			_check(is_instance_valid(cloth) and cloth.multimesh.visible_instance_count == 0 and ash != null and ash.multimesh.visible_instance_count == 0, "the robe is lowered, never burned before combat")
		if key == "face" and box.line().contains("没有宝衣"):
			_check(map.staging.mantle == null, "no one blocks when the robe is absent")
		if key in ["nail", "nail_bag"] and SceneStage.on():
			await _check_mantle(tree, map, box.line())
		var before: int = box.pages_left()
		box.advance()
		_check_quiet(not box.is_open() or box.pages_left() == before - 1, "one press, one line")
		if is_instance_valid(blade):
			await _settle(tree)
			_check(not is_instance_valid(blade), "%s: one press removes the temporary sword on the next page" % label)
	if CASES[key]["zone"] == WHIRL:
		_check(caught, "%s: 旋芒 reached the taker's hand before the page turned" % label)
	for _i: int in 80:
		if not map.scene_running():
			break
		map.staging.advance(0.25)
		await tree.process_frame
	if GONE.has(key):
		# Who left is still a body, hidden on its own spot: nobody stands there (a later walk to
		# that spot ends on it, not a step short of nobody).
		var hidden: Array[WorldCharacterBody2D] = map.npcs.character_bodies().filter(func(body: WorldCharacterBody2D) -> bool:
			return is_instance_valid(body) and not body.visible and not map.npcs.character_bodies().any(func(seen: WorldCharacterBody2D) -> bool:
				return is_instance_valid(seen) and seen.visible and seen.global_position.distance_to(body.global_position) < 32.0))
		_check(not hidden.is_empty() and hidden.all(func(body: WorldCharacterBody2D) -> bool: return not map.staging._stood_on(body.global_position, null).is_finite()), "%s: a hidden body is no one standing there (%d of them)" % [label, hidden.size()])
	return pages


## `whole`: 消息 and the save are the same too (a fall or another map changes both by itself).
func _check_mantle(tree: SceneTree, map: WorldMapController, line: String) -> void:
	var stage := map.staging
	var view := map.get_node("MapView") as WorldVoxelView
	if line.contains("下摆一展") or line.contains("最后一口黑焰扑上来"):
		var ward := stage.mantle
		_check(ward != null and (ward.id == map.player_body.character_id) == line.contains("最后一口黑焰扑上来") and ward.spot.is_finite(), "the bearer faces the altar with the robe")
		if ward == null:
			return
		stage.advance(1.5 - ward.elapsed)
		await _settle(tree)
		var cloth := view.staging_show.motion.mantle.get_node_or_null("Cloth") as MultiMeshInstance3D
		_check(cloth != null and cloth.multimesh.visible_instance_count == cloth.multimesh.instance_count, "the whole robe takes the blow")
	elif line.contains("挡完这一口"):
		stage.advance(2.25)
		await _settle(tree)
		var mantle := view.staging_show.motion.mantle
		var cloth := mantle.get_node_or_null("Cloth") as MultiMeshInstance3D
		var ash := mantle.get_node_or_null("Ash") as MultiMeshInstance3D
		_check(cloth != null and cloth.multimesh.visible_instance_count > 0 and cloth.multimesh.visible_instance_count < cloth.multimesh.instance_count, "the flame advances up the cloth")
		stage.advance(2.32)
		await _settle(tree)
		_check(cloth != null and cloth.multimesh.visible_instance_count == 0 and ash != null and ash.multimesh.visible_instance_count > 0, "only ash is left before the thrust")
	elif line.contains("你握着穿灵"):
		await _settle(tree)
		_check(view.staging_show.motion.mantle.get_child_count() == 0, "the next press removes every ember")


func _check_same(key: String, plain: Dictionary, told: Dictionary, how: String, whole: bool = true) -> void:
	if plain.is_empty() or told.is_empty():
		_check(false, "%s %s: both played" % [key, how])
		return
	for part: String in ["marks", "carried", "weapon", "people"]:
		_check(plain[part] == told[part], "%s %s: the same %s:\n  %s\n  %s" % [key, how, part, plain[part], told[part]])
	if whole:
		_check(plain["log"] == told["log"], "%s %s: 消息 line for line:\n  %s\n  %s" % [key, how, plain["log"], told["log"]])
		_check(not String(plain["save"]).is_empty() and plain["save"] == told["save"], "%s %s: the same save (the random streams in it): %s" % [key, how, _first_difference(plain["save"], told["save"])])


func _first_difference(a: String, b: String) -> String:
	if a == b:
		return "same"
	var at: int = 0
	while at < mini(a.length(), b.length()) and a[at] == b[at]:
		at += 1
	return "at %d of %d/%d:\n  %s\n  %s" % [at, a.length(), b.length(), a.substr(maxi(0, at - 160), 320), b.substr(maxi(0, at - 160), 320)]


## How many of 消息's lines are pages (a line with nothing to read is none).
func _pages_of(lines: Array[String]) -> int:
	var count: int = 0
	for line: String in lines:
		if not line.strip_edges().is_empty():
			count += 1
	return count


# --- the question before it ---


## 拔出来 asks first, as ever; it waits however long, and refused nothing happens.
func _check_question(tree: SceneTree) -> void:
	TestFeel.restore()
	var session: WorldSessionController = await _session(tree)
	var map: WorldMapController = await _start(tree, session, "pull8")
	var ui: SharedGameplayUI = session.shared_ui()
	var service: ActService = map.service(&"village.seal_altar.pull") as ActService
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"village.seal_altar.pull")) and service.in_reach(), "the question: at the sword")
	GameContent.catalog().pacing().feel = TestFeel.production.but({"map_loading_slice_ms": 0, "session_start_slice_ms": 0})
	var marks: Dictionary = session.player_runtime().state.marks.duplicate()
	service.interact()
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("拔了就回不去") and ui.confirm_prompt.confirm_button.text == "拔出来", "asked first, the cost said")
	for _i: int in 240:
		await tree.process_frame
	_check(ui.is_asking() and not session.scene_held() and not ui.dialogue_box.is_open() and session.player_runtime().state.marks == marks, "four seconds on: it still waits; nothing goes on by itself")
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	_check(not ui.is_asking() and not session.scene_held() and not map.scene_running() and not ui.dialogue_box.is_open() and session.player_runtime().state.marks == marks and _carried(map, SWORD).is_empty(), "refused: no scene, nothing done")
	TestFeel.restore()
	session.free()
	await tree.process_frame


# --- lines that go on by themselves ---


## 留剑得羽 with 对白自动继续: no press, each line in its turn, the scene over by itself.
func _check_auto(tree: SceneTree) -> void:
	TestFeel.restore()
	var session: WorldSessionController = await _session(tree)
	var map: WorldMapController = await _start(tree, session, "keep8")
	var ui: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = ui.dialogue_box
	var service: ActService = map.service(&"village.seal_altar.keep") as ActService
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"village.seal_altar.keep")) and service.in_reach(), "auto: at the 封坛")
	GameContent.catalog().pacing().feel = TestFeel.production.but({"map_loading_slice_ms": 0, "session_start_slice_ms": 0, "dialogue_char_ms": 2, "dialogue_auto_ms": 300, "dialogue_auto_char_ms": 0, "dialogue_auto_min_ms": 300, "dialogue_auto_max_ms": 300, "dialogue_press_guard_ms": 50})
	service.interact()
	_check(box.is_open() and box.auto_left() > 0.0 and session.scene_held(), "auto: the first line has its reading time: %s" % box.auto_left())
	var seen: Array[String] = []
	var shang: NpcRuntimeState = _first(map, ALTAR, SHANG)
	for _i: int in 3000:
		if not box.is_open() and not map.scene_running():
			break
		if box.is_open() and (seen.is_empty() or seen[-1] != box.line()):
			seen.append(box.line())
		box._process(0.05)
		map.staging.advance(0.05)
		await tree.process_frame
	_check(seen.size() == 7 and seen[0].contains("你围着封坛走了一圈") and seen[-1].contains("商玦化作一股黑烟"), "auto: all seven lines came in their turn with no press: %s" % [seen])
	_check(not box.is_open() and not session.scene_held() and not map.scene_running() and (shang == null or not shang.exists_in_map) and not _carried(map, FEATHER).is_empty(), "auto: over by itself, 商玦 gone in his smoke, the feather in the bag")
	TestFeel.restore()
	session.free()
	await tree.process_frame


# --- a fight cuts it short ---


## 终章 迎上去: 侮天鬼 falls on the player before the lines are read (TEST-ONLY: its heartbeat run
## by hand) — the box shuts, the scene is over, it stands there seen, the flame over the 封坛.
func _check_fight(tree: SceneTree) -> void:
	TestFeel.restore()
	var session: WorldSessionController = await _session(tree)
	var map: WorldMapController = await _start(tree, session, "face")
	var ui: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = ui.dialogue_box
	var service: ActService = map.service(&"village.seal_altar.face") as ActService
	_check(await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, &"village.seal_altar.face")) and service.in_reach(), "a fight: at the 坛心")
	TestFeel.use()
	service.interact()
	ui.confirm_prompt.confirm_button.pressed.emit()
	var demon: NpcRuntimeState = _demon(map)
	_check(box.is_open() and session.scene_held() and demon != null and map.staging.unseen(demon.character_id), "a fight: the scene told, 侮天鬼 not yet seen")
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for second: int in 30:
		if coordinator.has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		map.hostilities.process_pending_aggression()
	_check(coordinator.has_active_encounter(), "a fight: TEST-ONLY it opens under the telling")
	for _i: int in 20:
		box._process(0.05)
		map.staging.advance(0.05)
		await tree.process_frame
	_check(not box.is_open() and not session.scene_held() and not map.scene_running() and not map.staging.busy() and not map.staging.props_wait(), "a fight: the box shut, the scene over, the props shown")
	_check(demon.exists_in_map and not map.staging.unseen(demon.character_id) and session.player_runtime().state.marks.get("侮天鬼成形", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("没有宝衣挡着")), "a fight: 侮天鬼 stands there seen; the unread lines are in 消息")
	TestFeel.restore()
	session.free()
	await tree.process_frame


# --- the starts ---


## The session at scene `key`'s start, the player in its room (TEST-ONLY placement and ledger).
func _start(tree: SceneTree, session: WorldSessionController, key: String) -> WorldMapController:
	var state: CharacterState = session.player_runtime().state
	var marks: Array[String] = []
	var given: Array[StringName] = []
	match key:
		"pull8", "keep8":
			StoryFixtures.chapter7_done(session)
			marks = CHAPTER8
		"self":
			StoryFixtures.chapter10_asked(session)
			marks = ["要自己拔旋芒", "接下了接风三刃"]
		"uncle":
			StoryFixtures.chapter10_asked(session)
			marks = ["皇叔入朝"]
		"xiao":
			StoryFixtures.chapter10_asked(session)
			given = [BELL]
		"pull_finale":
			StoryFixtures.finale_dived(session, "self", "expose", false)
			marks.assign(DEPTHS + ["宝衣给了安妮儿"])
			given = [XUANMANG, FEATHER]
		"face", "face_elon", "face_player":
			StoryFixtures.finale_dived(session, "self", "expose", true)
			marks.assign(DEPTHS)
			if key == "face_elon":
				marks.append("叫来了瑷伦")
			given = [XUANMANG, SWORD]
		"nail":
			StoryFixtures.finale_fought(session, "uncle", "expose", false)
			marks = ["能灭它", "叫来了瑷伦"]
			given = [SWORD, FEATHER]
		"nail_bag":
			StoryFixtures.finale_fought(session, "uncle", "expose", false, true, true, true)
			marks = ["能灭它"]
			given = [SWORD, FEATHER, &"native:latemoon/cold_robe"]
	for mark: String in marks:
		state.marks[mark] = 1 # TEST-ONLY: the ledger this scene is played on
	session.record_journal()
	var map: WorldMapController = null
	if CASES[key]["zone"] == ALTAR:
		map = MapPlaces.enter(session, ALTAR, &"village.seal_altar.pool_arrival") # TEST-ONLY
	else:
		var up: PortalDefinition = GameContent.catalog().portal(&"lancheng.bell_hall.up")
		map = MapPlaces.enter(session, up.destination_zone_id, up.destination_spawn_point_id) # TEST-ONLY
	if map == null:
		return null
	if key == "face_player":
		var armor := session.player_runtime().armor
		for slot: StringName in armor.occupied_slots():
			var before := armor.equipped_ref_in_slot(slot)
			if before != null and before.armor_type == &"cloth":
				session.remove_player_item(before.item_instance_id)
		_check(session.wear_player_item(map.give_new_item_to_player(&"native:latemoon/cold_robe")).succeeded, "the player wears the robe before approaching")
	for item_id: StringName in given:
		map.give_new_item_to_player(item_id) # TEST-ONLY: what the ledger has in hand
	await _settle(tree)
	session.record_journal()
	return map


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("过场", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	return session


# --- what a scene left ---


func _left(session: WorldSessionController, map_id: StringName, zone_id: StringName) -> Dictionary:
	var state: CharacterState = session.player_runtime().state
	var map: WorldMapController = session.world_map_of(map_id)
	var marks: Array[String] = []
	for mark: Variant in state.marks:
		marks.append("%s=%s" % [mark, state.marks[mark]])
	marks.sort()
	var carried: Array[String] = []
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	for item_id: StringName in map.inventory_state().direct_children(holder):
		var item: ItemInstance = map.item_instance_index().resolve(item_id)
		if item != null:
			carried.append(String(item.item_definition_id))
	carried.sort()
	var people: Array[String] = []
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.exists_in_map and npc.world_location().zone_id == zone_id:
			var body: WorldCharacterBody2D = map.runtime_body_for_character(npc.character_id)
			people.append("%s %d at %s" % [npc.definition().definition_id, npc.life_status, body.global_position.round() if body != null else Vector2.INF])
	people.sort()
	var weapon: EquippedWeaponRef = state.equipment.primary_weapon()
	var captured: OldPineWorldCaptureResult = OldPineWorldSaveCapture.new().capture(session, &"test", "2026-12-03T00:00:00Z")
	return {
		"marks": marks,
		"carried": carried,
		"weapon": "" if weapon == null else String(weapon.weapon_id),
		"people": people,
		"save": _scope.sub(GameSaveJsonCodec.encode(captured.snapshot).text, "session", true) if captured.succeeded() else "",
	}


func _first(map: WorldMapController, zone_id: StringName, definition_id: StringName) -> NpcRuntimeState:
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD and npc.world_location().zone_id == zone_id and NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id:
			return npc
	return null


func _demon(map: WorldMapController) -> NpcRuntimeState:
	for form: StringName in DEMONS:
		var demon: NpcRuntimeState = _first(map, ALTAR, form)
		if demon != null:
			return demon
	return null


func _carried(map: WorldMapController, definition_id: StringName) -> StringName:
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, map.session.player_runtime().character_id)
	for item_id: StringName in map.inventory_state().direct_children(holder):
		var item: ItemInstance = map.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			return item_id
	return &""


func _settle(tree: SceneTree) -> void:
	for frame: int in 4:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)


## A check that is only counted when it fails (inside a loop).
func _check_quiet(condition: bool, message: String) -> void:
	if not condition:
		_check(false, message)
