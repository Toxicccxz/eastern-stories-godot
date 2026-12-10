extends RefCounted

## 志怪甲「将军没有回来」(计划 build/plans/志怪两桩_计划.md §2 §4; DECISIONS「志怪甲」): a case nobody gives out.
## What does not fit is seen and heard around 乔阴 (the 汤掌柜's 得胜回朝 against the 书生's 县志, the four
## generals' statues, the 树王公's worm-eaten image, the hay and the sandalwood in the hollow, the 乌檀木刀,
## the 红龟's stamp, the shadows that let a 平安符 pass) and written on the 任务 page's 见闻 (a chain of
## hearsay: its topics 淡玉色, no objective, no arrow). With three of them, one from below, the 老太婆 at
## the temple's door is not deaf. Then two things one can do: change her incense before the soil in the
## hollow (the shadows never bar the way again, her own 旧平安符, the lamp and the red thread), or dig the
## soil open (the three shadows gone for good, 鬼卒 on the 树王坟 at night until beaten, the soil filled
## back in). Either may be told to the town afterwards, or not.

const MapPlaces := preload("res://tests/support/map_places.gd")
const SouthRoad := preload("res://tests/runtime/snow_south_road_test.gd")
const CHAIN: StringName = &"choyin.general"
const CRONE: StringName = &"choyin.npc.crone"
const BOSS: StringName = &"choyin.npc.boss"
const SCHOLAR: StringName = &"choyin.npc.scholar"
const SELLER: StringName = &"choyin.npc.dumpling_seller"
const SHADOW: StringName = &"choyin.npc.shadow"
const GHOUL: StringName = &"native.npc.tomb_night_ghoul"
const AMULET: StringName = &"es2:d/choyin/obj/amulet"
const OLD_AMULET: StringName = &"native:choyin/old_amulet"
const INCENSE: StringName = &"native:choyin/sandal_incense"
const BLADE: StringName = &"es2:d/choyin/obj/blade"
const STATUE: StringName = &"choyin.altar.landmark.statue"
const SHRINE: StringName = &"choyin.tree_tomb.landmark.shrine"
const SOIL: StringName = &"choyin.tomb1.soil"
const TEMPLE: StringName = &"choyin.dragon_temple"
const TEMPLE_POINT: StringName = &"choyin.dragon_temple.stairs_return"
const ALTAR: StringName = &"choyin.altar"
const ALTAR_POINT: StringName = &"choyin.altar.stairs_arrival"
const TOMB: StringName = &"choyin.tree_tomb"
const TOMB_POINT: StringName = &"choyin.tree_tomb.hole_return"
const HOLLOW: StringName = &"choyin.tomb1"
const HOLLOW_POINT: StringName = &"choyin.tomb1.hole_arrival"
const HOTEL: StringName = &"choyin.hotel1"
const HOTEL_POINT: StringName = &"choyin.hotel1.boss.1"
const BRIDGE: StringName = &"choyin.bridge2"
const BRIDGE_POINT: StringName = &"choyin.bridge2.scholar.1"
const STREET: StringName = &"choyin.n_street3"
const STREET_POINT: StringName = &"choyin.n_street3.dumpling_seller.1"
const SPOKE: String = "老太婆开了口"
const PROMISED: String = "答应换香"
const CHANGED: String = "换了香"
const GOT: String = "得了旧符"
const DUG: String = "挖开了土层"
const NIGHT: String = "树王坟夜里的鬼卒倒了"
const FILLED: String = "填回了土层"
const TOLD: String = "告诉了街坊"

