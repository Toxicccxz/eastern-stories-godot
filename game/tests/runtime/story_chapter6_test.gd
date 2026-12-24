extends RefCounted

## 第六章 关北, 关北 A (owner's plan, 2026-10-30; DECISIONS「关北 A」), from the two fifth-chapter
## ledgers (StoryFixtures), two sessions:
## - escorted (kept, rescued): the letter shown to 严廷殷 in his tent (the camp's roll held),
##   赫造基's secret for eight taels (seven kept, no secret), the 印模 in hand, the 后备兵 on the
##   印色, 比印 against the 兵部文书 (学过印色); at the valley's east gate the listed are let
##   through by the soldier's word (军营), the letter answered 说过了; through the gate (到了关北),
##   the boundary stone, the city's notice (看过王府告示), the 王府 objective; 卢卡's tale of the
##   headless ghost and his 会首 in 番坊, his sword for twenty taels; 老秦 in the 酒肆 knows the
##   one who opened his cell (the rescue ledger), 秦婆子 says he is back. B: the 王府大门 shut, knocked
##   open with the letter; the reunion scene as the player walks into the hall (南危水 beside his
##   brother on the 保密 ledger, gone from the 水烟阁); the letter handed to 程朔 (信递到了); 借兵
##   confirmed, 郭承 at the drill yard takes the word and follows, 潜入 refused after.
## - released (taken, chased): the letter opens the gate (过了关门 by 信), then — TEST-ONLY, the
##   mark erased — four taels refused and five taken; the 酒肆 without 老秦, 秦婆子 still waiting. B:
##   no 南危水 in the hall (he stays at the 水烟阁), 程朔's word on the 告发; 潜入 agreed with 郭承 (he
##   follows), 借兵 refused after.
## C (关北 C), two more sessions from StoryFixtures.chapter6_planned:
## - raid: 郭承 takes the word at the drill yard and follows every way out of the 王府 to the market,
##   the 东门, the camp (nothing to wait for at the fire), the steppe and the 工地's gate, where 吕隼's
##   scene draws swords: six 王府 riders come in beside the player, the fight is fought out, the three
##   spawns cleared; the 枷锁 opened frees all eight, the 古冢口's cart gone; 卢卡's 会首 ends the chapter.
## - sneak: by day the 工地 turns the player away and the 枷 stay shut; at the camp's fire 等到天黑
##   (asked first) puts the clock to 夜晚, the other maps owing the time; the night's 工地 has only the
##   two dozing watchers; 郭承's whisper, four 枷 opened, the watch wakes and falls, 走！ (救了一半); by
##   day the four left and the officers back; the cart and its two gone from the 古冢口.
## D (关北 D), in the same two sessions: after the raid the notice's second text, 程朔's 反名 mood and
## his word on the riders, the eight home at the camp, 老秦's word, 郭承's 《马刀谱》 read toward 40, the
## seventh chapter's stub open; after the night the cart passing once on the steppe, 吕隼's 少了四个,
## 程朔's 干净 mood, the four home, the manual all the same.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Finance := preload("res://tests/runtime/snow_finance_test.gd")
const PAPERS: StringName = &"native:niling/war_ministry_papers"
const LETTER: StringName = &"native:choyin/magistrate_letter"
const MOULD: StringName = &"native:canyon/seal_mould"
const GLADIUS: StringName = &"native:guanbei/gladius"
const SOLDIER: StringName = &"native.npc.pass_gate_soldier"
const GUO: StringName = &"native.npc.guo_cheng"
const Grown := preload("res://tests/support/grown_character.gd")
const RIDER: StringName = &"native.npc.huaiyang_rider"
const OFFICER: StringName = &"native.npc.site_officer"
const OFFICER_FIGHTING: StringName = &"native.npc.site_officer_fighting"
const NIGHT_WATCH: StringName = &"native.npc.night_watch"
const NIGHT_WATCH_FIGHTING: StringName = &"native.npc.night_watch_fighting"
const CORVEE: StringName = &"native.npc.site_corvee"
const LU_SUN: StringName = &"native.npc.lu_sun"
const PEI_ZHAO: StringName = &"native.npc.pei_zhao"
const TAOIST: StringName = &"native.npc.barrow_taoist"
const SPENT: StringName = &"native.npc.spent_corvee"
const FREED: StringName = &"native.npc.freed_corvee"
const PASSING: StringName = &"native.npc.passing_taoist"
const MANUAL: StringName = &"native:guanbei/saber_manual"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	var escorted: WorldSessionController = await _session(tree, CharacterState.GENDER_FEMALE)
	await _test_escorted(tree, escorted)
	escorted.free()
	await tree.process_frame
	var released: WorldSessionController = await _session(tree, CharacterState.GENDER_MALE)
	await _test_released(tree, released)
	released.free()
	await tree.process_frame
	var raid: WorldSessionController = await _session(tree, CharacterState.GENDER_FEMALE)
	await _test_raid(tree, raid)
	raid.free()
	await tree.process_frame
	var spared: WorldSessionController = await _session(tree, CharacterState.GENDER_MALE)
	await _test_spare_beside_guo(tree, spared)
	spared.free()
	await tree.process_frame
	var sneak: WorldSessionController = await _session(tree, CharacterState.GENDER_MALE)
	await _test_sneak(tree, sneak)
	sneak.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: StoryQuestDefinition = catalog.story_quest(&"main.chapter6")
	_check(quest != null and quest.requires == [&"main.chapter5"] and quest.steps.size() == 13 and quest.region == "关北" and quest.steps[7].options.size() == 2 and quest.steps[7].options[0].option_id == &"raid" and quest.steps[7].options[1].option_id == &"sneak", "the chapter: thirteen steps after the fifth, the choice before the 工地 (B), its two roads and 卢卡 (C)")
	var ids: Array[String] = []
	for step: StoryQuestDefinition.Step in quest.steps:
		ids.append(String(step.step_id))
	_check(ids == ["general", "adviser", "seal", "gate", "guanbei", "town", "palace", "plan", "fetch", "site", "raid", "sneak", "luca"], "the steps in order: %s" % [ids])
	_check(quest.steps[8].only_after == &"raid" and quest.steps[8].condition.key == "郭承跟上了" and quest.steps[8].keeps == [GUO] and quest.steps[10].only_after == &"raid" and quest.steps[10].condition.key == "踏平了工地" and quest.steps[11].only_after == &"sneak" and quest.steps[11].condition.key == "救了一半" and quest.reward.marks == ["关北一章"], "郭承 fetched and raid after raid, sneak after sneak; the chapter's mark")
	var last: StoryQuestDefinition.Step = quest.steps[12]
	_check(last.options.size() == 2 and last.options[0].option_id == &"asked" and last.options[0].condition.key == "卢卡说了番坊" and last.options[1].option_id == &"knew" and last.options[1].condition.key == "大秦人被清走", "卢卡 after either: asked of his 会首, or 番坊's night already known (DECISIONS「主线换个先后也走得通」)")
	var seventh: StoryQuestDefinition = catalog.story_quest(&"main.chapter7")
	_check(seventh != null and seventh.requires == [&"main.chapter6"] and seventh.steps.size() >= 1 and seventh.steps[0].condition.key == "到了番坊" and seventh.steps[0].target.zone_id == &"village.valley1", "the seventh chapter opens with the way toward 番坊 (番坊 A: story_chapter7_test)")
	var manual: ItemContentDefinition = catalog.item(MANUAL)
	var saber_art: SkillDefinition = catalog.skill(&"guanbei-saber")
	_check(manual != null and manual.no_drop and manual.study != null and manual.study.skill_id == &"guanbei-saber" and manual.study.max_skill == 40 and saber_art != null and saber_art.display_name == "关北马刀" and saber_art.action_set() != null and saber_art.action_set().size() == 7 and saber_art.valid_enabled_uses().has(&"blade"), "《马刀谱》 reads 关北马刀 to 40: seven strokes, a blade art")
	var prince: NpcDefinition = catalog.npc(&"native.npc.cheng_shuo")
	_check(prince.hooks().moods.has("rebel") and prince.hooks().moods.has("clean") and prince.hooks().calls.size() == 2, "程朔's two moods after the 工地, each reached as the player comes in")
	_check(catalog.npc(&"native.npc.xuan_mingzi_cliff").talk().inquiry_topics().has("关北") and catalog.npc(&"village.npc.oldliu").talk().inquiry_topics().has("关北"), "玄冥子 and 刘老农 have a word on 关北")
	_check(catalog.spawn(&"guanbei.camp.freed").present.key == "踏平了工地" and catalog.spawn(&"guanbei.camp.freed_half").present.key == "救了一半" and catalog.spawn(&"guanbei.steppe_road.cart").until.key == "见过车路过", "the camp's stage after either road; the cart on the steppe once")
	var gate: DoorDefinition = catalog.door(&"guanbei.palace.gate")
	_check(gate != null and gate.found_by == "王府放行" and not gate.operable and not gate.closable and gate.zone_ids() == [&"guanbei.palace_front", &"guanbei.palace_yard"], "the 王府大门: found by the knock, worked by no hand, open ever after")
	var cheng: NpcDefinition = catalog.npc(&"native.npc.cheng_shuo")
	_check(cheng != null and cheng.age == 66 and cheng.dealings().object_rules.size() == 4 and cheng.talk().inquiry_topics().has("借兵"), "程朔: 66, takes the letter, asked for his men")
	var guo: NpcDefinition = catalog.npc(&"native.npc.guo_cheng")
	_check(guo != null and guo.hooks() != null and guo.hooks().follows_every_way and guo.hooks().moods["going"].flags == [NpcDefinition.FLAG_FOLLOWS_PLAYER] and guo.hooks().calls.size() == 6 and guo.hooks().moods.has("home") and guo.hooks().moods["home"].flags.is_empty() and guo.hooks().calls[0].act.mark == "借了兵" and guo.hooks().fights_beside_player, "郭承 follows every way in his mood going and fights beside the player; the word of 借兵 reaches him at the drill yard")
	var nan: NpcDefinition = catalog.npc(&"native.npc.nan_weishui_guest")
	_check(nan != null and nan.hooks() != null and nan.hooks().scene_mark == "见过重逢" and nan.hooks().calls.filter(func(call: NpcHooks.Call) -> bool: return call.scene).size() == 3 and nan.skill_map().get(&"sword") == &"fonxansword", "南危水 the guest: elder5.c's arts, a three-beat scene")
	var guest: NpcSpawnDefinition = catalog.spawn(&"guanbei.palace_hall.nan_weishui")
	var home: NpcSpawnDefinition = catalog.spawn(&"waterfog.upstairs.forehall.elder5")
	_check(guest != null and guest.present != null and home != null and home.until != null, "南危水 on one stage or the other: the hall on the 保密 ledger once the chapter starts, else the 水烟阁")
	var general: NpcDefinition = catalog.npc(&"canyon.npc.general")
	_check(general.talk().inquiry_topics().slice(0, 4) == ["黄石隘口", "后备兵", "兵器库", "印鉴"] and general.talk().inquiry_topics().has("信"), "general.c's four topics first, the letter's after")
	var adviser: NpcDefinition = catalog.npc(&"canyon.npc.adviser")
	_check(adviser.dealings().object_rules.size() == 5 and adviser.dealings().object_rules[1].gives == MOULD and adviser.dealings().object_rules[1].value_at_least == 800 and adviser.dealings().object_rules[3].value_at_least == 800, "赫造基: the mould for eight taels to one 严廷殷 heard, the swear secret after (adviser.c's rules kept)")
	_check(catalog.npc(&"canyon.npc.seller").talk().inquiry_topics() == ["印色"], "the 后备兵 on the 印色")
	var luca: NpcDefinition = catalog.npc(&"native.npc.luca")
	_check(luca != null and luca.gender == &"男性" and luca.age == 34 and luca.dealings().object_rules[1].gives == GLADIUS and luca.dealings().object_rules[1].value_at_least == 2000, "卢卡: a man of 34, his sword for twenty taels")
	_check(WorldContentRevision.CURRENT_PUBLIC == WorldContentRevision.Value.values().back(), "the newest world revision is current (world_revision_test binds it to the content Continue checks)")


