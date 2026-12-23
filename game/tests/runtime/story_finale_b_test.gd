extends RefCounted

## 终章 B 湖底 (owner's plan build/plans/终章_计划.md, 2026-11-08「按推荐的做」; DECISIONS「终章 B」), from A's end
## (StoryFixtures.finale_dived: the night, 下了决战, the dive, 终章下了湖底), each end ending on the hand-over to C's
## fixture (finale_ended); the earlier chapters' choices TEST-ONLY marks; a character grown to
## 15 万 exp fights each fight out on 自动, empty-handed (how hard it is for the main story's own, sword in
## hand and every beat ordered: boss_strength_finale_test / boss_strength_demon_test):
## - The data: main.finale's eight steps, 侮天鬼's four forms (stronger without the robe, stronger grown),
##   the keepers' 穿灵, 璃虹's feather, the services of the 封坛.
## - 灭 (seal kept, 旋芒 in hand, 安妮儿 with the robe, every 帮手, 能灭它): the 冰龙厅 — 商玦's two lines,
##   the dragons on his four, 冯策 beside; 商玦 down; the pool asked first; the 封坛 with 安妮儿; 穿灵 drawn
##   now (asked first), kept by as the player's hands are empty (柳家拳; into the hand that holds a
##   sword: the armed run), the robe's form; down; 钉下去 asked first — 旋芒, the robe, the nail, 璃虹 out of the
##   ice: 侮天鬼灭了; up at dawn to the lakeside, home next.
## - 再封 (the sword drawn in 第八章, 冰龙 beaten, 瑷伦 called, 萧辟尘 with 旋芒, 南危水): his four come at
##   the player; the grown form with the robe (瑷伦's); 钉下去 says only a seal; 瑷伦 on 留下, 穿灵 given her:
##   瑷伦留在了冰里, the seal option, 再封了侮天鬼; her figure in the ice once one comes again.
## - 你自己: on a ledger with nobody to stay, 璃虹 on 留下 says 或者是你, and 我留下 is the player's.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const Grown := preload("res://tests/support/grown_character.gd")
const GROWN_EXP: int = 150000
const SWORD: StringName = &"native:village/soul_impaler"
const XUANMANG: StringName = &"native:lancheng/xuanmang"
const FEATHER: StringName = &"native:village/lihong_feather"
const FLAME: StringName = &"native:village/black_flame"
const BLADE: StringName = &"es2:obj/weapon/blade"
const KNIFE: StringName = &"es2:d/green/npc/obj/knife"
const HALL: StringName = &"village.lakebottom2"
const ALTAR: StringName = &"village.seal_altar"
const TABLE: Array[String] = ["霍铮回了寨", "关北的骑兵欠你一阵", "大秦人留下了", "冰龙倒了", "冯策随你下湖", "宝衣给了安妮儿", "替南危水保密", "卫沧澜出了尚书府", "瑷伦守到决战", "带走了宝衣"]

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	for kind: String in ["slay", "seal", "self", "armed", "sheathed", "own", "own in the bag"]:
		var session: WorldSessionController = await _session(tree)
		match kind:
			"slay": await _test_slay(tree, session)
			"seal": await _test_seal(tree, session)
			"self": await _test_self(tree, session)
			"armed": await _test_pull_armed(tree, session)
			"sheathed": await _test_pull_armed(tree, session, false)
			"own": await _test_pull_with_own_weapon(tree, session)
			"own in the bag": await _test_pull_with_own_weapon(tree, session, false)
		session.free()
		await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var quest: StoryQuestDefinition = catalog.story_quest(&"main.finale")
	_check(quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id) == [&"lake", &"gather", &"shore", &"hall", &"depths", &"demon", &"end", &"home"], "main.finale: eight steps")
	var end: StoryQuestDefinition.Step = quest.step(&"end")
	_check(end.options.size() == 6 and end.option(&"slay") != null and end.option(&"seal_self") != null and end.options.slice(1).all(func(option: StoryQuestDefinition.Option) -> bool: return option.reward.marks == ["再封了侮天鬼"]), "灭, or five ways to seal it again (each marks 再封了侮天鬼)")
	var forms: Array = [&"native.npc.wutian_gui", &"native.npc.wutian_gui_blazing", &"native.npc.wutian_gui_grown", &"native.npc.wutian_gui_grown_blazing"]
	# DECISIONS「侮天鬼的黑焰」「成长曲线 C」: the four forms share exp and skills and differ in how hard
	# the flame hits (`apply` damage): 宝衣 in the room a step less, a 穿灵 pulled in 第八章 a step more;
	# their kee was set apart so the fist build reaches each band (the two middle forms alike).
	# The fights are boss_strength_demon_test's.
	var kee: Array = forms.map(func(id: StringName) -> int: return catalog.npc(id).resource_overrides().vitality().maximum())
	_check(kee.all(func(value: int) -> bool: return value > 0) and kee[1] == kee[2], "侮天鬼: kee for each form, the two middle ones alike %s" % [kee])
	var damage: Array = forms.map(func(id: StringName) -> int: return catalog.npc(id).authored_combat_facts().apply_value(&"damage"))
	_check(damage[0] < damage[1] and damage[1] == damage[2] and damage[2] < damage[3], "侮天鬼: the robe a step less, the pull a step more: %s" % [damage])
	# DECISIONS「侮天鬼的黑焰」「成长曲线 C」: the 黑焰 stays a whip, and strikes as its own 黑焰鞭影 —
	# quick strokes only (a whip's 抽 is 虚, which met a fist's 快 whenever it stood apart), mapped at
	# raw 1, so its power is the whip's.
	var lash: SkillDefinition = catalog.skill(&"black-flame-lash")
	var strokes: Array[CombatActionDefinition] = [] if lash == null or lash.action_set() == null else lash.action_set().actions()
	_check(not strokes.is_empty() and strokes.all(func(stroke: CombatActionDefinition) -> bool: return stroke.tag == CombatMoveTags.QUICK and stroke.damage_percent == 0), "黑焰鞭影: quick strokes only, none with a damage percent")
	_check(forms.all(func(id: StringName) -> bool: return catalog.npc(id).skill_map().get(&"whip", &"") == &"black-flame-lash" and catalog.npc(id).skill_levels().any(func(level: NpcSkillLevelDefinition) -> bool: return level.skill_id == &"black-flame-lash" and level.raw_level == 1)), "侮天鬼: each form's whip is 黑焰鞭影, at 1")
	_check(forms.all(func(id: StringName) -> bool: return catalog.npc(id).talk().inquiry_topics().is_empty()), "妖魔不解释: no topics")
	# DECISIONS「侮天鬼的黑焰」: each form wields its 黑焰, a part of it that cannot leave its hand and
	# goes when it does.
	var flame: ItemContentDefinition = catalog.item(FLAME)
	_check(flame != null and flame.no_drop and flame.goes_with_owner() and flame.weapon_definition() != null and flame.weapon_definition().skill_type == &"whip", "黑焰: a whip that cannot be dropped and goes with its owner")
	_check(forms.all(func(id: StringName) -> bool: return catalog.npc(id).loadout_entries().any(func(entry: NpcLoadoutEntry) -> bool: return entry.item_definition_id == FLAME and entry.equipment_intent == NpcLoadoutEntry.EquipmentIntent.WIELD_PRIMARY)), "侮天鬼: each form wields its 黑焰")
	var sword: ItemContentDefinition = catalog.item(SWORD)
	_check(sword.give_to.has(&"native.npc.elon_altar") and sword.give_to.has(&"native.npc.lihong"), "穿灵 can be given to a keeper")
	for id: StringName in [&"village.seal_altar.face", &"village.seal_altar.nail"]:
		_check(catalog.service(id) != null, "%s" % id)


