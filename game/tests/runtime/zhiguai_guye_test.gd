extends "res://tests/runtime/zhiguai_general_test.gd"

## 志怪乙「云深不知处」(计划 build/plans/志怪两桩_计划.md §3; DECISIONS「志怪乙」): the second case nobody
## gives out. 姑射山's 见闻 chain is a chain of hearsay now (the stele, the herb gatherer's word, the bare
## cave and its rope, the cranes still in the crown, the fresh orchids in the 云台's vase against the one
## orchid of the 寒谷, the dregs under the furnace, the two orphans the town remembers). With three of the
## telling ones the player may speak to the 紫衣童子: one of three things, only one of them right. Right:
## keep it for them (the cranes carry the player for nothing, the boys talk) or say it out (the boys
## go down: the 云台 empty, the younger one at the 火龙将军庙's gate beside the 老太婆). Wrong: the thunder
## and the furnace, or the cranes' refusal, and the boy silent until an orchid of the 寒谷 is brought up.

const GUYE: StringName = &"guye.mountain"
const BOY: StringName = &"choyin.npc.lboy"
const CRANE: StringName = &"choyin.npc.crane"
const VENDOR: StringName = &"choyin.npc.cucurbit_seller"
const OLDMAN: StringName = &"choyin.npc.oldman"
const HELPER: StringName = &"native.npc.temple_helper"
const ROPE: StringName = &"es2:d/choyin/obj/goldenrope"
const ORCHID: StringName = &"es2:d/choyin/obj/orchid"
const TABLET: StringName = &"es2:d/choyin/obj/tablet"
const SPEAK: StringName = &"choyin.platform.speak"
const VASE: StringName = &"choyin.platform.landmark.platform"
const DREGS: StringName = &"choyin.stove.landmark.dregs"
const SUMMIT: StringName = &"choyin.platform"
const SUMMIT_POINT: StringName = &"choyin.platform.crane_arrival"
const STOVE: StringName = &"choyin.stove"
const STOVE_POINT: StringName = &"choyin.stove.platform_arrival"
const CROWN: StringName = &"choyin.craneroom"
const CROWN_POINT: StringName = &"choyin.craneroom.climb_arrival"
const CAVE: StringName = &"choyin.halfhole"
const CAVE_POINT: StringName = &"choyin.halfhole.vine_arrival"
const VENDOR_ZONE: StringName = &"choyin.s_street1"
const VENDOR_POINT: StringName = &"choyin.s_street1.cucurbit_seller.1"
const OLDMAN_ZONE: StringName = &"choyin.rockyu"
const OLDMAN_POINT: StringName = &"choyin.rockyu.oldman.1"
const RIGHT: String = "云台说对了"
const WRONG: String = "云台说错了"
const WRONGED: String = "在云台说错过"
const SHUN: String = "仙鹤不驮你"
const AMENDS: String = "赔过幽兰"
const KEPT: String = "替云台瞒着"
const SAID_OUT: String = "云台说破了"


func run_all(tree: SceneTree) -> Dictionary[String, Variant]:
	_test_guye_data()
	for test: Callable in [_test_keep, _test_say_out, _test_furnace, _test_fraud]:
		var session: WorldSessionController = await _session(tree)
		await test.call(tree, session)
		session.free()
		await tree.process_frame
	return {"assertions": _count, "failures": _failures.duplicate()}