## 「名册上有你」 on the step's list.
func _roster(session: WorldSessionController, quest: StoryQuestDefinition) -> StoryQuestLog.Checked.Tick:
	for row: StoryQuestLog.Checked in StoryQuestLog.checked(quest.steps[0], session.quest_condition_test()):
		if row.row.label == "名册上有你":
			return row.tick
	return StoryQuestLog.Checked.Tick.NOTE


## A woman from the escort: the camp, the mould, the 印色, the gate by the roll, the city, 卢卡, 老秦.
func _test_escorted(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var quests: Array[StoryQuestDefinition] = GameContent.catalog().story_quests()
	var quest: StoryQuestDefinition = GameContent.catalog().story_quest(&"main.chapter6")
	StoryFixtures.chapter5_escorted(session)
	session.record_journal()
	_check(StoryQuestLog.is_active(state, quest) and StoryQuestLog.objective(state, quests).begins_with("带着程不平的信去天驼关军营"), "the chapter open at the camp: %s" % [StoryQuestLog.objective(state, quests)])
	_check(_roster(session, quest) == StoryQuestLog.Checked.Tick.LACKING and quest.steps[0].target_for(state.marks).npc_ids.has(&"canyon.npc.captain"), "not on the roster yet: the 大队长 first")
	state.marks["军营"] = 1 # TEST-ONLY: listed with the 大队长 (canyon_test pays)
	_check(_roster(session, quest) == StoryQuestLog.Checked.Tick.DONE and quest.steps[0].target_for(state.marks).npc_ids.has(&"canyon.npc.general"), "listed: on to 严廷殷")
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 60, &"test.toll") # TEST-ONLY
	# 严廷殷 in his tent.
	var camp: WorldMapController = MapPlaces.enter(session, &"canyon.camp8", &"canyon.camp8.general.1")
	_check(camp != null, "in the 将军营帐")
	await _settle(tree)
	var general: NpcRuntimeState = await _beside(tree, session, camp, &"canyon.camp8.general.1")
	var said: Array[String] = _ask(camp, general, "信")
	_check(said.any(func(line: String) -> bool: return line.contains("程不平")) and state.marks.get("严廷殷看了信", 0) == 1, "严廷殷 reads the letter: %s" % [said])
	_check(_ask(camp, general, "信").any(func(line: String) -> bool: return line.contains("信我看过了")), "asked again: 信我看过了")
	_check(_ask(camp, general, "印鉴丢过").any(func(line: String) -> bool: return line.contains("军师知道")), "the seal lost three days: 军师知道")
	session.record_journal()
	_check(state.quests.has("main.chapter6/general") and StoryQuestLog.objective(state, quests).begins_with("军师赫造基"), "the general step done, the adviser next: %s" % [StoryQuestLog.objective(state, quests)])
	# 赫造基: seven taels kept without a word, eight buy the mould.
	var adviser: NpcRuntimeState = await _beside(tree, session, camp, &"canyon.camp8.adviser.1")
	_check(_ask(camp, adviser, "印鉴").any(func(line: String) -> bool: return line.contains("八两银子")), "赫造基 names his price")
	var seven: ItemHandlingResult = camp.give_to_selected(&"test.toll", 7)
	_check(seven.done() and seven.lines.any(func(line: String) -> bool: return line.contains("钱太少了吧")) and not session.player_held_item_ids().has(MOULD), "seven taels: 钱太少了吧！没收 (adviser.c), no mould: %s" % [seven.lines])
	var eight: ItemHandlingResult = camp.give_to_selected(&"test.toll", 8)
	_check(eight.done() and eight.lines.any(func(line: String) -> bool: return line.contains("拓了个模子")) and session.player_held_item_ids().has(MOULD) and state.marks.get("赫造基说了拓模", 0) == 1, "eight taels: the secret and the 印模: %s" % [eight.lines])
	_check(_ask(camp, adviser, "拓模").any(func(line: String) -> bool: return line.contains("自己去比")), "asked of the mould after: 自己去比")
	var again: ItemHandlingResult = camp.give_to_selected(&"test.toll", 8)
	_check(again.done() and again.lines.any(func(line: String) -> bool: return line.contains("光滑的山壁")), "eight more taels after the mould: adviser.c's own secret (the swear), as before")
	session.record_journal()
	_check(state.quests.has("main.chapter6/adviser") and StoryQuestLog.objective(state, quests).begins_with("拿印模比一比"), "the adviser step done, the 比印 next")
	# The 后备兵 on the 印色; the mould compared with the 文书.
	var armory: WorldMapController = MapPlaces.enter(session, &"canyon.blackmarket", &"canyon.blackmarket.swear_arrival")
	_check(armory != null, "TEST-ONLY: in the 兵器库")
	await _settle(tree)
	var seller: NpcRuntimeState = await _beside(tree, session, armory, &"canyon.blackmarket.seller.1")
	_check(_ask(armory, seller, "印色").any(func(line: String) -> bool: return line.contains("泛黄光")), "the 后备兵: the real one 泛黄光")
	var mould: StringName = _carried(session, MOULD)
	_check(not mould.is_empty() and armory.act_with_item(mould), "比印")
	await _settle(tree)
	_check(state.marks.get("学过印色", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("只差一个颜色")), "the 印色 learned: 只差一个颜色: %s" % [ui.log_lines().slice(-3)])
	session.record_journal()
	_check(state.quests.has("main.chapter6/seal") and StoryQuestLog.objective(state, quests).begins_with("出关"), "the seal step done, the gate next: %s" % [StoryQuestLog.objective(state, quests)])
	# The east gate: listed with the 大队长, the soldier lets the player through on sight.
	var valley: WorldMapController = MapPlaces.enter(session, &"canyon.canyon7", &"canyon.canyon7.village_return")
	_check(valley != null, "in the valley")
	await _settle(tree)
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	_check(state.marks.get("过了关门", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("名册上有你")), "the 关门兵 reads the roll: 名册上有你: %s" % [ui.log_lines().slice(-3)])
	var soldier: NpcRuntimeState = await _beside(tree, session, valley, &"canyon.canyon7.gate_soldier.1")
	_check(_ask(valley, soldier, "信").any(func(line: String) -> bool: return line.contains("说过了")), "the letter after the roll: 说过了，过去吧")
	_check(_ask(valley, soldier, "关北").any(func(line: String) -> bool: return line.contains("王法")), "关北: 那边是王法，不是朝法")
	session.record_journal()
	_check(state.quests.has("main.chapter6/gate") and StoryQuestLog.objective(state, quests).begins_with("顺着军道往北"), "the gate step done: %s" % [StoryQuestLog.objective(state, quests)])
	var gorge: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.gate_road")
	_check(gorge != null and gorge.map_id() == &"guanbei.gorge" and state.marks.get("到了关北", 0) == 1, "through the gate: 到了关北")
	session.record_journal()
	_check(state.quests.has("main.chapter6/guanbei") and StoryQuestLog.objective(state, quests).begins_with("进槐阳城"), "the 关北 step done, the city next: %s" % [StoryQuestLog.objective(state, quests)])
	var town: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.gate")
	_check(town != null and town.map_id() == &"guanbei.town", "at 槐阳城's gate")
	var notice: ActService = town.service(&"guanbei.gate.notice") as ActService
	_check(notice != null and await MapPlaces.drive(tree, town, MapPlaces.service_spot(town, &"guanbei.gate.notice")) and notice.in_reach(), "up to the notice")
	notice.interact()
	await _settle(tree)
	session.record_journal()
	_check(state.marks.get("看过王府告示", 0) == 1 and state.quests.has("main.chapter6/town") and StoryQuestLog.objective(state, quests).begins_with("王府在大街北头"), "the notice read, the 王府 next (关北 B): %s" % [StoryQuestLog.objective(state, quests)])
	_check(StoryQuestLog.is_active(state, quest) and not StoryQuestLog.is_done(state, quest), "the chapter waits at the 王府's door")
	# 卢卡 in the 马市: the ghost, the head, the 会首 in 番坊; his sword.
	var market: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.market")
	_check(market != null, "in the 马市")
	var luca: NpcRuntimeState = await _beside(tree, session, market, &"guanbei.market.luca.1")
	_check(_ask(market, luca, "会首").any(func(line: String) -> bool: return line.contains("先问鬼")), "the 会首 before the ghost: 先问鬼")
	_check(_ask(market, luca, "鬼").any(func(line: String) -> bool: return line.contains("找自己的头")) and state.marks.get("卢卡说了鬼", 0) == 1, "the headless ghost of his old soldiers' tale")
	_check(_ask(market, luca, "会首").any(func(line: String) -> bool: return line.contains("番坊")) and state.marks.get("卢卡说了番坊", 0) == 1, "会首安敦, in 番坊 (第七章's door)")
	var cheap: ItemHandlingResult = market.give_to_selected(&"test.toll", 10)
	_check(cheap.lines.any(func(line: String) -> bool: return line.contains("二十两")) and cheap.lines.any(func(line: String) -> bool: return line.contains("没有收下")) and not session.player_held_item_ids().has(GLADIUS), "ten taels refused and handed back: 二十两。少了，不卖: %s" % [cheap.lines])
	var sold: ItemHandlingResult = market.give_to_selected(&"test.toll", 20)
	_check(sold.done() and session.player_held_item_ids().has(GLADIUS) and state.marks.get("买了卢卡的剑", 0) == 1, "twenty taels: the 大秦短剑 is the player's: %s" % [sold.lines])
	_check(_ask(market, luca, "剑").any(func(line: String) -> bool: return line.contains("剑在你手里")), "asked of the sword after: 剑在你手里了")
	var balang: NpcRuntimeState = await _beside(tree, session, market, &"guanbei.market.balang.1")
	_check(_ask(market, balang, "卢卡").any(func(line: String) -> bool: return line.contains("大秦来的")), "巴朗 on the 高鼻子")
	# 老秦 in the 酒肆's corner (the rescue ledger) knows who opened his cell.
	var inn: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.inn_hall")
	_check(inn != null and _count_in(session, &"guanbei.inn_hall", &"native.npc.lao_qin") == 1, "老秦 sits in the 酒肆 on the rescue ledger")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	_check(state.marks.get("老秦认出你", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("开牢门的是你")), "he knows the player: 开牢门的是你: %s" % [ui.log_lines().slice(-3)])
	var lao_qin: NpcRuntimeState = await _beside(tree, session, inn, &"guanbei.inn_hall.lao_qin.1")
	_check(_ask(inn, lao_qin, "工地").any(func(line: String) -> bool: return line.contains("道士的车接走")), "老秦 on the 工地: 挖不动的人，就让道士的车接走")
	var popo: NpcRuntimeState = await _beside(tree, session, inn, &"guanbei.inn_hall.qin_popo.1")
	_check(_ask(inn, popo, "老秦").any(func(line: String) -> bool: return line.contains("回来了")), "秦婆子: 回来了")
	# B: the 王府. The door shut; knocked open with the letter.
	town = await MapPlaces.go_to(tree, session, &"guanbei.palace_front")
	_check(town != null and not town.door(&"guanbei.palace.gate").is_open(), "the 王府大门 shut to a stranger")
	var guard: NpcRuntimeState = await _beside(tree, session, town, &"guanbei.palace_front.gate_guard.1", Vector2(0, 60))
	_check(_ask(town, guard, "信").any(func(line: String) -> bool: return line.contains("去叩门")), "the door guard: 拿着信去叩门")
	var knock: ActService = town.service(&"guanbei.palace_front.knock") as ActService
	_check(knock != null and await MapPlaces.drive(tree, town, MapPlaces.service_spot(town, &"guanbei.palace_front.knock")) and knock.in_reach() and knock.verb() == "叩门", "王府大门 · 叩门")
	knock.interact()
	await _settle(tree)
	_check(state.marks.get("王府放行", 0) == 1 and town.door(&"guanbei.palace.gate").is_open() and ui.log_lines().any(func(line: String) -> bool: return line.contains("朱门开了")), "the letter opens the door: 王府放行: %s" % [ui.log_lines().slice(-3)])
	# The hall: the reunion plays as the player walks in (the 保密 ledger).
	var hall: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.palace_hall")
	_check(hall != null and hall.map_id() == &"guanbei.palace", "through the court into the 正厅")
	_check(_count_in(session, &"guanbei.palace_hall", &"native.npc.nan_weishui_guest") == 1, "南危水 stands by his brother's chair (保密)")
	for second: int in 12:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(not hall.scene_running() and state.marks.get("见过重逢", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("二十年")) and ui.log_lines().any(func(line: String) -> bool: return line.contains("守了二十年的口")), "危水。二十年。— the three beats, the player named: %s" % [ui.log_lines().slice(-6)])
	# The 水烟阁's forehall without him now.
	var forehall: WorldMapController = MapPlaces.enter(session, &"waterfog.forehall", &"waterfog.forehall.elder5.1")
	_check(forehall != null and _count_in(session, &"waterfog.forehall", &"waterfog.npc.elder5") == 0, "南危水 is gone from the 水烟阁's forehall (he went home to 关北)")
	# The letter to 程朔; the road chosen: 借兵.
	hall = MapPlaces.enter(session, &"guanbei.palace_hall", &"guanbei.palace_hall.yard_entry")
	await _settle(tree)
	var cheng: NpcRuntimeState = await _beside(tree, session, hall, &"guanbei.palace_hall.cheng_shuo.1")
	var letter: StringName = _carried(session, LETTER)
	_check(not letter.is_empty() and hall.select_npc(cheng.character_id), "the letter in hand, 程朔 selected")
	var given: ItemHandlingResult = hall.give_to_selected(letter)
	_check(given.done() and given.lines.any(func(line: String) -> bool: return line.contains("不平的字")) and state.marks.get("信递到了", 0) == 1 and not session.player_held_item_ids().has(LETTER), "程朔 reads the letter and keeps it: %s" % [given.lines.slice(0, 2)])
	session.record_journal()
	_check(state.quests.has("main.chapter6/palace") and StoryQuestLog.objective(state, quests).begins_with("借槐阳王的兵踏平工地"), "the palace step done, the choice next: %s" % [StoryQuestLog.objective(state, quests)])
	_check(_ask(hall, cheng, "南危水").any(func(line: String) -> bool: return line.contains("守了口")), "程朔 on his brother: 替他守了口")
	_check(_ask(hall, cheng, "工地").any(func(line: String) -> bool: return line.contains("古冢")), "程朔 on the 工地: 一座古冢")
	_check(_ask(hall, cheng, "借兵").any(func(line: String) -> bool: return line.contains("六骑")) and state.marks.get("借了兵", 0) == 1, "借兵 confirmed: 郭承，六骑，听他的")
	session.record_journal()
	_check(state.quests.has("main.chapter6/plan/raid") and StoryQuestLog.objective(state, quests).begins_with("去王府前院东边的校场叫上郭承"), "the raid chosen, 郭承 next (C): %s" % [StoryQuestLog.objective(state, quests)])
	_check(_ask(hall, cheng, "潜入").any(func(line: String) -> bool: return line.contains("兵都借了")), "潜入 after 借兵: 兵都借了，还潜什么")
	# 郭承 at the drill yard takes the word and follows.
	var court: WorldMapController = MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	_check(court != null and await MapPlaces.drive_to_zone(tree, court, &"guanbei.drill"), "out to the drill yard")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	var guo: NpcRuntimeState = MapPlaces.npc_at(session, &"guanbei.drill.guo_cheng.1")
	_check(guo != null and state.marks.get("郭承跟上了", 0) == 1 and guo.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER) and ui.log_lines().any(func(line: String) -> bool: return line.contains("六骑听你的")), "郭承: 王爷的话到了 — he follows: %s" % [ui.log_lines().slice(-3)])
	_check(_ask(court, guo, "潜入").any(func(line: String) -> bool: return line.contains("白天踏过去")), "潜入 of 郭承 after 借兵: 不用潜")
	# 章与章之间的衔接: what this chapter played out holds what the next suite's fixture writes.
	# played on past the fixture's step (卢卡, 郭承: the later fixtures'); a bought sword and the 酒肆's 老秦 are the suite's errands
	var handoff: Array[String] = StoryFixtures.missing_after_play(session, StoryFixtures.chapter6_planned.bind(true), ["卢卡说了鬼", "卢卡说了番坊", "郭承跟上了", "郭承提过霍铮", "买了卢卡的剑", "老秦认出你"], [])
	_check(handoff.is_empty(), "关北 A–B played (借兵) leaves what chapter6_planned(raid) writes: %s" % [handoff])


