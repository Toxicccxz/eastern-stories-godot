extends RefCounted

## DECISIONS「主线换个先后也走得通」 (全项目审查 2026-12): chapters played in an order the 任务 page does not
## say, each of which used to stop the main story for good:
## - 第五章: 陈显祖 asked of the 兵部 first and the drum beaten after, so the 堂审 comes before 程不平 ever asks
##   for a witness — with him (作证), and after he was let go (走吧). The 堂审 does the step by itself.
## - 第四章: the 宝衣 out of its 冰匣 before the chapter began. Neither 瑷伦 nor the 西厢's 安妮儿 takes it until
##   瑷伦 has said where it lay (the 场院's 安妮儿 too: faction_dongfang_b_test); then she does, and the
##   chapter ends.
##   One saved with the 宝衣 given before that rule goes on by itself.
## - 第六章: 裴照 and 吕隼 beaten before the riders are lent. They fall and live, come to, and once 郭承 is
##   fetched from the 校场 the raid's scene plays and both have to be beaten again, whatever was written of
##   them; at the 工地 without 郭承 the objective still says to fetch him. 吕隼 killed in an older save is
##   back when the player comes there, until the fight there has begun.
##   吕隼 still out cold when 郭承 is brought (全项目复查 2026-12; DECISIONS「昏着的人不开演出」): no scene
##   plays to a man lying there and nothing is written of one; it begins when he comes to (by himself, or
##   by 心识 once a caster who dropped is up again, in a wait let go by), and the call that takes a cut scene up again starts
##   anew with it. One knocked down in front of the player (铁盾会's 冯禄) begins nothing on coming to.
## - 第六／七章: 番坊's night with the 浪人 before 关北. 卢卡's step is done by what the player already knows,
##   the seventh chapter opens at the reading (nobody is left in the 铁盾会 to be asked), and ends there.
const MapPlaces := preload("res://tests/support/map_places.gd")
const Grown := preload("res://tests/support/grown_character.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Chapter6 := preload("res://tests/runtime/story_chapter6_test.gd")
const PAPERS: StringName = &"native:niling/war_ministry_papers"
const CHEST: StringName = &"es2:d/choyin/obj/chest"
const ROBE: StringName = &"native:latemoon/cold_robe"
const TABLET: StringName = &"native:fanfang/bronze_tablet"
const GUO: StringName = &"native.npc.guo_cheng"
const LU_SUN: StringName = &"native.npc.lu_sun"
const PEI: StringName = &"native.npc.pei_zhao"
const GATE: StringName = &"guanbei.fence_gate"
const MIDMORNING: float = 36000.0
## 吕隼's own call that takes his scene up again where it was cut short (guanbei/npcs.json: `after` 7,
## `mark` 工地动过手, `not_mark` 工地打起来了).
const CUT_SHORT: int = 5
## How 吕隼 comes to in _test_overseer_out_cold(): he lies a good while and 心识 brings him round; he
## has a few seconds left as the player comes in; the player lets the time go by at once (a wait).
enum Cold { LIES, STIRS, WAITED_OUT }

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	for way: String in ["作证", "走吧"]:
		var trial: WorldSessionController = await _session(tree, "先审后问", CharacterState.GENDER_FEMALE)
		await _test_trial_first(tree, trial, way)
		trial.free()
		await tree.process_frame
	var robe: WorldSessionController = await _session(tree, "先拿宝衣", CharacterState.GENDER_FEMALE)
	_test_robe_given_before()
	await _test_robe_first(tree, robe)
	robe.free()
	await tree.process_frame
	var overseer: WorldSessionController = await _session(tree, "先打监工", CharacterState.GENDER_MALE)
	await _test_overseer_first(tree, overseer)
	overseer.free()
	await tree.process_frame
	var cold: WorldSessionController = await _session(tree, "监工昏着", CharacterState.GENDER_MALE)
	await _test_overseer_out_cold(tree, cold, Cold.LIES)
	cold.free()
	await tree.process_frame
	var stirring: WorldSessionController = await _session(tree, "监工快醒", CharacterState.GENDER_MALE)
	await _test_overseer_out_cold(tree, stirring, Cold.STIRS)
	stirring.free()
	await tree.process_frame
	var waited: WorldSessionController = await _session(tree, "监工等醒", CharacterState.GENDER_MALE)
	await _test_overseer_out_cold(tree, waited, Cold.WAITED_OUT)
	waited.free()
	await tree.process_frame
	var clerk: WorldSessionController = await _session(tree, "打倒冯禄", CharacterState.GENDER_MALE)
	await _test_clerk_knocked_down(tree, clerk)
	clerk.free()
	await tree.process_frame
	var ronin: WorldSessionController = await _session(tree, "先到番坊", CharacterState.GENDER_MALE)
	await _test_ronin_first(tree, ronin)
	ronin.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures}