func _test_guye_data() -> void:
	var catalog: ContentCatalog = GameContent.catalog()
	var chain: JournalChainDefinition = null
	for candidate: JournalChainDefinition in catalog.journal_chains():
		if candidate.chain_id == GUYE:
			chain = candidate
	_check(chain != null and chain.lore and not chain.guide and chain.title == "姑射山的仙人", "the case is a chain of hearsay on the 见闻 column")
	if chain == null:
		return
	var finals: Array = chain.entries.filter(func(entry: JournalEntryDefinition) -> bool: return entry.final)
	_check(finals.map(func(entry: JournalEntryDefinition) -> StringName: return entry.entry_id) == [&"kept", &"told"] and finals.all(func(entry: JournalEntryDefinition) -> bool: return not entry.deed.is_empty()), "two ways it ends, each a deed; taking a 仙丹 or an orchid ends nothing")
	for quest: StoryQuestDefinition in catalog.story_quests():
		_check(not String(quest.quest_id).contains("guye"), "no quest gives the case out: %s" % quest.quest_id)
	var boy: NpcDefinition = catalog.npc(BOY)
	_check(boy.talk().has_answer("仙人") and boy.display_name == "紫衣童子", "lboy.c's 只度有缘人 stays his answer")
	_check(boy.talk().listed_for("寒谷", {KEPT: 1}) and not boy.talk().listed_for("寒谷", {}) and not boy.talk().listed_for("丹炉", {RIGHT: 1}), "what else he says, only to one who keeps it for them")
	var boys: NpcSpawnDefinition = catalog.spawn(&"choyin.summit.platform.lboys")
	_check(boys != null and boys.quantity == 2 and boys.until != null and boys.until.key == SAID_OUT, "two of them, until it is said out")
	var helper: NpcSpawnDefinition = catalog.spawn(&"native.dragon_temple.helper")
	_check(helper != null and helper.staged and helper.zone_id == TEMPLE and catalog.npc(HELPER).combat_experience == boy.combat_experience, "the younger one at the temple's gate, on the story's stage; as hard to hit as up there")
	_check(catalog.landmark(VASE).teaches == ["看过云台"] and catalog.landmark(VASE).description.begins_with("一座精雕细琢的玉台") and catalog.landmark(VASE).description_for({SAID_OUT: 1}).contains("枯"), "platform.c's 云台 as written; withered afterwards")
	_check(catalog.landmark(DREGS) != null and catalog.landmark(DREGS).teaches == ["看过炉底"] and VoxelGlints.only_teaches(catalog.landmark(DREGS)), "the furnace's dregs: a look that tells")
	_check(catalog.service(SPEAK) != null, "where one speaks to the boys")
	_check(catalog.item(ROPE).no_drop, "the rope stays with the player")