func _test_slay(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_ledger(session, "self", "expose", false, ["霍铮回了寨", "关北的骑兵欠你一阵", "大秦人留下了", "冯策随你下湖", "宝衣给了安妮儿", "替南危水保密", "能灭它"])
	var quest: StoryQuestDefinition = GameContent.catalog().story_quest(&"main.finale")
	_check(StoryQuestLog.current_step(state, quest).step_id == &"hall", "after the dive: the 冰龙厅 next")
	var hall: WorldMapController = MapPlaces.enter(session, HALL, &"village.lakebottom2.pool_return") # TEST-ONLY
	await _settle(tree)
	await _until_fight(tree, session, hall)
	_check(_said(ui.log_lines(), "五千年的头") and _said(ui.log_lines(), "白鳞冰龙") and _said(ui.log_lines(), "还债"), "商玦's two lines; the dragons fall on his four")
	_check(_first(session, HALL, &"native.npc.niling_taoist_lake") == null and _first(session, HALL, &"native.npc.feng_ce_lakebottom") != null and _first(session, HALL, &"native.npc.yulan_tianwu_lakebottom") == null and _first(session, HALL, &"native.npc.xiao_pichen_lakebottom") == null, "no 道士 left standing; 冯策 beside; 旋芒 in hand, nobody else called (DECISIONS「主线必打的仗」)")
	await _fight_out(tree, session, hall)
	session.record_journal()
	_check(state.marks.get("商玦倒了", 0) == 1 and StoryQuestLog.current_step(state, quest).step_id == &"depths", "商玦 down: down the pool next")
	var altar: WorldMapController = await _dive(tree, session, hall)
	_check(altar != null and _first(session, ALTAR, &"native.npc.annie_altar") != null and _first(session, ALTAR, &"native.npc.elon_altar") == null, "the 封坛: 安妮儿 with the robe")
	await _act(tree, altar, &"village.seal_altar.face")
	_check(_said(_recent(ui), "钉还钉着"), "迎上去 on the kept ledger: the nail first")
	await _act(tree, altar, &"village.seal_altar.pull")
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("当场成形"), "穿灵 drawn now: asked first")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_check(session.player_held_item_ids().has(SWORD) and state.marks.get("侮天鬼成形", 0) == 1 and _said(_recent(ui), "宝衣的下摆一展"), "the sword in hand; it takes shape, the robe holds its flame")
	# DECISIONS「穿灵在手」「成长曲线 C」: 穿灵 goes into a swordsman's hand (_test_pull_armed); this
	# character fights with 柳家拳 enabled, its hands empty, and they stay empty for the fight that
	# follows (the bag cannot be opened in it): 穿灵 is kept by.
	_check(state.equipment.primary_weapon() == null and state.equipment.secondary_weapon() == null and _said(_recent(ui), "空着手迎上去") and not _said(_recent(ui), "穿灵握在你手里"), "empty-handed, 穿灵 kept by and the hands left free before 侮天鬼 comes")
	_check(_first(session, ALTAR, &"native.npc.wutian_gui") != null and _first(session, ALTAR, &"native.npc.wutian_gui_blazing") == null, "the form the robe faces")
	var demon: NpcRuntimeState = _first(session, ALTAR, &"native.npc.wutian_gui")
	var held: EquippedWeaponRef = null if demon == null else demon.character_state.equipment.primary_weapon()
	_check(held != null and held.weapon_id == FLAME, "侮天鬼 comes with its 黑焰 in hand")
	await _until_fight(tree, session, altar)
	await _fight_out(tree, session, altar)
	session.record_journal()
	_check(state.marks.get("侮天鬼倒了", 0) == 1 and StoryQuestLog.current_step(state, quest).step_id == &"end", "侮天鬼 down: the last stroke next")
	_check(altar.floor_items.floor_item_of(FLAME, ALTAR).is_empty() and not session.player_held_item_ids().has(FLAME), "its 黑焰 went with it: nothing on the floor of the 封坛")
	await _act(tree, altar, &"village.seal_altar.nail")
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("灭了它") and ui.confirm_prompt.message.text.contains("就烧成灰了") and ui.confirm_prompt.message.text.contains("留下"), "钉下去 asked first, both sides' cost said (主线修补 A)")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	session.record_journal()
	var said: Array[String] = _recent(ui, 20)
	_check(_said(said, "你拔出旋芒") and _said(said, "宝衣的下摆一展") and _said(said, "头裂开了") and _said(said, "璃虹从冰里走出来"), "旋芒, the robe, the nail; 璃虹 out of the ice (%s)" % [said])
	_check(state.marks.get("侮天鬼灭了", 0) == 1 and StoryQuestLog.took(state, quest, &"slay") and DeedLog.done(state, "在玉螺湖底灭了侮天鬼"), "侮天鬼灭了: the option and the deed")
	_check(_said(said, "化成了灰") and state.marks.get("宝衣烧了", 0) == 1, "the robe burns with the last flame: 宝衣烧了 (主线修补 A)")
	await _act(tree, altar, &"village.seal_altar.pool")
	await _settle(tree)
	session.record_journal()
	_check(session.active_map().map_id() == &"village.main" and session.day_phase_id() == &"dawn" and state.marks.get("终章上了岸", 0) == 1 and StoryQuestLog.current_step(state, quest).step_id == &"home", "up at dawn to the lakeside; home next")
	# 章与章之间的衔接: what this package played out holds what C's fixture writes (but for the earlier
	# chapters' choices, which _ledger() sets, TEST-ONLY).
	# the suite's choices at the 封坛; the 三器 the suite gives as ChapterStart.carried does
	var handoff: Array[String] = StoryFixtures.missing_after_play(session, StoryFixtures.finale_ended.bind("slay", "self", "expose", false), TABLE + ["能灭它", "宝衣烧了"], [ChapterStart.IMPALER, ChapterStart.XUANMANG, ChapterStart.FEATHER])
	_check(handoff.is_empty(), "终章 B played (灭) leaves what finale_ended(slay) writes: %s" % [handoff])