## 第五章 with the witness settled before the drum: the 堂审 plays the moment the player walks in.
func _test_trial_first(tree: SceneTree, session: WorldSessionController, way: String) -> void:
	var state: CharacterState = session.player_runtime().state
	StoryFixtures.chapter4_kept(session)
	session.record_journal()
	var hotel: WorldMapController = MapPlaces.enter(session, &"choyin.hotel1", &"choyin.hotel1.s_street2_entry")
	await _settle(tree)
	hotel.give_new_item_to_player(PAPERS) # TEST-ONLY: the 逆灵宫 账房's 文书 and the tree hollow's 桃木箱
	hotel.give_new_item_to_player(CHEST)
	var chen: NpcRuntimeState = await _beside(tree, session, hotel, &"choyin.npc.sergeant")
	_ask(session, hotel, chen, "兵部")
	hotel.select_npc(chen.character_id)
	_check(hotel.give_to_selected(_carried(session, CHEST)).done(), "%s: the 桃木箱 returned" % way)
	_ask(session, hotel, chen, "抄本")
	_ask(session, hotel, chen, way)
	_check(state.marks.has("陈显祖跟你走了" if way == "作证" else "放走了陈显祖"), "%s: settled before the drum" % way)
	var town: WorldMapController = MapPlaces.enter(session, &"choyin.court1", &"choyin.court1.yamen_return")
	await _settle(tree)
	_check(town.place_player(&"choyin.court1", MapPlaces.service_spot(town, &"choyin.court1.drum")), "TEST-ONLY: by the drum")
	await _settle(tree)
	(town.service(&"choyin.court1.drum") as ActService).interact()
	await _settle(tree)
	if session.shared_ui().is_asking():
		session.shared_ui().confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	session.record_journal()
	_check(_step(session, &"main.chapter5") == &"hear", "%s: the drum beaten, 程不平 next" % way)
	var yamen: WorldMapController = MapPlaces.enter(session, &"choyin.yamen_yard", &"choyin.yamen_yard.gate_arrival")
	await _settle(tree)
	session.advance_npc_heartbeat(0.2)
	if way == "作证":
		_check(session.bring_npc_onto(chen, hotel, yamen, &"choyin.yamen_yard"), "TEST-ONLY: 陈显祖 brought along")
		await _settle(tree)
	_check(await MapPlaces.drive_to_zone(tree, yamen, &"choyin.yamen"), "%s: into the 大堂" % way)
	for second: int in 24:
		await _beat(tree, session)
		if state.marks.has("程不平写了信"):
			break
	session.record_journal()
	_check(state.marks.get("堂审过", 0) == 1 and not state.marks.has("程不平要人证") and state.marks.has("程不平写了信"), "%s: tried at once, the letter written, no witness ever asked for" % way)
	_check(state.quests.has("main.chapter5/hear/tried") and _step(session, &"main.chapter5") == &"guard", "%s: the 堂审 does the step; the 侍卫 next (%s)" % [way, _step(session, &"main.chapter5")])
	town = MapPlaces.enter(session, &"choyin.court1", &"choyin.court1.yamen_return")
	await _settle(tree)
	_ask(session, town, await _beside(tree, session, town, &"choyin.npc.magistra"), "兵部的令")
	_check(StoryQuestLog.is_done(state, GameContent.catalog().story_quest(&"main.chapter5")) and state.quests.has("main.chapter6#started"), "%s: the chapter done, 关北 open (%s)" % [way, _step(session, &"main.chapter5")])