## A man from the release: the letter opens the gate; (TEST-ONLY) four taels refused, five taken;
## the 酒肆 without 老秦.
func _test_released(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var quests: Array[StoryQuestDefinition] = GameContent.catalog().story_quests()
	StoryFixtures.chapter5_released(session)
	# TEST-ONLY: the 告发 ledger (StoryFixtures' chase inherits the kept secret): 颜违 was told.
	state.quests.erase("main.chapter2/choice/keep")
	state.quests["main.chapter2/choice/tell"] = state.quests.size() + 1
	state.marks.erase("替南危水保密")
	state.marks["告发了南危水"] = 1
	session.record_journal()
	Finance.add_money(Finance.session_context(session), CurrencyDenomination.Value.SILVER, 12, &"test.toll") # TEST-ONLY
	var valley: WorldMapController = MapPlaces.enter(session, &"canyon.canyon7", &"canyon.canyon7.village_return")
	_check(valley != null, "in the valley, unlisted")
	await _settle(tree)
	for second: int in 2:
		session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	_check(not state.marks.has("过了关门"), "unlisted: the soldier says nothing")
	var refused: bool = await MapPlaces.take_passage(tree, valley, &"canyon.canyon7.east", 240)
	_check(not refused and session.active_map_id() == &"canyon.pass" and ui.log_lines().any(func(line: String) -> bool: return line.contains("过路钱")), "the gate refuses: 留下过路钱: %s" % [ui.log_lines().slice(-2)])
	var soldier: NpcRuntimeState = await _beside(tree, session, valley, &"canyon.canyon7.gate_soldier.2")
	_check(_ask(valley, soldier, "过路钱").any(func(line: String) -> bool: return line.contains("五两")), "过路钱: 五两")
	_check(_ask(valley, soldier, "信").any(func(line: String) -> bool: return line.contains("程县令的信")) and state.marks.get("过了关门", 0) == 1, "程不平's letter opens the gate: 过了关门")
	state.marks.erase("过了关门") # TEST-ONLY: the toll's way, as one without the letter
	var four: ItemHandlingResult = valley.give_to_selected(&"test.toll", 4)
	_check(four.lines.any(func(line: String) -> bool: return line.contains("少一个子儿不开门")) and four.lines.any(func(line: String) -> bool: return line.contains("没有收下")) and not state.marks.has("过了关门"), "four taels refused and handed back: 五两。少一个子儿不开门: %s" % [four.lines])
	var five: ItemHandlingResult = valley.give_to_selected(&"test.toll", 5)
	_check(five.done() and five.lines.any(func(line: String) -> bool: return line.contains("过路钱")) and state.marks.get("过了关门", 0) == 1, "five taels: 过了关门: %s" % [five.lines])
	var more: ItemHandlingResult = valley.give_to_selected(&"test.toll", 1)
	_check(more.done() and more.lines.any(func(line: String) -> bool: return line.contains("不嫌多")), "paid, another tael is kept: 钱老子不嫌多")
	var gorge: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.gate_road")
	_check(gorge != null and gorge.map_id() == &"guanbei.gorge", "through the gate")
	session.record_journal()
	_check(state.marks.get("到了关北", 0) == 1 and not state.quests.has("main.chapter6/gate") and StoryQuestLog.objective(state, quests).begins_with("带着程不平的信去天驼关军营"), "out before the camp: 到了关北 marked, but the chapter's steps wait in order at the camp (默认): %s" % [StoryQuestLog.objective(state, quests)])
	var inn: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.inn_hall")
	_check(inn != null and _count_in(session, &"guanbei.inn_hall", &"native.npc.lao_qin") == 0, "no 老秦 in the 酒肆 on the chase ledger")
	var popo: NpcRuntimeState = await _beside(tree, session, inn, &"guanbei.inn_hall.qin_popo.1")
	_check(_ask(inn, popo, "老秦").any(func(line: String) -> bool: return line.contains("没回来")), "秦婆子 still waits: 到今天没回来")
	# B: the 王府 on the 告发 ledger — no 南危水, 程朔's word; 潜入 agreed with 郭承.
	var town: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.palace_front")
	var knock: ActService = null if town == null else town.service(&"guanbei.palace_front.knock") as ActService
	_check(knock != null and await MapPlaces.drive(tree, town, MapPlaces.service_spot(town, &"guanbei.palace_front.knock")), "at the 王府's door")
	knock.interact()
	await _settle(tree)
	_check(state.marks.get("王府放行", 0) == 1, "knocked open with the letter")
	var hall: WorldMapController = await MapPlaces.go_to(tree, session, &"guanbei.palace_hall")
	_check(hall != null and _count_in(session, &"guanbei.palace_hall", &"native.npc.nan_weishui_guest") == 0 and not hall.scene_running(), "no 南危水 in the hall on the 告发 ledger, no scene")
	var forehall: WorldMapController = MapPlaces.enter(session, &"waterfog.forehall", &"waterfog.forehall.elder5.1")
	_check(forehall != null and _count_in(session, &"waterfog.forehall", &"waterfog.npc.elder5") == 1, "南危水 stays at the 水烟阁")
	hall = MapPlaces.enter(session, &"guanbei.palace_hall", &"guanbei.palace_hall.yard_entry")
	await _settle(tree)
	var cheng: NpcRuntimeState = await _beside(tree, session, hall, &"guanbei.palace_hall.cheng_shuo.1")
	var letter: StringName = _carried(session, LETTER)
	_check(not letter.is_empty() and hall.select_npc(cheng.character_id) and hall.give_to_selected(letter).done() and state.marks.get("信递到了", 0) == 1, "the letter handed over")
	_check(_ask(hall, cheng, "南危水").any(func(line: String) -> bool: return line.contains("长老会")), "程朔 on the 告发: 告到长老会去了")
	var court: WorldMapController = MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	_check(court != null and await MapPlaces.drive_to_zone(tree, court, &"guanbei.drill"), "out to the drill yard")
	var guo: NpcRuntimeState = await _beside(tree, session, court, &"guanbei.drill.guo_cheng.1", Vector2(0, 60))
	_check(_ask(court, guo, "潜入").any(func(line: String) -> bool: return line.contains("夜里")) and state.marks.get("约好了潜入", 0) == 1 and guo.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "潜入 agreed: 郭承 follows")
	_check(_ask(court, guo, "借兵").any(func(line: String) -> bool: return line.contains("两头都空")), "借兵 of 郭承 after 潜入: 两头都要的人两头都空")
	hall = MapPlaces.enter(session, &"guanbei.palace_hall", &"guanbei.palace_hall.yard_entry")
	await _settle(tree)
	cheng = await _beside(tree, session, hall, &"guanbei.palace_hall.cheng_shuo.1")
	_check(_ask(hall, cheng, "借兵").any(func(line: String) -> bool: return line.contains("兵不动")) and not state.marks.has("借了兵"), "借兵 after 潜入: 那就夜里去——兵不动")


## 借兵 (关北 C): 郭承 follows out of the 王府 to the 工地, the riders fight beside the player, every 枷 opened.
func _test_raid(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var quests: Array[StoryQuestDefinition] = GameContent.catalog().story_quests()
	StoryFixtures.chapter6_planned(session, true)
	session.record_journal()
	_check(state.quests.has("main.chapter6/plan/raid") and StoryQuestLog.objective(state, quests).begins_with("去王府前院东边的校场叫上郭承"), "the raid chosen, 郭承 next: %s" % [StoryQuestLog.objective(state, quests)])
	# 郭承 takes the word at the drill yard and follows.
	var court: WorldMapController = MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	_check(court != null and await MapPlaces.drive_to_zone(tree, court, &"guanbei.drill"), "out to the drill yard")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	var guo: NpcRuntimeState = MapPlaces.npc_at(session, &"guanbei.drill.guo_cheng.1")
	_check(guo != null and state.marks.get("郭承跟上了", 0) == 1 and guo.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "郭承 follows")
	session.record_journal()
	_check(state.quests.has("main.chapter6/fetch") and StoryQuestLog.objective(state, quests).begins_with("去草原东边兵部的工地"), "郭承 fetched, the 工地 next: %s" % [StoryQuestLog.objective(state, quests)])
	var market: WorldMapController = await _go_with(tree, session, &"guanbei.market")
	_check(market != null and _count_in(session, &"guanbei.market", GUO) == 1, "he comes along every way: through the court, the street and the lane to the 马市")
	var camp: WorldMapController = await _go_with(tree, session, &"guanbei.camp")
	_check(camp != null and camp.map_id() == &"guanbei.yurt_camp" and _count_in(session, &"guanbei.camp", GUO) == 1, "out of the 东门 into the camp, 郭承 behind")
	var fire: ActService = camp.service(&"guanbei.camp.fire") as ActService
	_check(fire != null and await MapPlaces.drive(tree, camp, MapPlaces.service_spot(camp, &"guanbei.camp.fire")), "at the fire")
	fire.interact()
	await _settle(tree)
	_check(not ui.is_asking() and ui.log_lines().any(func(line: String) -> bool: return line.contains("借了兵的，白天就去")), "the fire: nothing to wait for — 借了兵的，白天就去")
	var steppe: WorldMapController = await _go_with(tree, session, &"guanbei.steppe_road")
	_check(steppe != null and _count_in(session, &"guanbei.steppe_road", GUO) == 1, "over the steppe")
	# The 工地's gate: 吕隼's scene, the riders in, the fight.
	var site: WorldMapController = await _go_with(tree, session, &"guanbei.fence_gate")
	_check(site != null and site.map_id() == &"guanbei.worksite" and _count_in(session, &"guanbei.fence_gate", GUO) == 1, "into the 工地's gate with 郭承")
	session.record_journal()
	_check(state.quests.has("main.chapter6/site") and StoryQuestLog.objective(state, quests).begins_with("踏平工地"), "the site step done on arrival, the raid's objective: %s" % [StoryQuestLog.objective(state, quests)])
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for second: int in 14:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		if coordinator.has_active_encounter():
			break
	_check(state.marks.get("工地动过手", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("闲人——")) and ui.log_lines().any(func(line: String) -> bool: return line.contains("王府的人")) and ui.log_lines().any(func(line: String) -> bool: return line.contains("拿下")), "吕隼's three beats: 兵部的工地，闲人——／王府的人。／拿下！: %s" % [ui.log_lines().slice(-8)])
	_check(_count_in(session, &"guanbei.fence_gate", RIDER) == 6 and _count_in(session, &"guanbei.fence_gate", OFFICER_FIGHTING) == 6 and _count_in(session, &"guanbei.fence_gate", OFFICER) == 0, "six riders in, six officers with swords out, the day's six gone")
	_check(coordinator.has_active_encounter(), "the fight on")
	var allied: int = 0
	if coordinator.has_active_encounter():
		for npc: NpcRuntimeState in site.npc_runtimes():
			if (npc.definition().definition_id == RIDER or npc.definition().definition_id == GUO) and coordinator.active_encounter().participant_for(npc.character_id) != null:
				allied += 1
	var came: Array[String] = ui.log_lines().filter(func(line: String) -> bool: return line.contains("并肩而立"))
	_check(allied == 7 and came.size() == 2, "the six riders and 郭承 in the fight beside the player (%d), told in two lines: %s" % [allied, came])
	_check(came.any(func(line: String) -> bool: return line.contains("王府骑兵（×6）抢上前来")) and came.any(func(line: String) -> bool: return line.contains("郭承抢上前来")), "the riders in one line with their count, 郭承 in his own: %s" % [came])
	for npc: NpcRuntimeState in site.npc_runtimes():
		if npc.definition().definition_id == RIDER:
			_check(site.summoner_of(npc.character_id) == session.player_runtime().character_id, "a rider's kills are the player's (summoners)")
			break
	_full(session.player_runtime())
	var rounds: int = _fight_out(session)
	_check(not coordinator.has_active_encounter(), "the fight fought out in %d rounds" % rounds)
	session.record_journal()
	_check(state.marks.get("工地的武官倒了", 0) == 1 and state.marks.get("裴照倒了", 0) == 1 and state.marks.get("吕隼倒了", 0) == 1, "the three spawns cleared: %s" % [state.marks.keys().filter(func(key: String) -> bool: return key.contains("倒了"))])
	_check(_count_in(session, &"guanbei.fence_gate", RIDER) == 0 and _count_in(session, &"guanbei.fence_gate", GUO) == 1, "the riders gone as the fight ends (the 天将's rule), 郭承 stays")
	# The 枷锁.
	await _settle(tree)
	_check(await MapPlaces.drive_to_zone(tree, site, &"guanbei.sheds"), "to the sheds")
	var shackles: ActService = site.service(&"guanbei.sheds.shackles") as ActService
	_check(shackles != null and await MapPlaces.drive(tree, site, MapPlaces.service_spot(site, &"guanbei.sheds.shackles")) and shackles.in_reach(), "at the posts")
	shackles.interact()
	await _settle(tree)
	_check(state.marks.get("踏平了工地", 0) == 1 and state.marks.get("进得了古冢口", 0) == 1 and _count_in(session, &"guanbei.sheds", CORVEE) == 0 and ui.log_lines().any(func(line: String) -> bool: return line.contains("八个民夫")), "every 枷 opened, the eight gone home: %s" % [ui.log_lines().slice(-4)])
	for second: int in 2:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check_guo_home(session, "六骑我带回校场")
	session.record_journal()
	_check(state.quests.has("main.chapter6/raid") and StoryQuestLog.objective(state, quests).begins_with("回马市问大秦剑手卢卡"), "the raid step done, 卢卡 next: %s" % [StoryQuestLog.objective(state, quests)])
	var barrow: WorldMapController = await _go_with(tree, session, &"guanbei.barrow_mouth")
	_check(barrow != null and _count_in(session, &"guanbei.cart_stand", TAOIST) == 0 and _count_in(session, &"guanbei.cart_stand", SPENT) == 0 and _count_in(session, &"guanbei.stone_door", OFFICER) == 0, "the 古冢口 open: the cart's taoists fled with the two, the door's officers gone")
	# 卢卡's 会首: the chapter ends.
	market = await _go_with(tree, session, &"guanbei.market")
	var luca: NpcRuntimeState = await _beside(tree, session, market, &"guanbei.market.luca.1")
	_ask(market, luca, "鬼")
	_check(_ask(market, luca, "会首").any(func(line: String) -> bool: return line.contains("番坊")) and state.marks.get("卢卡说了番坊", 0) == 1, "卢卡: 会首安敦在番坊")
	session.record_journal()
	_check(StoryQuestLog.is_done(state, GameContent.catalog().story_quest(&"main.chapter6")) and state.marks.get("关北一章", 0) == 1, "the chapter done: 关北一章")
	_check(state.quests.has("main.chapter7#started") and StoryQuestLog.objective(state, quests).begins_with("去番坊找大秦人的会首安敦"), "the seventh chapter open: 去番坊: %s" % [StoryQuestLog.objective(state, quests)])
	# D: the consequences of the raid.
	var town: WorldMapController = await _go_with(tree, session, &"guanbei.gate")
	var notice: ActService = null if town == null else town.service(&"guanbei.gate.notice") as ActService
	_check(notice != null and await MapPlaces.drive(tree, town, MapPlaces.service_spot(town, &"guanbei.gate.notice")), "at the notice")
	notice.interact()
	await _settle(tree)
	_check(state.marks.get("看过反名的告示", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("槐阳反。随他们说")), "the notice's second text: 兵部文书至：槐阳反。随他们说。")
	var hall: WorldMapController = await _go_with(tree, session, &"guanbei.palace_hall")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	var cheng: NpcRuntimeState = MapPlaces.npc_at(session, &"guanbei.palace_hall.cheng_shuo.1")
	_check(hall != null and state.marks.get("程朔知道了", 0) == 1 and cheng != null and cheng.has_flag(StringName(NpcMood.FLAG_PREFIX + "rebel")) and ui.log_lines().any(func(line: String) -> bool: return line.contains("欠你一阵")), "程朔 in his 反名 mood: 关北的骑兵欠你一阵: %s" % [ui.log_lines().slice(-3)])
	cheng = await _beside(tree, session, hall, &"guanbei.palace_hall.cheng_shuo.1")
	_check(_ask(hall, cheng, "骑兵").any(func(line: String) -> bool: return line.contains("所有的马")) and state.marks.get("关北的骑兵欠你一阵", 0) == 1 and state.marks.get("关北背了反名", 0) == 1, "the riders owed (终章), the name of 反 carried (第九章)")
	camp = await _go_with(tree, session, &"guanbei.camp")
	_check(camp != null and _count_in(session, &"guanbei.camp", FREED) == 8, "the eight home at the camp")
	var family: NpcRuntimeState = await _walk_to_family(tree, session, camp)
	_check(_ask(camp, family, "民夫").any(func(line: String) -> bool: return line.contains("八个都回来了")), "the families: 八个都回来了")
	# 郭承's 《马刀谱》, read toward 40.
	# DECISIONS「郭承回校场」: he is at the drill yard now.
	var drill: WorldMapController = await _go_with(tree, session, &"guanbei.drill")
	var guo_here: NpcRuntimeState = await _beside(tree, session, drill, &"guanbei.drill.guo_cheng.1")
	_check(guo_here != null and drill.select_npc(guo_here.character_id) and drill.ask_selected("刀谱").any(func(line: String) -> bool: return line.contains("马刀谱")) and state.marks.get("得了刀谱", 0) == 1, "郭承 hands over the 《马刀谱》 at the drill yard")
	var manual_id: StringName = _carried(session, MANUAL)
	_check(not manual_id.is_empty() and _ask(drill, guo_here, "刀谱").any(func(line: String) -> bool: return line.contains("自己练")), "the manual in hand; asked again: 自己练")
	state.skills.set_raw_level(SkillIds.LITERATE, 10) # TEST-ONLY
	state.progression.combat_experience = 30000 # TEST-ONLY: 研读 wants it
	state.spirit = CharacterResourceState.new(1000000, 1000000, 1000000) # TEST-ONLY: the 神 it costs
	var first: StudyResult = session.martial_arts().study(manual_id)
	_check(first.outcome == StudyResult.Outcome.STUDIED and first.skill_improvement != null and ui.log_lines()[-1].contains("关北马刀"), "研读 the manual: 关北马刀 begun: %s" % ui.log_lines()[-1])
	state.skills.set_raw_level(&"guanbei-saber", 40) # TEST-ONLY: at what the book teaches
	_check(session.martial_arts().study(manual_id).outcome == StudyResult.Outcome.STUDIED, "at 40 the book still has something to say")
	state.skills.set_raw_level(&"guanbei-saber", 41) # TEST-ONLY: past it
	_check(session.martial_arts().study(manual_id).outcome == StudyResult.Outcome.TOO_SHALLOW, "past 40 it is 太浅了 (owner Q3: the manual reads to 40)")
	# 老秦 on the rescue ledger has heard.
	var inn: WorldMapController = await _go_with(tree, session, &"guanbei.inn_hall")
	var lao_qin: NpcRuntimeState = await _beside(tree, session, inn, &"guanbei.inn_hall.lao_qin.1")
	_check(_ask(inn, lao_qin, "工地").any(func(line: String) -> bool: return line.contains("该踏平")), "老秦: 那地方该踏平")
	# 章与章之间的衔接: what this chapter played out holds what the next suite's fixture writes.
	# played on into 关北 D (chapter6_done writes those); 老秦 is the suite's errand
	var handoff: Array[String] = StoryFixtures.missing_after_play(session, StoryFixtures.chapter6_site_done.bind(true), ["卢卡说了鬼", "卢卡说了番坊", "关北一章", "程朔知道了", "得了刀谱", "老秦认出你"], [])
	_check(handoff.is_empty(), "关北 C played (the raid) leaves what chapter6_site_done(raid) writes: %s" % [handoff])


## Owner 2026-11-19 (DECISIONS「了结 / 放过」Q2): 郭承, following the player (not their summons),
## holds for 了结 / 放过 as the riders do — 吕隼 knocked down and spared at the 工地 lives (ES2 had
## 郭承 kill him a second later), and his word 吕隼招了 is reached.
func _test_spare_beside_guo(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	StoryFixtures.chapter6_planned(session, true)
	var court: WorldMapController = MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	_check(court != null and await MapPlaces.drive_to_zone(tree, court, &"guanbei.drill"), "spare: out to the drill yard")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	var guo: NpcRuntimeState = MapPlaces.npc_at(session, &"guanbei.drill.guo_cheng.1")
	_check(guo != null and guo.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "spare: 郭承 follows")
	var site: WorldMapController = null
	for zone_id: StringName in [&"guanbei.market", &"guanbei.camp", &"guanbei.steppe_road", &"guanbei.fence_gate"]:
		site = await _go_with(tree, session, zone_id)
		if site == null:
			break
	_check(site != null and site.map_id() == &"guanbei.worksite" and _count_in(session, &"guanbei.fence_gate", GUO) == 1, "spare: at the 工地's gate with 郭承")
	if site == null or guo == null:
		return
	var after_knockout: int = BattlePace.after_knockout
	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for second: int in 14:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		if coordinator.has_active_encounter():
			break
	var lu_sun: NpcRuntimeState = null
	for npc: NpcRuntimeState in site.npc_runtimes():
		if npc.definition().definition_id == LU_SUN and coordinator.has_active_encounter() and coordinator.active_encounter().participant_for(npc.character_id) != null:
			lu_sun = npc
	_check(lu_sun != null and coordinator.active_encounter().participant_for(guo.character_id) != null and site.summoner_of(guo.character_id).is_empty() and guo.relationship.has_lethal_target(lu_sun.character_id), "spare: the fight on, 郭承 in it beside the player (no summons of theirs) and out to kill 吕隼")
	if lu_sun == null:
		BattlePace.after_knockout = after_knockout
		_fight_out(session)
		return
	_full(session.player_runtime())
	lu_sun.character_state.vitality.current = -1 # TEST-ONLY: knocked down
	coordinator.advance_scheduler(0.0)
	_check(lu_sun.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and coordinator.held_victims().has(lu_sun.character_id) and not guo.relationship.has_lethal_target(lu_sun.character_id), "spare: 吕隼 falls; 郭承 holds his blow with the rest")
	_check(coordinator.spare_downed(lu_sun.character_id), "spare: 放过 吕隼")
	for second: int in 5:
		coordinator.advance_scheduler(1.0)
	_check(lu_sun.life_status == CharacterRuntimeLifeStatus.Value.UNCONSCIOUS and not guo.relationship.has_lethal_target(lu_sun.character_id), "spare: the fight goes on and nobody kills him, 郭承 neither")
	var rounds: int = _fight_out(session)
	BattlePace.after_knockout = after_knockout
	_check(not coordinator.has_active_encounter() and lu_sun.life_status != CharacterRuntimeLifeStatus.Value.DEAD and state.marks.get("吕隼招了", 0) == 1, "spare: the fight over in %d rounds, 吕隼 lives and 吕隼招了 is written" % rounds)
	_check(guo.life_status != CharacterRuntimeLifeStatus.Value.DEAD and (guo.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER) or state.marks.get("郭承回了校场", 0) == 1), "spare: 郭承 lives, following still unless the 工地 done sent him home (郭承回了校场)")


## 潜入 (关北 C): the 工地 by day turns the player away; 等到天黑 at the fire; the night's four 枷, the watch,
## 走！; by day the four left and the officers back; the cart gone.
func _test_sneak(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var quests: Array[StoryQuestDefinition] = GameContent.catalog().story_quests()
	StoryFixtures.chapter6_planned(session, false)
	state.marks.erase("约好了潜入") # the word given at the drill yard below, so that 郭承 follows
	state.quests.erase("main.chapter6/plan/sneak")
	session.record_journal()
	var court: WorldMapController = MapPlaces.enter(session, &"guanbei.palace_yard", &"guanbei.palace_yard.hall_return")
	_check(court != null and await MapPlaces.drive_to_zone(tree, court, &"guanbei.drill"), "out to the drill yard")
	var guo: NpcRuntimeState = await _beside(tree, session, court, &"guanbei.drill.guo_cheng.1", Vector2(0, 60))
	_check(_ask(court, guo, "潜入").any(func(line: String) -> bool: return line.contains("夜里")) and state.marks.get("约好了潜入", 0) == 1 and guo.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER), "潜入 agreed: 郭承 follows")
	session.record_journal()
	_check(state.quests.has("main.chapter6/plan/sneak") and StoryQuestLog.objective(state, quests).begins_with("去草原东边兵部的工地"), "the sneak chosen: %s" % [StoryQuestLog.objective(state, quests)])
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	# A spar with 郭承 beside: he keeps his sword in (no ally in a 切磋; Codex review of #204).
	var soldier: NpcRuntimeState = MapPlaces.npc_at(session, &"guanbei.drill.soldier.1")
	if soldier != null and court.select_npc(soldier.character_id) and court.spar_selected().outcome == CombatSliceInitiationResult.Outcome.COMPLETED:
		var spar: CombatEncounter = coordinator.active_encounter()
		_check(spar != null and spar.mode == CombatEncounterMode.Value.SPAR and spar.participant_for(guo.character_id) == null, "a spar at the drill yard stays a spar: 郭承 does not draw")
		_fight_out(session)
	else:
		_check(false, "TEST-ONLY: the spar with a 王府兵 could not start: %s" % [ui.log_lines().slice(-2)])
	await _settle(tree)
	# The 工地 by day: turned away, the 枷 shut, the 古冢口 kept.
	var site: WorldMapController = await _go_with(tree, session, &"guanbei.fence_gate")
	_check(site != null and await _wait_for_guo(tree, session, &"guanbei.fence_gate") and session.day_phase_id() in [&"morning", &"noon", &"afternoon"], "at the 工地's gate by day with 郭承 (%s)" % session.day_phase_id())
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(not site.scene_running() and state.marks.get("工地动过手", 0) == 0 and ui.log_lines().any(func(line: String) -> bool: return line.contains("闲人免进")), "no scene without the 王府's men: 吕隼 turns you away")
	_check(_count_in(session, &"guanbei.fence_gate", OFFICER) == 6 and _count_in(session, &"guanbei.fence_gate", LU_SUN) == 1 and _count_in(session, &"guanbei.sheds", NIGHT_WATCH) == 0, "the day's people")
	_check(await MapPlaces.drive_to_zone(tree, site, &"guanbei.sheds"), "to the sheds")
	var shackles: ActService = site.service(&"guanbei.sheds.shackles") as ActService
	_check(shackles != null and await MapPlaces.drive(tree, site, MapPlaces.service_spot(site, &"guanbei.sheds.shackles")), "at the posts")
	shackles.interact()
	await _settle(tree)
	_check(ui.log_lines().any(func(line: String) -> bool: return line.contains("郭承说过：夜里")) and _count_in(session, &"guanbei.sheds", CORVEE) == 8, "by day the 枷 stay shut: 郭承说过：夜里")
	# 等到天黑 at the camp's fire: asked first, the clock forward, the other maps owing the time.
	var camp: WorldMapController = await _go_with(tree, session, &"guanbei.camp")
	_check(camp != null and await _wait_for_guo(tree, session, &"guanbei.camp"), "back to the camp with 郭承")
	var clock_before: int = session.away_times().clock_ms()
	var day_seconds_before: int = session.day_clock().day_seconds()
	var fire: ActService = camp.service(&"guanbei.camp.fire") as ActService
	_check(fire != null and await MapPlaces.drive(tree, camp, MapPlaces.service_spot(camp, &"guanbei.camp.fire")), "at the fire")
	fire.interact()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("等到天黑"), "asked first: %s" % ui.confirm_prompt.message.text)
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	var waited: int = session.day_clock().day_seconds() - day_seconds_before
	_check(session.day_phase_id() == &"night" and is_zero_approx(session.day_clock().phase_progress()) and waited > 0, "夜晚 begun, the clock at its start: waited %d game seconds" % waited)
	_check(session.away_times().clock_ms() - clock_before >= waited * 1000 / 60 and ui.log_lines().any(func(line: String) -> bool: return line.contains("夜晚降临了")), "the world clock went forward by the hours waited (别的地图时间补算: a real second is a game minute at 24): %d ms" % (session.away_times().clock_ms() - clock_before))
	fire.interact()
	await _settle(tree)
	_check(not ui.is_asking() and ui.log_lines().any(func(line: String) -> bool: return line.contains("天已经黑了")), "asked again by night: 天已经黑了")
	# The night's 工地.
	site = await _go_with(tree, session, &"guanbei.fence_gate")
	_check(site != null and _count_in(session, &"guanbei.fence_gate", OFFICER) == 0 and _count_in(session, &"guanbei.fence_gate", LU_SUN) == 0 and _count_in(session, &"guanbei.fence_gate", PEI_ZHAO) == 0 and _count_in(session, &"guanbei.sheds", NIGHT_WATCH) == 2, "by night: the officers, 吕隼 and 裴照 in their tents, two watchers at the sheds' fire")
	_check(await MapPlaces.drive_to_zone(tree, site, &"guanbei.sheds") and await _wait_for_guo(tree, session, &"guanbei.sheds"), "into the sheds with 郭承")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(ui.log_lines().any(func(line: String) -> bool: return line.contains("别出声")), "郭承's whisper: 开枷的工夫别出声")
	_check(await MapPlaces.drive(tree, site, MapPlaces.service_spot(site, &"guanbei.sheds.shackles")), "at the posts")
	shackles = site.service(&"guanbei.sheds.shackles") as ActService
	shackles.interact()
	await _settle(tree)
	for second: int in 4:
		if coordinator.has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(_count_in(session, &"guanbei.sheds", CORVEE) == 4 and _count_in(session, &"guanbei.sheds", NIGHT_WATCH) == 0 and _count_in(session, &"guanbei.sheds", NIGHT_WATCH_FIGHTING) == 2 and ui.log_lines().any(func(line: String) -> bool: return line.contains("有人醒了")) == false and ui.log_lines().any(func(line: String) -> bool: return line.contains("谁？！")), "four 枷 opened, the fourth wakes the watch: 谁？！ %s" % [ui.log_lines().slice(-4)])
	_check(coordinator.has_active_encounter(), "the two fall on the player")
	_full(session.player_runtime())
	var rounds: int = _fight_out(session)
	_check(not coordinator.has_active_encounter(), "the watch fought out in %d rounds" % rounds)
	session.record_journal()
	_check(state.marks.get("守夜的武官倒了", 0) == 1 and not state.marks.has("救了一半"), "守夜的武官倒了; 走 not yet said")
	await _settle(tree)
	_check(await MapPlaces.drive_to_zone(tree, site, &"guanbei.fence_gate"), "out of the sheds")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(state.marks.get("救了一半", 0) == 1 and state.marks.get("进得了古冢口", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("走！")), "郭承: 走！ — 救了一半: %s" % [ui.log_lines().slice(-3)])
	_check_guo_home(session, "我回校场")
	session.record_journal()
	_check(state.quests.has("main.chapter6/sneak") and StoryQuestLog.objective(state, quests).begins_with("回马市问大秦剑手卢卡"), "the sneak step done, 卢卡 next: %s" % [StoryQuestLog.objective(state, quests)])
	# By day: the four left in the 枷, the officers back; the cart gone from the 古冢口.
	session.day_clock().set_day_seconds(720 * 60) # TEST-ONLY: noon
	MapPlaces.enter(session, &"guanbei.camp", &"guanbei.camp.market_arrival") # TEST-ONLY: out and back in (the stage is judged on coming onto the map)
	await _settle(tree)
	site = MapPlaces.enter(session, &"guanbei.fence_gate", &"guanbei.fence_gate.steppe_arrival")
	await _settle(tree)
	_check(_count_in(session, &"guanbei.sheds", CORVEE) == 4 and _count_in(session, &"guanbei.fence_gate", OFFICER) == 6 and _count_in(session, &"guanbei.fence_gate", LU_SUN) == 1 and _count_in(session, &"guanbei.sheds", NIGHT_WATCH) == 0, "by day: 老魏、周二牛、陈满仓、马三 still in the 枷, the officers and 吕隼 back (owner Q2): corvee %d officers %d 吕隼 %d watch %d" % [_count_in(session, &"guanbei.sheds", CORVEE), _count_in(session, &"guanbei.fence_gate", OFFICER), _count_in(session, &"guanbei.fence_gate", LU_SUN), _count_in(session, &"guanbei.sheds", NIGHT_WATCH)])
	_check(await MapPlaces.drive_to_zone(tree, site, &"guanbei.sheds") and await MapPlaces.drive(tree, site, MapPlaces.service_spot(site, &"guanbei.sheds.shackles")), "at the posts again")
	shackles = site.service(&"guanbei.sheds.shackles") as ActService
	shackles.interact()
	await _settle(tree)
	_check(ui.log_lines().any(func(line: String) -> bool: return line.contains("救不了第二回")), "the four left: 你救不了第二回")
	var barrow: WorldMapController = await _go_with(tree, session, &"guanbei.barrow_mouth")
	_check(barrow != null and _count_in(session, &"guanbei.cart_stand", TAOIST) == 0 and _count_in(session, &"guanbei.cart_stand", SPENT) == 0 and _count_in(session, &"guanbei.stone_door", OFFICER) == 2, "the cart and its two gone (夜里闹过之后，宫里的车把两个挖不动的接走了); the door still kept by day")
	# D: 吕隼 counts his men; the cart passes once on the steppe; 程朔's 干净; the four home; the manual.
	site = await _go_with(tree, session, &"guanbei.fence_gate")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	_check(state.marks.get("吕隼说了少了四个", 0) == 1 and ui.log_lines().any(func(line: String) -> bool: return line.contains("少了四个")), "吕隼: 少了四个，兵部要我补")
	var lu_sun: NpcRuntimeState = await _beside(tree, session, site, &"guanbei.fence_gate.lu_sun.1")
	_check(_ask(site, lu_sun, "车").any(func(line: String) -> bool: return line.contains("接走了")), "吕隼 on the cart: 把两个挖不动的接走了")
	var steppe: WorldMapController = await _go_with(tree, session, &"guanbei.steppe_road")
	_check(steppe != null and _count_in(session, &"guanbei.steppe_road", PASSING) == 2, "the cart on the road as the player comes back west")
	for second: int in 10:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		if state.marks.get("见过车路过", 0) == 1 and not steppe.scene_running():
			break
	_check(state.marks.get("见过车路过", 0) == 1 and not steppe.scene_running() and ui.log_lines().any(func(line: String) -> bool: return line.contains("宫里的车")) and ui.log_lines().any(func(line: String) -> bool: return line.contains("两个挖不动的今天就接走")) and _count_in(session, &"guanbei.steppe_road", PASSING) == 0, "the cart passes: 让开。宫里的车。／两个挖不动的今天就接走 — and is gone: %s" % [ui.log_lines().slice(-4)])
	var camp2: WorldMapController = await _go_with(tree, session, &"guanbei.camp")
	_check(camp2 != null and _count_in(session, &"guanbei.camp", FREED) == 4, "four home at the camp")
	var family2: NpcRuntimeState = await _walk_to_family(tree, session, camp2)
	_check(_ask(camp2, family2, "民夫").any(func(line: String) -> bool: return line.contains("没在里头")), "a family: 俺家的……没在里头")
	var drill2: WorldMapController = await _go_with(tree, session, &"guanbei.drill")
	var guo2: NpcRuntimeState = await _beside(tree, session, drill2, &"guanbei.drill.guo_cheng.1")
	_check(guo2 != null and drill2.select_npc(guo2.character_id) and drill2.ask_selected("刀谱").any(func(line: String) -> bool: return line.contains("救了四个，也是救")) and not _carried(session, MANUAL).is_empty(), "郭承's manual on this road too, at the drill yard: 救了四个，也是救")
	var hall2: WorldMapController = await _go_with(tree, session, &"guanbei.palace_hall")
	for second: int in 3:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
	var cheng2: NpcRuntimeState = MapPlaces.npc_at(session, &"guanbei.palace_hall.cheng_shuo.1")
	_check(hall2 != null and state.marks.get("程朔知道了", 0) == 1 and state.marks.get("王府干净", 0) == 1 and cheng2 != null and cheng2.has_flag(StringName(NpcMood.FLAG_PREFIX + "clean")) and ui.log_lines().any(func(line: String) -> bool: return line.contains("王府不知道")), "程朔 in his 干净 mood: 夜里的事，王府不知道: %s" % [ui.log_lines().slice(-3)])
	# 章与章之间的衔接: what this chapter played out holds what the next suite's fixture writes.
	# played on into 关北 D (chapter6_done writes those)
	var handoff: Array[String] = StoryFixtures.missing_after_play(session, StoryFixtures.chapter6_site_done.bind(false), ["吕隼说了少了四个", "见过车路过", "得了刀谱", "程朔知道了"], [])
	_check(handoff.is_empty(), "关北 C played (the sneak) leaves what chapter6_site_done(sneak) writes: %s" % [handoff])


## TEST-ONLY: MapPlaces.go_to with 郭承 given time to walk after the player at each door (go.c follow_me():
## he walks into the room the player left by; a passage taken before he arrives would leave him behind,
## as it would a player who runs — the walk here is a test's instant one).
func _go_with(tree: SceneTree, session: WorldSessionController, zone_id: StringName) -> WorldMapController:
	var target: StringName = MapPlaces.map_of(zone_id)
	var map: WorldMapController = session.active_map() as WorldMapController
	if target.is_empty() or map == null:
		return null
	for portal: PortalDefinition in MapPlaces.portal_chain(map.map_id(), target):
		if session.player_runtime().world_location().zone_id != portal.source_zone_id and not await MapPlaces.drive_to_zone(tree, map, portal.source_zone_id):
			return null
		for _frame: int in 400:
			if _count_in(session, portal.source_zone_id, GUO) == 1 or not _guo_follows(session):
				break
			session.advance_npc_heartbeat(0.2) # his walk goes on world time
			await tree.physics_frame
		if not await MapPlaces.take_passage(tree, map, portal.portal_id):
			return null
		map = session.active_map() as WorldMapController
		if map == null or map.map_id() != portal.destination_map_id:
			return null
		await tree.physics_frame
		session.advance_npc_heartbeat(0.2) # the arrival noted (as the next frame does in play) before walking on
	# Already in the room (a scene may hold the player where they arrived): no walk.
	if session.player_runtime().world_location().zone_id != zone_id and not await MapPlaces.drive_to_zone(tree, map, zone_id):
		return null
	return map


## DECISIONS「郭承回校场」: as chapter 6's 工地 ends 郭承 says his line, follows no more and is back at the
## 校场's drill yard, on its own map.
func _check_guo_home(session: WorldSessionController, line: String) -> void:
	var ui: SharedGameplayUI = session.shared_ui()
	var guo: NpcRuntimeState = null
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.definition().definition_id == GUO:
				guo = npc
	_check(
		guo != null and not guo.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER) and guo.world_location().zone_id == &"guanbei.drill"
		and guo.world_location().map_id == &"guanbei.palace_court" and session.player_runtime().state.marks.get("郭承回了校场", 0) == 1
		and ui.log_lines().any(func(said: String) -> bool: return said.contains(line)),
		"郭承 back at the 校场, following no more (%s): %s" % ["none" if guo == null else String(guo.world_location().zone_id), ui.log_lines().slice(-3)],
	)