## DECISIONS「穿灵在手」「成长曲线 C」: a swordsman (封山剑法, nothing enabled on unarmed) who draws 穿灵 at
## the 封坛 on the 查清 ledger holds it for the fight — with 旋芒 in hand (`armed`: 旋芒 goes back into
## the bag) or having put the sword away first (`sheathed`: empty hands are not a fist art's).
func _test_pull_armed(tree: SceneTree, session: WorldSessionController, armed: bool = true) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var how: String = "armed" if armed else "sheathed"
	_ledger(session, "self", "expose", false, ["宝衣给了安妮儿", "能灭它"])
	state.skills.unmap_skill(&"unarmed") # TEST-ONLY: a swordsman, no fist art enabled
	Grown.grow(state, GROWN_EXP, 50, true)
	state.marks["回到了湖底"] = 1 # TEST-ONLY: down the pool after 商玦 (_test_slay plays it)
	var altar: WorldMapController = MapPlaces.enter(session, ALTAR, &"village.seal_altar.pool_arrival") # TEST-ONLY
	await _settle(tree)
	var xuanmang: StringName = _carried(altar, XUANMANG)
	if armed:
		_check(not xuanmang.is_empty() and session.wield_player_item(xuanmang).succeeded and state.equipment.primary_weapon() != null and state.equipment.primary_weapon().weapon_id == XUANMANG, "armed: 旋芒 in hand at the 封坛")
	else:
		_check(not xuanmang.is_empty() and state.equipment.primary_weapon() == null and state.skills.mapped_skill(&"unarmed").is_empty() and state.skills.mapped_skill(&"sword") == &"fonxansword", "sheathed: a swordsman with nothing in hand at the 封坛")
	await _act(tree, altar, &"village.seal_altar.pull")
	_check(ui.is_asking(), "%s: 穿灵 drawn now, asked first" % how)
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	var wielded: EquippedWeaponRef = state.equipment.primary_weapon()
	_check(wielded != null and wielded.weapon_id == SWORD and _said(_recent(ui), "穿灵握在你手里") and not _said(_recent(ui), "空着手迎上去") and not _carried(altar, XUANMANG).is_empty(), "%s: 穿灵 in hand before 侮天鬼 comes, 旋芒 in the bag" % how)


