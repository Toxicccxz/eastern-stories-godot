extends RefCounted

## 练功 五 (DECISIONS「小师弟」): the 武馆's youngest pupil, sent with the master's question to a
## disciple who has had it answered in a fight.
## - On stage by what the player has done, not by how often they came: the question heard, the
##   line come back with 封山剑法, still 封山's disciple. Then he runs up once and asks (师兄 / 师姐).
## - Two rows of his own on the interaction popup, each saying it is only a way of teaching: the
##   line told, or a blow struck at the empty air — his arm left out (a mood of his own, the rule's;
##   the picture only shows it) until E pushes him, at once, with no popup. Ignored, or left with his
##   arm out, he is on his own spot the next time with both ways still there (a passing mood).
## - What was chosen is seen on the next visit: he recites the line to another pupil, or strikes at
##   the air in the corner; the one who asked is gone.
## - With the scenes' actions shown: he walks up, strikes across the screen away from the player
##   (from either side the view looks from), stands so after the scene, and lurches half a step
##   from the push.

const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const MapPlaces := preload("res://tests/support/map_places.gd")
const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const FAMILY: StringName = &"family.fonxan"
const YARD: StringName = &"snow.school2"
const GATE: StringName = &"snow.school2.gate_entry"
const BOY: StringName = &"native.npc.junior_brother"
const RECITING: StringName = &"native.npc.junior_brother_reciting"
const DRILLING: StringName = &"native.npc.junior_brother_drilling"
const SPAWNS: Dictionary[StringName, StringName] = {
	BOY: &"native.school2.junior_brother",
	RECITING: &"native.school2.junior_brother_reciting",
	DRILLING: &"native.school2.junior_brother_drilling",
}
const ASKED: String = "柳淳风问了那一问"
const ECHOED: String = "那一问应了"
const CAME: String = "小师弟来问了"
const TOLD: String = "小师弟听了那一句"
const PUSHED: String = "小师弟推过了"
const TELL: String = "告诉你。"
const TRY: String = "你对着空处打一拳。"
const PUSH: String = "轻轻一推"
const LINE: String = "胳膊伸直了，人还在往前走"

