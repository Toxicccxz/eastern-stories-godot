extends RefCounted

## 师娘彩蛋第二批 Z2 (计划 build/plans/师娘彩蛋_第二批_计划.md §3.2–§3.5, owner 2026-12-04; DECISIONS
## 「温芦雪与第八招」): the 振远镖局's back yard behind its south door, the 账房 and the 厢房; 温芦雪,
## who keeps the books and watches the posts from her window; the line 镖局的后院 — 练刀 at the
## posts (to one grown, of 振远, the blade at 40: she calls them in), 「春风拂人醉」 (she will feed
## them), her three rounds (feints only, her own mark, not the school's first lesson), 「第八招」
## (「长亭送人远」). The 「成年」 condition shared by the three families' 师娘 lines.
## TEST-ONLY fixtures, each marked where used: the player's family, skills, experience and kee,
## the ambience source, where the player stands.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const WEN: StringName = &"native.npc.wen_luxue"
const POSTS: StringName = &"cloud.biaoju_yard.posts"
const QUEST: StringName = &"region.biaoju_yard"
const SPRING: StringName = &"spring-blade"
const MET: String = "见过温芦雪"
const FEED: String = "温芦雪要喂招"
const FED: String = "和温芦雪拆过招"
const TAUGHT: String = "学了长亭送人远"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	var session: WorldSessionController = await _session(tree)
	await _test_line(tree, session)
	session.free()
	await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	# 「成年」: one condition, the experience pacing.json makes eighteen at; both 师娘 lines ask it.
	# Or the mark that row leaves: a death takes exp back and no year (DECISIONS「师娘线修补一」成年看年龄).
	var grown: int = -1
	var kept: String = ""
	var pacing: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/common/pacing.json"))
	for row: Dictionary in pacing["pacing"]["player_age_by_exp"]:
		if int(row["age"]) == 18:
			grown = int(row["exp"])
			kept = String(row.get("mark", ""))
	var shared: JournalEntryDefinition = catalog.conditions().get("shiniang.grown")
	_check(shared != null and shared.when == JournalEntryDefinition.When.ANY and shared.parts.size() == 2 and shared.parts[0].when == JournalEntryDefinition.When.EXP_AT_LEAST and shared.parts[0].amount == grown and grown > 0, "shiniang.grown: the experience of eighteen (%d)" % grown)
	_check(shared != null and shared.parts.size() == 2 and shared.parts[1].when == JournalEntryDefinition.When.MARK and shared.parts[1].key == kept and not kept.is_empty(), "shiniang.grown: or the mark eighteen leaves (%s)" % kept)
	var records: Dictionary = {}
	for record: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/story/conditions.json"))["conditions"]:
		records[record.get("id", "")] = record
	_check(_refers(records.get("rain.welcome"), "shiniang.grown") and _refers(records.get("zhenyuan.wen_welcome"), "shiniang.grown"), "沈疏雨's gate and 温芦雪's window both ask 「shiniang.grown」")
	var welcome: JournalEntryDefinition = catalog.conditions().get("zhenyuan.wen_welcome")
	_check(welcome != null and welcome.when == JournalEntryDefinition.When.ALL and welcome.parts.size() == 3, "zhenyuan.wen_welcome: three things asked")
	_check(welcome.parts[1].when == JournalEntryDefinition.When.FAMILY and welcome.parts[2].when == JournalEntryDefinition.When.SKILL_AT_LEAST and welcome.parts[2].key == "spring-blade" and welcome.parts[2].amount == 40, "of 振远, 春风快意刀 at 40")
	# Her, and where she sits.
	var wen: NpcDefinition = catalog.npc(WEN)
	_check(wen != null and wen.display_name == "温芦雪" and wen.hooks().always_kept, "温芦雪, kept")
	_check(wen.talk().inquiry_rules("春风拂人醉").size() == 4 and wen.talk().inquiry_rules("第八招").size() == 5, "「春风拂人醉」: four answers; 「第八招」: five (Z3's 孤灯照人眠 first)")
	var spawn: NpcSpawnDefinition = catalog.spawn(&"native.biaoju_account.wen_luxue")
	_check(spawn != null and spawn.map_id == &"cloud.biaoju_back" and spawn.zone_id == &"cloud.biaoju_account", "she sits in the 账房 behind the yard")
	# Her style: feints only.
	var style: CombatStyle = catalog.combat_styles().style_of(wen)
	_check(style != null and style.style_id == &"feeds_feints" and not style.specials and style.tag_weights.get(CombatMoveTags.FEINT, 0) > 0 and [CombatMoveTags.QUICK, CombatMoveTags.HEAVY, CombatMoveTags.GUARD].all(func(tag: StringName) -> bool: return style.tag_weights.get(tag, -1) == 0), "喂招: she throws feints and nothing else")
	# The guide: 振远's second, offered only once she said she would feed them, its own mark after.
	var family: FamilyDefinition = catalog.family(&"family.zhenyuan")
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(WEN)
	_check(guide != null and family.guides.has(guide) and guide.when != null and guide.done_mark == FED and guide.rounds.size() == 3, "her lesson: a second guide of 振远, behind 「%s」, leaving 「%s」" % [FEED, FED])
	_check(catalog.guide_for(SPRING) != guide, "the school's own guide is still the 趟子手")
	var state := CharacterState.new()
	_check(not guide.offered_to(state), "not offered to one she has not asked")
	state.marks[FEED] = 1 # TEST-ONLY
	_check(guide.offered_to(state), "offered once she asked")
	_check(["earned", "not_earned", "player_earned"].all(func(key: String) -> bool: return str(guide.get(key)).ends_with("七招是写给人看的。")), "each verdict ends 「七招是写给人看的。」")
	_check(CombatInsights.verdict_line(guide, CombatInsights.VERDICT_PLAYER_EARNED).begins_with("你连上了"), "she notices the player's extra hand without declaring a miss")
	_check(CombatInsights.verdict_line(guide, CombatInsights.VERDICT_GUIDE_EARNED).begins_with("我连上了，你没连上"), "only the guide chained")
	_check(CombatInsights.verdict_line(guide, CombatInsights.VERDICT_NOTHING_EARNED).begins_with("咱俩都没连上"), "neither chained")
	_check(guide.not_earned.contains("我这只手") and guide.earned.contains("换了方向") and guide.player_earned.contains("刀背"), "she shows where the extra stroke goes, even to one who chained")
	# The line.
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "镖局的后院: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"ask", &"feed", &"learn"], "ask, feed, learn: %s" % [ids])
	# The south door of the 镖局 leads into the yard.
	var portal: PortalDefinition = catalog.portal(&"cloud.biaoju.south")
	_check(portal != null and catalog.portal(&"cloud.biaoju_yard.north") != null, "the 镖局's south door and the yard's north one")