## DECISIONS「穿灵在手」: who knows another kind of weapon better than the sword fights with it: 穿灵 is
## kept by (until 2026-12-23 it took the blade's place, 剑法 0, and every such fight was lost). With the
## blade put away (`held` false) it is drawn, the best of those in the bag: the bag cannot be opened in
## the fight that follows.
func _test_pull_with_own_weapon(tree: SceneTree, session: WorldSessionController, held: bool = true) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_ledger(session, "self", "expose", false, ["宝衣给了安妮儿", "能灭它"])
	Grown.grow(state, GROWN_EXP, 50, true)
	state.marks["回到了湖底"] = 1 # TEST-ONLY: down the pool after 商玦 (_test_slay plays it)
	# TEST-ONLY: 镇远镖局's blade where the swordsman's art was; their 柳家拳 stays enabled, a blade is held.
	var level: int = state.skills.raw_level(&"sword")
	state.skills.unmap_skill(&"sword")
	state.skills.set_raw_level(&"sword", 0)
	state.skills.set_raw_level(&"blade", level)
	var altar: WorldMapController = MapPlaces.enter(session, ALTAR, &"village.seal_altar.pool_arrival") # TEST-ONLY
	await _settle(tree)
	if not held:
		altar.give_new_item_to_player(KNIFE) # TEST-ONLY: a 菜刀, which hits less hard
	var blade: StringName = altar.give_new_item_to_player(BLADE) # TEST-ONLY
	if held:
		_check(level > 0 and session.wield_player_item(blade).succeeded and _in_hand(state) == BLADE, "a blade in hand at the 封坛, 刀法 %d" % level)
		var sword_type: StringName = GameContent.catalog().item(SWORD).weapon_skill_type
		_check(sword_type == &"sword" and CombatPowerRules.knows_held_weapon_better(state, sword_type), "the blade is known better than the sword")
		state.skills.set_raw_level(&"sword", level) # TEST-ONLY
		_check(not CombatPowerRules.knows_held_weapon_better(state, sword_type), "known no better: 穿灵 would take its place")
		state.skills.set_raw_level(&"sword", 0) # TEST-ONLY
	else:
		state.skills.unmap_skill(&"unarmed") # TEST-ONLY: no fist art enabled either
		_check(_in_hand(state).is_empty() and not CombatPowerRules.trained_bare_hands(state) and not _carried(altar, XUANMANG).is_empty(), "two blades and a sword in the bag, nothing in hand")
	await _act(tree, altar, &"village.seal_altar.pull")
	_check(ui.is_asking(), "the blade: 穿灵 drawn now, asked first")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_check(_in_hand(state) == BLADE and session.player_held_item_ids().has(SWORD) and state.marks.get("侮天鬼成形", 0) == 1, "the blade still in hand when 侮天鬼 comes, 穿灵 in the bag")
	_check(_said(_recent(ui), "握紧自己的兵器迎上去") and not _said(_recent(ui), "穿灵握在你手里") and not _said(_recent(ui), "空着手迎上去"), "and told so")