var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	_test_data()
	await _test_stage(tree)
	await _test_pushed(tree)
	await _test_told(tree)
	await _test_shown(tree)
	await _test_left(tree)
	TestFeel.restore()
	return {"assertions": assertions, "failures": failures}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var boy: NpcDefinition = catalog.npc(BOY)
	var hooks: NpcHooks = null if boy == null else boy.hooks()
	_check(boy != null and hooks != null and catalog.npc(RECITING) != null and catalog.npc(DRILLING) != null, "the boy as he asks, recites and drills")
	if hooks == null:
		return
	_check(boy.dealings().is_fight_deferred() and catalog.npc(RECITING).dealings().is_fight_deferred() and catalog.npc(DRILLING).dealings().is_fight_deferred(), "nobody fights a child of the school")
	_check(hooks.scene_mark == CAME and hooks.calls.size() == 2 and hooks.calls.all(func(call: NpcHooks.Call) -> bool: return call.scene and call.act.not_mark == CAME), "he runs up once: a scene of his own")
	_check(hooks.calls[0].act.not_gender == CharacterState.GENDER_FEMALE and hooks.calls[1].act.gender == CharacterState.GENDER_FEMALE, "师兄 to one, 师姐 to the other")
	_check(hooks.calls.all(func(call: NpcHooks.Call) -> bool: return call.act.steps.size() == 4 and call.act.steps[2].line.text.contains("没有对错")), "the scene's last line says both ways are only ways of teaching")
	var labels: Array = hooks.offers.map(func(offer: NpcHooks.Offer) -> String: return offer.label)
	_check(labels == [TELL, TRY, PUSH], "three rows of his own: %s" % [labels])
	if hooks.offers.size() == 3:
		_check(hooks.offers[0].not_mood == "arm_out" and hooks.offers[1].not_mood == "arm_out" and not hooks.offers[0].direct and not hooks.offers[1].direct, "the two ways of teaching, while he waits for an answer")
		_check(hooks.offers[0].hint.contains("没有对错") and hooks.offers[1].hint.contains("没有对错") and hooks.offers[0].hint.contains("没有奖赏") and hooks.offers[1].hint.contains("没有奖赏"), "each row says it is only a way of teaching")
		_check(hooks.offers[2].direct and hooks.offers[2].mood == "arm_out" and hooks.offers.all(func(offer: NpcHooks.Offer) -> bool: return offer.act.scene), "the push is the one thing to do with a boy standing with his arm out; each is told as a scene")
		_check(hooks.offers.all(func(offer: NpcHooks.Offer) -> bool: return not offer.act.steps.any(func(step: ScriptedAct.Step) -> bool: return step.kind in [ScriptedAct.Kind.GIVE, ScriptedAct.Kind.TITLE, ScriptedAct.Kind.DEED])), "nothing is given for either")
	_check(hooks.moods.has("arm_out") and hooks.moods["arm_out"].pose == "punch" and hooks.moods["arm_out"].passing, "the arm stays out as a mood of his, until the player has left the school")
	_check(hooks.moods.has("asking") and hooks.moods["asking"].passing and hooks.calls.all(func(call: NpcHooks.Call) -> bool: return call.act.steps.any(func(step: ScriptedAct.Step) -> bool: return step.kind == ScriptedAct.Kind.NPC_MOOD)), "and so does his standing by the player for an answer")
	var answers: Array[NpcInquiryRule] = boy.talk().inquiry_rules("那一问")
	_check(answers.size() == 3 and answers[0].asker_marks == [TOLD] and answers[1].asker_marks == [PUSHED] and answers[2].asker_marks.is_empty(), "asked about the question, he answers by what he has been taught since")
	_check(hooks.moods.has("reciting") and hooks.moods["reciting"].lasting and hooks.moods.has("pondering") and hooks.moods["pondering"].lasting, "what he does for the rest of the visit stays")
	_check(NpcMood.POSES.all(func(pose: String) -> bool: return Person.STAGED.has(pose)) and Person.STAGED.has("stumble"), "each pose a mood may hold is one the figure has; the stumble too")
	for word: StringName in [&"punch", &"push", &"stumble"]:
		_check(SceneCue.WORDS.has(word) and SceneStage.seconds(word) >= 0.0 and SceneStage.part("seconds").has(String(word)), "'%s' is a scene's word with a time of its own" % word)
	_check(SceneCue.PLAYER_WORDS.has(&"push") and not SceneCue.PLAYER_WORDS.has(&"stumble") and SceneStage.stumble_px() > 0.0, "the player's figure pushes; half a step is a number of the stage's")
	for id: StringName in SPAWNS:
		var spawn: NpcSpawnDefinition = catalog.spawn(SPAWNS[id])
		_check(spawn != null and spawn.npc_definition_id == id and spawn.zone_id == YARD and spawn.staged, "%s stands in the yard by what the player did" % id)
	var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/native/appearances.json"))["people"]
	_check(looks.has(String(BOY)) and looks[String(BOY)].get("height", "") == "short" and looks[String(RECITING)] == {"same_as": String(BOY)} and looks[String(DRILLING)] == {"same_as": String(BOY)}, "one card: the same boy all three times")
	_check(NpcLifeBook.entry(RECITING) != null and NpcLifeBook.entry(RECITING).gesture == "teach" and not NpcLifeBook.entry(RECITING).moves() and NpcLifeBook.entry(DRILLING) != null and NpcLifeBook.entry(DRILLING).gesture == "drill", "reciting he talks at someone; drilling he strikes at the air")
	_check(NpcLifeBook.entry(BOY) != null and not NpcLifeBook.entry(BOY).moves(), "waiting for an answer he stays where he stopped")