func _test_line(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	var yard: WorldMapController = MapPlaces.enter(session, &"cloud.biaoju_yard", &"cloud.biaoju_yard.hall_arrival")
	await _settle(tree)
	_check(yard != null, "in the back yard")
	if yard == null:
		return
	var posts: ActService = yard.service(POSTS) as ActService
	_check(posts != null and yard.place_player(&"cloud.biaoju_yard", MapPlaces.service_spot(yard, POSTS)), "TEST-ONLY: at the posts")
	await _settle(tree)
	# A new character practises: only the posts answer.
	posts.interact()
	await _settle(tree)
	_close_box(ui)
	_check(not state.marks.has(MET) and _said(_recent(ui), "刀痕"), "a new character practises; nobody watches")
	# Of 振远, the blade at 40, a point short of eighteen: still nobody.
	StoryFixtures.zhenyuan_joined(session)
	for skill: String in ["blade", "spring-blade", "parry", "dodge"]:
		state.skills.set_raw_level(StringName(skill), 40) # TEST-ONLY
	state.skills.map_skill(&"blade", SPRING)
	state.skills.map_skill(&"parry", SPRING)
	state.progression.combat_experience = 11999 # TEST-ONLY
	posts.interact()
	await _settle(tree)
	_close_box(ui)
	_check(not state.marks.has(MET), "a point short of eighteen: nobody calls")
	state.progression.combat_experience = 12000 # TEST-ONLY
	posts.interact()
	await _settle(tree)
	_close_box(ui)
	_check(state.marks.get(MET, 0) == 1 and _said(_recent(ui, 12), "进来说话"), "grown: the window opens, she calls them in")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"ask", "the line begins: ask her")
	# In the 账房.
	var wen: NpcRuntimeState = _first(session, &"cloud.biaoju_account", WEN)
	_check(wen != null, "she sits in the 账房")
	if wen == null:
		return
	await _stand_by(tree, yard, session.player_runtime(), wen)
	# Before she asked: no lesson row on her, and 「第八招」 is seven.
	ui.refresh_exploration()
	var labels: Array[String] = ui.nearby.actions_of(wen.short_name())
	_check(not labels.has("拆招") and not labels.has("请教打法") and labels.has("打听"), "before she asked: no lesson rows (%s)" % [labels])
	_check(_said(_ask(yard, wen, "第八招"), "只有七招"), "「第八招」 before: there are only seven")
	_check(not _topics(yard, wen).has("喂招") and _ask(yard, wen, "喂招").all(func(line: String) -> bool: return not line.contains("只出虚招")), "before she asked: 「喂招」 neither listed nor answered")
	_check(yard.select_npc(wen.character_id) and yard.selection.selected_guide() == null, "no guide on her yet")
	_check(_said(_ask(yard, wen, "春风拂人醉"), "砍在人家刀背上") and state.marks.get(FEED, 0) == 1, "「春风拂人醉」: she will feed them")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"feed", "next: her three rounds")
	# Her rows now; her lesson.
	ui.refresh_exploration()
	labels = ui.nearby.actions_of(wen.short_name())
	_check(labels.has("拆招") and labels.has("请教打法"), "her rows once she asked: %s" % [labels])
	_check(_topics(yard, wen).has("喂招") and _said(_ask(yard, wen, "喂招"), "只出虚招"), "「喂招」 listed and answered once she asked")
	_check(not CombatInsights.taught(state, SPRING), "the 趟子手's teaching not marked heard by hers")
	var guide: FamilyDefinition.SchoolGuide = catalog.guide_of_npc(WEN)
	_check(yard.select_npc(wen.character_id) and yard.selection.selected_guide() == guide and yard.selection.lesson_refusal(wen, guide).is_empty(), "her guide, and she takes them on")
	state.vitality = CharacterResourceState.new(300, 300, 300) # TEST-ONLY: whole
	BattlePace.manual_turns = false
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var started: CombatSliceInitiationResult = yard.selection.lesson_selected()
	_check(started.outcome == CombatSliceInitiationResult.Outcome.COMPLETED and coordinator.has_active_encounter() and coordinator.lesson_guide() == guide, "her lesson began")
	var steps: int = 0
	while coordinator.has_active_encounter() and steps < 12:
		coordinator.advance_scheduler(1.0)
		steps += 1
	await _settle(tree)
	_check(not coordinator.has_active_encounter() and state.vitality.current == 300, "over, nobody hurt (%d steps)" % steps)
	_check(state.marks.get(FED, 0) == 1, "her mark: 「%s」" % FED)
	_check(CombatInsights.lesson_verdict(state, SPRING) == 0, "the school's first lesson (the 趟子手's) not written by hers")
	_check(_said(_recent(ui, 16), "七招是写给人看的"), "her verdict said: %s" % [_recent(ui, 6)])
	BattlePace.manual_turns = true
	ui.dismiss_current_panel()
	await _settle(tree)
	# 「第八招」.
	_check(not catalog.skill(SPRING).performs(&"longpavilion", state), "not taught yet")
	var lesson: Array[String] = _ask(yard, wen, "第八招")
	_check(_said(lesson, "你先看哪儿") and _said(lesson, "长亭送人远") and state.marks.get(TAUGHT, 0) == 1, "「第八招」: where to look for the next hand, whatever the three rounds brought")
	_check(catalog.skill(SPRING).performs(&"longpavilion", state), "now theirs")
	_check(_said(_ask(yard, wen, "第八招"), "送他什么"), "asked again: what to do with it")
	session.record_journal()
	_check(state.quests.has("%s#done" % QUEST), "the line is done")