func _guo_follows(session: WorldSessionController) -> bool:
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.definition().definition_id == GUO and npc.has_flag(NpcDefinition.FLAG_FOLLOWS_PLAYER):
				return true
	return false


## TEST-ONLY: 郭承 given time to walk after the player into `zone_id` (his walk goes on world time).
func _wait_for_guo(tree: SceneTree, session: WorldSessionController, zone_id: StringName) -> bool:
	for _frame: int in 400:
		if _count_in(session, zone_id, GUO) == 1:
			return true
		session.advance_npc_heartbeat(0.2)
		await tree.physics_frame
	return false


## TEST-ONLY: the fight runs on without the player's hand until it is over.
func _fight_out(session: WorldSessionController) -> int:
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 1500:
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	return rounds


## TEST-ONLY: a character grown to the sixth chapter's arrival exploring on the way (DECISIONS「主线必打的仗」:
## 11625 on the main story alone, 17432 exploring), 柳家拳 empty-handed, fights the fight out with the helpers.
func _full(player: WorldPlayerRuntimeState) -> void:
	Grown.grow(player.state, 17432)


## The old fixed offset put the player inside a seated herdsman. Walk
## up to the family from the open side of the fire and back out on foot.
func _walk_to_family(tree: SceneTree, session: WorldSessionController, camp: WorldMapController) -> NpcRuntimeState:
	# Ask the family member facing the road. The others sit inside the
	# group of returning workers when all eight make it home.
	var family := MapPlaces.npc_at(session, &"guanbei.camp.family.3")
	_check(camp != null and family != null, "family by the campfire")
	if camp == null or family == null:
		return null
	var at := camp.npc_rest_position(family.character_id)
	var road := camp.resolve_spawn_marker(&"guanbei.camp.market_arrival").global_position
	var spot := MapPlaces.spot(camp, family.world_location().zone_id, Vector2(at.x, road.y), 28.0)
	_check(spot.is_finite() and await MapPlaces.drive(tree, camp, spot), "walk up to the family past the seated herdsman")
	await _settle(tree)
	session.advance_npc_heartbeat(0.5)
	await _settle(tree)
	return family