## Who stands in the yard for a player with these marks.
func _test_stage(tree: SceneTree) -> void:
	var session: WorldSessionController = await _session(tree, CharacterState.GENDER_MALE)
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var catalog: ContentCatalog = GameContent.catalog()
	var cases: Array[Array] = [
		[[], FAMILY, []],
		[[ASKED], FAMILY, []],
		[[ECHOED], FAMILY, []],
		[[ASKED, ECHOED], FAMILY, [BOY]],
		[[ASKED, ECHOED], &"", []],
		[[ASKED, ECHOED], &"family.zhenyuan", []],
		[[ASKED, ECHOED, CAME], FAMILY, [BOY]],
		[[ASKED, ECHOED, CAME, TOLD], FAMILY, [RECITING]],
		[[ASKED, ECHOED, CAME, PUSHED], FAMILY, [DRILLING]],
		# What he learnt he keeps, whatever became of the one who taught him.
		[[ASKED, ECHOED, CAME, PUSHED], &"", [DRILLING]],
	]
	for case: Array in cases:
		player.state.marks.clear()
		for mark: String in case[0]:
			player.state.marks[mark] = 1
		player.state.family.family_id = case[1] # TEST-ONLY
		var there: Array[StringName] = []
		for id: StringName in SPAWNS:
			var spawn: NpcSpawnDefinition = catalog.spawn(SPAWNS[id])
			if spawn != null and WorldStoryPresence.on_stage(spawn.present, spawn.until, player, {}):
				there.append(id)
		_check(there == (case[2] as Array).map(func(id: Variant) -> StringName: return id), "%s in %s: %s on stage (%s)" % [case[0], case[1], case[2], there])
	session.free()
	await _settle(tree)