## Whether `node` (a condition's JSON) names the condition `name` by `cond`.
func _refers(node: Variant, name: String) -> bool:
	if node is Dictionary:
		if (node as Dictionary).get("cond") == name:
			return true
		for value: Variant in (node as Dictionary).values():
			if _refers(value, name):
				return true
	elif node is Array:
		for value: Variant in node:
			if _refers(value, name):
				return true
	return false


## The player stands beside `npc` (as a visitor walks up to them).
func _stand_by(tree: SceneTree, map: WorldMapController, player: WorldPlayerRuntimeState, npc: NpcRuntimeState) -> void:
	var body: Node2D = map.runtime_body_for_character(npc.character_id)
	var placed: bool = body != null
	if placed:
		placed = false
		for offset: Vector2 in [Vector2(0, 56), Vector2(56, 0), Vector2(-56, 0), Vector2(0, -56), Vector2(40, 40), Vector2(-40, 40)]:
			if map.place_player(npc.world_location().zone_id, body.global_position + offset):
				placed = true
				break
	_check(placed, "standing beside %s" % npc.definition().display_name)
	await tree.physics_frame
	await tree.process_frame
	player.set_world_location(map.location_for_zone(npc.world_location().zone_id))


## The dialogue box read to its end and shut (the scene's lines).
func _close_box(ui: SharedGameplayUI) -> void:
	for page: int in 40:
		if not ui.dialogue_box.is_open():
			return
		ui.dialogue_box.finish_typing()
		if not ui.dialogue_box.advance():
			ui.dialogue_box.close()


