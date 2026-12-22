extends RefCounted

## 师娘彩蛋第二批 B1 (计划 build/plans/师娘彩蛋_第二批_计划.md §4.2–§4.4, owner 2026-12-04; DECISIONS
## 「顾停云与回锋」): the new 字条 on the 桃林's note tree (to one grown, of 步玄, 步玄七诀 at 40:
## 「霭霭停——，濛濛时雨」, 云 fills it), the way through to 顾停云's 草堂, her 「玄羽乱舞」 (收不住)
## and 「回锋」 (the last stroke, taught by her word), the line 桃林深处. 「回锋」 in a fight is
## backstroke_test's.
## TEST-ONLY fixtures, each marked where used: the player's family, skills and experience, the
## ambience source, where the player stands.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const GU: StringName = &"native.npc.gu_tingyun"
const NOTE: StringName = &"choyin.taolin.new_note"
const QUEST: StringName = &"region.taolin_cottage"
const MYST: StringName = &"mysterrier"
const FOUND: String = "找到草堂"
const TOLD: String = "顾停云说收不住"
const TAUGHT: String = "学了回锋"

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
	var welcome: JournalEntryDefinition = catalog.conditions().get("buxuan.gu_welcome")
	_check(welcome != null and welcome.when == JournalEntryDefinition.When.ALL and welcome.parts.size() == 3, "buxuan.gu_welcome: three things asked")
	_check(welcome.parts[0].when == JournalEntryDefinition.When.ANY and welcome.parts[1].when == JournalEntryDefinition.When.FAMILY and welcome.parts[2].when == JournalEntryDefinition.When.SKILL_AT_LEAST and welcome.parts[2].key == "mysterrier" and welcome.parts[2].amount == 40, "grown, of 步玄, 步玄七诀 at 40")
	var gu: NpcDefinition = catalog.npc(GU)
	_check(gu != null and gu.display_name == "顾停云" and gu.hooks().always_kept, "顾停云, kept")
	_check(gu.talk().inquiry_rules("玄羽乱舞").size() == 4 and gu.talk().inquiry_rules("回锋").size() == 4, "「玄羽乱舞」 and 「回锋」: four answers each")
	var spawn: NpcSpawnDefinition = catalog.spawn(&"native.cottage.gu_tingyun")
	_check(spawn != null and spawn.map_id == &"choyin.gu_cottage" and spawn.zone_id == &"choyin.cottage_room", "she sits in the 草堂")
	var map: MapDefinition = catalog.map(&"choyin.gu_cottage")
	_check(map != null and map.entry_spawn_id == &"choyin.cottage_clearing.path_arrival", "the 草堂's own map, entered on the path")
	var out: PortalDefinition = catalog.portal(&"choyin.cottage_clearing.west")
	_check(out != null and out.destination_zone_id == &"choyin.entrance", "the way out: west, to the 县城's gate")
	var quest: StoryQuestDefinition = catalog.story_quest(QUEST)
	_check(quest != null and quest.line == StoryQuestDefinition.LINE_REGION, "桃林深处: a 地区 line")
	var ids: Array = [] if quest == null else quest.steps.map(func(step: StoryQuestDefinition.Step) -> StringName: return step.step_id)
	_check(ids == [&"ask", &"learn"], "ask, learn: %s" % [ids])
	_check(not catalog.skill(MYST).performs(&"backstroke", CharacterState.new()), "「回锋」 is no one's until she teaches it")