## A blow at the empty air, then the push: the suites' feel (every line into 消息 at once).
func _test_pushed(tree: SceneTree) -> void:
	var session: WorldSessionController = await _session(tree, CharacterState.GENDER_MALE)
	var state: CharacterState = session.player_runtime().state
	var hud: SharedGameplayUI = session.shared_ui()
	_ready_for_him(state)
	var potential: int = state.progression.potential
	var exp: int = state.progression.combat_experience
	var map: WorldMapController = MapPlaces.enter(session, YARD, GATE)
	await _settle(tree)
	var boy: NpcRuntimeState = map.npcs.first_npc_in_zone(BOY, YARD)
	_check(boy != null and map.npcs.first_npc_in_zone(RECITING, YARD) == null and map.npcs.first_npc_in_zone(DRILLING, YARD) == null, "he is in the yard, once")
	if boy == null:
		session.free()
		return
	var logged: int = hud.log_lines().size()
	await _play_scene(tree, session, map)
	var said: Array[String] = hud.log_lines().slice(logged)
	_check(state.marks.get(CAME, 0) == 1 and _said(said, "师兄！师父让我问你，拳头打空，什么时候最难收回去？") and not _said(said, "师姐"), "he asks a 师兄 the master's question: %s" % [said])
	_check(not session.scene_held() and map.can_act(false), "and the player is free again: nothing waits on an answer")
	await _stand_by(tree, map, boy)
	var thing: WorldNearbyThing = hud.nearby.find(boy.character_id)
	_check(thing != null and _rows(hud, map, thing).slice(0, 2) == [TELL, TRY] and not _rows(hud, map, thing).has(PUSH) and hud.nearby.direct(thing) == null, "his two rows come first on the popup; E opens it: %s" % [_rows(hud, map, thing)])
	var hints: Array = hud.nearby.options_for(map, thing).slice(0, 2).map(func(row: InteractionOption) -> String: return row.hint)
	_check(hints.all(func(hint: String) -> bool: return hint.contains("没有对错")), "each row's hover says there is no right way: %s" % [hints])
	# A blow at the empty air: the arm stays out.
	logged = hud.log_lines().size()
	_row(hud, map, thing, TRY).action.call()
	await _settle(tree)
	said = hud.log_lines().slice(logged)
	_check(_said(said, "一拳打了出去") and _said(said, "胳膊还伸着") and boy.mood() != null and boy.mood().name == "arm_out", "told to strike, he strikes and stands so: %s" % [said])
	_check(WorldMapStaging.mood_pose(boy) == &"punch" and map.staging.pose(boy.character_id) == &"punch" and map.staging.pose_amount(boy.character_id) == 1.0 and map.staging.shows(), "the picture has his arm out, with the scenes' actions off too")
	_check(state.marks.get(PUSHED, 0) == 0 and state.marks.get(TOLD, 0) == 0, "nothing is decided yet")
	thing = hud.nearby.find(boy.character_id)
	var direct: InteractionOption = hud.nearby.direct(thing)
	_check(direct != null and direct.label == PUSH and _rows(hud, map, thing).has(PUSH) and not _rows(hud, map, thing).has(TELL) and not _rows(hud, map, thing).has(TRY), "E on him pushes at once; the popup has that row and not the other two: %s" % [_rows(hud, map, thing)])
	# Left standing so: out of the school and in again, his arm is down and the two ways are there.
	map = await _come_back(tree, session)
	boy = map.npcs.first_npc_in_zone(BOY, YARD)
	_check(boy != null and boy.mood() == null and map.staging.pose(boy.character_id) == &"" and state.marks.get(PUSHED, 0) == 0, "left with his arm out, he has put it down by the next visit")
	if boy == null:
		session.free()
		return
	await _stand_by(tree, map, boy)
	_check(hud.nearby.direct(hud.nearby.find(boy.character_id)) == null and _rows(hud, map, hud.nearby.find(boy.character_id)).slice(0, 2) == [TELL, TRY], "and waits as before: %s" % [_rows(hud, map, hud.nearby.find(boy.character_id))])
	_row(hud, map, hud.nearby.find(boy.character_id), TRY).action.call()
	await _settle(tree)
	# The push, by E.
	logged = hud.log_lines().size()
	_check(hud.interact(), "E does the one thing there is to do")
	await _settle(tree)
	said = hud.log_lines().slice(logged)
	_check(_said(said, "轻轻一推") and _said(said, "……哦！人还在往前走！") and state.marks.get(PUSHED, 0) == 1 and state.marks.get(TOLD, 0) == 0, "pushed, he finds it out himself: %s" % [said])
	_check(boy.mood() != null and boy.mood().name == "pondering" and map.staging.pose(boy.character_id) == &"" and _own_rows(hud, map, boy).is_empty(), "his arm is down, he looks at his feet, and there is nothing more to ask of him")
	_check(state.progression.potential == potential and state.progression.combat_experience == exp and not state.quests.keys().any(func(id: Variant) -> bool: return String(id).contains("junior")), "no reward and no quest: it was only a way of teaching")
	# The next visit: he is in the corner, striking at the air.
	map = await _come_back(tree, session)
	var driller: NpcRuntimeState = map.npcs.first_npc_in_zone(DRILLING, YARD)
	_check(driller != null and map.npcs.first_npc_in_zone(BOY, YARD) == null and map.npcs.first_npc_in_zone(RECITING, YARD) == null, "the next time, the one who asked is gone and he drills")
	_check(driller != null and driller.spawn_point_id == &"snow.school2.junior_brother.drill" and str(driller.definition().talk().chat_entries()).contains("低头看自己的脚"), "in the corner: he strikes, stops and looks at his feet")
	session.free()
	await _settle(tree)