## The clues, the right word, and keeping it for them.
func _test_keep(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var street: WorldMapController = await _enter(tree, session, VENDOR_ZONE, VENDOR_POINT)
	var vendor: NpcRuntimeState = _first(session, VENDOR_ZONE, VENDOR)
	_check(vendor != null and _standing(street, vendor, "姑射山") == NpcInquiry.Standing.LORE, "the 卖糖葫芦的's 姑射山: hearsay (淡玉色)")
	_check(_said(_ask(street, vendor, "姑射山"), "两个没爹没娘的孩子") and state.journal.has("guye.mountain/orphans"), "two orphans the town remembers, written down")
	var yu: WorldMapController = await _enter(tree, session, OLDMAN_ZONE, OLDMAN_POINT)
	_close_box(ui)
	_check(_said(_ask(yu, _first(session, OLDMAN_ZONE, OLDMAN), "仙人"), "骑着鹤走的") and state.journal.has("guye.mountain/herbman"), "the 老者: he rode a crane away")
	# Up on the 云台 with two things heard: nothing to say yet.
	var summit: WorldMapController = await _enter(tree, session, SUMMIT, SUMMIT_POINT)
	session.record_journal()
	var speak: ActService = summit.service(SPEAK) as ActService
	_check(speak != null and not speak.offers_player(), "two clues: nothing the player may say")
	_check(_count_in(session, SUMMIT, BOY) == 2, "platform.c's two boys")
	var boy: NpcRuntimeState = _first(session, SUMMIT, BOY)
	_check(_standing(summit, boy, "仙人") == NpcInquiry.Standing.LORE and not _listed(summit, boy, "寒谷"), "his 仙人 is hearsay; nothing else on his list")
	_check(_said(_ask(summit, boy, "仙人"), "只度有缘人") and state.journal.has("guye.mountain/immortal"), "只度有缘人, written down")
	_check(speak.offers_player(), "three clues: the player may speak")
	_check(summit.select_landmark(VASE) and summit.inspect_selected() and ui.inspection_text.text.contains("寒谷幽兰") and state.marks.get("看过云台", 0) == 1, "the vase looked at")
	ui.dismiss_current_panel()
	session.record_journal()
	_check(state.journal.has("guye.mountain/vase") and not state.journal.has("guye.mountain/fresh"), "the orchids in the vase; nothing to hold them against yet")
	var orchid: StringName = summit.give_new_item_to_player(ORCHID) # TEST-ONLY: picked at the 寒谷's end
	session.record_journal()
	session.record_journal()
	_check(not orchid.is_empty() and state.journal.has("guye.mountain/orchid") and state.journal.has("guye.mountain/fresh"), "one orchid down there, several up here")
	# The right word.
	await _use(tree, summit, SPEAK, SUMMIT, false)
	_check(ui.is_asking() and _index(ui, "「仙人早就不在了。」") >= 0 and _index(ui, "「仙人就在炉子里") >= 0 and _index(ui, "「没有什么仙人") >= 0 and _index(ui, "「我不说。」") < 0, "three things to say")
	if _index(ui, "「仙人早就不在了。」") < 0:
		return
	ui.confirm_prompt.choice_buttons[_index(ui, "「仙人早就不在了。」")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("收不回来") and not state.marks.has(RIGHT), "asked first through the one confirm")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	await _until_asked(tree, ui)
	_check(state.marks.get(RIGHT, 0) == 1 and not state.marks.has(WRONGED) and _said(_recent(ui, 12), "把玉瓶转了半圈") and _said(_recent(ui, 12), "鹤回来了四只"), "right: the vase is turned; the boy says it")
	_check(ui.is_asking() and _index(ui, "「我不说。」") >= 0 and _index(ui, "「山下的人该知道。」") >= 0, "then what to do with it: %s" % [_recent(ui, 4)])
	# Walked away from: asked again the next time.
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	_check(not state.marks.has(KEPT) and not state.marks.has(SAID_OUT) and speak.offers_player(), "not answered: it waits")
	await _use(tree, summit, SPEAK, SUMMIT, false)
	await _until_asked(tree, ui)
	_check(_index(ui, "「我不说。」") >= 0 and _index(ui, "「仙人早就不在了。」") < 0, "the same two")
	ui.confirm_prompt.choice_buttons[_index(ui, "「我不说。」")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("要答应吗"), "keeping it asked first")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	session.record_journal()
	_check(state.marks.get(KEPT, 0) == 1 and _said(_recent(ui, 12), "鹤认得你了"), "kept")
	_check(state.journal.has("guye.mountain/kept") and state.milestones.has("chain/guye.mountain") and _said(_recent(ui, 12), "替两个童子瞒了下来"), "seen through: the 历练 once, the deed written")
	_check(not speak.offers_player() and _count_in(session, SUMMIT, BOY) == 2, "nothing more to say; they stay")
	_check(_listed(summit, boy, "寒谷") and _said(_ask(summit, boy, "丹炉"), "丹是我们搓的"), "the boy talks now")
	# The cranes carry the player for nothing.
	var crown: WorldMapController = await _enter(tree, session, CROWN, CROWN_POINT)
	var rope: StringName = crown.give_new_item_to_player(ROPE) # TEST-ONLY: taken in the cave
	var sen: int = state.spirit.current
	crown.floor_items.act_with_item(rope)
	await _settle(tree)
	_check(session.player_runtime().world_location().zone_id == SUMMIT and state.spirit.current == sen and _said(_recent(ui, 4), "仙鹤认得你"), "a crane lowers its neck: no 神 spent")
	var lines: Array[String] = _epilogue(session)
	_check(_said(lines, "每天下寒谷采一回兰") and not _said(lines, "姑射山空了") and not _said(lines, "说错过"), "the ending: %s" % [lines])
	_check(_count_in(session, TEMPLE, HELPER) == 0, "nobody new at the temple's gate")


## Said out: the boys go down, the 云台 is empty, the younger one minds the 老太婆's stall.
func _test_say_out(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	var furnace: WorldMapController = await _enter(tree, session, STOVE, STOVE_POINT)
	_check(furnace.select_landmark(DREGS) and furnace.inspect_selected() and ui.inspection_text.text.contains("药渣") and state.marks.get("看过炉底", 0) == 1, "the dregs under the furnace")
	ui.dismiss_current_panel()
	var tablet: StringName = furnace.give_new_item_to_player(TABLET) # TEST-ONLY: taken off the floor
	var cave: WorldMapController = await _enter(tree, session, CAVE, CAVE_POINT)
	var rope: StringName = cave.give_new_item_to_player(ROPE) # TEST-ONLY: taken off the floor
	session.record_journal()
	_check(not tablet.is_empty() and not rope.is_empty() and state.journal.has("guye.mountain/dregs") and state.journal.has("guye.mountain/pill") and state.journal.has("guye.mountain/rope") and not state.milestones.has("chain/guye.mountain"), "three clues; a 仙丹 in hand ends nothing")
	var temple: WorldMapController = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	_check(_count_in(session, TEMPLE, HELPER) == 0, "nobody beside the 老太婆 yet")
	var summit: WorldMapController = await _enter(tree, session, SUMMIT, SUMMIT_POINT)
	await _use(tree, summit, SPEAK, SUMMIT, false)
	await _answer(tree, ui, "「仙人早就不在了。」")
	await _until_asked(tree, ui)
	_check(state.marks.get(RIGHT, 0) == 1 and _index(ui, "「山下的人该知道。」") >= 0, "right; the choice")
	ui.confirm_prompt.choice_buttons[_index(ui, "「山下的人该知道。」")].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("要说破吗"), "saying it out asked first")
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	session.record_journal()
	_check(state.marks.get(SAID_OUT, 0) == 1 and _said(_recent(ui, 14), "跃下云台") and _count_in(session, SUMMIT, BOY) == 0, "said out: both gone from the 云台")
	_check(state.journal.has("guye.mountain/told") and state.milestones.has("chain/guye.mountain") and _said(_recent(ui, 14), "两个童子下了山"), "seen through; the deed")
	_check(not (summit.service(SPEAK) as ActService).offers_player(), "nobody to speak to")
	_check(summit.select_landmark(VASE) and summit.inspect_selected() and ui.inspection_text.text.contains("枯了") and ui.inspection_text.text.contains("紫绦"), "the orchids wither; a purple cord on the banner's pole")
	ui.dismiss_current_panel()
	# They do not come back with the room.
	furnace = await _enter(tree, session, STOVE, STOVE_POINT)
	_check(furnace.select_landmark(DREGS) and furnace.inspect_selected() and ui.inspection_text.text.contains("干成了"), "nobody feeds the furnace")
	ui.dismiss_current_panel()
	summit = await _enter(tree, session, SUMMIT, SUMMIT_POINT)
	_check(_count_in(session, SUMMIT, BOY) == 0, "the 云台 stays empty")
	# The younger one at the temple's gate.
	temple = await _enter(tree, session, TEMPLE, TEMPLE_POINT)
	var helper: NpcRuntimeState = _first(session, TEMPLE, HELPER)
	_check(helper != null and _count_in(session, TEMPLE, HELPER) == 1 and _first(session, TEMPLE, CRONE) != null, "the younger boy beside the 老太婆")
	_check(_said(_ask(temple, helper, "仙人"), "以前不敢说") and _said(_ask(temple, helper, "婆婆"), "她都听得见"), "what he says")
	state.marks[GOT] = 1 # TEST-ONLY: 志怪甲's incense was changed
	_check(_said(_ask(temple, helper, "婆婆"), "明年入秋的香让我下去换"), "who did 甲: she has someone to hand it to")
	state.marks.erase(GOT)
	var street: WorldMapController = await _enter(tree, session, VENDOR_ZONE, VENDOR_POINT)
	_check(_said(_ask(street, _first(session, VENDOR_ZONE, VENDOR), "姑射山"), "回来了一个"), "the town sees him back")
	var lines: Array[String] = _epilogue(session)
	_check(_said(lines, "姑射山空了") and not _said(lines, "每天下寒谷采一回兰"), "the ending: %s" % [lines])


## 「仙人就在炉子里」: the thunder, the furnace; silent until an orchid is brought up.
func _test_furnace(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_three_clues(state)
	var summit: WorldMapController = await _enter(tree, session, SUMMIT, SUMMIT_POINT)
	var kee: int = state.vitality.current
	var whole: int = state.vitality.effective
	await _use(tree, summit, SPEAK, SUMMIT, false)
	await _answer(tree, ui, "「仙人就在炉子里")
	_close_box(ui)
	await _settle(tree)
	session.record_journal()
	var lost: int = kee - state.vitality.current
	_check(state.marks.get(WRONG, 0) == 1 and state.marks.get(WRONGED, 0) == 1 and not state.marks.has(RIGHT) and not state.marks.has(SHUN), "wrong")
	_check(lost >= 35 and lost <= 44 and whole - state.vitality.effective == lost and _said(_recent(ui, 12), "无数雷霆霹向你"), "platform.c's thounder(): random(10) + 35 off kee and eff_kee (%d)" % lost)
	_check(session.player_runtime().world_location().zone_id == STOVE and state.journal.has("guye.mountain/furnace"), "down in the furnace, where nobody is")
	summit = await _enter(tree, session, SUMMIT, SUMMIT_POINT)
	var speak: ActService = summit.service(SPEAK) as ActService
	await _use(tree, summit, SPEAK, SUMMIT)
	_check(not ui.is_asking() and _said(_recent(ui, 3), "云深不知处") and _said(_recent(ui, 3), "今天的兰还没有采"), "he has one line left for the player")
	# An orchid brought up: he hears the player again.
	var orchid: StringName = summit.give_new_item_to_player(ORCHID) # TEST-ONLY: picked at the 寒谷's end
	await _use(tree, summit, SPEAK, SUMMIT)
	session.record_journal()
	_check(not orchid.is_empty() and _total(session, ORCHID) == 0 and not state.marks.has(WRONG) and state.marks.get(AMENDS, 0) == 1 and state.marks.get(WRONGED, 0) == 1, "the orchid given: he listens; that it was said stays")
	_check(state.journal.has("guye.mountain/amends") and speak.offers_player(), "written down; the three things again")
	await _use(tree, summit, SPEAK, SUMMIT, false)
	_check(ui.is_asking() and _index(ui, "「仙人早就不在了。」") >= 0, "said again")
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	var lines: Array[String] = _epilogue(session)
	_check(_said(lines, "后来赔了一株寒谷的幽兰") and not _said(lines, "至今不肯同你说话"), "the ending keeps the line: %s" % [lines])


## 「你们在骗人」: 你欺负我年纪小是吗, and the cranes will not carry the player without an orchid.
func _test_fraud(tree: SceneTree, session: WorldSessionController) -> void:
	var state: CharacterState = session.player_runtime().state
	var ui: SharedGameplayUI = session.shared_ui()
	_three_clues(state)
	var summit: WorldMapController = await _enter(tree, session, SUMMIT, SUMMIT_POINT)
	# One the thunder would knock out is told so before the word is said (the rule on choices
	# that knock out), after the option's own question.
	var whole: CharacterResourceState = state.vitality
	state.vitality = CharacterResourceState.new(40, whole.effective, whole.maximum) # TEST-ONLY: hurt
	await _use(tree, summit, SPEAK, SUMMIT, false)
	await _answer(tree, ui, "「仙人就在炉子里")
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("撑不住") and ui.confirm_prompt.message.text.contains("44") and not state.marks.has(WRONG), "40 kee against a thunder of up to 44: asked again, the cost named")
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and _index(ui, "「仙人早就不在了。」") >= 0 and not state.marks.has(WRONG) and state.vitality.current == 40, "walked back from: the three things again, nothing done")
	ui.confirm_prompt.cancel_button.pressed.emit()
	await _settle(tree)
	_close_box(ui)
	state.vitality = whole
	var kee: int = state.vitality.current
	await _use(tree, summit, SPEAK, SUMMIT, false)
	await _answer(tree, ui, "「没有什么仙人")
	_close_box(ui)
	session.record_journal()
	_check(state.marks.get(WRONG, 0) == 1 and state.marks.get(SHUN, 0) == 1 and state.vitality.current == kee and session.player_runtime().world_location().zone_id == SUMMIT, "wrong; no thunder, still on the 云台")
	_check(_said(_recent(ui, 14), "紫衣童子拧眉说道：你欺负我年纪小是吗？") and state.journal.has("guye.mountain/fraud"), "lboy.c's line: %s" % [_recent(ui, 14)])
	var lines: Array[String] = _epilogue(session)
	_check(_said(lines, "至今不肯同你说话"), "the ending: %s" % [lines])
	var crown: WorldMapController = await _enter(tree, session, CROWN, CROWN_POINT)
	var rope: StringName = crown.give_new_item_to_player(ROPE) # TEST-ONLY: taken in the cave
	var sen: int = state.spirit.current
	crown.floor_items.act_with_item(rope)
	await _settle(tree)
	_check(session.player_runtime().world_location().zone_id == CROWN and state.spirit.current == sen and _said(_recent(ui, 4), "不肯让你近身"), "the cranes will not carry the player")
	crown.give_new_item_to_player(ORCHID) # TEST-ONLY: picked at the 寒谷's end
	crown.floor_items.act_with_item(rope)
	await _settle(tree)
	_check(session.player_runtime().world_location().zone_id == SUMMIT and state.spirit.current == sen - 50, "with an orchid in hand they do, as goldenrope.c: 50 sen")
	summit = session.active_map() as WorldMapController
	await _use(tree, summit, SPEAK, SUMMIT)
	_check(not state.marks.has(WRONG) and not state.marks.has(SHUN) and _total(session, ORCHID) == 0, "the orchid given: the boy listens, the cranes carry again")


## TEST-ONLY: three of the telling things written on the 见闻.
func _three_clues(state: CharacterState) -> void:
	for clue: String in ["rope", "cranes", "vase"]:
		state.journal["guye.mountain/%s" % clue] = 1


## One of the three things said, through its confirm.
func _answer(tree: SceneTree, ui: SharedGameplayUI, prefix: String) -> void:
	await _until_asked(tree, ui)
	_check(_index(ui, prefix) >= 0, "may say %s" % prefix)
	if _index(ui, prefix) < 0:
		return
	ui.confirm_prompt.choice_buttons[_index(ui, prefix)].pressed.emit()
	await _settle(tree)
	_check(ui.is_asking() and ui.confirm_prompt.message.text.contains("收不回来"), "%s asked first" % prefix)
	ui.confirm_prompt.confirm_button.pressed.emit()
	await _settle(tree)


## The lines before a choice read through (TEST-ONLY) until the choice is asked.
func _until_asked(tree: SceneTree, ui: SharedGameplayUI) -> void:
	for frame: int in 240:
		if ui.is_asking():
			return
		_close_box(ui)
		await tree.process_frame