func _beside(tree: SceneTree, session: WorldSessionController, map: WorldMapController, point_id: StringName, offset: Vector2 = Vector2(0, 56)) -> NpcRuntimeState:
	var npc: NpcRuntimeState = MapPlaces.npc_at(session, point_id)
	var body: Node2D = null if npc == null else map.runtime_body_for_character(npc.character_id)
	_check(npc != null and body != null and map.place_player(npc.world_location().zone_id, body.global_position + offset), "TEST-ONLY: beside %s" % point_id)
	await _settle(tree)
	session.advance_npc_heartbeat(0.5)
	await _settle(tree)
	return npc


func _ask(map: WorldMapController, npc: NpcRuntimeState, topic: String) -> Array[String]:
	if npc == null or not map.select_npc(npc.character_id):
		return []
	return map.ask_selected(topic)


## The instance id of the first of `definition_id` the player carries ("" when none).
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


func _session(tree: SceneTree, gender: StringName) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("关北", gender)
	session.deterministic_combat_seed = true
	session.deterministic_npc_seed = true
	session.deterministic_world_interaction_seed = true
	tree.root.add_child(session)
	for frame: int in 4:
		await tree.process_frame
	session.set_process(false)
	session.configure_npc_ambience_random_source(SouthRoad.Still.new()) # TEST-ONLY: nobody chats or wanders
	return session


func _settle(tree: SceneTree) -> void:
	for frame: int in 4:
		await tree.physics_frame
	await tree.process_frame


func _check(ok: bool, label: String) -> void:
	_count += 1
	if not ok:
		_failures.append(label)