## The line told; before it, ignored once.
func _test_told(tree: SceneTree) -> void:
	var session: WorldSessionController = await _session(tree, CharacterState.GENDER_FEMALE)
	var state: CharacterState = session.player_runtime().state
	var hud: SharedGameplayUI = session.shared_ui()
	_ready_for_him(state)
	var map: WorldMapController = MapPlaces.enter(session, YARD, GATE)
	await _settle(tree)
	var logged: int = hud.log_lines().size()
	await _play_scene(tree, session, map)
	var said: Array[String] = hud.log_lines().slice(logged)
	_check(_said(said, "师姐！师父让我问你") and not _said(said, "师兄"), "he asks a 师姐: %s" % [said])
	# Ignored: the next time he is still there, and does not run up again.
	map = await _come_back(tree, session)
	var boy: NpcRuntimeState = map.npcs.first_npc_in_zone(BOY, YARD)
	logged = hud.log_lines().size()
	session.advance_npc_heartbeat(3.0)
	await _settle(tree)
	_check(boy != null and not map.scene_running() and not _said(hud.log_lines().slice(logged), "师父让我问你"), "left without an answer he is there the next time, and asks once only")
	if boy == null:
		session.free()
		return
	await _stand_by(tree, map, boy)
	var thing: WorldNearbyThing = hud.nearby.find(boy.character_id)
	_check(thing != null and _rows(hud, map, thing).slice(0, 2) == [TELL, TRY], "his two rows wait: %s" % [_rows(hud, map, thing)])
	logged = hud.log_lines().size()
	_row(hud, map, thing, TELL).action.call()
	await _settle(tree)
	said = hud.log_lines().slice(logged)
	_check(_said(said, "你说：" + LINE) and _said(said, "转身跑开了") and state.marks.get(TOLD, 0) == 1 and state.marks.get(PUSHED, 0) == 0, "told the line, he says it over and runs off with it: %s" % [said])
	_check(boy.mood() != null and boy.mood().name == "reciting" and _own_rows(hud, map, boy).is_empty() and hud.nearby.direct(hud.nearby.find(boy.character_id)) == null, "he recites; nothing more to ask of him")
	map = await _come_back(tree, session)
	var reciter: NpcRuntimeState = map.npcs.first_npc_in_zone(RECITING, YARD)
	_check(reciter != null and map.npcs.first_npc_in_zone(BOY, YARD) == null and map.npcs.first_npc_in_zone(DRILLING, YARD) == null, "the next time he recites it to another pupil")
	_check(reciter != null and reciter.spawn_point_id == &"snow.school2.junior_brother.recite" and str(reciter.definition().talk().chat_entries()).contains(LINE), "the line itself, by a 武馆弟子's side")
	if reciter != null:
		var beside: float = INF
		for index: int in range(1, 7):
			var marker: WorldSpawnMarker2D = map.resolve_spawn_marker(StringName("snow.school2.trainee.%d" % index))
			if marker != null:
				beside = minf(beside, marker.global_position.distance_to(map.npcs.runtime_body_for_character(reciter.character_id).global_position))
		_check(beside < 64.0, "close enough to one to be talking at him: %.0f px" % beside)
	session.free()
	await _settle(tree)