func _in_hand(state: CharacterState) -> StringName:
	var held: EquippedWeaponRef = state.equipment.primary_weapon()
	return &"" if held == null else held.weapon_id


func _test_seal(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_ledger(session, "xiao", "deal", true, ["冰龙倒了", "瑷伦守到决战", "叫来了瑷伦", "替南危水保密"])
	var quest: StoryQuestDefinition = GameContent.catalog().story_quest(&"main.finale")
	var hall: WorldMapController = MapPlaces.enter(session, HALL, &"village.lakebottom2.pool_return") # TEST-ONLY
	await _settle(tree)
	await _until_fight(tree, session, hall)
	_check(_said(ui.log_lines(), "四个黑冠道士") and _first(session, HALL, &"native.npc.feng_ce_lakebottom") == null and _first(session, HALL, &"native.npc.xiao_pichen_lakebottom") != null, "the dragons beaten: his four come; no 冯策 on this ledger; 萧辟尘, who pulled 旋芒, beside the player (DECISIONS「主线必打的仗」)")
	await _fight_out(tree, session, hall)
	session.record_journal()
	_check(state.marks.get("商玦倒了", 0) == 1, "商玦 and his four down")
	var altar: WorldMapController = await _dive(tree, session, hall)
	for npc_id: StringName in [&"native.npc.elon_altar", &"native.npc.xiao_pichen_altar", &"native.npc.nan_weishui_altar", &"native.npc.lihong_finale"]:
		_check(_first(session, ALTAR, npc_id) != null, "%s at the 封坛" % npc_id)
	await _act(tree, altar, &"village.seal_altar.face")
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("三百年"), "迎上去 asked first")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_check(_first(session, ALTAR, &"native.npc.wutian_gui_grown") != null and _said(_recent(ui), "宝衣的下摆一展"), "grown, the robe 瑷伦's")
	await _until_fight(tree, session, altar)
	await _fight_out(tree, session, altar)
	session.record_journal()
	await _act(tree, altar, &"village.seal_altar.nail")
	_check(not ui.is_asking() and _said(_recent(ui), "只能再封") and _said(_recent(ui), "问他们「留下」"), "钉下去: only a seal; ask them")
	var elon: NpcRuntimeState = _first(session, ALTAR, &"native.npc.elon_altar")
	_check(elon != null and altar.select_npc(elon.character_id) and _said(altar.ask_selected("留下"), "把穿灵给我"), "瑷伦 on 留下")
	var rule: NpcObjectRule = elon.definition().dealings().object_rules[2]
	_check(rule.item == SWORD and rule.ask.contains("再封") and rule.mark_giver == "瑷伦留在了冰里", "giving her 穿灵 is asked first")
	var given: ItemHandlingResult = altar.give_to_selected(_carried(altar, SWORD))
	await _settle(tree)
	if ui.is_asking():
		ui.confirm_prompt.confirm_button.pressed.emit()
		await _settle(tree)
	session.record_journal()
	_check(given.done() and state.marks.get("瑷伦留在了冰里", 0) == 1 and not session.player_held_item_ids().has(SWORD), "穿灵 hers: 瑷伦留在了冰里")
	_check(StoryQuestLog.took(state, quest, &"seal_elon") and state.marks.get("再封了侮天鬼", 0) == 1 and DeedLog.done(state, "在玉螺湖底再封了侮天鬼，瑷伦留在了冰里"), "the seal option, its mark and deed")
	await _act(tree, altar, &"village.seal_altar.pool")
	await _settle(tree)
	_check(session.active_map().map_id() == &"village.main", "up to the lakeside")
	# Nobody kept the shore on this ledger: the 鬼卒 waiting there come at the player as they surface.
	var shore: WorldMapController = session.active_map() as WorldMapController
	await _until_fight(tree, session, shore)
	_check(_first(session, &"village.lakeside", &"native.npc.hell_runner_finale") != null, "the 鬼卒 nobody kept wait on the shore")
	await _fight_out(tree, session, shore)
	MapPlaces.enter(session, ALTAR, &"village.seal_altar.pool_arrival") # TEST-ONLY: down again
	await _settle(tree)
	_check(_first(session, ALTAR, &"native.npc.elon_ice") != null and _first(session, ALTAR, &"native.npc.elon_altar") == null, "瑷伦 in the ice now")
	_check(_first(session, ALTAR, &"native.npc.nan_weishui_altar") == null and _first(session, ALTAR, &"native.npc.xiao_pichen_altar") == null and _first(session, ALTAR, &"native.npc.nan_weishui_ice") == null, "the others gone home; only who stayed is in the ice")
	# the suite's choices at the 封坛; the 三器 the suite gives as ChapterStart.carried does
	var handoff: Array[String] = StoryFixtures.missing_after_play(session, StoryFixtures.finale_ended.bind("seal_elon", "xiao", "deal", true), TABLE + ["能灭它", "宝衣烧了"], [ChapterStart.IMPALER, ChapterStart.XUANMANG, ChapterStart.FEATHER])
	_check(handoff.is_empty(), "终章 B played (瑷伦 stays) leaves what finale_ended(seal_elon) writes: %s" % [handoff])