var _count: int = 0
var _failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_data()
	_test_generic()
	for test: Callable in [_test_incense, _test_dig, _test_gone]:
		var session: WorldSessionController = await _session(tree)
		await test.call(tree, session)
		session.free()
		await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var chain: JournalChainDefinition = null
	for candidate: JournalChainDefinition in catalog.journal_chains():
		if candidate.chain_id == CHAIN:
			chain = candidate
	_check(chain != null and chain.lore and not chain.guide and chain.line == StoryQuestDefinition.LINE_REGION and chain.title == "火龙将军", "the case is a chain of hearsay on the 见闻 column")
	if chain == null:
		return
	var finals: Array = chain.entries.filter(func(entry: JournalEntryDefinition) -> bool: return entry.final)
	_check(finals.map(func(entry: JournalEntryDefinition) -> StringName: return entry.entry_id) == [&"filled", &"amulet"] and finals.all(func(entry: JournalEntryDefinition) -> bool: return not entry.deed.is_empty()), "two ways it ends, each a deed")
	for quest: StoryQuestDefinition in catalog.story_quests():
		_check(not String(quest.quest_id).contains("general"), "no quest gives the case out: %s" % quest.quest_id)
	var shadow: NpcDefinition = catalog.npc(SHADOW)
	var ignores: JournalEntryDefinition = shadow.dealings().ignores_when
	_check(ignores != null and ignores.when == JournalEntryDefinition.When.ANY and ignores.parts[0].when == JournalEntryDefinition.When.WEARING and ignores.parts[0].key == String(AMULET) and ignores.parts[1].key == CHANGED, "the shadows let be one who wears the 平安符, or changed the incense")
	_check(shadow.has_capability(NpcDefinition.CAPABILITY_AGGRESSIVE_ON_PLAYER_PRESENCE) and shadow.display_name == "朦胧鬼影", "else they are tomb1.c's: on whoever comes")
	var shadows: NpcSpawnDefinition = catalog.spawn(&"choyin.tree_hollow.tomb1.shadows")
	_check(shadows != null and shadows.quantity == 3 and shadows.until != null and shadows.until.key == DUG, "three of them, until the soil is dug open")
	var ghouls: NpcSpawnDefinition = catalog.spawn(&"native.tree_tomb.night_ghouls")
	_check(ghouls != null and ghouls.quantity == 3 and ghouls.staged and ghouls.zone_id == TOMB, "three 鬼卒 on the 树王坟 on the story's stage")
	_check(catalog.npc(&"native.npc.hell_runner_tomb").dealings().ignores_when == null and catalog.npc(GHOUL).dealings().ignores_when == null, "the 鬼卒, 第五章's and the night's, take no charm for an answer")
	var old: ItemContentDefinition = catalog.item(OLD_AMULET)
	var bought: ItemContentDefinition = catalog.item(AMULET)
	_check(old != null and old.armor_definition() != null and old.armor_definition().armor_type == &"neck" and bought.armor_definition().armor_type == &"neck", "her own 平安符 is worn where the bought one is")
	var incense: ItemContentDefinition = catalog.item(INCENSE)
	_check(incense != null and incense.quest_item and incense.no_drop, "the incense is kept until used")
	var crone: NpcTalk = catalog.npc(CRONE).talk()
	_check(crone.has_answer("年龄") and crone.has_answer("忘忧草") and not crone.relay_ask().is_empty(), "crone.c's own answers and her 耳背 stay")
	_check(crone.listed_for("换香", {SPOKE: 1}) and not crone.listed_for("换香", {}), "「换香」 only once she spoke")
	var boss: NpcTalk = catalog.npc(BOSS).talk()
	_check(not boss.ask_confirm("将军没有回来").is_empty() and boss.confirm_applies("将军没有回来", {GOT: 1}) and boss.confirm_applies("将军没有回来", {FILLED: 1}) and not boss.confirm_applies("将军没有回来", {GOT: 1, TOLD: 1}), "telling the town is asked first, once")
	_check(catalog.service(SOIL) != null and catalog.landmark(STATUE) != null and catalog.landmark(SHRINE).teaches == ["看过树王公像"], "the soil, the statue, the shrine")
	_check(catalog.landmark(SHRINE).description.begins_with("一间砖砌的小庙") and catalog.landmark(SHRINE).description_for({CHANGED: 1}).contains("红线"), "tree_tomb.c's shrine as written; a red thread afterwards")