## With the shipped feel: read in the dialogue box, the actions shown.
func _test_shown(tree: SceneTree) -> void:
	var session: WorldSessionController = await _session(tree, CharacterState.GENDER_MALE)
	var state: CharacterState = session.player_runtime().state
	var hud: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = hud.dialogue_box
	_ready_for_him(state)
	TestFeel.use()
	var map: WorldMapController = MapPlaces.enter(session, YARD, GATE)
	await _settle(tree)
	var boy: NpcRuntimeState = map.npcs.first_npc_in_zone(BOY, YARD)
	if boy == null:
		_check(false, "he is in the yard (shown)")
		TestFeel.restore()
		session.free()
		return
	var id: StringName = boy.character_id
	var body: WorldCharacterBody2D = map.npcs.runtime_body_for_character(id)
	var me: WorldCharacterBody2D = map.runtime_player_body()
	var apart: float = body.global_position.distance_to(me.global_position)
	session.advance_npc_heartbeat(1.5)
	await _settle(tree)
	_check(map.scene_running() and session.scene_held() and box.is_open() and box.line().contains("跑过来"), "his coming is a scene read in the box: '%s'" % box.line())
	var pages: Array[String] = await _read_through(tree, map, box)
	_check(pages.size() == 3 and pages[1].contains("师兄！师父让我问你") and pages[2].contains("没有对错") and pages[2].contains("他下回还在") and not map.scene_running() and not session.scene_held(), "his two lines and what can be done about them (for one who never hovers a row), then the player is free: %s" % [pages])
	_check(apart > 96.0 and body.global_position.distance_to(me.global_position) < 72.0, "he ran up from %.0f px to %.0f px and stays by the player" % [apart, body.global_position.distance_to(me.global_position)])
	for frame: int in 4:
		await tree.physics_frame
	await _settle(tree)
	var thing: WorldNearbyThing = hud.nearby.find(id)
	_check(thing != null and _rows(hud, map, thing).slice(0, 2) == [TELL, TRY], "where he stopped he is in reach: no walk to find him (%.0f px)" % body.global_position.distance_to(me.global_position))
	if thing == null:
		TestFeel.restore()
		session.free()
		return
	# The blow.
	_row(hud, map, thing, TRY).action.call()
	await _settle(tree)
	_check(map.scene_running() and map.npc_life.act_scene and box.is_open() and box.line().contains("你对着空处"), "the row is told as a scene: '%s'" % box.line())
	pages = await _read_through(tree, map, box, func(line: String) -> void:
		if line.contains("一拳打了出去"):
			map.staging.advance(SceneStage.seconds(&"punch") * 0.6)
			_check(map.staging.pose(id) == &"punch" and map.staging.pose_amount(id) > 0.9, "the blow goes out on its line: %s %.2f" % [map.staging.pose(id), map.staging.pose_amount(id)])
			_check(absf(body.facing.normalized().dot(me.movement_basis.x.normalized())) > 0.99 and body.facing.dot(me.global_position - body.global_position) <= 0.0, "at the empty air: across the screen, not at the player (%s)" % body.facing))
	_check(pages.size() == 3 and not map.scene_running() and not session.scene_held(), "three lines and the player is free: %s" % [pages])
	_check(map.staging.pose(id) == &"punch" and map.staging.pose_amount(id) == 1.0 and map.staging.shows() and absf(body.facing.normalized().dot(me.movement_basis.x.normalized())) > 0.99, "the scene over, his arm is still out, the way he struck")
	var stood: Vector2 = body.global_position
	map.npc_idle.advance(5.0)
	await _settle(tree)
	_check(body.global_position.is_equal_approx(stood) and map.staging.pose(id) == &"punch", "and his idle life leaves him standing so")
	# The push.
	for frame: int in 4:
		await tree.physics_frame
	await _settle(tree)
	_check(hud.nearby.find(id) != null and hud.nearby.target() != null and hud.nearby.target().id == id, "he is still the one in reach (%s; %.0f px; offers %d; mood %s)" % [hud.nearby.find(id) != null, body.global_position.distance_to(me.global_position), map.npc_life.offers_for(boy).size(), "" if boy.mood() == null else boy.mood().name])
	var direct: InteractionOption = hud.nearby.direct(hud.nearby.find(id))
	_check(direct != null and direct.label == PUSH and hud.nearby.prompt_text(hud.nearby.find(id)) == PUSH, "the prompt over him says what E does: %s" % hud.nearby.prompt_text(hud.nearby.find(id)))
	_check(hud.interact() and map.scene_running() and box.is_open() and box.line().contains("轻轻一推"), "E pushes: '%s'" % box.line())
	_check(map.staging.pose(id) == &"punch", "his arm is out as the push comes (the mood is over already: the scene keeps the pose)")
	var player_id: StringName = session.player_runtime().character_id
	map.staging.advance(SceneStage.seconds(&"stumble") * (SceneStage.stumble_times()[0] + 0.02))
	_check(map.staging.pose(player_id) == &"give" and map.staging.pose(id) == &"stumble", "a hand out, and he lurches: %s / %s" % [map.staging.pose(player_id), map.staging.pose(id)])
	map.staging.advance(SceneStage.seconds(&"stumble"))
	var lurched: Vector2 = body.global_position - stood
	_check(is_equal_approx(lurched.length(), SceneStage.stumble_px()) and lurched.normalized().dot(body.facing.normalized()) > 0.99, "half a step the way his weight was going: %s" % lurched)
	pages = await _read_through(tree, map, box)
	_check(pages.size() == 4 and pages[2].contains("人还在往前走") and not map.scene_running() and state.marks.get(PUSHED, 0) == 1, "four lines; he says it himself: %s" % [pages])
	_check(map.staging.pose(id) == &"" and map.staging.pose(player_id) == &"" and body.global_position.distance_to(stood + lurched) < 1.0, "the scene over, he stands where he came to, arms down")
	TestFeel.restore()
	session.free()
	await _settle(tree)