func _topics(map: WorldMapController, npc: NpcRuntimeState) -> Array[String]:
	var topics: Array[String] = []
	for shown: Array in map.selection.shown_topics(npc):
		topics.append(String(shown[0]))
	return topics


func _ask(map: WorldMapController, npc: NpcRuntimeState, topic: String) -> Array[String]:
	if map == null or npc == null or not map.select_npc(npc.character_id):
		return []
	var lines: Array[String] = map.ask_selected(topic)
	var ui: SharedGameplayUI = map.hud()
	if ui != null and ui.dialogue_box.is_open():
		ui.dialogue_box.close()
	return lines


func _recent(ui: SharedGameplayUI, count: int = 8) -> Array[String]:
	var lines: Array[String] = ui.log_lines()
	return lines.slice(maxi(0, lines.size() - count))


func _said(lines: Array, part: String) -> bool:
	return lines.any(func(line: String) -> bool: return line.contains(part))


func _first(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> NpcRuntimeState:
	var map: WorldMapController = session.world_map_of(MapPlaces.map_of(zone_id))
	if map == null:
		return null
	for npc: NpcRuntimeState in map.resident_npcs():
		if npc.exists_in_map and npc.world_location().zone_id == zone_id and NpcDefinition.unnamed_id(npc.definition().definition_id) == definition_id:
			return npc
	return null


func _session(tree: SceneTree) -> WorldSessionController:
	var session: WorldSessionController = (load("res://scenes/world/oldpine/oldpine_world_session.tscn") as PackedScene).instantiate()
	session.configure_source_entry("后院", CharacterState.GENDER_FEMALE)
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
		_failures.append("wen luxue: " + message)