## 第四章 with the 宝衣 in hand before anyone spoke of it.
func _test_robe_first(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var manor: WorldMapController = MapPlaces.enter(session, &"latemoon.latemoon1", &"latemoon.latemoon1.dance_arrival")
	await _settle(tree)
	_check(manor.place_player(&"latemoon.latebook", MapPlaces.zone_spot(manor, &"latemoon.latebook")), "TEST-ONLY: in the 书房")
	await _settle(tree)
	manor.select_landmark(&"latemoon.latebook.landmark.picture")
	manor.inspect_selected()
	session.shared_ui().dismiss_current_panel()
	MapPlaces.enter(session, &"latemoon.miroom2", &"latemoon.miroom2.flower_arrival")
	await _settle(tree)
	var secret: WorldMapController = MapPlaces.enter(session, &"latemoon.miroom", &"latemoon.miroom.dance_arrival")
	await _settle(tree)
	var dance: DanceService = secret.service(&"latemoon.miroom.dance") as DanceService
	_check(dance != null and secret.place_player(&"latemoon.miroom", Vector2(330, 740)), "TEST-ONLY: on the 八卦图")
	await _settle(tree)
	if dance != null and not dance.known_steps().is_empty():
		dance.dance(dance.known_steps()[0])
	await _settle(tree)
	var on_floor: StringName = secret.floor_item_of(ROBE, &"latemoon.miroom")
	_check(not on_floor.is_empty() and secret.select_floor_item(on_floor) and secret.take_selected_floor_item() == FloorItemPickup.Outcome.TAKEN, "有凤来仪: the 冰匣 open and the 宝衣 taken, no story begun")
	_check(state.marks.get("冰匣开了", 0) == 1 and not state.quests.has("main.chapter4#started"), "the chapter not begun")
	manor = MapPlaces.enter(session, &"latemoon.latemoon1", &"latemoon.latemoon1.dance_arrival")
	await _settle(tree)
	await _refused(tree, session, manor, &"latemoon.npc.room.elon", "该问的你还没问")
	await _refused(tree, session, manor, &"latemoon.npc.room.annihi", "守衣人还没松口")
	StoryFixtures.chapter3_rescued(session)
	session.record_journal()
	_check(_step(session, &"main.chapter4") == &"lead", "the chapter begins (%s)" % _step(session, &"main.chapter4"))
	var pavilion: WorldMapController = MapPlaces.enter(session, &"waterfog.entrance", &"waterfog.entrance.yard_arrival")
	await _settle(tree)
	_ask(session, pavilion, await _beside(tree, session, pavilion, &"common.npc.fighter.executioner"), "宝衣")
	manor = MapPlaces.enter(session, &"latemoon.latemoon1", &"latemoon.latemoon1.dance_arrival")
	await _settle(tree)
	session.record_journal()
	_ask(session, manor, await _beside(tree, session, manor, &"latemoon.npc.room.annihi"), "宝衣")
	var elon: NpcRuntimeState = await _beside(tree, session, manor, &"latemoon.npc.room.elon")
	_ask(session, manor, elon, "宝衣")
	_check(_step(session, &"main.chapter4") == &"lashes", "her three lashes next (%s)" % _step(session, &"main.chapter4"))
	_full(session.player_runtime())
	var trials: Array[NpcTrial] = manor.npc_life.story_trials_offered(elon)
	_check(not trials.is_empty() and manor.npc_life.take_story_trial(elon, trials[0]), "the lashes stood")
	await _told(tree, session, manor, elon)
	session.record_journal()
	await _refused(tree, session, manor, &"latemoon.npc.room.elon", "你还没答")
	_ask(session, manor, elon, "为了斩鬼")
	_check(state.marks.get("瑷伦说了冰匣", 0) == 1 and _step(session, &"main.chapter4") == &"choice", "her question answered; the 冰匣, open since, counts: the choice next (%s)" % _step(session, &"main.chapter4"))
	await _beside(tree, session, manor, &"latemoon.npc.room.elon")
	manor.select_npc(elon.character_id)
	var given: ItemHandlingResult = manor.give_to_selected(_carried(session, ROBE))
	session.record_journal()
	_check(given.done() and state.marks.get("瑷伦守到决战", 0) == 1 and _carried(session, ROBE).is_empty(), "now she takes it: %s" % [given.lines])
	_check(StoryQuestLog.is_done(state, GameContent.catalog().story_quest(&"main.chapter4")) and state.quests.has("main.chapter5#started"), "the chapter done, 人证 open")


## A save from before 瑷伦 and 安妮儿 refused it: the 宝衣 given to either with her three lashes never spoken
## of. The steps she would have done are done, each with its own words, and the chapter ends; a save that has
## the steps under their old names keeps what it was told.
func _test_robe_given_before() -> void:
	var quests: Array[StoryQuestDefinition] = GameContent.catalog().story_quests()
	var chapter: StoryQuestDefinition = GameContent.catalog().story_quest(&"main.chapter4")
	for given: String in ["瑷伦守到决战", "宝衣给了安妮儿"]:
		var state := CharacterState.new()
		for key: String in ["main.chapter3#started", "main.chapter3#done", "main.chapter4#started", "main.chapter4/lead/pan", "main.chapter4/manor", "main.chapter4/annie"]:
			state.quests[key] = state.quests.size() + 1
		for mark: String in ["潘军禅说了宝衣", "安妮儿说了等", "冰匣开了", given]:
			state.marks[mark] = 1
		_check(StoryQuestLog.current_step(state, chapter).step_id == &"keeper", "%s: such a save waits for 瑷伦" % given)
		StoryQuestLog.record(state, {}, {}, &"", quests)
		_check(state.quests.has("main.chapter4/keeper/settled") and state.quests.has("main.chapter4/lashes/spared") and state.quests.has("main.chapter4/question/unasked"), "%s: what she never came to say is passed over" % given)
		_check(StoryQuestLog.is_done(state, chapter) and state.quests.has("main.chapter5#started") and state.marks.get("宝衣一章", 0) == 1, "%s: the chapter done, 人证 open" % given)
		var told: Array[String] = _entries(state, &"main.chapter4")
		_check(told.has("没等瑷伦开口，宝衣已经有了去处。") and not told.any(func(entry: String) -> bool: return entry.contains("接她三鞭") or entry.contains("你接下了瑷伦的三鞭")), "%s: the journal tells no lashes: %s" % [given, told])
	var older := CharacterState.new()
	for key: String in ["main.chapter4#started", "main.chapter4/lead/pan", "main.chapter4/manor", "main.chapter4/annie", "main.chapter4/keeper", "main.chapter4/lashes"]:
		older.quests[key] = older.quests.size() + 1
	_check(StoryQuestLog.current_step(older, chapter).step_id == &"question", "a save with the steps' old names stands where it stood")
	var kept: Array[String] = _entries(older, &"main.chapter4")
	_check(kept.size() == 5 and kept[3].contains("接她三鞭") and kept[4].begins_with("你接下了瑷伦的三鞭"), "and its journal says what it said: %s" % [kept])


func _entries(state: CharacterState, quest_id: StringName) -> Array[String]:
	for view: StoryQuestLog.Shown in StoryQuestLog.shown(state, GameContent.catalog().story_quests()):
		if view.quest.quest_id == quest_id:
			var entries: Array[String] = []
			entries.assign(view.entries)
			return entries
	return []


## 第六章 with 裴照 and 吕隼 beaten by the player alone before 程朔 lends anyone.
func _test_overseer_first(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var walk: Chapter6 = Chapter6.new()
	StoryFixtures.chapter6_planned(session, true)
	state.marks.erase("借了兵") # TEST-ONLY: back before the choice
	state.quests.erase("main.chapter6/plan/raid")
	session.record_journal()
	_check(_step(session, &"main.chapter6") == &"plan", "the choice still open (%s)" % _step(session, &"main.chapter6"))
	session.day_clock().set_day_seconds(MIDMORNING)
	var site: WorldMapController = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival")
	await _settle(tree)
	site = await _test_dead_and_back(tree, session, site)
	# 裴照 (who may be killed) let go, 吕隼 (who may not) knocked down: each looked at while he lies there, so
	# the journal writes him down.
	var overseer: NpcRuntimeState = null
	var after_knockout: int = BattlePace.after_knockout
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK # the choice is offered, as in play
	for who: StringName in [PEI, LU_SUN]:
		var beaten: NpcRuntimeState = await _beside(tree, session, site, who)
		_grow(session)
		site.select_npc(beaten.character_id)
		_check(site.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks %s" % who)
		beaten.character_state.vitality.current = -1 # TEST-ONLY: knocked down
		session.combat_encounter_coordinator().advance_scheduler(0.0)
		if session.combat_encounter_coordinator().held_victims().has(beaten.character_id):
			_check(session.combat_encounter_coordinator().spare_downed(beaten.character_id), "放过 %s" % who)
		_fight_out(session)
		await _settle(tree)
		_check(beaten.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "%s falls and lives (%s)" % [who, CharacterRuntimeLifeStatus.Value.find_key(beaten.life_status)])
		session.record_journal()
		overseer = beaten
	BattlePace.after_knockout = after_knockout
	_check(state.marks.get("裴照倒了", 0) == 1 and state.marks.get("吕隼倒了", 0) == 1 and not state.marks.has("工地打起来了"), "both written down before the raid: %s" % [state.marks.keys()])
	# How long each lies is drawn from the driver's own random(): the two may come to a while apart.
	var both: Array[NpcRuntimeState] = site.npc_runtimes().filter(func(npc: NpcRuntimeState) -> bool: return npc.definition().definition_id in [PEI, LU_SUN])
	var up: Callable = func(npc: NpcRuntimeState) -> bool: return npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	for second: int in 600:
		if both.all(up):
			break
		session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	_check(both.size() == 2 and both.all(up) and both.has(overseer) and _count_in(session, GATE, LU_SUN) == 1 and _count_in(session, GATE, PEI) == 1, "they come to at their posts")
	# 借兵, then the 工地 without 郭承: the objective says to fetch him.
	session.day_clock().set_day_seconds(MIDMORNING)
	MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	await _settle(tree)
	var hall: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.palace_hall")
	_ask(session, hall, await _beside(tree, session, hall, &"native.npc.cheng_shuo"), "借兵")
	_check(state.marks.get("借了兵", 0) == 1 and _step(session, &"main.chapter6") == &"fetch", "借兵: 郭承 next (%s)" % _step(session, &"main.chapter6"))
	site = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival")
	await _settle(tree)
	for second: int in 8:
		await _beat(tree, session)
	session.record_journal()
	_check(not session.combat_encounter_coordinator().has_active_encounter() and not state.marks.has("工地打起来了"), "nobody comes to the 工地 without 郭承")
	_check(_objective(session).begins_with("去王府前院东边的校场叫上郭承"), "at the 工地 alone the objective sends the player back for him: %s" % _objective(session))
	# With 郭承: the scene, the fight, the 枷锁.
	var court: WorldMapController = MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	_check(await MapPlaces.drive_to_zone(tree, court, &"guanbei.drill"), "to the 校场")
	for second: int in 4:
		await _beat(tree, session)
	session.record_journal()
	_check(state.marks.get("郭承跟上了", 0) == 1 and state.quests.has("main.chapter6/fetch"), "郭承 follows, the step done")
	session.day_clock().set_day_seconds(MIDMORNING)
	for zone_id: StringName in [&"guanbei.market", &"guanbei.camp", &"guanbei.steppe_road", GATE]:
		site = await walk._go_with(tree, session, zone_id)
		if site == null:
			break
	_check(site != null and _count_in(session, GATE, GUO) == 1, "郭承 at the 工地 with the player")
	if site == null:
		return
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for second: int in 20:
		if coordinator.has_active_encounter():
			break
		await _beat(tree, session)
	_check(state.marks.get("工地打起来了", 0) == 1 and coordinator.has_active_encounter() and _count_in(session, GATE, &"native.npc.site_officer_fighting") == 6, "吕隼's 拿下: the fight is on")
	_check(not state.marks.has("吕隼倒了") and not state.marks.has("裴照倒了"), "beaten before does not count: both to be beaten again")
	for who: StringName in [PEI, LU_SUN]:
		for npc: NpcRuntimeState in site.npc_runtimes():
			if npc.definition().definition_id == who:
				_check(npc.has_flag(npc.definition().hooks().moods["fighting"].flag()) and coordinator.active_encounter().participant_for(npc.character_id) != null, "%s fights in it, talked down or not" % who)
	_grow(session)
	_fight_out(session)
	for second: int in 2:
		await _beat(tree, session)
	session.record_journal()
	_check(state.marks.get("吕隼倒了", 0) == 1 and state.marks.get("裴照倒了", 0) == 1 and state.marks.get("工地的武官倒了", 0) == 1, "all of them down")
	_check(site.place_player(&"guanbei.sheds", MapPlaces.service_spot(site, &"guanbei.sheds.shackles")), "TEST-ONLY: by the 枷锁")
	await _settle(tree)
	await _beat(tree, session)
	(site.service(&"guanbei.sheds.shackles") as ActService).interact()
	await _settle(tree)
	session.record_journal()
	_check(state.marks.get("踏平了工地", 0) == 1 and _step(session, &"main.chapter6") == &"luca", "the 枷锁 open, 卢卡 next (%s)" % _step(session, &"main.chapter6"))
	# Killed in the fight, they stay dead: nothing waits for them any more.
	MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	await _settle(tree)
	MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival")
	await _settle(tree)
	_check(_count_in(session, GATE, LU_SUN) == 0, "吕隼 killed in the raid is not brought back")


## 第六章 with 吕隼 knocked out by the player alone a moment before 郭承 is brought: he lies there for
## thirty seconds to a hundred, the walk to the 校场 and back takes forty-five. The raid's scene waits
## for him to come to; before, it began over a man lying there, wrote 工地动过手 and said nothing, and
## the player had to walk out and in again for the fight.
##
## Cold.STIRS: he has only a few seconds left to lie as the player comes in. The call that takes a cut
## scene up again (拿下 once 工地动过手 is written and nobody has drawn yet, seven seconds after the
## arrival) was started at that arrival; left running it came due in the middle of the scene he begins
## on coming to. It starts anew with the scene, which is told to its end, 拿下 said once.
## Cold.WAITED_OUT: the player lets a while go by where they stand; he comes to in the time caught up at
## once, nobody told, and the scene begins with the next beat.
func _test_overseer_out_cold(tree: SceneTree, session: WorldSessionController, way: Cold) -> void:
	var soon: bool = way == Cold.STIRS
	var state: CharacterState = session.player_runtime().state
	var walk: Chapter6 = Chapter6.new()
	StoryFixtures.chapter6_planned(session, true)
	session.record_journal()
	session.day_clock().set_day_seconds(MIDMORNING)
	var site: WorldMapController = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival")
	await _settle(tree)
	var after_knockout: int = BattlePace.after_knockout
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK # the choice is offered, as in play
	var overseer: NpcRuntimeState = await _beside(tree, session, site, LU_SUN)
	_grow(session)
	site.select_npc(overseer.character_id)
	_check(site.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player attacks 吕隼 alone")
	overseer.character_state.vitality.current = -1 # TEST-ONLY: knocked down
	session.combat_encounter_coordinator().advance_scheduler(0.0)
	if session.combat_encounter_coordinator().held_victims().has(overseer.character_id):
		_check(session.combat_encounter_coordinator().spare_downed(overseer.character_id), "放过 吕隼")
	_fight_out(session)
	await _settle(tree)
	BattlePace.after_knockout = after_knockout
	_check(overseer.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and not state.marks.has("工地动过手"), "吕隼 out cold, no scene seen yet")
	# 郭承 fetched and brought while he lies there (no time passes at the 工地 meanwhile: the suites keep
	# the other maps' time still).
	var court: WorldMapController = MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	_check(await MapPlaces.drive_to_zone(tree, court, &"guanbei.drill"), "to the 校场")
	for second: int in 4:
		await _beat(tree, session)
	session.record_journal()
	_check(state.marks.get("郭承跟上了", 0) == 1, "郭承 follows")
	session.day_clock().set_day_seconds(MIDMORNING)
	for zone_id: StringName in [&"guanbei.market", &"guanbei.camp", &"guanbei.steppe_road", GATE]:
		site = await walk._go_with(tree, session, zone_id)
		if site == null:
			break
	_check(site != null and _count_in(session, GATE, GUO) == 1 and overseer.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS, "郭承 at the 工地 with the player, 吕隼 still lying there")
	if site == null:
		return
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var cut_short: float = site.npc_life.npc_ambience().call_left(overseer.character_id, NpcAmbience.own_call(CUT_SHORT))
	_check(cut_short > 3.0, "the call that takes a cut scene up again runs from the arrival: %.1f s off" % cut_short)
	if soon:
		# TEST-ONLY: he comes to two and a half seconds before that call would come due.
		overseer.set_revive_in_ms(int((cut_short - 2.5) * 1000.0))
	elif way == Cold.WAITED_OUT:
		overseer.set_revive_in_ms(maxi(overseer.revive_in_ms, 20000)) # TEST-ONLY
		# As WorldSessionController._catch_up_own_map() lets a wait or a settled rest go by on the player's map.
		site.npc_life.catch_up(150.0, 7)
		_check(overseer.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not site.npc_life.scene_running() and not state.marks.has("工地动过手"), "a while let go by at once: he is on his feet, nothing told in it")
	else:
		# TEST-ONLY: he lies a while longer than the few seconds looked at here.
		overseer.set_revive_in_ms(maxi(overseer.revive_in_ms, 20000))
		for second: int in 9:
			await _beat(tree, session)
		_check(overseer.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and not site.npc_life.scene_running() and not session.scene_held(), "nine seconds beside him: no scene plays to a man out cold")
		_check(not state.marks.has("工地动过手") and not state.marks.has("工地打起来了") and not coordinator.has_active_encounter(), "... and nothing is written of one: %s" % [state.marks.keys().filter(func(mark: String) -> bool: return mark.begins_with("工地"))])
		# 心识 brings him round (PlayerEssenceMagic: revive(), then the caster spent by the spell drops in the
		# same breath): no scene begins over a player who cannot watch it. It does once they are up again.
		var player: WorldPlayerRuntimeState = session.player_runtime()
		site.npc_life.revive(overseer)
		player.set_life_status(CharacterRuntimeLifeStatus.Value.UNCONSCIOUS) # TEST-ONLY: as _fall_if_spent() leaves the caster
		for second: int in 3:
			await _beat(tree, session)
		_check(overseer.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not site.npc_life.scene_running() and not state.marks.has("工地动过手"), "brought round by 心识 as the caster drops: the scene waits for the player too")
		player.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE) # TEST-ONLY: on their feet again
	# He comes to with the player and 郭承 standing there: the scene begins by itself.
	var lain: int = 0
	for second: int in 200:
		if overseer.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE:
			break
		await _beat(tree, session)
		lain += 1
	if not site.npc_life.scene_running():
		await _beat(tree, session) # woken by the spell or in the time let go by: the next beat finds him standing
	_check(overseer.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and state.marks.get("工地动过手", 0) == 1 and site.npc_life.scene_running(), "he comes to: the scene begins where the player stands")
	var told: int = 0
	for second: int in 20:
		if coordinator.has_active_encounter():
			break
		await _beat(tree, session)
		told += 1
	if soon:
		var drawn: Array[String] = session.shared_ui().log_lines().filter(func(line: String) -> bool: return line.contains("六个白衣武官抽了剑围上来"))
		_check(cut_short - lain > 0.0 and cut_short - lain < 5.0, "he came to with that call %.1f s off: it would have come due inside his scene" % (cut_short - lain))
		# The scene's last call comes five seconds after it began, the first of them in the beat he woke in.
		var whole: int = int(overseer.definition().hooks().calls[CUT_SHORT - 1].after) - 1
		_check(told >= whole and drawn.size() == 1, "the scene is told to its end (%d s of %d) and 拿下 comes once: %s" % [told, whole, drawn])
	_check(state.marks.get("工地打起来了", 0) == 1 and coordinator.has_active_encounter() and _count_in(session, GATE, &"native.npc.site_officer_fighting") == 6, "吕隼's 拿下: the fight is on, without walking out and in again")
	_grow(session)
	_fight_out(session)
	await _settle(tree)


## One knocked down in front of the player waits for no scene (DECISIONS「昏着的人不开演出」): 铁盾会's 冯禄,
## whose confrontation is kept from a second telling by a mark the yard's papers write, not the scene.
## Struck down after it was told and spared, he comes to with the player still standing there and
## begins nothing: only one who lay there as the player came in has a scene waiting.
func _test_clerk_knocked_down(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	StoryFixtures.chapter7_sided(session, true, true)
	if not state.quests.has("main.chapter7/rome"):
		state.quests["main.chapter7/rome"] = state.quests.size() + 1
	for mark: String in ["火前说了真话", "铜牒到手"]:
		state.marks[mark] = 1
	state.marks.erase("学过印色")
	session.record_journal()
	MapPlaces.enter(session, &"fanfang.bazaar_north", &"fanfang.bazaar_north.hall_return")
	await _settle(tree)
	var yard: WorldMapController = await MapPlaces.go_to(tree, session, &"fanfang.shield_yard")
	_check(yard != null, "into 铁盾会's yard")
	if yard == null:
		return
	var told: int = 0
	for second: int in 12:
		await _beat(tree, session)
		if yard.npc_life.scene_running():
			told += 1
	_check(told > 0 and not yard.npc_life.scene_running() and not state.marks.has("争地过了"), "冯禄's confrontation told (%d s), the papers not touched" % told)
	var after_knockout: int = BattlePace.after_knockout
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK # the choice is offered, as in play
	var clerk: NpcRuntimeState = await _beside(tree, session, yard, &"native.npc.feng_lu")
	_grow(session)
	yard.select_npc(clerk.character_id)
	_check(yard.attack_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED, "the player strikes 冯禄")
	clerk.character_state.vitality.current = -1 # TEST-ONLY: knocked down
	session.combat_encounter_coordinator().advance_scheduler(0.0)
	if session.combat_encounter_coordinator().held_victims().has(clerk.character_id):
		_check(session.combat_encounter_coordinator().spare_downed(clerk.character_id), "放过 冯禄")
	_fight_out(session)
	await _settle(tree)
	BattlePace.after_knockout = after_knockout
	_check(clerk.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and clerk.exists_in_map and yard.npc_life.player_shares_zone(clerk), "冯禄 lies in the yard, the player beside him")
	clerk.set_revive_in_ms(3000) # TEST-ONLY: he comes to in a moment
	var began: bool = false
	for second: int in 12:
		await _beat(tree, session)
		began = began or yard.npc_life.scene_running() or session.scene_held()
	_check(clerk.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and not began and not state.marks.has("争地过了"), "he comes to in front of the player: the confrontation is not told again")


## 吕隼 dead in a save from before he could only be knocked down: he is at his post again when the player
## comes back to the 工地, the story still waiting for his word; one it does not wait for (裴照) is not.
func _test_dead_and_back(tree: SceneTree, session: WorldSessionController, site: WorldMapController) -> WorldMapController:
	var dead: Dictionary[StringName, StringName] = {}
	for npc: NpcRuntimeState in site.npc_runtimes():
		if npc.definition().definition_id in [PEI, LU_SUN]:
			npc.set_life_status(CharacterRuntimeLifeStatus.Value.DEAD) # TEST-ONLY: as such a save has him
			npc.set_exists_in_map(false)
			dead[npc.definition().definition_id] = npc.character_id
	_check(dead.size() == 2 and _count_in(session, GATE, LU_SUN) == 0, "both dead")
	WorldStoryPresence.stage(session, site)
	_check(_count_in(session, GATE, LU_SUN) == 0, "nobody gets up in front of the player")
	# One the story sent away for good stays away, waited for or not.
	for npc: NpcRuntimeState in site.npc_runtimes():
		npc.set_flag(NpcDefinition.FLAG_GONE, npc.character_id == dead[LU_SUN]) # TEST-ONLY
	WorldStoryPresence.arrive(session, site)
	_check(_count_in(session, GATE, LU_SUN) == 0, "nobody gone for good is made anew")
	for npc: NpcRuntimeState in site.npc_runtimes():
		npc.set_flag(NpcDefinition.FLAG_GONE, false) # TEST-ONLY
	MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	await _settle(tree)
	var back: WorldMapController = MapPlaces.enter(session, GATE, &"guanbei.fence_gate.steppe_arrival")
	await _settle(tree)
	_check(_count_in(session, GATE, LU_SUN) == 1 and _count_in(session, GATE, PEI) == 0, "吕隼 is back at his post, 裴照 is not")
	for npc: NpcRuntimeState in back.npc_runtimes():
		match npc.definition().definition_id:
			LU_SUN:
				_check(npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and npc.character_id != dead[LU_SUN], "one made anew, as a reset would")
			PEI:
				npc.set_life_status(CharacterRuntimeLifeStatus.Value.ACTIVE) # TEST-ONLY: back for the rest of the test
				npc.set_exists_in_map(true)
				back.npcs.runtime_body_for_character(npc.character_id).refresh_runtime_state()
	return back


## 番坊's night for the 浪人 played before 关北: 安敦 sits in irons on the 码头, 卢卡 has nothing left to tell.
func _test_ronin_first(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	session.day_clock().set_day_seconds(MIDMORNING)
	var valley: WorldMapController = MapPlaces.enter(session, &"village.valley1", &"village.valley1.sea_return")
	await _settle(tree)
	_check(valley != null and await MapPlaces.take_passage(tree, valley, &"village.valley1.south"), "down to the sea from 忘情谷")
	await _settle(tree)
	session.advance_npc_heartbeat(0.2)
	var yard: WorldMapController = MapPlaces.enter(session, &"fanfang.shield_yard", &"fanfang.shield_yard.gate_arrival")
	await _settle(tree)
	_check(await MapPlaces.drive_to_zone(tree, yard, &"fanfang.hall"), "into the 会馆's hall")
	for second: int in 5:
		await _beat(tree, session)
	_ask(session, yard, await _beside(tree, session, yard, &"native.npc.andun"), "铜牒")
	MapPlaces.enter(session, &"fanfang.temple_yard", &"fanfang.temple_yard.slope_arrival")
	await _settle(tree)
	var dojo: WorldMapController = await MapPlaces.go_to(tree, session, &"fanfang.gate_yard")
	_check(dojo != null and await MapPlaces.drive_to_zone(tree, dojo, &"fanfang.dojo"), "into the 道场")
	for second: int in 2:
		await _beat(tree, session)
	var master: NpcRuntimeState = await _beside(tree, session, dojo, &"fanfang.npc.ronin_master")
	_ask(session, dojo, master, "站浪人")
	_full(session.player_runtime())
	var trials: Array[NpcTrial] = dojo.npc_life.story_trials_offered(master)
	_check(not trials.is_empty() and dojo.npc_life.take_story_trial(master, trials[0]), "his one stroke stood")
	await _told(tree, session, dojo, master)
	_check(dojo.place_player(&"fanfang.dojo", MapPlaces.service_spot(dojo, &"fanfang.dojo.rest")), "TEST-ONLY: by the mat")
	await _settle(tree)
	(dojo.service(&"fanfang.dojo.rest") as ActService).interact()
	await _settle(tree)
	if session.shared_ui().is_asking():
		session.shared_ui().confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	MapPlaces.enter(session, &"fanfang.fire_hall", &"fanfang.fire_hall.street_entry")
	await _settle(tree)
	for second: int in 8:
		await _beat(tree, session)
	_check(state.marks.get("铜牒到手", 0) == 1 and state.marks.get("大秦人被清走", 0) == 1, "the night over: the 铜牒 in hand, the 大秦人 taken away")
	StoryFixtures.chapter6_site_done(session, true)
	session.record_journal()
	_check(state.quests.has("main.chapter6/luca/knew") and StoryQuestLog.is_done(state, GameContent.catalog().story_quest(&"main.chapter6")) and state.marks.get("关北一章", 0) == 1, "关北 after it: 卢卡's step done by what the player knows, the chapter done")
	_check(state.quests.has("main.chapter7#started") and _step(session, &"main.chapter7") == &"read" and _objective(session).begins_with("读铜牒"), "番坊's chapter opens at the reading: 安敦 told his tale before, and the hall is empty (at %s: %s)" % [_step(session, &"main.chapter7"), _objective(session)])
	var dock: WorldMapController = MapPlaces.enter(session, &"fanfang.dock", &"fanfang.dock.bazaar_return")
	await _settle(tree)
	for second: int in 3:
		await _beat(tree, session)
	var andun: NpcRuntimeState = await _beside(tree, session, dock, &"native.npc.andun")
	_check(dock.select_npc(andun.character_id) and dock.ask_selected("铜牒").any(func(line: String) -> bool: return line.contains("你去了鬼笠馆")), "in irons on the 码头, 安敦 has nothing more to say of it")
	var tablet: StringName = _carried(session, TABLET)
	_check(not tablet.is_empty() and dock.act_with_item(tablet), "the 铜牒 read")
	await _settle(tree)
	session.record_journal()
	_check(StoryQuestLog.is_done(state, GameContent.catalog().story_quest(&"main.chapter7")) and state.quests.has("main.chapter8#started"), "the seventh chapter done on the 码头 (%s)" % _step(session, &"main.chapter7"))


## `npc_id` offered the 宝衣: refused with words of hers holding `says`, the robe still in the pack.
func _refused(tree: SceneTree, session: WorldSessionController, map: WorldMapController, npc_id: StringName, says: String) -> void:
	var npc: NpcRuntimeState = await _beside(tree, session, map, npc_id)
	map.select_npc(npc.character_id)
	var result: ItemHandlingResult = map.give_to_selected(_carried(session, ROBE))
	var marks: Dictionary[String, int] = session.player_runtime().state.marks
	_check(result != null and not result.done() and not _carried(session, ROBE).is_empty() and result.lines.any(func(line: String) -> bool: return line.contains(says)), "%s takes no 宝衣 yet: %s" % [npc_id, [] if result == null else result.lines])
	_check(not marks.has("瑷伦守到决战") and not marks.has("宝衣给了安妮儿"), "%s: nothing written" % npc_id)


func _step(session: WorldSessionController, quest_id: StringName) -> StringName:
	var step: StoryQuestDefinition.Step = StoryQuestLog.current_step(session.player_runtime().state, GameContent.catalog().story_quest(quest_id))
	return &"" if step == null else step.step_id


func _objective(session: WorldSessionController) -> String:
	return StoryQuestLog.objective(session.player_runtime().state, GameContent.catalog().story_quests())


## TEST-ONLY: the player beside the first `npc_id` on `map`, a heart beat after.
func _beside(tree: SceneTree, session: WorldSessionController, map: WorldMapController, npc_id: StringName) -> NpcRuntimeState:
	var found: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.definition().definition_id == npc_id and npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE):
			found = npc
			break
	var body: Node2D = null if found == null else map.runtime_body_for_character(found.character_id)
	var placed: bool = false
	if body != null:
		for offset: Vector2 in [Vector2(0, 56), Vector2(56, 0), Vector2(-56, 0), Vector2(0, -56), Vector2(0, 80)]:
			if map.place_player(found.world_location().zone_id, body.global_position + offset):
				placed = true
				break
	_check(placed, "TEST-ONLY: beside %s" % npc_id)
	await _settle(tree)
	session.advance_npc_heartbeat(0.5)
	await _settle(tree)
	return found


## The topic must be on their list.
func _ask(session: WorldSessionController, map: WorldMapController, npc: NpcRuntimeState, topic: String) -> void:
	var listed: bool = npc != null and map.select_npc(npc.character_id) and map.ask_topics_selected().has(topic)
	_check(listed, "「%s」 on the list" % topic)
	if listed:
		map.ask_selected(topic)
	session.record_journal()


## A stood test told to its last blow (the lines come a blow at a time).
func _told(tree: SceneTree, session: WorldSessionController, map: WorldMapController, npc: NpcRuntimeState) -> void:
	await _settle(tree)
	for second: int in 12:
		if not map.npc_life.trial_running(npc):
			break
		await _beat(tree, session)
	_check(not map.npc_life.trial_running(npc), "%s: told to the last blow" % npc.character_id)


func _beat(tree: SceneTree, session: WorldSessionController) -> void:
	session.advance_npc_heartbeat(1.0)
	await _settle(tree)


func _session(tree: SceneTree, entry: String, gender: StringName) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry(entry, gender)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	return session


## TEST-ONLY: the fight runs on without the player's hand until it is over.
func _fight_out(session: WorldSessionController) -> void:
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for round: int in 1500:
		if not coordinator.has_active_encounter():
			break
		coordinator.advance_scheduler(1.0)
	session.shared_ui().dismiss_current_panel()


## TEST-ONLY: grown to 关北's arrival, every blow landing, nobody dying of the test.
func _grow(session: WorldSessionController) -> void:
	Grown.grow(session.player_runtime().state, 17432)
	session.player_runtime().state.progression.combat_experience = 10000000
	_full(session.player_runtime())


func _full(player: WorldPlayerRuntimeState) -> void:
	player.state.vitality = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY
	player.state.essence = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY


func _carried(session: WorldSessionController, definition_id: StringName) -> StringName:
	var map: WorldMapController = session.active_map() as WorldMapController
	if map == null:
		return &""
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	for item_id: StringName in map.inventory_state().direct_children(holder):
		var item: ItemInstance = map.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			return item_id
	return &""


func _count_in(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> int:
	var found: int = 0
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.definition().definition_id == definition_id and npc.world_location().zone_id == zone_id and npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE):
				found += 1
	return found


func _settle(tree: SceneTree) -> void:
	for frame: int in 4:
		await tree.physics_frame
	await tree.process_frame


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