## With the shipped feel: left without an answer, then left with his arm out. Each time he is on his
## own spot at the next visit; and from the view's other side the blow still goes across the screen.
func _test_left(tree: SceneTree) -> void:
	var session: WorldSessionController = await _session(tree, CharacterState.GENDER_MALE)
	var state: CharacterState = session.player_runtime().state
	var hud: SharedGameplayUI = session.shared_ui()
	var box: WorldDialogueBox = hud.dialogue_box
	_ready_for_him(state)
	TestFeel.use()
	var map: WorldMapController = MapPlaces.enter(session, YARD, GATE)
	await _settle(tree)
	var boy: NpcRuntimeState = map.npcs.first_npc_in_zone(BOY, YARD)
	if boy == null:
		_check(false, "he is in the yard (left)")
		TestFeel.restore()
		session.free()
		return
	var spot: Vector2 = map.resolve_spawn_marker(boy.spawn_point_id).global_position
	session.advance_npc_heartbeat(1.5)
	await _settle(tree)
	await _read_through(tree, map, box)
	var body: WorldCharacterBody2D = map.npcs.runtime_body_for_character(boy.character_id)
	_check(boy.mood() != null and boy.mood().name == "asking" and body.global_position.distance_to(spot) > 64.0, "he stands by the player for an answer, %.0f px from his spot" % body.global_position.distance_to(spot))
	# No answer: the player goes.
	map = await _come_back(tree, session)
	boy = map.npcs.first_npc_in_zone(BOY, YARD)
	body = null if boy == null else map.npcs.runtime_body_for_character(boy.character_id)
	_check(body != null and boy.mood() == null and body.global_position.distance_to(spot) < 1.0, "unanswered, he is back on his own spot at the next visit (not left standing at the gate)")
	if body == null:
		TestFeel.restore()
		session.free()
		return
	session.advance_npc_heartbeat(3.0)
	await _settle(tree)
	_check(not map.scene_running() and not box.is_open(), "and does not run up a second time")
	# The view looks from its other side: the blow goes across that screen.
	await _stand_by(tree, map, boy)
	var me: WorldCharacterBody2D = map.runtime_player_body()
	var right: Vector2 = me.movement_basis.x.normalized()
	var view: Node = map.get_node_or_null("MapView")
	if view != null and view.has_method("set_view_side"):
		view.call("set_view_side", true, true)
		await _settle(tree)
	var across: Vector2 = me.movement_basis.x.normalized()
	_check(view == null or absf(across.dot(right)) < 0.1, "the other side's screen runs the other way on the map: %s, %s" % [right, across])
	_row(hud, map, hud.nearby.find(boy.character_id), TRY).action.call()
	await _settle(tree)
	await _read_through(tree, map, box)
	_check(boy.mood() != null and boy.mood().name == "arm_out" and absf(body.facing.normalized().dot(across)) > 0.99 and body.facing.dot(me.global_position - body.global_position) <= 0.0, "from the other side too he strikes across the screen, away from the player: %s" % body.facing)
	if view != null and view.has_method("set_view_side"):
		view.call("set_view_side", false, true)
	# Left with his arm out.
	map = await _come_back(tree, session)
	boy = map.npcs.first_npc_in_zone(BOY, YARD)
	body = null if boy == null else map.npcs.runtime_body_for_character(boy.character_id)
	_check(body != null and boy.mood() == null and map.staging.pose(boy.character_id) == &"" and body.global_position.distance_to(spot) < 1.0, "left with his arm out, he is on his spot with it down (%s; %.0f px)" % ["" if boy == null or boy.mood() == null else boy.mood().name, -1.0 if body == null else body.global_position.distance_to(spot)])
	if body != null:
		await _stand_by(tree, map, boy)
		_check(_rows(hud, map, hud.nearby.find(boy.character_id)).slice(0, 2) == [TELL, TRY] and state.marks.get(TOLD, 0) == 0 and state.marks.get(PUSHED, 0) == 0, "and both ways are there still")
	TestFeel.restore()
	session.free()
	await _settle(tree)