func _test_line(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	var town: WorldMapController = MapPlaces.enter(session, &"choyin.taolin", &"choyin.taolin.north_arrival")
	await _settle(tree)
	_check(town != null, "in the 桃林")
	if town == null:
		return
	var note: ActService = town.service(NOTE) as ActService
	_check(note != null and town.place_player(&"choyin.taolin", MapPlaces.service_spot(town, NOTE)), "TEST-ONLY: by the note tree")
	await _settle(tree)
	# A new character: the new note is not there for them (no button, no glint).
	_check(not note.offers_player(), "a new character: no new note")
	# Of 步玄, 步玄七诀 at 40, a point short of eighteen: still not.
	StoryFixtures.buxuan_joined(session)
	for skill: String in ["dodge", "move", "mysterrier"]:
		state.skills.set_raw_level(StringName(skill), 40) # TEST-ONLY
	state.skills.map_skill(&"dodge", MYST)
	state.skills.map_skill(&"move", MYST)
	state.progression.combat_experience = 11999 # TEST-ONLY
	_check(not note.offers_player(), "a point short of eighteen: no note")
	state.progression.combat_experience = 12000 # TEST-ONLY
	_check(note.offers_player(), "grown: the new note hangs on the tree")
	# A wrong word: the grove stays as it was.
	note.interact()
	await _settle(tree)
	_close_box(ui)
	_check(ui.is_asking() and _index(ui, "云") >= 0 and _index(ui, "雨") >= 0 and _index(ui, "风") >= 0, "the blank asks: 云, 雨 or 风")
	ui.confirm_prompt.choice_buttons[_index(ui, "风")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(not state.marks.has(FOUND) and session.active_map_id() == &"choyin.town", "风: nothing changes")
	# 云: the path opens to the 草堂.
	note.interact()
	await _settle(tree)
	_close_box(ui)
	ui.confirm_prompt.choice_buttons[_index(ui, "云")].pressed.emit()
	for frame: int in 30:
		await tree.process_frame
	_close_box(ui)
	await _settle(tree)
	_check(state.marks.get(FOUND, 0) == 1, "云: 「%s」" % FOUND)
	_check(session.active_map_id() == &"choyin.gu_cottage" and session.player_runtime().world_location().zone_id == &"choyin.cottage_clearing", "through to the clearing before the 草堂 (%s)" % session.active_map_id())
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"ask", "the line begins: ask her")
	var cottage: WorldMapController = session.world_map_of(&"choyin.gu_cottage")
	var gu: NpcRuntimeState = _first(session, &"choyin.cottage_room", GU)
	_check(gu != null, "she sits in the 草堂")
	if gu == null or cottage == null:
		return
	await _stand_by(tree, cottage, session.player_runtime(), gu)
	# 「回锋」 before she has seen them stop: a question back.
	_check(_said(_ask(cottage, gu, "回锋"), "收得住么") and not state.marks.has(TAUGHT), "「回锋」 first: can you stop it?")
	_check(_said(_ask(cottage, gu, "玄羽乱舞"), "收不住") and state.marks.get(TOLD, 0) == 1, "「玄羽乱舞」: like 云舟, it does not stop")
	session.record_journal()
	_check(StoryQuestLog.current_step(state, catalog.story_quest(QUEST)).step_id == &"learn", "next: 「回锋」")
	_check(_said(_ask(cottage, gu, "玄羽乱舞"), "问我「回锋」"), "「玄羽乱舞」 again: ask me 「回锋」")
	_check(not catalog.skill(MYST).performs(&"backstroke", state), "not taught yet")
	var taught: Array[String] = _ask(cottage, gu, "回锋")
	_check(_said(taught, "这一笔叫「回锋」") and state.marks.get(TAUGHT, 0) == 1, "「回锋」: the last stroke")
	_check(_said(taught, "夜里来，替我研墨"), "and the writing not done: come at night, grind her ink (B2)")
	_check(catalog.skill(MYST).performs(&"backstroke", state), "now theirs")
	_check(_said(_ask(cottage, gu, "回锋"), "等他一招走空"), "asked again: when to use the return stroke")
	session.record_journal()
	_check(state.quests.has("%s#done" % QUEST), "the line is done")
	_check(StoryQuestLog.current_step(state, catalog.story_quest(&"region.taolin_ink")).step_id == &"grind", "一夜的墨 begins (B2: gu_ink_test)")
	# The note, read again: straight through.
	var back: WorldMapController = MapPlaces.enter(session, &"choyin.taolin", &"choyin.taolin.north_arrival")
	await _settle(tree)
	_check(back != null and back.place_player(&"choyin.taolin", MapPlaces.service_spot(back, NOTE)), "TEST-ONLY: back by the note tree")
	await _settle(tree)
	(back.service(NOTE) as ActService).interact()
	for frame: int in 30:
		await tree.process_frame
	_close_box(ui)
	await _settle(tree)
	_check(session.active_map_id() == &"choyin.gu_cottage", "found once, the note leads straight through")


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


func _index(ui: SharedGameplayUI, prefix: String) -> int:
	if not ui.is_asking():
		return -1
	for index: int in ui.confirm_prompt.choice_buttons.size():
		var button: Button = ui.confirm_prompt.choice_buttons[index]
		if button.visible and button.text.begins_with(prefix):
			return index
	return -1


## The dialogue box read to its end and shut (the scene's lines).
func _close_box(ui: SharedGameplayUI) -> void:
	for page: int in 40:
		if not ui.dialogue_box.is_open():
			return
		ui.dialogue_box.finish_typing()
		if not ui.dialogue_box.advance():
			ui.dialogue_box.close()


func _ask(map: WorldMapController, npc: NpcRuntimeState, topic: String) -> Array[String]:
	if map == null or npc == null or not map.select_npc(npc.character_id):
		return []
	var lines: Array[String] = map.ask_selected(topic)
	var ui: SharedGameplayUI = map.hud()
	if ui != null and ui.dialogue_box.is_open():
		ui.dialogue_box.close()
	return lines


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
	session.configure_source_entry("停云", CharacterState.GENDER_FEMALE)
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
		_failures.append("gu tingyun: " + message)