## The package's generic pieces: a `journal` condition, a rule's `asker_when`, a look-point's glint.
func _test_generic() -> void:
	var state := CharacterState.new()
	var recorded := JournalEntryDefinition.new()
	recorded.when = JournalEntryDefinition.When.RECORDED
	recorded.key = "choyin.general/statue"
	_check(not JournalLog.holds(recorded, state, {}, {}), "a `journal` condition: not before the entry is written")
	state.journal["choyin.general/statue"] = 1
	_check(JournalLog.holds(recorded, state, {}, {}), "and once it is")
	var rule := NpcInquiryRule.new()
	rule.asker_when = recorded
	_check(not rule.matches({}), "a rule's `asker_when` with nobody to judge it matches nobody")
	_check(rule.matches({}, &"", &"", 0, {}, [], &"", 0, func(condition: JournalEntryDefinition) -> bool: return JournalLog.holds(condition, state, {}, {})), "judged by the asker's `holds`")
	_check(not rule.matches({}, &"", &"", 0, {}, [], &"", 0, func(_condition: JournalEntryDefinition) -> bool: return false), "and refused by it")
	var catalog: ContentCatalog = GameContent.catalog()
	_check(VoxelGlints.only_teaches(catalog.landmark(STATUE)) and VoxelGlints.worth_a_glint(catalog.landmark(STATUE)), "the statue: looked at only, with something to tell")
	_check(not VoxelGlints.only_teaches(catalog.landmark(&"choyin.tree_tomb.landmark.hole")), "the hole is climbed into: its glint stays")
	_check(VoxelGlints.still_teaches(["看过将军像"], {}) and not VoxelGlints.still_teaches(["看过将军像"], {"看过将军像": 1}), "its glint goes once it is read")