# --- helpers ---


func _session(tree: SceneTree, gender: StringName) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("师弟", gender)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	return session


## TEST-ONLY: 封山's disciple who heard the question and had it come back in a fight.
func _ready_for_him(state: CharacterState) -> void:
	state.family.family_id = FAMILY
	state.marks[ASKED] = 1
	state.marks[ECHOED] = 1


## The scene his coming begins, heard out (the suites' feel: its lines come by the clock).
func _play_scene(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	session.advance_npc_heartbeat(0.5)
	await _settle(tree)
	_check(map.scene_running() and session.scene_held(), "his coming holds the player for its three lines")
	for second: int in 20:
		if not map.scene_running():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(not map.scene_running(), "and is over")


## The box read through, a press a line (what each line shows played out first); `on_line`: called
## with each line as it opens.
func _read_through(tree: SceneTree, map: WorldMapController, box: WorldDialogueBox, on_line: Callable = Callable()) -> Array[String]:
	var pages: Array[String] = []
	while box.is_open() and pages.size() < 20:
		pages.append(box.line())
		if on_line.is_valid():
			on_line.call(box.line())
		for _i: int in 80:
			if not map.staging.busy():
				break
			map.staging.advance(0.25)
		box.advance()
		await tree.process_frame
	for _i: int in 80:
		if not map.scene_running():
			break
		map.staging.advance(0.25)
		await tree.process_frame
	return pages


## TEST-ONLY: the player set down a step from him.
func _stand_by(tree: SceneTree, map: WorldMapController, npc: NpcRuntimeState) -> void:
	var body: WorldCharacterBody2D = map.npcs.runtime_body_for_character(npc.character_id)
	for offset: Vector2 in [Vector2(-44, 0), Vector2(44, 0), Vector2(0, 44), Vector2(0, -44)]:
		if MapPlacementValidator.is_valid_character_position(map, YARD, body.global_position + offset):
			map.runtime_player_body().global_position = body.global_position + offset
			break
	for frame: int in 4:
		await tree.physics_frame
	await _settle(tree)


## Out of the school and in again.
func _come_back(tree: SceneTree, session: WorldSessionController) -> WorldMapController:
	MapPlaces.enter(session, &"snow.inn.main_floor", &"snow.inn.main_floor.inn.traveller.1")
	await _settle(tree)
	var map: WorldMapController = MapPlaces.enter(session, YARD, GATE)
	await _settle(tree)
	return map


func _rows(hud: SharedGameplayUI, map: WorldMapController, thing: WorldNearbyThing) -> Array:
	return hud.nearby.options_for(map, thing).map(func(row: InteractionOption) -> String: return row.label)


## The rows that are his own, of those the popup lists now.
func _own_rows(hud: SharedGameplayUI, map: WorldMapController, npc: NpcRuntimeState) -> Array:
	return _rows(hud, map, hud.nearby.find(npc.character_id)).filter(func(label: String) -> bool: return label in [TELL, TRY, PUSH])


func _row(hud: SharedGameplayUI, map: WorldMapController, thing: WorldNearbyThing, label: String) -> InteractionOption:
	for row: InteractionOption in hud.nearby.options_for(map, thing):
		if row.label == label:
			return row
	_check(false, "the row %s is offered" % label)
	return InteractionOption.new(label, func() -> void: pass)


func _said(lines: Array[String], words: String) -> bool:
	return lines.any(func(line: String) -> bool: return line.contains(words))


func _settle(tree: SceneTree) -> void:
	for frame: int in 4:
		await tree.process_frame


func _check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
