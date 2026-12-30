extends RefCounted

## The 打听 list (DECISIONS「打听话题」): only topics the NPC answers in its own words (ask.c's
## 没听说过 and 名字's and 这里's set lines left out, still asked by ES2's rules); those whose answer
## moves something on first (LEADS); those heard already, answered the same way now, last (SPENT);
## no 打听 row on one with nothing to ask; what was heard kept on the player.

var assertions: int = 0
var failures: Array[String] = []

const WAITER_POINT: StringName = &"snow.inn.main_floor.inn.waiter.1"


func _check(value: bool, message: String) -> void:
	assertions += 1
	if not value:
		failures.append(message)


func run_all(tree: SceneTree) -> Dictionary:
	var session: WorldSessionController = load("res://scenes/world/oldpine/oldpine_world_session.tscn").instantiate()
	_check(session.configure_source_entry("Topics", CharacterState.GENDER_FEMALE), "source setup")
	tree.root.add_child(session)
	await tree.process_frame
	await tree.process_frame
	session.set_process(false) # TEST-ONLY: nobody wanders
	var map: WorldMapController = session.active_map() as WorldMapController
	var hud: SharedGameplayUI = session.shared_ui()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var waiter: NpcRuntimeState = null
	var traveller: NpcRuntimeState = null
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.spawn_point_id == WAITER_POINT:
			waiter = npc
		elif npc.definition().display_name == "旅客" and npc.world_location().zone_id == &"snow.inn.main_floor" and traveller == null:
			traveller = npc
	_check(waiter != null and traveller != null, "the waiter and a traveller in the inn")
	if waiter == null or traveller == null:
		session.queue_free()
		return {"assertions": assertions, "failures": failures}
	player.state.marks.erase("拿回了荐信") # TEST-ONLY: the letter not yet taken back

	# The waiter: his own topics only; 官爷 (he hands back the letter) leads.
	_check(map.select_npc(waiter.character_id), "the waiter selected")
	var shown: Array[Array] = map.shown_topics_selected()
	var topics: Array = shown.map(func(row: Array) -> String: return row[0])
	_check(not topics.has("这里") and not topics.has("名字") and not topics.has("传闻"), "no 这里, 名字, 传闻 he has no answer of his own to: %s" % [topics])
	_check(topics.has("老鼠") and topics.has("官爷"), "his own topics: %s" % [topics])
	_check(_standing(shown, "官爷") == NpcInquiry.Standing.LEADS and _leads_first(shown), "官爷 leads, with the others that lead first: %s" % [shown])
	_check(_standing(shown, "老鼠") == NpcInquiry.Standing.LEADS and _standing(shown, "楼上") == NpcInquiry.Standing.LEADS, "both questions lead to the errand: %s" % [shown])
	# ES2's own lines are still asked (ask.c takes any topic).
	_check(map.ask_selected("名字").size() == 2, "名字 still answers with ask.c's line: %s" % [map.ask_selected("名字")])
	# 封山剑法: the town's hearsay of the school, not yet on the 见识录: marked LORE, after the leads.
	_check(_standing(shown, "封山剑法") == NpcInquiry.Standing.LORE, "封山剑法's hearsay not yet heard: LORE: %s" % [shown])
	map.ask_selected("封山剑法")
	_check(_standing(map.shown_topics_selected(), "封山剑法") == NpcInquiry.Standing.SPENT, "heard, on the 见识录: dimmed: %s" % [map.shown_topics_selected()])

	# Heard: the letter back, 官爷 now says only what it says again: dimmed, last.
	# TEST-ONLY: before the first greeting AND before the first journal tick.
	player.state.seen_npcs.erase("snow.npc.waiter")
	player.state.quests.clear()
	player.state.journal.clear()
	var lines: Array[String] = map.ask_selected("官爷")
	session.record_journal()
	_check(player.state.quests.has("main.prologue#started") and player.state.quests.has("main.prologue/waiter"), "a first, fast question starts and advances the decree")
	_check(StoryQuestLog.objective(player.state, GameContent.catalog().story_quests()) == "去镇前的广场，看看官爷们在做什么。", "no second question needed")
	_check(lines.any(func(line: String) -> bool: return line.contains("信")) and int(player.state.marks.get("拿回了荐信", 0)) == 1, "官爷: the letter handed back: %s" % [lines])
	shown = map.shown_topics_selected()
	_check(_standing(shown, "官爷") == NpcInquiry.Standing.SPENT and _leads_first(shown), "官爷 heard: dimmed, among the last: %s" % [shown])
	map.ask_selected("老鼠")
	_check(player.state.journal.has("snow.newcomer/errand") and not JournalLog.waits_for_heard(player.state, &"snow.npc.waiter", "楼上", GameContent.catalog().journal_chains()), "asking about 老鼠 records the errand without asking about 楼上")
	_check(_standing(map.shown_topics_selected(), "老鼠") == NpcInquiry.Standing.SPENT, "老鼠 heard: dimmed")
	# The rats done: 老鼠 answers anew (a chicken leg): it leads again.
	player.state.marks["客栈老鼠"] = 1 # TEST-ONLY: the rats upstairs cleared
	shown = map.shown_topics_selected()
	_check(_standing(shown, "老鼠") == NpcInquiry.Standing.LEADS and _leads_first(shown), "老鼠 with the rats cleared: leads again: %s" % [shown])
	# TEST-ONLY: the player could have cleared the rooms before asking either question.
	player.state.journal.erase("snow.newcomer/errand")
	map.ask_selected("老鼠")
	_check(player.state.journal.has("snow.newcomer/errand") and player.state.marks.has("店小二谢过") and not JournalLog.waits_for_heard(player.state, &"snow.npc.waiter", "楼上", GameContent.catalog().journal_chains()), "rats first: the same conversation gives the reward and closes both leads")
	_check(_standing(map.shown_topics_selected(), "老鼠") == NpcInquiry.Standing.SPENT, "thanked: dimmed again")
	hud.refresh_exploration()
	_check(hud.player_advice.text.contains("淳风武馆"), "thanked via 老鼠: no detour back to 楼上: %s" % hud.player_advice.text)
	map.select_npc(waiter.character_id) # refresh_exploration releases the selection
	_check(player.state.asked_topics.has(NpcInquiry.heard_key(waiter.definition(), "老鼠")), "what was heard is kept on the player (saved)")

	# The panel: the chips in that order, styled; asking restyles in place.
	player.state.marks.erase("客栈老鼠") # TEST-ONLY
	player.state.marks.erase("店小二谢过") # TEST-ONLY: 老鼠 answers its first way again
	hud.refresh_live_state()
	hud.open_ask()
	await tree.process_frame
	var chips: Array[Array] = hud.ask.ask_topic_standings()
	_check(chips == map.shown_topics_selected(), "the panel's chips are the list: %s" % [chips])
	# The hearsay's mark is quieter than the gold of what leads (owner 2026-11-29).
	_check(UiPalette.LORE.s < UiPalette.GOLD.s and UiPalette.LORE.get_luminance() < UiPalette.GOLD.get_luminance(), "LORE's tea is paler and darker than GOLD")
	_check(UiPalette.LORE.get_luminance() > UiPalette.MUTED.get_luminance(), "and brighter than the dimmed SPENT")
	var at: int = chips.find_custom(func(row: Array) -> bool: return row[0] == "老鼠")
	_check(at >= 0 and chips[at][1] == NpcInquiry.Standing.FRESH, "老鼠 answered another way now: not dimmed: %s" % [chips])
	if at >= 0:
		hud.ask._ask_topic("老鼠")
		await tree.process_frame
		var after: Array[Array] = hud.ask.ask_topic_standings()
		_check(after.size() > at and after[at] == ["老鼠", NpcInquiry.Standing.SPENT], "asked: dimmed where it stands: %s" % [after])
	hud.dismiss_current_panel()
	await tree.process_frame

	# A traveller has no topic of his own: no 打听 row.
	var thing := WorldNearbyThing.new(WorldNearbyThing.Kind.NPC, traveller.character_id, traveller.definition().short_name(), 0.0)
	thing.npc = traveller
	_check(map.selection.can_ask(traveller) and map.selection.shown_topics(traveller).is_empty(), "the traveller can be asked, but has nothing to tell")
	var rows: Array = hud.nearby.options_for(map, thing).map(func(option: InteractionOption) -> String: return option.label)
	_check(not rows.has("打听") and rows.has("查看"), "so no 打听 row: %s" % [rows])
	session.queue_free()
	await tree.process_frame
	return {"assertions": assertions, "failures": failures}


## LEADS rows come first, then LORE, then FRESH, SPENT last.
static func _leads_first(shown: Array[Array]) -> bool:
	var order: Array = [NpcInquiry.Standing.LEADS, NpcInquiry.Standing.LORE, NpcInquiry.Standing.FRESH, NpcInquiry.Standing.SPENT]
	var ranks: Array = shown.map(func(row: Array) -> int: return order.find(row[1]))
	var sorted: Array = ranks.duplicate()
	sorted.sort()
	return ranks == sorted


static func _standing(shown: Array[Array], topic: String) -> int:
	for row: Array in shown:
		if row[0] == topic:
			return row[1]
	return -1