func _test_self(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_ledger(session, "self", "deal", true, ["冰龙倒了", "带走了宝衣", "瑷伦守到决战", "叫来了瑷伦"], true)
	var quest: StoryQuestDefinition = GameContent.catalog().story_quest(&"main.finale")
	var altar: WorldMapController = MapPlaces.enter(session, ALTAR, &"village.seal_altar.pool_arrival") # TEST-ONLY
	await _settle(tree)
	var lihong: NpcRuntimeState = _first(session, ALTAR, &"native.npc.lihong_finale")
	_check(lihong != null and altar.select_npc(lihong.character_id), "璃虹 come down")
	if lihong == null:
		return
	# DECISIONS「主线卡死点」: the last one who may be asked, when nobody else can stay.
	_check(altar.attack_selected().outcome != CombatSliceInitiationResult.Outcome.COMPLETED and not session.combat_encounter_coordinator().has_active_encounter() and _said(_recent(ui), "你下不去手"), "she is not to be fought")
	lihong.set_life_status(CharacterRuntimeLifeStatus.Value.DEAD) # TEST-ONLY: as a save from before has her
	lihong.set_exists_in_map(false)
	_check(MapPlaces.enter(session, HALL, &"village.lakebottom2.pool_return") != null, "TEST-ONLY: up to the 冰龙厅, and down again")
	await _settle(tree)
	altar = MapPlaces.enter(session, ALTAR, &"village.seal_altar.pool_arrival") # TEST-ONLY
	await _settle(tree)
	lihong = _first(session, ALTAR, &"native.npc.lihong_finale")
	_check(lihong != null and lihong.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE and altar.select_npc(lihong.character_id), "killed in an older save, she stands there again")
	if lihong == null:
		return
	_check(_said(altar.ask_selected("我留下"), "你在说什么"), "我留下 before she says it: nothing")
	_check(_said(altar.ask_selected("留下"), "或者是你") and state.marks.get("璃虹说了或者是你", 0) == 1, "璃虹 on 留下: 或者是你")
	_check(_said(altar.ask_selected("我留下"), "好") and state.marks.get("你留在了冰里", 0) == 1, "我留下: the player stays")
	session.record_journal()
	_check(StoryQuestLog.took(state, quest, &"seal_self") and state.marks.get("再封了侮天鬼", 0) == 1, "the seal option of one's own")
	var elon: NpcRuntimeState = _first(session, ALTAR, &"native.npc.elon_altar")
	_check(elon != null and altar.select_npc(elon.character_id), "瑷伦 still there")
	if elon != null:
		altar.give_to_selected(_carried(altar, SWORD))
		await _settle(tree)
		_check(state.marks.get("瑷伦留在了冰里", 0) == 0 and session.player_held_item_ids().has(SWORD), "once the player stayed, no one else stays: 穿灵 refused")


## A's end (StoryFixtures.finale_dived: the night and the dive done), or with `fought` 侮天鬼 already down
## (finale_fought), the choices' marks; the swords and the feather in hand as the ledger has them.
func _ledger(session: WorldSessionController, who: String, side: String, pulled: bool, marks: Array, fought: bool = false) -> void:
	if fought:
		StoryFixtures.finale_fought(session, who, side, pulled)
	else:
		StoryFixtures.finale_dived(session, who, side, pulled)
	var state: CharacterState = session.player_runtime().state
	for mark: String in TABLE:
		state.marks.erase(mark) # TEST-ONLY
	for mark: String in marks:
		state.marks[mark] = 1 # TEST-ONLY
	var map: WorldMapController = session.active_map() as WorldMapController
	if who == "self":
		map.give_new_item_to_player(XUANMANG) # TEST-ONLY
	if pulled:
		map.give_new_item_to_player(SWORD) # TEST-ONLY
	else:
		map.give_new_item_to_player(FEATHER) # TEST-ONLY
	session.day_clock().set_day_seconds(80000) # TEST-ONLY: the night of the battle (A's 等到天黑)
	# TEST-ONLY: a character grown well past the finale's arrival (DECISIONS「主线必打的仗」: 37275 on the main
	# story alone, 52294 exploring on the way), 柳家拳 empty-handed on 自动 (ES2's courage gate): at 8 万 it
	# lost to 商玦 and his four; the fights are fought out as they come.
	Grown.grow(state, GROWN_EXP)
	session.record_journal()


func _until_fight(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	for second: int in 30:
		if coordinator.has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		map.hostilities.process_pending_aggression()
	_check(coordinator.has_active_encounter(), "a fight opens on %s" % map.map_id())


func _fight_out(tree: SceneTree, session: WorldSessionController, map: WorldMapController) -> void:
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	coordinator.set_manual_turns(false) # TEST-ONLY
	BattlePace.after_knockout = BattlePace.AfterKnockout.FINISH
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 3000:
		coordinator.advance_scheduler(1.0)
		rounds += 1

	BattlePace.after_knockout = BattlePace.AfterKnockout.ASK
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)
	_check(not coordinator.has_active_encounter(), "the fight on %s over in %d rounds" % [map.map_id(), rounds])


func _dive(tree: SceneTree, session: WorldSessionController, hall: WorldMapController) -> WorldMapController:
	var ui: SharedGameplayUI = session.shared_ui()
	await _act(tree, hall, &"village.lakebottom2.pool")
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("去见它"), "the pool asked first")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	session.record_journal()
	_check(session.active_map().map_id() == &"village.seal_chamber" and session.player_runtime().state.marks.get("回到了湖底", 0) == 1, "down to the 封坛")
	return session.active_map() as WorldMapController