## The whole case seen through: the hearsay, the looks, the hollow in the 平安符, the 老太婆, the incense.
func _test_incense(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var catalog: ContentCatalog = GameContent.catalog()
	# What the town says: hearsay, marked as such on the list, written down as it is heard.
	var hotel: WorldMapController = await _enter(tree, session, HOTEL, HOTEL_POINT)
	var boss: NpcRuntimeState = _first(session, HOTEL, BOSS)
	_check(boss != null and _standing(hotel, boss, "火龙将军") == NpcInquiry.Standing.LORE, "the 汤掌柜's 火龙将军: hearsay (淡玉色), not a lead")
	_check(not _listed(hotel, boss, "将军没有回来"), "nothing to tell him yet")
	_check(_said(_ask(hotel, boss, "火龙将军"), "得胜回朝") and state.journal.has("choyin.general/boss"), "得胜回朝, written on the 见闻")
	_check(_standing(hotel, boss, "火龙将军") == NpcInquiry.Standing.SPENT, "heard: dimmed")
	_check(_said(_recent(ui, 6), "火龙将军"), "the entry is told once")
	var bridge: WorldMapController = await _enter(tree, session, BRIDGE, BRIDGE_POINT)
	_check(_said(_ask(bridge, _first(session, BRIDGE, SCHOLAR), "火龙将军"), "这一页没有") and state.journal.has("choyin.general/scholar"), "the 书生: no page of his return")
	var street: WorldMapController = await _enter(tree, session, STREET, STREET_POINT)
	_check(_said(_ask(street, _first(session, STREET, SELLER), "老太婆"), "指甲缝里都是土") and state.journal.has("choyin.general/seller"), "the 卖包子的: one day a year")
	# Three things heard, none from below: she is deaf still.
	var temple: WorldMapController = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	var crone: NpcRuntimeState = _first(session, TEMPLE, CRONE)
	_check(crone != null and not _listed(temple, crone, "三把木刀"), "「三把木刀」 is not on her list for one who has not been down")
	var deaf: Array[String] = _ask(temple, crone, "三把木刀")
	_check(_said(deaf, "耳背") and not state.marks.has(SPOKE), "the 老太婆 is deaf to them: %s" % [deaf])
	# The statue up the stairs, the shrine on the 树王坟.
	var altar: WorldMapController = await _enter(tree, session, ALTAR, ALTAR_POINT)
	_check(altar.select_landmark(STATUE) and altar.inspect_selected() and ui.inspection_text.text.contains("鹰将军空着手") and state.marks.get("看过将军像", 0) == 1, "the statue looked at: four generals, one empty-handed")
	ui.dismiss_current_panel()
	var town: WorldMapController = await _enter(tree, session, TOMB, TOMB_POINT)
	_check(town.select_landmark(SHRINE) and town.inspect_selected() and ui.inspection_text.text.contains("白蚁") and not ui.inspection_text.text.contains("红线"), "the 树王公 looked at")
	ui.dismiss_current_panel()
	session.record_journal()
	_check(state.journal.has("choyin.general/statue") and state.journal.has("choyin.general/shrine"), "both written down")
	# Down the hole in her 平安符: the shadows let it pass.
	var given: StringName = town.give_new_item_to_player(AMULET) # TEST-ONLY: bought from her
	_check(not given.is_empty() and session.wear_player_item(given).succeeded and session.player_worn_item_ids().has(AMULET), "the 平安符 on")
	var hollow: WorldMapController = await _enter(tree, session, HOLLOW, HOLLOW_POINT)
	_check(_count_in(session, HOLLOW, SHADOW) == 3, "tomb1.c's three 朦胧鬼影")
	for second: int in 4:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		hollow.hostilities.process_pending_aggression()
	_check(not session.combat_encounter_coordinator().has_active_encounter(), "they let one in the 平安符 be")
	if not state.marks.has("影子让了路"):
		hollow.npc_life._greet(_first(session, HOLLOW, SHADOW)) # TEST-ONLY: its greeting comes due
		await _settle(tree)
	session.record_journal()
	_check(state.marks.get("影子让了路", 0) == 1 and state.journal.has("choyin.general/yield") and _said(_recent(ui, 12), "向两边让开了"), "the 平安符 pulls; something makes way")
	# The soil with them standing by: looked at, and barred.
	await _use(tree, hollow, SOIL, HOLLOW)
	_check(_said(_recent(ui, 6), "像是填过的") and _said(_recent(ui, 6), "站到了你和土层中间") and not ui.is_asking() and not state.marks.has(DUG), "the soil: they stand between it and a hand")
	_check(hollow.place_player(&"choyin.tomb2", MapPlaces.zone_spot(hollow, &"choyin.tomb2")), "TEST-ONLY: the west end")
	session.record_journal()
	_check(hollow.place_player(&"choyin.tomb3", MapPlaces.zone_spot(hollow, &"choyin.tomb3")), "TEST-ONLY: the north end")
	session.record_journal()
	_check(state.journal.has("choyin.general/soil") and state.journal.has("choyin.general/hay") and state.journal.has("choyin.general/scent"), "the soil, the hay, the sandalwood")
	_check(not state.milestones.has("chain/choyin.general"), "nothing is seen through yet")
	# The 老太婆 hears now.
	temple = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	crone = _first(session, TEMPLE, CRONE)
	_check(_listed(temple, crone, "三把木刀") and _standing(temple, crone, "三把木刀") == NpcInquiry.Standing.LEADS, "「三把木刀」 on her list: a lead")
	var said: Array[String] = _ask(temple, crone, "三把木刀")
	_check(_said(said, "你下去过了") and _said(said, "香不能断，土不能动") and state.marks.get(SPOKE, 0) == 1, "she is not deaf: %s" % [said.slice(0, 3)])
	session.record_journal()
	_check(state.journal.has("choyin.general/crone"), "what she said, written down")
	_check(_said(_ask(temple, crone, "三把木刀"), "问老身要香"), "again: ask her for the incense")
	said = _ask(temple, crone, "换香")
	_check(_said(said, "把符戴上再下去") and state.marks.get(PROMISED, 0) == 1 and not _carried(session, INCENSE).is_empty(), "the incense handed down: %s" % [said])
	_check(_said(_ask(temple, crone, "换香"), "香在你手里了") and _total(session, INCENSE) == 1, "and not twice")
	# The incense set before the soil.
	hollow = await _enter(tree, session, HOLLOW, HOLLOW_POINT)
	await _use(tree, hollow, SOIL, HOLLOW, false)
	_check(ui.is_asking() and _index(ui, "把香插在土前") >= 0 and _index(ui, "挖开它") < 0, "with them standing by: the incense, not the spade")
	ui.confirm_prompt.choice_buttons[_index(ui, "把香插在土前")].pressed.emit()
	await _settle(tree)
	_close_box(ui)
	session.record_journal()
	_check(state.marks.get(CHANGED, 0) == 1 and _carried(session, INCENSE).is_empty() and _said(_recent(ui, 10), "各退了半步"), "the incense lit; the three step back")
	_check(state.journal.has("choyin.general/changed") and not state.marks.has(DUG), "written down")
	await _use(tree, hollow, SOIL, HOLLOW)
	_check(_said(_recent(ui, 3), "插着一束香") and not ui.is_asking(), "the soil afterwards: the incense, nothing to choose")
	# The 平安符 off: they bar the way no more.
	_check(session.remove_player_item(_worn(session, AMULET)).succeeded and not session.player_worn_item_ids().has(AMULET), "the 平安符 off")
	hollow = await _enter(tree, session, HOLLOW, HOLLOW_POINT)
	for second: int in 4:
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		hollow.hostilities.process_pending_aggression()
	_check(_count_in(session, HOLLOW, SHADOW) == 3 and not session.combat_encounter_coordinator().has_active_encounter(), "the three are there still, and let them be")
	# Back to her: her own 平安符; the case seen through.
	temple = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	crone = _first(session, TEMPLE, CRONE)
	said = _ask(temple, crone, "三把木刀")
	_check(_said(said, "他们让你过去了") and state.marks.get(GOT, 0) == 1 and not _carried(session, OLD_AMULET).is_empty(), "her own 平安符: %s" % [said])
	session.record_journal()
	_check(state.journal.has("choyin.general/amulet") and state.milestones.has("chain/choyin.general"), "seen through: the 历练 of a story")
	_check(DeedLog.done(state, "替火龙将军庙前的老太婆下树王坟换了香") and not DeedLog.done(state, "挖开了树王坟底下的封土，又亲手填了回去"), "the deed of it, written once")
	_check(_said(_ask(temple, crone, "三把木刀"), "明年入秋") and _total(session, OLD_AMULET) == 1 and _said(_ask(temple, crone, "换香"), "老身闻得出来"), "afterwards: next autumn")
	# What changed to the eye.
	altar = await _enter(tree, session, ALTAR, ALTAR_POINT)
	_check(altar.select_landmark(STATUE) and altar.inspect_selected() and ui.inspection_text.text.contains("长明灯"), "a lamp before the general")
	ui.dismiss_current_panel()
	town = await _enter(tree, session, TOMB, TOMB_POINT)
	_check(town.select_landmark(SHRINE) and town.inspect_selected() and ui.inspection_text.text.contains("红线"), "a red thread on the 树王公's hand")
	ui.dismiss_current_panel()
	_check(session.wait_until_phase([&"night"]), "night")
	town = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	town = await _enter(tree, session, TOMB, TOMB_POINT)
	_check(_count_in(session, TOMB, GHOUL) == 0, "no 鬼卒 on the 树王坟 at night: the soil was not touched")
	# Telling the town, or not.
	hotel = await _enter(tree, session, HOTEL, HOTEL_POINT)
	boss = _first(session, HOTEL, BOSS)
	_check(_listed(hotel, boss, "将军没有回来") and boss.definition().talk().confirm_applies("将军没有回来", state.marks), "now there is something to tell, asked first")
	_check(_said(_ask(hotel, boss, "火龙将军"), "得胜回朝"), "untold, he says what he always said")
	_check(_said(_ask(hotel, boss, "将军没有回来"), "供的是一个没回来的人") and state.marks.get(TOLD, 0) == 1, "told")
	_check(_said(_ask(hotel, boss, "火龙将军"), "香火倒比从前旺了") and _said(_ask(hotel, boss, "将军没有回来"), "听你说过了") and not boss.definition().talk().confirm_applies("将军没有回来", state.marks), "the town talks; told once")
	bridge = await _enter(tree, session, BRIDGE, BRIDGE_POINT)
	_check(_said(_ask(bridge, _first(session, BRIDGE, SCHOLAR), "火龙将军"), "将军入树，不复出"), "the 书生 wrote the page")
	session.record_journal()
	_check(state.journal.has("choyin.general/told"), "written down")
	var lines: Array[String] = _epilogue(session)
	_check(_said(lines, "将军没有回来。火龙将军庙的香火反倒旺了") and not _said(lines, "得胜回朝，封了侯") and not _said(lines, "入夜以后没有人敢走"), "the ending's line of it: %s" % [lines])
	_check(catalog.npc(CRONE).talk().has_answer("年龄"), "her age is still hers to tell")


## The soil dug open: the shadows cut down first; what comes up at night; the soil filled back in.
func _test_dig(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var hollow: WorldMapController = await _enter(tree, session, HOLLOW, HOLLOW_POINT)
	var blade: StringName = hollow.give_new_item_to_player(BLADE) # TEST-ONLY: what a shadow let fall
	session.record_journal()
	_check(not blade.is_empty() and state.journal.has("choyin.general/blade"), "the 乌檀木刀 in hand: its scent written down")
	await _flee(tree, session)
	for npc: NpcRuntimeState in hollow.npc_runtimes():
		if npc.definition().definition_id == SHADOW and npc.exists_in_map:
			npc.set_life_status(CharacterRuntimeLifeStatus.Value.UNCONSCIOUS) # TEST-ONLY: the three beaten, and let live
	await _settle(tree)
	await _use(tree, hollow, SOIL, HOLLOW, false)
	_check(ui.is_asking() and _index(ui, "挖开它") >= 0 and _index(ui, "把香插在土前") < 0, "nobody bars it now: it can be dug; no incense to set")
	if _index(ui, "挖开它") < 0:
		return
	ui.confirm_prompt.choice_buttons[_index(ui, "挖开它")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("要挖吗") and not state.marks.has(DUG), "digging asked first through the one confirm")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	session.record_journal()
	_check(state.marks.get(DUG, 0) == 1 and _said(_recent(ui, 12), "底下有东西动了一下") and _said(_recent(ui, 12), "握刀的影子没有再出现"), "dug: something moved; the three blades stand in the soil")
	_check(state.journal.has("choyin.general/dug") and not state.milestones.has("chain/choyin.general"), "written down; not seen through")
	_check(_count_in(session, HOLLOW, SHADOW) == 0, "the three who lay beaten are gone with it: none gets up again")
	await _use(tree, hollow, SOIL, HOLLOW)
	_check(_said(_recent(ui, 3), "往外拱") and not ui.is_asking() and not state.marks.has(FILLED), "the soil heaves; not to be filled in before the night is dealt with")
	# The 老太婆, who never spoke to this one, speaks once.
	var temple: WorldMapController = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	var crone: NpcRuntimeState = _first(session, TEMPLE, CRONE)
	var said: Array[String] = _ask(temple, crone, "三把木刀")
	_check(_said(said, "你动了土") and _said(said, "夜里上石台去") and not state.marks.has(SPOKE), "she knows: %s" % [said])
	_check(not _listed(temple, crone, "换香"), "no incense for one who dug")
	# By day nothing; at night three 鬼卒 on the 树王坟.
	session.day_clock().set_day_seconds(session.day_clock().day_seconds() + session.day_clock().seconds_until_phase([&"morning"] as Array[StringName]) + 60) # TEST-ONLY
	var town: WorldMapController = await _enter(tree, session, TOMB, TOMB_POINT)
	_check(_count_in(session, TOMB, GHOUL) == 0, "by day nobody on the 树王坟")
	_check(session.wait_until_phase([&"night"]), "night")
	temple = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	town = await _enter(tree, session, TOMB, TOMB_POINT)
	_check(_count_in(session, TOMB, GHOUL) == 3, "at night: three 鬼卒 up on the 树王坟")
	for second: int in 4:
		if session.combat_encounter_coordinator().has_active_encounter():
			break
		session.advance_npc_heartbeat(1.0)
		await _settle(tree)
		town.hostilities.process_pending_aggression()
	_check(session.combat_encounter_coordinator().has_active_encounter(), "they fall on the player")
	await _flee(tree, session)
	_clear(town, GHOUL) # TEST-ONLY: beaten (the clearing counts them gone)
	session.advance_npc_heartbeat(1.0)
	await _settle(tree)
	session.record_journal()
	_check(state.marks.get(NIGHT, 0) == 1, "the night's 鬼卒 beaten")
	# The soil filled back in.
	hollow = await _enter(tree, session, HOLLOW, HOLLOW_POINT)
	_check(_count_in(session, HOLLOW, SHADOW) == 0, "the three shadows are not there")
	await _use(tree, hollow, SOIL, HOLLOW, false)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("填回去"), "now it can be filled in, asked first")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	session.record_journal()
	_check(state.marks.get(FILLED, 0) == 1 and state.journal.has("choyin.general/filled") and state.milestones.has("chain/choyin.general"), "filled in: seen through, the wrong way round")
	_check(DeedLog.done(state, "挖开了树王坟底下的封土，又亲手填了回去"), "its deed")
	await _use(tree, hollow, SOIL, HOLLOW)
	_check(_said(_recent(ui, 3), "没有人握着"), "the soil afterwards: three blades, nobody holding them")
	temple = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	_check(_said(_ask(temple, _first(session, TEMPLE, CRONE), "三把木刀"), "握刀的不在了"), "the 老太婆 afterwards")
	_check(session.wait_until_phase([&"midnight"]), "the next deep of night")
	town = await _enter(tree, session, TOMB, TOMB_POINT)
	_check(_count_in(session, TOMB, GHOUL) == 0, "no 鬼卒 again")
	var lines: Array[String] = _epilogue(session)
	_check(_said(lines, "握刀的没有回来。这件事，乔阴没有人知道") and not _said(lines, "入夜以后没有人敢走"), "the ending's line of it, untold: %s" % [lines])


## One who dug comes back another day: the three shadows are gone for good.
func _test_gone(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	state.marks[DUG] = 1 # TEST-ONLY
	await _enter(tree, session, HOLLOW, HOLLOW_POINT)
	_check(_count_in(session, HOLLOW, SHADOW) == 0, "dug: tomb1.c's three are off the stage")
	var lines: Array[String] = _epilogue(session)
	_check(_said(lines, "入夜以后没有人敢走"), "left open: the ending says so")


func _epilogue(session: WorldSessionController) -> Array[String]:
	var holds: Callable = session.quest_condition_test()
	var lines: Array[String] = []
	for card: EpilogueDefinition.Card in GameContent.catalog().epilogue(&"ending").cards:
		if card.card_id != &"choyin":
			continue
		for line: EpilogueDefinition.Line in card.lines:
			if line.condition == null or holds.call(line.condition):
				lines.append(line.text)
	return lines


func _standing(map: WorldMapController, npc: NpcRuntimeState, topic: String) -> NpcInquiry.Standing:
	return map.selection.topic_standing(npc, topic)


func _listed(map: WorldMapController, npc: NpcRuntimeState, topic: String) -> bool:
	return map.selection.shown_topics(npc).any(func(row: Array) -> bool: return row[0] == topic)


func _enter(tree: SceneTree, session: WorldSessionController, zone_id: StringName, point_id: StringName) -> WorldMapController:
	var map: WorldMapController = MapPlaces.enter(session, zone_id, point_id)
	await _settle(tree)
	return map


## An act used (TEST-ONLY: the player set at it); its lines read to the end unless a choice is to be met.
func _use(tree: SceneTree, map: WorldMapController, service_id: StringName, zone_id: StringName, close: bool = true) -> void:
	var act: ActService = null if map == null else map.service(service_id) as ActService
	_check(act != null and map.place_player(zone_id, MapPlaces.service_spot(map, service_id)), "TEST-ONLY: at %s" % service_id)
	await _settle(tree)
	if act != null:
		act.interact()
	await _settle(tree)
	if close:
		_close_box(map.hud())


## TEST-ONLY: out of the fight under way (the player runs until it lets them go).
func _flee(tree: SceneTree, session: WorldSessionController) -> void:
	var coordinator: CombatEncounterCoordinator = session.combat_encounter_coordinator()
	var player: WorldPlayerRuntimeState = session.player_runtime()
	var rounds: int = 0
	while coordinator.has_active_encounter() and rounds < 600:
		for info: CombatTacticalActionInfo in coordinator.action_infos():
			if info.action_id == CombatFleeTacticalPolicy.ACTION_ID:
				coordinator.submit_player_action(CombatTacticalRequest.new(StringName("flee:%d" % rounds), coordinator.active_encounter().encounter_id, player.character_id, info.action_id, info.category))
		coordinator.advance_scheduler(1.0)
		rounds += 1
	session.shared_ui().dismiss_current_panel()
	await _settle(tree)


func _clear(map: WorldMapController, definition_id: StringName) -> void:
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.definition().definition_id == definition_id and npc.exists_in_map:
			map.npcs.leave_for_good(npc)


func _count_in(session: WorldSessionController, zone_id: StringName, definition_id: StringName) -> int:
	var found: int = 0
	for map: WorldMapController in session.world_maps():
		for npc: NpcRuntimeState in map.npc_runtimes():
			if npc.definition().definition_id == definition_id and npc.world_location().zone_id == zone_id and npc.exists_in_map and not npc.has_flag(NpcDefinition.FLAG_GONE):
				found += 1
	return found


func _carried(session: WorldSessionController, definition_id: StringName) -> StringName:
	var inventory: InventoryState = session.inventory_state()
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	for item_id: StringName in inventory.direct_children(holder):
		var item: ItemInstance = session.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			return item_id
	return &""


## The one of `definition_id` the player has on.
func _worn(session: WorldSessionController, definition_id: StringName) -> StringName:
	return _carried(session, definition_id)


func _total(session: WorldSessionController, definition_id: StringName) -> int:
	var inventory: InventoryState = session.inventory_state()
	var holder := ContainmentEndpoint.new(ContainmentEndpoint.Kind.CHARACTER, session.player_runtime().character_id)
	var found: int = 0
	for item_id: StringName in inventory.direct_children(holder):
		var item: ItemInstance = session.item_instance_index().resolve(item_id)
		if item != null and item.item_definition_id == definition_id:
			found += 1
	return found


func _index(ui: SharedGameplayUI, prefix: String) -> int:
	if not ui.is_asking():
		return -1
	for index: int in ui.confirm_prompt.choice_buttons.size():
		var button: Button = ui.confirm_prompt.choice_buttons[index]
		if button.visible and button.text.begins_with(prefix):
			return index
	return -1


func _close_box(ui: SharedGameplayUI) -> void:
	if ui == null:
		return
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
	session.configure_source_entry("志怪甲", CharacterState.GENDER_MALE)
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
		_failures.append("zhiguai_general: " + message)
