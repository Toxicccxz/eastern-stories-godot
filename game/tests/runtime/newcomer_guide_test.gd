extends RefCounted

## 话要到玩家眼前 (owner, 2026-12-23; DECISIONS「引路指第一件没做的事」「目标标出适合的经验」「任务页的
## 指路」「打坐做不了就说」): the 新手链 asks for the first thing not done that can be done, in its order,
## whatever was done before it; it outlives the first step out of the south gate and ends on 绮云镇's
## streets with a master, or with 第二章 for one who took none; the status card says in red when the 目标
## leads far beyond the player; the 任务 page keeps the guide under 进行中 with 指路; 打坐 that cannot be
## done is greyed with its reason.

const LOCK_STEP: String = "在柳淳风的请教页选中「封山剑法」，按「打坐到 50」。"
const ENABLE_STEP: String = "在武学页选「封山派内功」，按「激发为内功」。这会清空当前内力，上限不变。"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_list()
	_test_sword_by_the_hand()
	_test_other_school()
	_test_plate_by_name()
	var session: WorldSessionController = await _session(tree)
	await _test_out_of_the_south_gate(tree, session)
	await _test_danger(tree, session)
	await _test_quest_page(tree, session)
	await _test_sitting(tree, session)
	await _test_streets(tree, session)
	await _test_errand_done(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


## The whole list on a player who does one thing after another, each asked for in turn.
func _test_list() -> void:
	var state := CharacterState.new()
	var chain: JournalChainDefinition = _chain(&"snow.newcomer")
	_check(_asked(state) == "", "nothing before the waiter is met")
	state.journal["snow.newcomer/woke"] = 1
	_check(_asked(state) == "跟店小二打听「楼上」。", "first the waiter: " + _asked(state))
	# A bounty taken first moves nothing on (it did: 「去绮云镇看看」 before a master was found).
	state.marks["a2_bounty_taken"] = 1
	state.journal["snow.newcomer/bounty"] = 2
	_check(_asked(state) == "跟店小二打听「楼上」。", "a bounty taken first: " + _asked(state))
	state.journal["snow.newcomer/errand"] = 3
	_check(_asked(state) == "上楼靠近老鼠，选「攻击」。六只都要打倒。", "the rats: " + _asked(state))
	state.marks["客栈老鼠"] = 1
	_check(_asked(state) == "下楼找店小二，打听「老鼠」领鸡腿。", "his thanks: " + _asked(state))
	# The square's scene over, the main quest leads among stronger people: a master comes first.
	state.quests["main.prologue/square"] = 1
	_check(_asked(state) == "这一路有强人，先去淳风武馆拜师也不迟。", "the way is dangerous: " + _asked(state))
	state.progression.combat_experience = 500
	_check(_asked(state) == "去淳风武馆拜柳淳风为师。", "not to one who has grown: " + _asked(state))
	state.progression.combat_experience = 0
	state.quests.clear()
	state.marks["店小二谢过"] = 1
	_check(_asked(state) == "去淳风武馆拜柳淳风为师。", "on to the 武馆: " + _asked(state))
	state.family.family_id = &"family.fonxan"
	_check(_asked(state) == "向柳淳风请教：按「请师父安排」。", "the first lessons: " + _asked(state))
	# 请教一页 二 (DECISIONS「师父的安排」): one press takes the sword and both 内功 with it; one of
	# them learned by itself is not that press yet.
	state.skills.set_raw_level(&"sword", 1)
	_check(_asked(state) == "向柳淳风请教：按「请师父安排」。", "基本剑法 by itself is not his arrangement: " + _asked(state))
	state.skills.set_raw_level(&"force", 1)
	state.skills.set_raw_level(&"fonxanforce", 1)
	# TEST-ONLY: as learning it beside him does (DECISIONS「学会就用上」).
	state.skills.map_skill(&"force", &"fonxanforce")
	_check(_asked(state) == "去教练场北边的兵器储藏室拿竹剑，在背包里选中它，按「装备」。", "where a sword is: " + _asked(state))
	state.equipment.wield(EquippedWeaponRef.new(&"t.sword", GameContent.catalog().item(&"es2:d/snow/obj/bamboo_sword").weapon_definition()), false)
	_check(_asked(state) == "去武馆和弟子切磋一场，胜了算。", "a first bout: " + _asked(state))
	state.milestones["spar/snow.npc.trainee"] = 1
	# 请教一页 三: the rest is pressed beside 柳淳风. The bout that was won pays the 实战经验 his next
	# arrangement asks for: level 4 of both 内功, which his first left at 3.
	state.skills.set_raw_level(&"force", 3)
	state.skills.set_raw_level(&"fonxanforce", 3)
	var again: String = "再请柳淳风安排一次：实战经验多了，武功能再上一层。"
	var fresh := CharacterState.new()
	_check(MilestoneRewards.award(fresh, GameContent.catalog().progression(), ProgressionRules.Kind.SPAR, 0, true) != null and fresh.progression.combat_experience >= LearnService.required_combat_experience(3) and LearnService.required_combat_experience(3) > 0, "the bout pays level 4: %d of %d" % [fresh.progression.combat_experience, LearnService.required_combat_experience(3)])
	_check(_asked(state) == again and CultivationService.exercise_cap(state) < 50, "50 wants another arrangement first (the bottleneck now: %d): %s" % [CultivationService.exercise_cap(state), _asked(state)])
	state.recovery.inner_force.maximum = CultivationService.exercise_cap(state)
	_check(_asked(state) == again, "sat as far as that goes, the same: " + _asked(state))
	state.skills.set_raw_level(&"force", 4)
	state.skills.set_raw_level(&"fonxanforce", 4)
	state.skills.unmap_skill(&"force")
	_check(_asked(state) == ENABLE_STEP, "the player took the inner art off: no unusable meditation instruction")
	state.skills.map_skill(&"force", &"fonxanforce")
	_check(_asked(state) == LOCK_STEP and CultivationService.exercise_cap(state) >= 50, "with both at 4 the lock's own plate goes to 50 (%d): %s" % [CultivationService.exercise_cap(state), _asked(state)])
	state.recovery.inner_force.maximum = 50
	state.skills.unmap_skill(&"force")
	_check(_asked(state) == ENABLE_STEP, "50 alone does not unlock the sword")
	state.skills.map_skill(&"force", &"fonxanforce")
	_check(_asked(state) == "封山剑法的锁开了：再请柳淳风安排一次。教练场的木人和李教头都等着你。", "the 封山剑法: " + _asked(state))
	# What it asks for holds: the art's own rules let this player learn it.
	var policies := SkillLearnPolicyRegistry.new()
	policies.register_known_legacy_policies()
	var judged: SkillLearnPolicyResult = policies.policy_for(&"fonxansword").evaluate(state)
	_check(judged.status == SkillLearnPolicyResult.Status.ALLOWED, "封山剑法 can be learned once it is asked for: %d" % judged.reason)
	state.skills.set_raw_level(&"fonxansword", 1)
	_check(_asked(state) == "出镇南行，过卧龙岗，去绮云镇看看。", "the bounty taken before: on to 绮云镇: " + _asked(state))
	state.marks.erase("a2_bounty_taken")
	_check(_asked(state).begins_with("去雪亭驿找杜宽"), "without it, 杜宽 first: " + _asked(state))
	state.marks["雪亭驿的信"] = 1
	_check(_asked(state) == "出镇南行，过卧龙岗，去绮云镇看看。", "his letter does as well")
	state.journal["snow.newcomer/cloud"] = 20
	_check(_asked(state) == "" and JournalLog.finished(state, chain), "seen through")


## 请教一页 一 (DECISIONS「跟师父学不看手里拿什么」): 封山剑法 is learned with empty hands now, so
## the 竹剑 is asked for by the hand and not by the art (the bout needs it); the bout over, an empty
## hand brings the step back no more.
func _test_sword_by_the_hand() -> void:
	var state := CharacterState.new()
	state.journal["snow.newcomer/woke"] = 1
	state.journal["snow.newcomer/errand"] = 3
	state.marks["客栈老鼠"] = 1
	state.marks["店小二谢过"] = 1
	state.family.family_id = &"family.fonxan"
	for skill_id: StringName in [&"sword", &"force", &"fonxanforce"]:
		state.skills.set_raw_level(skill_id, 1)
	state.skills.set_raw_level(&"fonxansword", 1) # TEST-ONLY: the art before the sword
	_check(_asked(state) == "去教练场北边的兵器储藏室拿竹剑，在背包里选中它，按「装备」。", "封山剑法 known, the hand empty: the sword is still asked for: " + _asked(state))
	state.equipment.wield(EquippedWeaponRef.new(&"t.sword", GameContent.catalog().item(&"es2:d/snow/obj/bamboo_sword").weapon_definition()), false)
	_check(_asked(state) == "去武馆和弟子切磋一场，胜了算。", "in the hand: on to the bout: " + _asked(state))
	state.milestones["spar/snow.npc.trainee"] = 1
	state.equipment.unwield(&"t.sword")
	_check(state.equipment.primary_weapon() == null and _asked(state).begins_with("再请柳淳风安排一次"), "the bout over, the hand empty again: not asked twice: " + _asked(state))


## The step that sends the player to the lock calls its plate what the plate itself says, in every
## language, and 封山剑法 what the tile is called.
func _test_plate_by_name() -> void:
	var language := LocalizationService.new()
	for shown: LanguageDefinition in language.catalog().languages():
		_check(language.apply(shown.code), "%s applies" % shown.code)
		var step: String = TranslationServer.translate(LOCK_STEP)
		var plate: String = CultivationLines.plate(TrainingRun.Kind.EXERCISE, 50)
		_check(shown.code == "zh_CN" or step != LOCK_STEP, "%s: the step is translated" % shown.code)
		_check(step.contains(plate) and plate.contains("50"), "%s: the plate by its own words: 「%s」 in %s" % [shown.code, plate, step])
		var enable: String = TranslationServer.translate("激发为{use}").format({"use": TranslationServer.translate(SkillUseIds.KINDS[&"force"])})
		_check(KoreanText.without_joiners(TranslationServer.translate(ENABLE_STEP)).contains(KoreanText.without_joiners(enable)), "%s: the actual enable button %s" % [shown.code, enable])
	language.release()


## A member of another school is not sent to 封山's lessons.
func _test_other_school() -> void:
	var state := CharacterState.new()
	state.journal["snow.newcomer/woke"] = 1
	state.family.family_id = &"family.maoshan"
	_check(_asked(state).begins_with("去雪亭驿找杜宽"), "another school's: " + _asked(state))


## The report the pack began with: one step out of the south gate gives the region's 历练, and the
## guide went silent for good.
func _test_out_of_the_south_gate(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	if not state.seen_npcs.has("snow.npc.waiter"):
		PlayerEssenceMagic.meet(state, _npc_of(session, &"snow.npc.waiter"), false) # TEST-ONLY when the frames did not.
	await _put(tree, session, &"cloud.dragonhill.nroad", &"cloud.dragonhill.nroad.snow_entry")
	_check(state.milestones.has("region/cloud"), "past the gate: 绮云镇's region is entered: %s" % [state.milestones.keys()])
	_check(ui.player_advice.visible and ui.player_advice.text == "建议：跟店小二打听「楼上」。", "the guide stays: " + ui.player_advice.text)
	await _put(tree, session, &"snow.inn.main_floor", &"snow.inn.main_floor.inn.waiter.1")
	_check(ui.player_advice.visible and not JournalLog.finished(state, _chain(&"snow.newcomer")), "and back in the inn")


## The square's scene over: the 目标 leads to 黄石隘口, meant for 1000 experience.
func _test_danger(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_check(not ui.player_danger.visible, "nothing in red while the 目标 is in 雪亭镇")
	for step: String in ["main.prologue/waiter", "main.prologue/square"]:
		state.quests[step] = 1 # TEST-ONLY: the two steps walked.
	ui.refresh_exploration()
	_check(ui.player_objective.text.contains("黄石隘口") and ui.player_danger.visible and ui.player_danger.text == "适合经验 1000 上下", "said in red: %s / %s" % [ui.player_objective.text, ui.player_danger.text])
	_check(ui.player_danger.get_theme_color(&"font_color") == HudArt.RED and ui.player_danger.get_index() == ui.player_objective.get_index() + 1, "right under the 目标")
	_check(ui.player_advice.text == "建议：这一路有强人，先去淳风武馆拜师也不迟。", "the 建议 says what to do first: " + ui.player_advice.text)
	state.progression.combat_experience = 500 # TEST-ONLY
	ui.refresh_exploration()
	_check(not ui.player_danger.visible, "half of it is enough to try")
	state.progression.combat_experience = 0
	await tree.process_frame


## The guide stands under 进行中 with what to do next, and 指路 beside it sends the marker there first.
func _test_quest_page(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	ui.open_menu()
	ui.menu.show_tab(GameMenu.Tab.JOURNAL)
	await tree.process_frame
	var page: QuestPage = ui.quest_page
	page.choose("chain:snow.newcomer")
	await tree.process_frame
	_check(page.section_tab(QuestPage.ACTIVE) != null and page.row("chain:snow.newcomer") != null and page.row("quest:main.prologue") != null, "the guide stands with what is under way")
	var next: Label = page.detail.find_child("Objective", true, false) as Label
	_check(next != null and next.text == "这一路有强人，先去淳风武馆拜师也不迟。", "its next step: %s" % ["" if next == null else next.text])
	var way: Button = page.detail.find_child("PointTheWay", true, false) as Button
	_check(way != null and way.is_visible_in_tree() and way.get("caption") == "指路" and page.detail.find_child("SeeOnMap", true, false) != null, "指路 beside 在地图上看")
	if way == null:
		return
	way.pressed.emit()
	var goal: MapAtlas.Goal = MapAtlas.goal(GameContent.catalog(), state)
	_check(goal.waypoint and goal.map_id == &"snow.school_compound" and goal.zone_id == &"snow.schoolhall" and way.get("caption") == "取消指路", "the marker leads to the 武馆 first")
	_check(ui.log_lines().has("已指路：淳风武馆大厅"), "told: %s" % [ui.log_lines().slice(-2)])
	await _test_arrow_of_the_way(tree, session)
	page.choose("quest:main.prologue")
	var danger: Label = page.detail.find_child("Danger", true, false) as Label
	_check(danger != null and danger.text == "适合经验 1000 上下", "the 任务 page says it as well")
	_check(page.detail.find_child("PointTheWay", true, false) != null, "the quest can have the marker back")
	page.choose("chain:snow.newcomer")
	way = page.detail.find_child("PointTheWay", true, false) as Button
	way.pressed.emit()
	_check(state.waypoint_map.is_empty() and way.get("caption") == "指路", "taken back")
	page.choose("quest:main.prologue")
	_check(page.detail.find_child("PointTheWay", true, false) == null and page.detail.find_child("SeeOnMap", true, false) != null, "the marker leads to the main quest by itself: nothing to press")
	ui.dismiss_current_panel()
	await tree.process_frame
	# With the 目标提示 setting off the guide is still under way: it only says nothing of what is next.
	ObjectiveHints.shown = false
	ui.open_menu()
	ui.menu.show_tab(GameMenu.Tab.JOURNAL)
	await tree.process_frame
	page.choose("chain:snow.newcomer")
	var item: QuestPage.Item = page._item("chain:snow.newcomer")
	_check(not item.over and item.next.is_empty() and page.detail.find_child("Objective", true, false) == null, "目标提示 off: under 进行中 without a 下一步")
	ObjectiveHints.shown = true
	ui.dismiss_current_panel()
	await tree.process_frame


## A 指路 to where something was to be done goes with it, done there or not; one of the player's own stays
## until they stand there.
func _test_errand_done(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	await _put(tree, session, &"cloud.dragonhill.nroad", &"cloud.dragonhill.nroad.snow_entry")
	# TEST-ONLY: nothing under way but the main quest, on its first step.
	state.quests.clear()
	state.journal.clear()
	state.quests["main.prologue#started"] = 1
	MapAtlas.point_to(state, &"snow.inn", &"snow.inn.main_floor")
	session.record_journal()
	_check(state.waypoint_zone == &"snow.inn.main_floor", "asked for: it stands")
	state.quests["main.prologue/waiter"] = 1
	session.record_journal()
	_check(state.waypoint_map.is_empty() and ui.log_lines().has("那件事做完了，指路收起。"), "the step done: its 指路 is put away: %s" % [ui.log_lines().slice(-2)])
	MapAtlas.point_to(state, &"snow.outdoor", &"snow.square")
	session.record_journal()
	MapAtlas.point_to(state, &"snow.outdoor", &"snow.sroad2")
	session.record_journal()
	session.record_journal()
	_check(state.waypoint_zone == &"snow.sroad2", "a place nothing asks for, chosen after one something does: the player's own wish stands")
	MapAtlas.point_to(state, &"")


## The 指路 just set shows its arrow over the inn's door, though the player has walked no road there yet (it
## said 「已指路」 and showed none).
func _test_arrow_of_the_way(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var been: Dictionary[String, int] = state.visited_maps.duplicate()
	state.visited_maps.clear()
	state.visited_maps[String(session.active_map_id())] = 1 # TEST-ONLY: nowhere but in the inn.
	var view := (session.active_map() as Node).get_node("MapView") as WorldVoxelView
	for _frame: int in 600:
		if view._built:
			break
		await tree.process_frame
	view._quest_key = ""
	view._sync_quest_marker()
	var arrow: Node3D = view.quest_marker
	var out: PortalDefinition = null if arrow == null else GameContent.catalog().portal(arrow.get_meta("way", &""))
	_check(out != null and out.source_zone_id == &"snow.inn.main_floor" and out.destination_map_id == &"snow.outdoor", "the arrow stands over the way out to the square: %s" % ["none" if arrow == null else arrow.get_meta("way", &"")])
	var label := null if arrow == null else arrow.get_node_or_null("Label") as Label3D
	_check(label != null and label.text == "指路", "written 指路")
	state.visited_maps.assign(been)


## 打坐: greyed with what it waits for, until it can grow something.
func _test_sitting(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	ui.open_martial_arts()
	await tree.process_frame
	var page: MartialArtsPage = ui.martial_arts_page()
	var sitting: MartialPlate = TestArts.sitting(page)
	_check(TestArts.dark(sitting) and sitting.note.text == "先向师父学一门内功心法，激发了才能打坐。", "no 内功 at all: " + TestArts.words(sitting))
	state.skills.set_raw_level(&"fonxanforce", 1)
	page.refresh()
	_check(TestArts.dark(sitting) and sitting.note.text == "先学会基本内功，打坐才长得了内力。", "no 基本内功, without which enable.c takes none: " + TestArts.words(sitting))
	state.skills.set_raw_level(&"force", 1)
	page.refresh()
	_check(TestArts.dark(sitting) and sitting.note.text == "先把封山派内功激发为内功，才能打坐。", "known, not enabled: " + TestArts.words(sitting))
	state.skills.map_skill(&"force", &"fonxanforce")
	page.refresh()
	_check(TestArts.lit(sitting) and sitting.plate.text == "打坐到 10" and sitting.note.text.begins_with("到 10 是瓶颈，再往上先提高基本内功"), "now it can: " + TestArts.words(sitting))
	for skill_id: StringName in [&"force", &"fonxanforce"]:
		state.skills.remove_skill(skill_id)
	state.skills.unmap_skill(&"force")
	ui.dismiss_current_panel()
	await tree.process_frame


## 绮云镇's streets: reached with no master the guide goes on, to the end of 第二章; with one it is seen through.
func _test_streets(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	await _put(tree, session, &"cloud.nroad1", &"cloud.nroad1.weapony_return")
	_check(state.journal.has("snow.newcomer/arrived") and not JournalLog.finished(state, _chain(&"snow.newcomer")), "the town is reached, the guide not over")
	_check(ui.log_lines().has("【见闻】你第一次来到绮云镇。") and ui.player_advice.visible, "told; the 建议 stays: " + ui.player_advice.text)
	# One who goes on with no master is not told to find one to the story's end.
	state.quests["main.chapter2/pan"] = 1 # TEST-ONLY
	session.record_journal()
	_check(not JournalLog.finished(state, _chain(&"snow.newcomer")), "in 第二章 it is still worth saying")
	state.quests["main.chapter2#done"] = 1
	session.record_journal()
	ui.refresh_exploration()
	_check(JournalLog.finished(state, _chain(&"snow.newcomer")) and not ui.player_advice.visible, "第二章 over with no master: the first days are long past")
	for key: String in ["main.chapter2/pan", "main.chapter2#done"]:
		state.quests.erase(key)
	state.journal.erase("snow.newcomer/cloud")
	ui.refresh_exploration()
	_check(ui.player_advice.visible, "asked for again without it")
	state.family.family_id = &"family.fonxan" # TEST-ONLY: a master found since.
	session.record_journal()
	ui.refresh_exploration()
	_check(JournalLog.finished(state, _chain(&"snow.newcomer")) and not ui.player_advice.visible, "a master and the town: over")
	_check(ui.log_lines().has("【见闻】雪亭镇的头几天到此为止，往后的路自己走。"), "said")


func _asked(state: CharacterState) -> String:
	return JournalLog.objective(state, GameContent.catalog().journal_chains())


## The player on spawn point `point_id` of that zone.
func _put(tree: SceneTree, session: WorldSessionController, zone_id: StringName, point_id: StringName) -> void:
	MapPlaces.enter(session, zone_id, point_id)
	for frame: int in 3:
		await tree.physics_frame
	await tree.process_frame
	_check(session.player_runtime().world_location().zone_id == zone_id, "on %s: %s" % [zone_id, session.player_runtime().world_location().zone_id])
	session.record_journal()
	session.record_journal()
	session.shared_ui().refresh_exploration()


func _chain(chain_id: StringName) -> JournalChainDefinition:
	for chain: JournalChainDefinition in GameContent.catalog().journal_chains():
		if chain.chain_id == chain_id:
			return chain
	return null


func _npc_of(session: WorldSessionController, definition_id: StringName) -> NpcRuntimeState:
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.definition().definition_id == definition_id:
				return npc
	return null


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("新手", CharacterState.GENDER_MALE)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	return session


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