func _act(tree: SceneTree, map: WorldMapController, service_id: StringName) -> void:
	var service: ActService = map.service(service_id) as ActService
	var reached: bool = service != null and await MapPlaces.drive(tree, map, MapPlaces.service_spot(map, service_id)) and service.in_reach()
	_check(reached, "within reach of %s" % service_id)
	if reached:
		service.interact()
	await _settle(tree)


func _carried(map: WorldMapController, definition_id: StringName) -> StringName:
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, map.session.player_runtime().character_id)
	for item_id: StringName in map.inventory_state().direct_children(holder):
		var item: ItemInstance = map.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			return item_id
	return &""


func _recent(ui: SharedGameplayUI, count: int = 12) -> Array[String]:
	var lines: Array[String] = ui.log_lines()
	return lines.slice(maxi(0, lines.size() - count))


func _said(lines: Array, part: String) -> bool:
	return lines.any(func(line: String) -> bool: return line.contains(part))


func _first(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> NpcRuntimeState:
	var map: WorldMapController = session.world_map_of(MapPlaces.map_of(zone_id))
	if map == null:
		return null
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.exists_in_map and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD and npc.world_location().zone_id == zone_id and NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id:
			return npc
	return null


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("终章", CharacterState.GENDER_MALE)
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


func _check(condition: bool, message: String) -> void:
	_count += 1
	if not condition:
		_failures.append(message)
