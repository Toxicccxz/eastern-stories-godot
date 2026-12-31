class_name SharedGameplayUI
extends CanvasLayer
## The exploration HUD: the status card, the target's prompt and the interaction popup,
## the shared panel frame, the toasts (laid out by SharedGameplayLayout) and the menu
## window (GameMenu). This class keeps the Node lifecycle, the
## widgets the layout fills and the constants other scripts read; the rest lives in its
## components (message_log, card, selection, actions, ask, items, panels, questions), and
## every public method here forwards to one of them.

const MAX_LOG_LINES: int = 60
const WorldPlayerRuntimeType := preload(
	"res://runtime/characters/world_player_runtime_state.gd"
)

## The status card: the player's name, the place (world_title), 精/气/神 as bars with
## their numbers, and the conditions line (player_vitality_text, 蛇毒).
var player_name: Label
var world_title: Label
var player_essence: ProgressBar
var player_essence_text: Label
var player_vitality: ProgressBar
var player_vitality_value: Label
var player_spirit: ProgressBar
var player_spirit_text: Label
var player_vitality_text: Label
## The conditions' pictures, before their names on that line.
var player_conditions: ConditionSigns
## Under it, while the player's water or food runs low (DECISIONS「口渴和饿」): a word each, red
## once it is gone.
var player_needs: Control
var player_thirst: Label
var player_hunger: Label
## The 目标 row (前两小时 A): the tracked quest's step (任务系统), else a guide chain's next step.
var player_objective: Label
## Under it, in red: the experience the place it leads to suits, while the player has far less.
var player_danger: Label
## The 建议 row under it (任务系统, owner Q1): the guide chain's next step while a quest holds 目标.
var player_advice: Label
## The 风 row (第十章 A, DECISIONS「风」): where a guiding wind comes from; hidden off its zones.
var player_wind: Label
## The 时辰 row (DECISIONS「一直白天只改画面」): the real hour while the 昼夜 setting holds the light.
var player_time: Label
var selected_target_label: Label
var target_vitality: ProgressBar
var target_vitality_text: Label
var inspect_button: Button
var attack_button: Button
var spar_button: Button
var ask_button: Button
var portal_button: Button
var open_loot_button: Button
## 驱尸 (necromancy/animate.c) on the selected corpse, when the player's spells reach it.
var animate_button: Button
## 疗伤他人 (lotusforce/lifeheal.c) on the selected NPC, when the player's force reaches it.
var lifeheal_button: Button
## 心识神通 (essencemagic/heart_sense.c) on the selected NPC lying unconscious, when the
## player's magic reaches it.
var heart_sense_button: Button
## 游识神通's question (DriftSensePanel), opened from the 武学 page.
## steal <item> from the selected NPC (cmds/std/steal.c): its list (StealPanel).
var steal_button: Button
var steal_panel: StealPanel
## bribe the constable leading the player (d/choyin/npc/yamen_po.c accept_bribery()): BribePanel.
var bribe_button: Button
var bribe_panel: BribePanel
## The menu window and its pages (角色, 武学, 背包, 任务 with the log).
var menu: GameMenu
var character_sheet: CharacterSheet
var arts_page: MartialArtsPage
## 背包: the inventory panel itself (its sections, list and item read).
var inventory_page: Control
## 任务: the quests, the story chains, 朱鸿雪's task and the message log (任务系统;「山水行路册」).
var quest_page: QuestPage
var standing_page: StandingPage
var codex_page: CodexPage
var map_page: MapPage
## How many records (journal entries and quest keys) the 任务 page showed when it was filled last.
var _journal_shown: int = -1
## The 任务 page is being filled again while it is open (not shown anew: nothing plays).
var _journal_refilled: bool = false
var inspection_text: RichTextLabel
var combat_log: MessageLedger
var loot_panel: OldPineLootPanel
var inventory_panel: PlayerInventoryPanel
## Asked in the shared frame before an important or deadly choice (ask_first()).
var confirm_prompt: ConfirmPrompt

# TRANSLATORS: asked before 攻击 on the player's own master: killing them is killing one's master (killer_reward(), betrayal's cost). {master} the NPC, {family} the player's family (封山剑派), {score} the player's 综合评价 now, {next} the betrayals counted after it.
const MASTER_ATTACK_WARNING: String = "{master}是你的师父。攻击就是生死相搏；若你亲手杀了{master}，便是弑师，等同背叛师门：\n· 被逐出{family}，门派、师父和称号都没有了。\n· 综合评价清零（现在是 {score}）。\n· 背叛师门的次数变成 {next} 次。\n确定要攻击吗？"

var _player: WorldPlayerRuntimeType
var _player_picture := PlayerBust.new()
const ALERT_COLOR: Color = Color("ff7a66")
## Plain log text is a light grey, so ES2's HIW (bright white) stands out from it
## (owner, modern fixes II); toasts and the battle log share it. MessageLedger uses darker inks.
const PLAIN_LOG_COLOR: Color = Color(0.78, 0.79, 0.76)
## How include/ansi.h's bright colours look in the log and in the HUD's toasts: each its own hue,
## aged to sit on wood (no neon green or cyan; DECISIONS「一笔」).
const ES2_COLORS: Dictionary[StringName, Color] = {
	ColoredLine.HIR: ALERT_COLOR,
	ColoredLine.HIY: Color(1.0, 0.9, 0.35),
	ColoredLine.HIC: Color("a9cfdc"),
	ColoredLine.HIW: Color(1.0, 1.0, 1.0),
	ColoredLine.HIM: Color("f0a0c8"),
	ColoredLine.HIG: Color("c3d584"),
	ColoredLine.HIB: Color("9fb2e6"),
	ColoredLine.CYN: Color("8db3bb"),
	ColoredLine.RED: Color("e4705c"),
	ColoredLine.GRN: Color("9db868"),
}
var _presentation_layout: SharedGameplayLayout
var life_overlay: PlayerLifeOverlay
## 歇到回满's band over the world (DECISIONS「歇到回满」).
var rest_overlay: RestOverlay
## The fade and the place's banner around a map change (DECISIONS「手感」).
var view_overlay: WorldViewOverlay
## 成长时刻 (DECISIONS「练功演出」): a gain of the player's marked for a moment, over every window.
var growth_moments: GrowthMoments
## The card after a 切磋 (SparSummaryPanel).
var spar_summary: SparSummaryPanel
## What someone says as a fight ends, kept until its screens are gone (npc_says_after_fight()):
## [speaker, lines, spoken, said] each; `_fight_told`: the fight's result has been shown since.
var _after_fight_speech: Array[Array] = []
var _fight_told: bool = false
## Lines kept until the player can read them (append_when_seen()), and pages (read_when_up()).
var _unseen_lines: Array[ColoredLine] = []
var _unread_pages: Array[Callable] = []
## The ring and prompt on what E / A goes to (DECISIONS「手感」,「说话和交互」).
var focus_marker: WorldFocusMarker
## 脚力, at the player's feet while travelling or catching breath.
var stamina_bar: WorldStaminaBar
var scenic_overlay: ScenicRestOverlay
## The interaction popup (DECISIONS「说话和交互」): what the target is and offers.
var interaction_panel: InteractionPanel
## What NPCs say, over their heads (DECISIONS「手感」).
var speech_bubbles: WorldSpeechBubbles
## 新手提示 (DECISIONS「新手提示」): the corner tips, over the menu.
var tips: TipCoach
var _session: WorldSessionController
var _bound_map: WorldResidentMapController
## As with the viewing side, remember the player's choice for this session across maps.
var _close_view: bool = false
## Space is both glide and confirm. Only a short, stationary tap confirms in the world.
const GLIDE_TAP_SECONDS := 0.25
var _glide_tap_left: float = 0.0
## SceneBars' progress (scene_cover()), and whether the open menu hides the card and the toasts.
var _scene_cover: float = 0.0
var _menu_hides_hud: bool = false
var _elapsed: float = 0.0

## Constants that moved with their components, still readable here.
const ARMED_SPAR_WARNING := SharedUiContextActions.ARMED_SPAR_WARNING
const DEADLY_SPAR_WARNING := SharedUiContextActions.DEADLY_SPAR_WARNING
const STRONGER_SPAR_WARNING := SharedUiContextActions.STRONGER_SPAR_WARNING
const ARMED_STRONGER_SPAR_WARNING := SharedUiContextActions.ARMED_STRONGER_SPAR_WARNING
const ANIMATE_FAINT_WARNING := SharedUiContextActions.ANIMATE_FAINT_WARNING
const LIFEHEAL_HINT := SharedUiContextActions.LIFEHEAL_HINT
const HEART_SENSE_HINT := SharedUiContextActions.HEART_SENSE_HINT
const HEART_SENSE_WARNING := SharedUiContextActions.HEART_SENSE_WARNING
const HEART_SURE_FAIL := SharedUiContextActions.HEART_SURE_FAIL
const HEART_MAY_FAIL := SharedUiContextActions.HEART_MAY_FAIL
const HEART_SPENT := SharedUiContextActions.HEART_SPENT
const STEAL_HINT := SharedUiContextActions.STEAL_HINT
const BRIBE_HINT := SharedUiContextActions.BRIBE_HINT
const STRONGER_STEAL_WARNING := SharedUiContextActions.STRONGER_STEAL_WARNING
const ANIMATE_HINT := SharedUiContextActions.ANIMATE_HINT
const ORDINATION_WARNING := SharedUiAskPanel.ORDINATION_WARNING
const DISSOLVE_WARNING := SharedUiInventory.DISSOLVE_WARNING
const HANG_WARNING := SharedUiInventory.HANG_WARNING
const SCRIBE_FAINT_WARNING := SharedUiInventory.SCRIBE_FAINT_WARNING
const SCRIBE_DEATH_WARNING := SharedUiInventory.SCRIBE_DEATH_WARNING
const HAUNT_MASTER_WARNING := SharedUiInventory.HAUNT_MASTER_WARNING
const GIVE_MONEY_ASK_AT := SharedUiInventory.GIVE_MONEY_ASK_AT
const GIVE_EQUIPPED_WARNING := SharedUiInventory.GIVE_EQUIPPED_WARNING
const GIVE_MONEY_WARNING := SharedUiInventory.GIVE_MONEY_WARNING
const VOID_FAINT_WARNING := SharedUiPanels.VOID_FAINT_WARNING
const DRIFT_FAINT_WARNING := SharedUiPanels.DRIFT_FAINT_WARNING

## The HUD's components (code moved out of this file; this class forwards to them).
var message_log: SharedUiMessageLog = SharedUiMessageLog.new(self)
var card: SharedUiStatusCard = SharedUiStatusCard.new(self)
var selection: SharedUiSelection = SharedUiSelection.new(self)
var actions: SharedUiContextActions = SharedUiContextActions.new(self)
var ask: SharedUiAskPanel = SharedUiAskPanel.new(self)
var dialogue_box: WorldDialogueBox
## 过场演出 A (DECISIONS「过场黑边」): a scene's black bars; the HUD steps away while they are in.
var scene_bars: SceneBars
## 终章 C (DECISIONS「结局讲述」): the ending told over the 沙盘.
var epilogue: EpilogueOverlay
var items: SharedUiInventory = SharedUiInventory.new(self)
var panels: SharedUiPanels = SharedUiPanels.new(self)
var questions: SharedUiQuestions = SharedUiQuestions.new(self)
var nearby: SharedUiNearby = SharedUiNearby.new(self)
var waits: SharedUiWaits = SharedUiWaits.new(self)


func _ready() -> void:
	_session = get_parent() as WorldSessionController
	if _session != null:
		_session.day_phase_began.connect(message_log.note_day_phase)
		_session.day_phase_began.connect(func(_phase: DayPhaseDefinition) -> void: card.refresh_hour())
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	process_physics_priority = -100
	_presentation_layout = SharedGameplayLayout.new()
	_presentation_layout.name = "PresentationLayout"
	add_child(_presentation_layout)
	_presentation_layout.build(self)
	# Under the HUD's panels, over the map.
	focus_marker = WorldFocusMarker.new()
	focus_marker.configure(self)
	add_child(focus_marker)
	move_child(focus_marker, 0)
	speech_bubbles = WorldSpeechBubbles.new()
	speech_bubbles.configure(self)
	add_child(speech_bubbles)
	move_child(speech_bubbles, 1)
	scene_bars = SceneBars.new()
	scene_bars.configure(self)
	add_child(scene_bars)
	move_child(scene_bars, 2)
	dialogue_box = WorldDialogueBox.new()
	dialogue_box.configure(self)
	add_child(dialogue_box)
	move_child(dialogue_box, 3)
	stamina_bar = WorldStaminaBar.new()
	add_child(stamina_bar)
	move_child(stamina_bar, 0)
	dialogue_box.read_out.connect(_read_out)
	dialogue_box.closed_unread.connect(_closed_unread)
	epilogue = EpilogueOverlay.new()
	add_child(epilogue)
	tips = TipCoach.new()
	tips.configure(self)
	add_child(tips)
	inspect_button.pressed.connect(actions.inspect_context)
	attack_button.pressed.connect(actions.attack_context)
	spar_button.pressed.connect(actions.spar_context)
	ask_button.pressed.connect(actions.ask_context)
	portal_button.pressed.connect(actions.traverse_context)
	open_loot_button.pressed.connect(actions.loot_context)
	animate_button.pressed.connect(actions.animate_context)
	animate_button.tooltip_text = SharedUiContextActions.ANIMATE_HINT
	lifeheal_button.pressed.connect(actions.lifeheal_context)
	lifeheal_button.tooltip_text = SharedUiContextActions.LIFEHEAL_HINT
	heart_sense_button.pressed.connect(actions.heart_sense_context)
	heart_sense_button.tooltip_text = SharedUiContextActions.HEART_SENSE_HINT
	steal_button.pressed.connect(actions.steal_context)
	steal_button.tooltip_text = SharedUiContextActions.STEAL_HINT
	steal_panel.chosen.connect(actions.steal_choose)
	steal_panel.cancelled.connect(panels.close_panel_of.bind(steal_panel))
	bribe_button.pressed.connect(actions.bribe_context)
	bribe_button.tooltip_text = SharedUiContextActions.BRIBE_HINT
	bribe_panel.bribed.connect(actions.bribe)
	bribe_panel.cancelled.connect(panels.close_panel_of.bind(bribe_panel))
	loot_panel.take_requested.connect(actions.take_context)
	loot_panel.take_all_requested.connect(actions.take_all_context)
	inventory_panel.wield_requested.connect(items.wield_item)
	inventory_panel.unwield_requested.connect(items.unwield_item)
	inventory_panel.wear_requested.connect(items.wear_item)
	inventory_panel.remove_requested.connect(items.remove_item)
	inventory_panel.drop_requested.connect(items.drop_item)
	inventory_panel.put_requested.connect(items.put_item)
	inventory_panel.play_requested.connect(items.play_item)
	inventory_panel.apply_requested.connect(items.apply_item)
	inventory_panel.act_requested.connect(items.act_with_item)
	inventory_panel.dissolve_requested.connect(items.dissolve_with)
	inventory_panel.hang_requested.connect(items.hang_with)
	inventory_panel.pour_requested.connect(items.pour_item)
	inventory_panel.take_out_requested.connect(items.take_out_item)
	inventory_panel.put_into_requested.connect(items.put_into_carried)
	inventory_panel.scribe_requested.connect(items.scribe_on)
	inventory_panel.attach_requested.connect(items.attach_sheet)
	inventory_panel.supplies_used.connect(items.supplies_used)
	# The rows' pictures, taken once a run (VoxelItemLook).
	var icons := ItemIcons.new()
	add_child(icons)
	inventory_panel.icons = icons
	interaction_panel = InteractionPanel.new()
	_presentation_layout.holding.add_child(interaction_panel)
	interaction_panel.icons = icons
	interaction_panel.hold_look(_presentation_layout.details)
	interaction_panel.chosen.connect(_on_interaction_chosen)
	# 查看's bookmark and the popup's own 返回 / 关闭 (DECISIONS「交互窗口」).
	interaction_panel.look_asked.connect(func() -> void: _presentation_layout.close_page())
	interaction_panel.close_asked.connect(dismiss_current_panel)
	confirm_prompt.confirmed.connect(questions.on_prompt_confirmed)
	confirm_prompt.cancelled.connect(questions.on_prompt_cancelled)
	confirm_prompt.chosen.connect(questions.on_prompt_chosen)
	_build_menu()
	scenic_overlay = ScenicRestOverlay.new()
	add_child(scenic_overlay)
	arts_page.configure(_session)
	if _session != null:
		life_overlay = PlayerLifeOverlay.new()
		life_overlay.name = "PlayerLifeOverlay"
		life_overlay.configure(_session)
		_session.add_child.call_deferred(life_overlay)
		rest_overlay = RestOverlay.new()
		rest_overlay.name = "RestOverlay"
		rest_overlay.configure(_session)
		_session.add_child.call_deferred(rest_overlay)
		view_overlay = WorldViewOverlay.new()
		view_overlay.name = "WorldViewOverlay"
		view_overlay.configure(_session)
		_session.add_child.call_deferred(view_overlay)
		growth_moments = GrowthMoments.new()
		growth_moments.name = "GrowthMoments"
		growth_moments.configure(_session)
		_session.add_child.call_deferred(growth_moments)
		spar_summary = SparSummaryPanel.new()
		spar_summary.name = "SparSummaryPanel"
		spar_summary.configure(_session)
		_session.add_child.call_deferred(spar_summary)


## `speaker` says `lines` (DECISIONS「说话和交互」): into 消息, and over their head as
## `spoken` (what is said, in the alert red when `alert`); no toast while bubbles show.
## With no speaker (an item's act: the golden rope, a letter) they are the game's own
## message, toasted as ever — unless a room's own command is being told as a scene (过场演出
## 房间动作; DECISIONS「房间动作当过场」): then what nobody says is read in the dialogue box too, a
## page a line, under no name. DECISIONS「长话进对话框」: so is what someone says to the player that is
## more than a glance takes in; a 喝令 (`alert`), what is only overheard (`chat`) and a guard's word to
## one walking past (`passing`) never are.
func npc_says(speaker: NpcRuntimeState, lines: Array[ColoredLine], spoken: Array[String], alert: bool = false, chat: bool = false, passing: bool = false) -> void:
	if speaker == null and _teller() != WorldMapNpcLife.ACT_TELLER:
		message_log.append_colored_lines(lines)
		_pass_pages(lines)
		return
	# Each spoken line's marked words, before the log finishes the lines for the shown language.
	var marked: Dictionary[String, Array] = {}
	for line: ColoredLine in lines:
		if not line.keys.is_empty():
			marked[line.text] = line.keys
	# 过场演出 B: each spoken line's page of the scene (ColoredLine.beat), in the order said.
	var pages: Dictionary[String, Array] = {}
	for line: ColoredLine in lines:
		if line.beat != null:
			if not pages.has(line.text):
				pages[line.text] = []
			pages[line.text].append(line.beat)
	var teller: StringName = _teller()
	if teller.is_empty() and not alert and not chat and not passing and GameContent.catalog().pacing().feel.reads_in_box(spoken):
		teller = WorldDialogueBox.PAGED_ACT
	# What is read in the box is lit in 消息 too; a bubble's line is not (DECISIONS「关键信息高亮」).
	message_log.append_speech(lines, not teller.is_empty())
	if teller.is_empty():
		speech_bubbles.say(speaker, spoken, alert, chat)
		_pass_pages(lines)
	else:
		var keys: Array[Array] = []
		var beats: Array = []
		for text: String in spoken:
			keys.append(marked.get(text, []))
			var waiting: Array = pages.get(text, [])
			beats.append(waiting.pop_front() if not waiting.is_empty() else null)
		dialogue_box.say("" if speaker == null else tr(speaker.definition().display_name), spoken, teller, speaker, keys, beats)
		# A staged line that is not spoken (it has no page) is gone through at once.
		for waiting: Array in pages.values():
			for beat: Variant in waiting:
				stage_page_left(beat)


## A paged act: log the line now, open its page once the act reaches the choice or ends.
## Capture the face for this page now, even if the clock passes dawn before it shows. With no
## `speaker` it is what happens, told by nobody.
func dialogue_page(speaker: NpcRuntimeState, line: ColoredLine, outfit: String, expression: String) -> Callable:
	if speaker == null:
		message_log.append_speech([line], true)
		var told: Array[String] = [line.text]
		var lit: Array[Array] = [line.keys]
		return dialogue_box.say.bind("", told, WorldDialogueBox.PAGED_ACT, null, lit)
	var name_shown: String = tr(speaker.definition().display_name)
	var id: String = PersonPortraits.npc_id(speaker, _session, outfit)
	var portrait: Texture2D = PersonPortraits.bust(id, PersonPortraits.expression(speaker) if expression.is_empty() else expression)
	var spoken: Array[String] = [line.text]
	var keys: Array[Array] = [line.keys]
	speech_bubbles.forget(speaker.character_id)
	message_log.append_speech([line], true)
	return dialogue_box.say.bind(name_shown, spoken, WorldDialogueBox.PAGED_ACT, speaker, keys, [], portrait)


# --- 过场演出 B (DECISIONS「过场动作」): the dialogue box's pages and the map's staging ---


## The map's staging of the scene being told (null: no map).
func staging() -> WorldMapStaging:
	var map: WorldMapController = null if _session == null else _session.active_map() as WorldMapController
	return null if map == null else map.staging


## The page of `beat` (a scene's line; null: none) shows in the dialogue box / goes from it.
func stage_page_shown(beat: RefCounted) -> void:
	var stage: WorldMapStaging = staging()
	if stage != null and beat is WorldMapStaging.Beat:
		stage.page_shown(beat)


func stage_page_left(beat: RefCounted) -> void:
	var stage: WorldMapStaging = staging()
	if stage != null and beat is WorldMapStaging.Beat:
		stage.page_left(beat)


## `lines` of a staged scene are not read in the dialogue box: their pages are gone through now.
func _pass_pages(lines: Array[ColoredLine]) -> void:
	for line: ColoredLine in lines:
		stage_page_left(line.beat)


## Seconds what a scene shows still takes (a page waits this long before it goes on by itself).
func stage_left() -> float:
	var stage: WorldMapStaging = staging()
	return 0.0 if stage == null else stage.left_seconds()


## The box read out `teller`'s last line: the next line of that sequence now — once what the
## scene still shows is over (someone walking out: the world held meanwhile).
func _read_out(teller: StringName) -> void:
	var stage: WorldMapStaging = staging()
	if stage == null or not stage.pages_read(waits.hurry_teller.bind(teller)):
		waits.hurry_teller(teller)
	_act_scene_read()


## The box was shut before it was read out (a fight, a fall): what the scene was showing is over.
## A box that hosted a question (answered, or walked away from) had no told page cut short: what
## the scene still shows only goes to its end, and the scene goes on.
func _closed_unread() -> void:
	var stage: WorldMapStaging = staging()
	if stage == null:
		return
	if dialogue_box.closed_hosting:
		stage.finish()
	else:
		stage.settle()
	_act_scene_read()


## 过场演出 房间动作: the box has no page left of a room's own scene (WorldMapNpcLife): it is over once
## what it still shows is.
func _act_scene_read() -> void:
	var map: WorldMapController = null if _session == null else _session.active_map() as WorldMapController
	if map != null:
		map.npc_life.act_scene_read()


## A scene's actions play on with no page open: E / A takes them to their end.
func _stage_between() -> bool:
	var stage: WorldMapStaging = staging()
	return stage != null and stage.between()


## The names the player's next quest steps lead to (StoryKeyTerms), as authored: what a line in
## the dialogue box and in 消息 is lit for by itself. Not the place they stand in nor who stands
## there with them.
func key_terms() -> Array[String]:
	var map: WorldMapController = null if _session == null else _session.active_map() as WorldMapController
	if map == null or _player == null:
		return []
	var here: StringName = _player.world_location().zone_id
	var present: Array[StringName] = []
	for npc: NpcRuntimeState in map.npc_runtimes():
		if npc.exists_in_map and npc.world_location().zone_id == here:
			present.append(NpcDefinition.unnamed_id(npc.definition().definition_id))
	return StoryKeyTerms.upcoming(GameContent.catalog(), _player.state, here, present)


## How far a scene's black bars are in (SceneBars; 0 away, 1 whole): the status card and the
## toasts fade away with them, the toasts keeping what comes for after the scene.
func scene_cover(amount: float) -> void:
	_scene_cover = clampf(amount, 0.0, 1.0)
	_presentation_layout.toasts.held = scene_covered()
	_fade_hud()


## A scene's bars or a quiet view: no room text, quest markers or exit arrows.
func scene_covered() -> bool:
	return _scene_cover > 0.0 or sitting_at_view()


func sitting_at_view() -> bool:
	return scenic_overlay != null and scenic_overlay.visible


## The nearby list refreshes less often than movement. Check that the offered seat is
## still the one within reach before asking the live map to begin.
func sit_at(map: WorldMapController, id: StringName) -> void:
	if not is_instance_valid(map) or map != _session.active_map() or panel_open() or menu.is_presented() or dialogue_box.is_open() or scene_covered() or card_over():
		return
	var spot := map.scenic_spot()
	if spot != null and spot.id == id and map.begin_scenic_rest():
		_follow_scenic_rest(map)


func _follow_scenic_rest(map: WorldMapController) -> void:
	var was := sitting_at_view()
	scenic_overlay.follow(map)
	if sitting_at_view() == was:
		return
	_glide_tap_left = 0.0
	_presentation_layout.bar.visible = not sitting_at_view()
	speech_bubbles.visible = not sitting_at_view()
	_presentation_layout.toasts.held = scene_covered()
	_fade_hud()
	_elapsed = INF


## The status card and the toasts as the open menu and a scene leave them.
func _fade_hud() -> void:
	var alpha: float = 0.0 if _menu_hides_hud or sitting_at_view() else 1.0 - _scene_cover
	for part: CanvasItem in [_presentation_layout.bar, _presentation_layout.toasts]:
		if part != null:
			part.modulate.a = alpha


## The dialogue box takes the foot of the screen: the toasts stand on it.
func toasts_lift(height: float) -> void:
	_presentation_layout.toasts.lift = height


## The toasts' stack, lifted by the dialogue box, never climbs over the status card, nor over what stands
## under the card in a small window: a place's name as the player arrives, a room's text, the slip one wakes to.
func _keep_toasts_under() -> void:
	var above: Array[Rect2] = [card_rect()]
	if is_instance_valid(view_overlay):
		above.append_array([view_overlay.banner_rect(), view_overlay.room_rect()])
	if is_instance_valid(growth_moments):
		above.append(growth_moments.paper_rect())
	if is_instance_valid(life_overlay):
		above.append(life_overlay.notice_rect())
	_presentation_layout.toasts.keep_under(above)


## Whose story is being told now, read in the dialogue box, not overheard (DECISIONS「对话框」).
func _teller() -> StringName:
	var map: WorldMapController = null if _session == null else _session.active_map() as WorldMapController
	return map.npc_life.teller if map != null and GameContent.catalog().pacing().feel.shows_dialogue_box() else &""


## The session this HUD shows (null in a bare fixture).
func session() -> WorldSessionController:
	return _session


## A card over the world with 继续 (PlayerLifeOverlay; 前两小时 A/B: 拜师, the opening):
## world time held while it shows. Nothing without the overlay (a bare fixture).
func show_card(text: String) -> void:
	if is_instance_valid(life_overlay):
		life_overlay.show_card(text)


## 歇到回满 (DECISIONS「歇到回满」): the window it was pressed in closes and the player rests,
## world time passing; `after` runs once all three are full (the page opens again). "" when the
## rest begins, else why not (also into 消息).
func rest(after: Callable = Callable()) -> String:
	if not is_instance_valid(rest_overlay) or _session == null:
		return ""
	var refused: String = _session.rest_refusal()
	if refused.is_empty():
		close_menu()
		if interaction_open():
			_presentation_layout.close_frame()
		refused = rest_overlay.begin(after)
	if not refused.is_empty():
		var lines: Array[ColoredLine] = [ColoredLine.new(refused)]
		append_colored_lines(lines)
	return refused


## Where the status card is on the screen (what overlays keep clear of).
func card_rect() -> Rect2:
	return _presentation_layout.bar.get_global_rect()


## Where the HUD has words over the map now: the status card, the room's text, the toasts, a growth paper. What
## is said over a head keeps clear of them (WorldSpeechBubbles).
func word_rects() -> Array[Rect2]:
	var wanted: Array[Rect2] = [card_rect() if _presentation_layout.bar.modulate.a > 0.0 else Rect2(), _presentation_layout.toasts.standing_rect()]
	if is_instance_valid(view_overlay):
		wanted.append(view_overlay.room_rect())
	if is_instance_valid(growth_moments):
		wanted.append(growth_moments.paper_rect())
	var rects: Array[Rect2] = []
	for rect: Rect2 in wanted:
		if rect.has_area():
			rects.append(rect)
	return rects


## A panel (a shop, a question, 打听) has the shared frame.
func panel_open() -> bool:
	return _presentation_layout.frame.visible


## Where the shared frame is on the screen, or an empty rectangle (nothing has it).
func frame_rect() -> Rect2:
	return _presentation_layout.frame.get_global_rect() if panel_open() else Rect2()


## The shared frame is to be seen: not standing aside for a training shown on the map (练功演出).
func frame_seen() -> bool:
	return panel_open() and _presentation_layout.frame.modulate.a > 0.0


## The selected thing's details (目标详情) are open.
func details_shown() -> bool:
	return panel_open() and _presentation_layout.details.is_visible_in_tree()


## The overlays join the session a frame late; free them if the session never got them.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if is_instance_valid(life_overlay) and life_overlay.get_parent() == null:
			life_overlay.free()
		if is_instance_valid(view_overlay) and view_overlay.get_parent() == null:
			view_overlay.free()
		if is_instance_valid(rest_overlay) and rest_overlay.get_parent() == null:
			rest_overlay.free()
		if is_instance_valid(growth_moments) and growth_moments.get_parent() == null:
			growth_moments.free()
		if is_instance_valid(spar_summary) and spar_summary.get_parent() == null:
			spar_summary.free()
	elif what == NOTIFICATION_TRANSLATION_CHANGED and _presentation_layout != null and is_inside_tree():
		# The selection's name and an open panel were put together in the old language;
		# the heading and the status line follow on the next refresh, the log keeps its lines.
		selected_target_label.text = selection.selection_text()
		# An open 打听 list reads its topics, speaker and prompt again in the new language.
		ask.relabel()
		_presentation_layout.refresh_card_type()
		_presentation_layout.close_frame()
		# The card shows behind 系统 too, where the language is changed (设置): its lines now.
		if _player != null:
			card.refresh_exploration()
		if menu != null:
			menu.fit_tabs()
		if menu != null and menu.is_presented():
			menu_tab_shown(menu.current_tab())


func configure(player: WorldPlayerRuntimeType) -> bool:
	if player == null or not player.is_valid():
		return false
	# Start from what this character brings into the world, including a restored game.
	# A first visit to a page may already have news. None of these bookmarks are saved.
	if player != _player and _session != null:
		character_sheet.remember(player, _session)
		quest_page.remember(player.state)
		standing_page.remember(_session.quest_condition_test(), player.state)
		codex_page.remember(player.state)
	_player = player
	selection.set_selected_target(null)
	selection.refresh_live_state()
	return true


## The HUD's input while the player walks (keys and pad; DECISIONS「说话和交互」): interact
## (E, A) or Enter / Space does what the target offers (SharedUiNearby: a door opens, a
## thing with several options opens the interaction popup), or 继续 when someone is telling
## the player something and only people stand by; nearby_focus (Tab, Y), Q / LB and RB
## step the target through what is in reach; a menu key (C, K, I, J) opens that tab,
## menu_open (M, Start) the menu on its last tab, look_around (L, X) is 观察, view_side (V, the
## right stick pressed) turns the voxel view to its other side. Z or pressing the left stick
## switches between far and near. The open menu and the popup take their own keys.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if menu.is_presented():
		if arts_page.drift_panel.is_visible_in_tree() and not _presentation_layout.frame.visible and event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			panels.drift_cancel()
		elif arts_page.sheet_open() and arts_page.is_visible_in_tree() and not _presentation_layout.frame.visible and event.is_action_pressed("ui_cancel"):
			# 小屏: an entry's sheet lies over the 武学谱; Esc / B is its 返回 wherever the focus is.
			get_viewport().set_input_as_handled()
			arts_page.step_back()
		return
	# A line of the dialogue box went by itself a moment ago (DECISIONS「过场读法」): the press
	# that comes now was meant for it, and takes nothing else on either (the next line, an
	# answer of the question that followed, what the place offers).
	if dialogue_box.guarded() and event.is_pressed() and (event.is_action(&"interact") or event.is_action("ui_accept")):
		get_viewport().set_input_as_handled()
		return
	# E on a card's 继续 or a row of the interaction popup presses it, as in the dialogue box
	# (Enter / Space / A already do; 审查修补 M).
	if _interact_presses_focus(event):
		return
	var tap := _glide_tap_left > 0.0 and event.is_action_released(&"glide") and event.is_action(&"ui_accept")
	if tap:
		_glide_tap_left = 0.0
		if _steering() or dialogue_box.guarded() or card_over():
			return
	if _presentation_layout.frame.visible or (not event.is_pressed() and not tap):
		return
	# A card covers the world (the opening card, 拜师): the confirm is its 继续's, never the
	# place's under it.
	if is_instance_valid(life_overlay) and (life_overlay.card_shown() or life_overlay.is_blocking()) and (event.is_action_pressed(&"interact") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		return
	var tab: int = GameMenu.tab_for_event(event)
	# The menu key and the pause key (Esc, Back) are the shell's even in the dialogue box and a
	# scene: 系统 opens over them, which stand still behind it (DECISIONS「剧情演出」).
	# A conversation the box hosts (打听's topics, a question's answers) is left with Esc / B as
	# before (告辞, 走开; DECISIONS「对话框」): there Esc is its ui_cancel, not the pause.
	var leaves_box: bool = dialogue_box.is_open() and dialogue_box.hosting() and event.is_action_pressed("ui_cancel")
	var shell_key: bool = event.is_action_pressed(&"menu_open") or (event.is_action_pressed(&"pause_game") and not leaves_box)
	# The dialogue box (DECISIONS「对话框」): E / A is 继续 or the focused choice; only the menu
	# and the pause take another key.
	if dialogue_box.is_open() and not shell_key:
		get_viewport().set_input_as_handled()
		_dialogue_key(event)
		return
	# A scene (DECISIONS「剧情演出」): E / A is 继续; only the menu and the pause take another key.
	# What a scene shows between two lines (过场演出 B: someone walking out) is taken to its end by
	# the same press; the scene's next line follows by itself.
	if _session != null and (_session.scene_held() or _stage_between()) and not shell_key:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"interact") or event.is_action_pressed("ui_accept"):
			if _stage_between():
				if not dialogue_box.guarded():
					staging().finish()
			else:
				waits.hurry()
		return
	if tap or event.is_action_pressed(&"interact") or event.is_action_pressed("ui_accept"):
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null and focused.is_visible_in_tree():
			# A button takes A on its release: the press is not the place's action.
			return
		get_viewport().set_input_as_handled()
		if event.is_action_pressed(&"glide"):
			_glide_tap_left = 0.0 if _steering() else GLIDE_TAP_SECONDS
			return
		var thing: WorldNearbyThing = nearby.target()
		# Someone is telling the player something line by line and only people stand by:
		# A is 继续 (DECISIONS「响应性」); the row's button always is.
		if thing != null and thing.kind == WorldNearbyThing.Kind.PASSER:
			_passer_key(thing)
			return
		if (thing == null or thing.kind == WorldNearbyThing.Kind.NPC) and waits.hurry():
			return
		interact()
	elif tab >= 0 and GameMenu.tab_available(tab):
		get_viewport().set_input_as_handled()
		if _session.portable_inventory_available():
			menu.open(tab)
	elif event.is_action_pressed(&"menu_open"):
		get_viewport().set_input_as_handled()
		if _session.portable_inventory_available():
			menu.open()
	elif event.is_action_pressed(&"nearby_focus") or (event is InputEventJoypadButton and event.is_action_pressed(&"menu_tab_next")):
		get_viewport().set_input_as_handled()
		nearby.cycle(1)
	elif event.is_action_pressed(&"menu_tab_previous"):
		get_viewport().set_input_as_handled()
		nearby.cycle(-1)
	elif event.is_action_pressed(&"look_around"):
		get_viewport().set_input_as_handled()
		open_look()
	elif event.is_action_pressed(&"view_side"):
		var side: VoxelViewSideButton = _presentation_layout.view_side_button
		if side != null and side.is_visible_in_tree():
			get_viewport().set_input_as_handled()
			side.toggle()
	elif event.is_action_pressed(&"view_zoom"):
		_zoom_view(not _close_view)
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not card_rect().has_point(mouse.position):
			_zoom_view(mouse.button_index == MOUSE_BUTTON_WHEEL_UP)


func _zoom_view(close: bool) -> void:
	if not is_instance_valid(_bound_map) or _bound_map != _session.active_map() or not _session.portable_inventory_available():
		return
	if card_over() or scene_covered() or _session.world_time_held() or _session.battle_panel_shown():
		return
	var view := _bound_map.get_node_or_null("MapView") as WorldVoxelView
	if view == null or view.staged or view.placing():
		return
	get_viewport().set_input_as_handled()
	if close != _close_view:
		_close_view = close
		view.set_exploration_close(close)


## Tap for the two actions. Holding E / A calls after this passer only, even if
## someone else walks closer while the button is down.
func _passer_key(thing: WorldNearbyThing) -> void:
	var map: WorldMapController = _session.active_map() as WorldMapController
	var elapsed: float = 0.0
	while Input.is_action_pressed(&"interact") and elapsed < 0.25:
		await get_tree().process_frame
		if not is_inside_tree() or _session == null or _session.active_map() != map or panel_open() or menu.is_presented() or dialogue_box.is_open():
			return
		elapsed += get_process_delta_time()
	if map != null and nearby.find(thing.id) != null and _session.portable_inventory_available():
		if elapsed >= 0.25:
			map.traffic.address(thing.id)
		elif nearby.choose(thing.id):
			interact()


func _dialogue_key(event: InputEvent) -> void:
	if not dialogue_box.hosting():
		if event.is_action_pressed(&"interact") or event.is_action_pressed("ui_accept"):
			dialogue_box.advance()
	elif event.is_action_pressed("ui_cancel"):
		dialogue_box.close()
	elif event.is_action_pressed(&"interact") and not event.is_action_pressed("ui_accept"):
		# E; a button takes ui_accept (Enter, pad A) itself, on its release.
		var focused: Button = get_viewport().gui_get_focus_owner() as Button
		if focused != null and focused.is_visible_in_tree():
			focused.pressed.emit()


func _steering() -> bool:
	var body := _bound_map.runtime_player_body() if is_instance_valid(_bound_map) else null
	return body != null and body.movement_input_is_pressed()


## Tab is the GUI's "next control" before _unhandled_input sees it: while the player walks
## with nothing focused it steps the target here.
func _input(event: InputEvent) -> void:
	# Steering even briefly between the press and release spends the tap.
	if _glide_tap_left > 0.0 and not event.is_echo() and (event.is_pressed() or _steering()):
		_glide_tap_left = 0.0
	if not event.is_action_pressed(&"nearby_focus") or event.is_echo() or not visible or _presentation_layout.frame.visible or menu.is_presented() or dialogue_box.is_open():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or not focused.is_visible_in_tree():
		get_viewport().set_input_as_handled()
		nearby.cycle(1)


# --- interacting (DECISIONS「说话和交互」) ---

const INTERACTION_TIME_HOLD: StringName = &"interaction"
## The option the popup's right column shows by itself.
const LOOK: String = "查看"
## The thing the interaction popup shows, while it shows.
var _interacting: WorldNearbyThing


## E / A on the target: what a thing that does one thing does, else its popup. False when
## nothing is in reach (or the player cannot act).
func interact() -> bool:
	var thing: WorldNearbyThing = nearby.target()
	if thing == null or _session == null or sitting_at_view() or not _session.portable_inventory_available():
		return false
	var single: InteractionOption = nearby.direct(thing)
	var map := _session.active_map() as WorldMapController
	var paged: bool = single != null and (
		(thing.kind == WorldNearbyThing.Kind.SERVICE and thing.services[0].has_page())
		or (thing.kind == WorldNearbyThing.Kind.ITEM and map != null and map.floor_items.is_container(thing.id))
	)
	if paged:
		# A place whose one thing to do has a page (a 当铺's counter, a 钱庄, a board; a chest on
		# the floor: what is in it): the page on the popup's paper, under the place's name, with
		# no 查看 beside it.
		open_interaction(thing, true)
		if interaction_open() and not interaction_panel.press(single.label):
			_presentation_layout.close_frame()
		return true
	if single != null:
		# 查看 on what an action beside it works on (Tab or a click took the player there):
		# looked at, E / A goes back to the action (DECISIONS「同一处的动作和查看」).
		var aside: bool = nearby.target_yields()
		single.action.call()
		if aside:
			nearby.release()
		return true
	open_interaction(thing)
	return true


## A click or tap on the thing with `id`: it becomes the target and E / A goes to it.
func interact_with(id: StringName) -> bool:
	if not visible or _presentation_layout.frame.visible or menu.is_presented() or dialogue_box.is_open() or (_session != null and _session.scene_held()) or not nearby.choose(id):
		return false
	return interact()


## The interaction popup on `thing`, in the shared frame, opened on its 查看: opening it
## looks at the thing (look.c), as 查看 did. It closes when the thing leaves reach.
## `single`: a place that does one thing (interact()): its name on the cloth, no 查看.
func open_interaction(thing: WorldNearbyThing, single: bool = false) -> void:
	# 界面重做 3: a conversation still in the box (打听) ends first, so one window and one
	# Esc show, not the popup over the box (a story being told keeps its pages).
	if dialogue_box.hosting():
		dialogue_box.close()
	_interacting = thing
	# The target stays on it while the popup shows (time runs on a page; others walk by).
	nearby.choose(thing.id)
	_fill_interaction()
	# 人物立绘: a person stands whole beside the paper (one without a picture: the name on a
	# cloth); a thing, a corpse, a landmark is a slip of paper (DECISIONS「交互窗口」).
	var person: bool = thing.kind == WorldNearbyThing.Kind.NPC and thing.npc != null
	interaction_panel.single = single
	interaction_panel.set_portrait(PersonPortraits.full(PersonPortraits.npc_id(thing.npc, _session)) if person else null)
	var subject: Array = nearby.subject(thing)
	# A place's name hangs on a cloth, as a person's without a picture; a chest stays a slip.
	interaction_panel.set_subject(subject[0], person or (single and thing.kind == WorldNearbyThing.Kind.SERVICE), subject[1], subject[2])
	var key: StringName = thing.id
	_presentation_layout.open_panel(nearby.shown_name(thing), interaction_panel, func() -> bool: return nearby.target() != null and nearby.target().id == key)
	if not interaction_open():
		return
	_show_forecast(thing)
	var look: InteractionOption = null
	for option: InteractionOption in nearby.options_for(_session.active_map() as WorldMapController, thing):
		if option.label == LOOK:
			look = option
	inspection_text.text = ""
	if look != null:
		# Selects it and shows the details: the popup keeps their text as its 查看.
		look.action.call()
	interaction_panel.set_look(inspection_text.get_parsed_text().strip_edges() if look != null else "", nearby.shown_name(thing))
	var finds: Array = nearby.finds(thing)
	interaction_panel.set_finds(finds[0], finds[1], finds[2])


## The popup shows the target as it is now (its options greyed or not); 查看 is its right
## column, not a row.
func _fill_interaction() -> void:
	var thing: WorldNearbyThing = nearby.target()
	if thing == null or _interacting == null or thing.id != _interacting.id:
		return
	_interacting = thing
	var lines: Array[Array] = nearby.about(thing)
	var status: Array[String] = []
	status.assign(lines[0])
	var about: Array[String] = []
	about.assign(lines[1])
	var options: Array[InteractionOption] = []
	for option: InteractionOption in nearby.options_for(_session.active_map() as WorldMapController, thing):
		if option.label != LOOK:
			options.append(option)
	interaction_panel.show_thing(status, about, options)
	if interaction_open():
		_show_forecast(thing)


## 界面重做 3: the fight forecast's word (稳赢 … 必败) beside the popup's title, on its
## plate, for an NPC; its line is the hover. None under ES2's own strength words (combat_forecast off).
func _show_forecast(thing: WorldNearbyThing) -> void:
	var outlook: CombatOutlook = nearby.outlook_of(thing)
	if outlook == null or outlook.forecast == null:
		_presentation_layout.set_badge("", -1)
		return
	var pronoun: String = tr(Es2CombatMessages.pronoun(thing.npc.character_state.gender))
	_presentation_layout.set_badge(CombatForecast.verdict_word(outlook.forecast.verdict), outlook.forecast.verdict, outlook.shown(pronoun))


## A row chosen: it is done with the popup open. What it opens (打听, a shop, 给予, its
## question first) is the popup's page; one that opens nothing (a fight begun, a dial
## turned, 疗伤他人) is done and the popup closes, as before.
func _on_interaction_chosen(option: InteractionOption) -> void:
	option.action.call()
	if interaction_open() and _presentation_layout.page() == null:
		_presentation_layout.close_frame()
	_hold_for_interaction()


## What `panel` was opened for is done (偷窃 begun, a bribe taken): it closes; shown as the
## interaction popup's page, the popup closes with it, as after a row that opens nothing
## (world time then runs for what follows: the theft's moment).
func panel_done(panel: Control) -> void:
	if _presentation_layout._content != panel:
		return
	if interaction_open():
		_presentation_layout.close_frame()
	else:
		_presentation_layout.close_panel()


## The popup shows now (its 查看 or a page).
func interaction_open() -> bool:
	return _presentation_layout.hosting() and _presentation_layout._frame_content == interaction_panel


## The popup's page stands as its newcomer hint tells it (SharedGameplayLayout.page_tip_due()).
func page_tip_due() -> bool:
	return _presentation_layout.page_tip_due()


## World time stands still while the popup shows, its pages too (owner, 2026-10-17): what
## needs it (an NPC's answer, a story told, a theft's moment) comes after the popup closes,
## which every act that starts one does.
func _hold_for_interaction() -> void:
	if _session == null:
		return
	if interaction_open() and not interaction_panel.single:
		_session.hold_world_time(INTERACTION_TIME_HOLD)
	else:
		# A place's own page (single) holds nothing: time ran while its panel showed, and does.
		if not interaction_open():
			_interacting = null
		_session.release_world_time(INTERACTION_TIME_HOLD)


## The keyboard's interact key (E) on a focused button of a card or the interaction popup:
## passed on as ui_accept, so the button presses on its release as with Enter. A pad's A is
## ui_accept already; a LineEdit takes E as a letter before this.
func _interact_presses_focus(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.is_action(&"interact") or event.is_action("ui_accept"):
		return false
	var card_up: bool = is_instance_valid(life_overlay) and life_overlay.card_shown()
	if not card_up and not interaction_open():
		return false
	var focused := get_viewport().gui_get_focus_owner() as BaseButton
	if focused == null or not focused.is_visible_in_tree() or focused.disabled:
		return false
	get_viewport().set_input_as_handled()
	var accept := InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = event.is_pressed()
	get_viewport().push_input(accept)
	return true


## Where the focus was on the frame's panel or the menu's page: [that root, the path
## of child places to the focused control].
var _focus_place: Array = []


## Keys and pad keep a focus while a panel or the menu is up: a focused row that went away
## (the 背包 after using an item, a shop's list after a purchase) hands it to the same
## place in the rebuilt list, so the next A does not hit another item.
func _keep_focus() -> void:
	if InputDevices.shared().is_touch() or not is_inside_tree():
		return
	if is_instance_valid(life_overlay) and life_overlay.is_blocking():
		return # 继续 on the death screen has it.
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and focused.is_visible_in_tree():
		var surface: Control = _focus_surface()
		_focus_place = [] if surface == null or not surface.is_ancestor_of(focused) else [surface, FocusNav.place_of(surface, focused)]
		return
	if not _focus_place.is_empty() and is_instance_valid(_focus_place[0]) and _focus_place[0] == _focus_surface() and FocusNav.give(FocusNav.at_place(_focus_place[0], _focus_place[1])):
		return
	refocus()


## The panel or page keys and pad move in now, or null.
func _focus_surface() -> Control:
	if _presentation_layout.frame.visible:
		return _presentation_layout.mount
	if menu.is_presented() and not menu.in_pause_view():
		return menu.pages[menu.current_tab()]
	return null


## The focus goes to the top surface's first control: the frame's panel or the menu's page.
func refocus() -> void:
	if _presentation_layout.frame.visible:
		_presentation_layout.focus_content()
	elif menu.is_presented() and not menu.in_pause_view():
		menu.focus_page()


func _process(delta: float) -> void:
	if _glide_tap_left > 0.0:
		if not visible or menu.is_presented() or panel_open() or dialogue_box.is_open() or _steering():
			_glide_tap_left = 0.0
		else:
			_glide_tap_left -= delta
	if _session == null or not _session.is_initialized() or _session.active_map_child_count() == 0:
		visible = false
		if _presentation_layout != null:
			_presentation_layout.close_frame()
			menu.dismiss()
		return
	_say_after_fight()
	# The focus pause lies over what is open and gives it back untouched (DECISIONS「切出窗口」).
	if focus_paused():
		return
	var current: WorldResidentMapController = _session.active_map()
	# A new map or a HUD that just reappeared refreshes now, not 0.1 s later.
	if current != _bound_map:
		_glide_tap_left = 0.0
		_presentation_layout.close_frame()
		if dialogue_box.hosting():
			dialogue_box.close()
		if not menu.in_pause_view():
			menu.dismiss()
		selection.set_selected_target(null)
		_bound_map = current
		var view := current.get_node_or_null("MapView") as WorldVoxelView if current != null else null
		if view != null:
			view.set_exploration_close(_close_view, false)
		_elapsed = INF
	# 系统 is the shell's pause: the card stays behind the menu there, as behind its other tabs.
	var running: bool = (_session.can_process() and _session.application_gameplay_allows_encounter_advance()) or (menu.in_pause_view() and get_tree().paused)
	var available: bool = not _session.is_restore_candidate_staged() and not _session.is_session_swap_suspended() and running
	# The battle panel still up (a finished fight's last lines) is the fight still.
	var fighting: bool = _session.combat_encounter_coordinator().has_active_encounter() or _session.battle_panel_shown()
	if not visible and available and not fighting:
		_elapsed = INF
	visible = available and not fighting
	_follow_scenic_rest(current as WorldMapController if visible else null)
	stamina_bar.follow(self, current as WorldMapController, delta)
	if menu.in_pause_view():
		# 系统 holds the world (the shell's pause): only its questions stay checked.
		_presentation_layout.validate_open_panel()
		return
	if not visible:
		_presentation_layout.close_frame()
		# A fight closes the menu as it closed the HUD's panels (the interaction popup too).
		menu.dismiss()
		_hold_for_interaction()
		# A fight clears the toasts from before it.
		message_log.refresh_toasts()
		return
	if menu.is_presented() and not _session.portable_inventory_available():
		# The player cannot act now (unconscious, dying, taken elsewhere): the menu would
		# cover what happens.
		menu.dismiss()
	_presentation_layout.validate_open_panel()
	_hold_for_interaction()
	_keep_focus()
	_keep_toasts_under()
	_say_when_seen()
	_read_when_up()
	if _presentation_layout._content == _presentation_layout.details:
		if (selection.selected_target != null and (not selection.selected_target.exists_in_map or selection.selected_target.life_status == CharacterRuntimeLifeStatus.Value.DEAD)) or (selection.selected_landmark != null and not selection.selected_landmark_source_available) or (selection.selected_corpse_available and not selection.selected_corpse_in_range and not selection.selected_floor_item):
			_presentation_layout.close_panel()
	_elapsed += delta
	if _elapsed < 0.1:
		return
	_elapsed = 0.0
	selection.refresh_live_state()
	card.refresh_exploration()
	if interaction_open():
		_fill_interaction()
	if menu.is_presented():
		_refresh_menu_page()


func _physics_process(_delta: float) -> void:
	if _presentation_layout != null and (_presentation_layout.frame.visible or (menu.is_presented() and not menu.in_pause_view())):
		quarantine_movement()


func quarantine_movement() -> void:
	if _session != null and _session.is_initialized() and _session.active_map_child_count() > 0 and _session.active_map() != null:
		_session.active_map().runtime_player_body().quarantine_current_movement_input()


# --- the menu window ---

const MENU_TIME_HOLD: StringName = &"game_menu"


func _build_menu() -> void:
	character_sheet = CharacterSheet.new()
	character_sheet.icons = inventory_panel.icons if inventory_panel != null else null
	arts_page = MartialArtsPage.new()
	arts_page.drift_panel.chosen.connect(panels.drift_choose)
	arts_page.drift_panel.cancelled.connect(panels.drift_cancel)
	arts_page.name = "MartialArtsPage"
	# 界面重做 2: the 背包 takes the window's height; its list and item read scroll on their
	# own. The panel is the page, so the menu asks it where keys and pad start; its cloth is
	# its own ground (背包页).
	inventory_page = inventory_panel
	inventory_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inventory_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	quest_page = QuestPage.new()
	quest_page.see_on_map = func(target: StoryQuestDefinition.Target) -> void:
		menu.show_tab(GameMenu.Tab.MAP, true)
		if menu.current_tab() == GameMenu.Tab.MAP:
			map_page.show_place(target.map_id)
			# B can follow in the same frame, before the deferred focus after layout.
			menu.focus_page()
	quest_page.point_the_way = _point_the_way
	# The log stands in the page's own recess, shown by its row (消息记录).
	_presentation_layout.messages.reparent(quest_page.log_well, false)
	_presentation_layout.messages.show()
	combat_log.mount(quest_page.log_well)
	menu = GameMenu.new()
	add_child(menu)
	codex_page = CodexPage.new(inventory_panel.icons)
	map_page = MapPage.new()
	map_page.rows_changed = func() -> void: menu.refresh_rows()
	standing_page = StandingPage.new()
	menu.build(self, character_sheet, arts_page, inventory_page, quest_page, map_page, standing_page, codex_page)


## The 菜单 button: the menu on its last tab.
func open_menu() -> void:
	menu.open()


## Closes the menu (an act that moves the player, a drift).
func close_menu() -> void:
	if menu.is_presented():
		menu.close()


## 车马行 (DECISIONS「车马行」): the menu opens on its 地图 page, which offers `rides` from the
## cart the player stands at until the menu closes; `choose` takes the one picked and returns
## why not ("" when it goes on).
func offer_rides(rides: Array[CoachLines.Ride], choose: Callable) -> void:
	map_page.offer_rides(rides, choose)
	menu.open(GameMenu.Tab.MAP)


## The ride the player said yes to: the cart on the 沙盘 rolls there, then `done` runs (not if
## the menu closes first).
func play_ride(ride: CoachLines.Ride, done: Callable) -> void:
	map_page.play_ride(ride, done)


## The HUD's 菜单 button (TipTargets points at it).
func menu_button() -> Control:
	return _presentation_layout.menu_button


## Whether the shell's focus pause holds the game (the window was left; FocusPauseLayer).
func focus_paused() -> bool:
	if not is_inside_tree() or not get_tree().paused:
		return false
	var host: Node = get_tree().get_first_node_in_group(GameMenu.HOST_GROUP)
	return host != null and host.has_method(&"focus_held") and bool(host.call(&"focus_held"))


## The menu's own questions, shown over it rather than in its place.
func is_menu_dialog(content: Control) -> bool:
	return content == confirm_prompt


## The menu opened: the frame's panel closes, its questions now show over the menu. Over
## the running world the player stops walking; the shell's pause freezes things itself.
func menu_presented() -> void:
	# 界面重做: the status card and the toasts step back while the menu is open.
	_menu_hides_hud = true
	_fade_hud()
	_presentation_layout.close_frame()
	_presentation_layout.lift_frame(menu.root)
	# The world stands still while the menu is open (owner, 2026-10-15).
	if _session != null:
		_session.hold_world_time(MENU_TIME_HOLD)
		_session.quiet_moment.emit()
	if not menu.in_pause_view():
		quarantine_movement()


func menu_dismissed(from_pause: bool) -> void:
	map_page.clear_rides()
	_menu_hides_hud = false
	_fade_hud()
	_presentation_layout.close_frame()
	_presentation_layout.lower_frame()
	refresh_player_bust()
	if _session != null:
		_session.release_world_time(MENU_TIME_HOLD)
	if not from_pause:
		quarantine_movement()
	_elapsed = INF


## The 任务 page's lines for what the player left on the road (DECISIONS「尸体和走散的同伴」).
func _left_behind_lines() -> Array[String]:
	var lines: Array[String] = []
	if _session != null:
		for place: WorldLeftBehind.Place in WorldLeftBehind.all(_session):
			lines.append(WorldLeftBehind.line(_session, place))
	return lines


## A tab is shown: its page is filled now.
func menu_tab_shown(tab: int) -> void:
	match tab:
		GameMenu.Tab.CHARACTER, GameMenu.Tab.MARTIAL_ARTS:
			panels.refresh_character()
		GameMenu.Tab.INVENTORY:
			items.fill_shown_page()
		GameMenu.Tab.JOURNAL:
			if _session != null:
				_session.record_journal()
			quest_page.follower_goal = null if _session == null else WorldLeftBehind.follower_goal(_session)
			quest_page.fill(null if _player == null else _player.state, _player_respect(), _task_lines(), Callable() if _session == null else _session.quest_condition_test(), _left_behind_lines())
			if not _journal_refilled:
				quest_page.play_open()
			_journal_shown = -1 if _player == null else _records_shown()
		GameMenu.Tab.MAP:
			if _session != null:
				_session.record_journal()
			var location: WorldLocationState = null if _player == null else _player.world_location()
			map_page.left_behind = [] if _session == null else WorldLeftBehind.marks(_session)
			map_page.follower_goal = null if _session == null else WorldLeftBehind.follower_goal(_session)
			var map: WorldMapController = null if _session == null else _session.active_map() as WorldMapController
			map_page.walker = null if map == null else map.acts.walker()
			map_page.fill(null if _player == null else _player.state, &"" if location == null else location.map_id, &"" if location == null else location.zone_id)
		GameMenu.Tab.STANDING:
			if _session != null:
				_session.record_journal()
			standing_page.fill(Callable() if _session == null else _session.quest_condition_test(), null if _player == null else _player.state)
		GameMenu.Tab.CODEX:
			if _session != null:
				_session.record_journal()
			codex_page.fill(null if _player == null else _player.state)


## The 任务 page's 指路: the marker in the world leads to `target`; null takes it back.
func _point_the_way(target: StoryQuestDefinition.Target) -> void:
	if _player == null:
		return
	if target == null:
		MapAtlas.point_to(_player.state, &"")
		append_colored_lines([ColoredLine.new(tr("已取消指路。"))])
		return
	MapAtlas.point_to(_player.state, target.map_id, target.zone_id)
	var zone: ZoneDefinition = GameContent.catalog().zone(target.zone_id)
	append_colored_lines([ColoredLine.new(tr("已指路：{place}").format({"place": "" if zone == null else tr(zone.display_name)}))])


## Every page hides (another tab, the menu closed): the 背包 no longer counts as open.
func menu_pages_hidden() -> void:
	items.close_inventory()


func _refresh_menu_page() -> void:
	match menu.current_tab():
		GameMenu.Tab.CHARACTER, GameMenu.Tab.MARTIAL_ARTS:
			panels.refresh_character()
		GameMenu.Tab.JOURNAL:
			# quest.c's time left changes; the rest only when something new was recorded (or
			# the task came or went: its row shows or goes).
			var task: String = _task_lines()
			if task.is_empty() != quest_page.task_lines().is_empty() or (_player != null and _records_shown() != _journal_shown):
				# The page is open already: its rows change where they stand, nothing plays again.
				_journal_refilled = true
				menu_tab_shown(GameMenu.Tab.JOURNAL)
				_journal_refilled = false
			else:
				quest_page.set_task_lines(task)
	message_log.collect_feedback()


## Everything the 角色 page shows (tests).
func character_sheet_text() -> String:
	panels.refresh_character()
	return character_sheet.text()


## How NPCs address the player (rankd.c query_respect(), as NpcInquiry asks it).
func _player_respect() -> String:
	if _player == null:
		return ""
	return tr(RankWords.query_respect(_player.state.gender, _player.facts.age, _player.state.affiliation.class_id))


## The 任务 page's 朱鸿雪 lines (tests).
func journal_quest_text() -> String:
	menu_tab_shown(GameMenu.Tab.JOURNAL)
	return quest_page.task_lines()


## quest.c's lines for 朱鸿雪's task while one is set ("" without one: the 任务 page has
## the task's row only when 朱鸿雪 gave one).
func _task_lines() -> String:
	if _player == null or not _player.state.quest.has_task():
		return ""
	return "\n".join(QuestStatus.lines(_player.state.quest))


## How many records the 任务 page has to show (its refresh looks for new ones).
func _records_shown() -> int:
	return _player.state.journal.size() + _player.state.quests.size()


# --- forwarded to SharedUiMessageLog (message_log) ---


func show_combat_result(text: String) -> void:
	message_log.show_combat_result(text)
	_fight_told = true


## What `speaker` says as a fight ends, for the player to read once its screens are gone (练功 四,
## DECISIONS「入门的一问」: the 武馆弟子's answer after a spar): into 消息 after the fight's result,
## and over their head only when the fight's screen and the card after a spar have left — a
## bubble's time runs on under them, and this is said once in a life. Outside a fight, at once.
## `said` is called as it is said (the caller keeps its mark then, not when it asked).
func npc_says_after_fight(speaker: NpcRuntimeState, lines: Array[ColoredLine], spoken: Array[String], said: Callable = Callable()) -> void:
	if _session == null or not _session.is_initialized() or not _session.combat_encounter_coordinator().has_active_encounter():
		npc_says(speaker, lines, spoken)
		if said.is_valid():
			said.call()
		return
	_fight_told = false
	_after_fight_speech.append([speaker, lines, spoken, said])


## The fight's screens are gone: what waited for that is said.
func _say_after_fight() -> void:
	if _after_fight_speech.is_empty() or not _fight_told or _session.combat_encounter_coordinator().has_active_encounter():
		return
	if is_instance_valid(spar_summary) and spar_summary.shown():
		return
	var waiting: Array[Array] = _after_fight_speech.duplicate()
	_after_fight_speech.clear()
	for said: Array in waiting:
		var speaker: NpcRuntimeState = said[0]
		# One who left meanwhile (or fell) says it in 消息 only.
		var there: bool = speaker != null and speaker.exists_in_map and speaker.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
		var lines: Array[ColoredLine] = []
		lines.assign(said[1])
		var spoken: Array[String] = []
		spoken.assign(said[2])
		if there:
			npc_says(speaker, lines, spoken)
		else:
			message_log.append_colored_lines(lines)
		var done: Callable = said[3]
		if done.is_valid():
			done.call()


## The card after a 切磋 (SparSummaryPanel), once the fight's screen is gone.
func show_spar_summary(summary: CombatSparSummary) -> void:
	if is_instance_valid(spar_summary) and spar_summary.is_inside_tree():
		spar_summary.present(summary)


func append_after_fight(lines: Array[ColoredLine]) -> void:
	message_log.append_after_fight(lines)


## Lines told once that the player must not miss (a save that was not kept): into 消息 and as toasts as
## soon as nothing lies over those (a fight, the menu, a scene, a card, a panel that shows its own lines, the
## picture of a map going up) and no other toast waits its turn.
func append_when_seen(lines: Array[ColoredLine]) -> void:
	_unseen_lines.append_array(lines)


## With the HUD up (_process()).
func _say_when_seen() -> void:
	if _unseen_lines.is_empty() or _menu_hides_hud or scene_covered() or card_over() or _session.presentation_frozen():
		return
	message_log.refresh_toasts()
	if not _presentation_layout.toasts.visible or _presentation_layout.toasts.has_waiting():
		return
	var lines: Array[ColoredLine] = _unseen_lines.duplicate()
	_unseen_lines.clear()
	message_log.append_colored_lines(lines)


## Pages (dialogue_page()) of what knocked the player down before they could read it (DECISIONS「倒下的人
## 醒来再读」): opened in the dialogue box as soon as the player is up and nothing lies over the HUD. 消息
## has them from the first; one who died of it finds them there.
func read_when_up(pages: Array[Callable]) -> void:
	_unread_pages.append_array(pages)


## With the HUD up (_process()).
func _read_when_up() -> void:
	if _unread_pages.is_empty():
		return
	if _session.player_life_flow().phase == PlayerLifeFlow.Phase.DEATH_SEQUENCE:
		_unread_pages.clear()
		return
	if _menu_hides_hud or scene_covered() or card_over() or _session.presentation_frozen():
		return
	var pages: Array[Callable] = _unread_pages.duplicate()
	_unread_pages.clear()
	for show_page: Callable in pages:
		show_page.call()


## Whether a card of its own lies over the HUD: the player senseless or dead (from the frame they fall, the
## card a frame behind), the opening, a rest, the end of a 切磋, the epilogue.
func card_over() -> bool:
	return (
		_session.player_life_flow().is_active()
		or (is_instance_valid(life_overlay) and life_overlay.card_shown())
		or (is_instance_valid(rest_overlay) and rest_overlay.shown())
		or (is_instance_valid(spar_summary) and spar_summary.shown())
		or (is_instance_valid(epilogue) and epilogue.visible)
	)


func append_log_lines(lines: Array[String], alert: bool = false) -> void:
	message_log.append_log_lines(lines, alert)


func append_colored_lines(lines: Array[ColoredLine]) -> void:
	message_log.append_colored_lines(lines)


func append_read_lines(lines: Array[ColoredLine]) -> void:
	message_log.append_read_lines(lines)


func toasts() -> MessageToasts:
	return message_log.toasts()


func refresh_toasts() -> void:
	message_log.refresh_toasts()


func panel_opened() -> void:
	message_log.panel_opened()


func log_lines() -> Array[String]:
	return message_log.log_lines()


static func room_prose(text: String) -> String:
	return SharedUiMessageLog.room_prose(text)


func describe_arrival() -> void:
	message_log.describe_arrival()


## The 风 row (WorldMapWinds): `text` shown, "" hides it.
func show_wind(text: String) -> void:
	if player_wind == null:
		return
	player_wind.text = text
	player_wind.visible = not text.is_empty()


func describe_again() -> void:
	message_log.describe_again()


func open_messages() -> void:
	message_log.open_messages()


# --- forwarded to SharedUiStatusCard (card) ---


func player_bust() -> Texture2D:
	if _player == null:
		return null
	return _player_picture.picture(PersonPortraits.player_id(String(_player.state.gender)), PlayerOutfit.equipped(_player))


## The corner card and an open dialogue share one image, including on returning
## from the bag to the same line. Leave the speaker's expression and lighting alone.
func refresh_player_bust() -> void:
	var picture := player_bust()
	_presentation_layout.show_portrait(picture)
	if dialogue_box != null and dialogue_box.bust_shown(true):
		dialogue_box.show_player_bust(picture)


func refresh_exploration() -> void:
	card.refresh_exploration()


func current_zone() -> ZoneDefinition:
	return card.current_zone()


func location_name() -> String:
	return card.location_name()


# --- forwarded to SharedUiSelection (selection) ---


func set_selected_target(target: NpcRuntimeState) -> void:
	selection.set_selected_target(target)


func set_selected_landmark(landmark: WorldLandmarkDefinition, source_available: bool) -> void:
	selection.set_selected_landmark(landmark, source_available)


func set_selected_landmark_source_available(value: bool) -> void:
	selection.set_selected_landmark_source_available(value)


## `corpse_name`: the corpse's name at its stage, shown (WorldMapCorpses.corpse_name()).
func set_selected_corpse(corpse_name: String, content_count: int, in_range: bool, clear_inspection: bool = true) -> void:
	selection.set_selected_corpse(corpse_name, content_count, in_range, clear_inspection)


func set_selected_floor_item(display_name: String, in_range: bool, clear_inspection: bool = true) -> void:
	selection.set_selected_floor_item(display_name, in_range, clear_inspection)


func show_inspection(definition: NpcDefinition, relation: String = "", gender: StringName = &"", strength: String = "", title: String = "") -> void:
	selection.show_inspection(definition, relation, gender, strength, title)


func show_landmark_inspection(definition: WorldLandmarkDefinition, text: String = "") -> void:
	selection.show_landmark_inspection(definition, text)


func show_item_inspection(display_name: String, description: String) -> void:
	selection.show_item_inspection(display_name, description)


func show_corpse_inspection(corpse_name: String, content_count: int, long: String = "") -> void:
	selection.show_corpse_inspection(corpse_name, content_count, long)


func refresh_live_state() -> void:
	selection.refresh_live_state()


func selected_target_text() -> String:
	return selection.selected_target_text()


func inspection_display() -> String:
	return selection.inspection_display()


func attack_is_enabled() -> bool:
	return selection.attack_is_enabled()


func spar_is_enabled() -> bool:
	return selection.spar_is_enabled()


func ask_is_enabled() -> bool:
	return selection.ask_is_enabled()


func portal_action_is_enabled() -> bool:
	return selection.portal_action_is_enabled()


func portal_action_text() -> String:
	return selection.portal_action_text()


func open_loot_is_enabled() -> bool:
	return selection.open_loot_is_enabled()


# --- forwarded to SharedUiContextActions (actions) ---


func context_title() -> String:
	return actions.context_title()


func open_current_context() -> void:
	actions.open_current_context()


# --- forwarded to SharedUiAskPanel (ask) ---


func open_ask() -> void:
	ask.open_ask()


func ask_topics_shown() -> Array[String]:
	return ask.ask_topics_shown()


func ask_answer_text() -> String:
	return ask.ask_answer_text()


func ask_verbs_shown() -> Array[String]:
	return ask.ask_verbs_shown()


func relay_buttons_shown() -> Array[String]:
	return ask.relay_buttons_shown()


# --- forwarded to SharedUiInventory (items) ---


func show_loot(title: String, rows: Array[WorldItemRowProjection]) -> void:
	items.show_loot(title, rows)


func close_loot() -> void:
	items.close_loot()


func loot_is_open() -> bool:
	return items.loot_is_open()


func loot_rows() -> Array[WorldItemRowProjection]:
	return items.loot_rows()


func show_inventory(rows: Array[PlayerInventoryRowProjection]) -> void:
	items.show_inventory(rows)


## The 背包 goes away (the player is taken elsewhere, dies, the map resets): the menu
## closes when it shows it.
func close_inventory() -> void:
	if menu.is_presented() and menu.current_tab() == GameMenu.Tab.INVENTORY and not menu.in_pause_view():
		menu.close()
	items.close_inventory()


func inventory_is_open() -> bool:
	return items.inventory_is_open()


func inventory_rows() -> Array[PlayerInventoryRowProjection]:
	return items.inventory_rows()


func show_inventory_inspection(row: PlayerInventoryRowProjection) -> void:
	items.show_inventory_inspection(row)


func open_inventory() -> void:
	items.open_inventory()


# --- forwarded to SharedUiPanels (panels) ---


func initialize_supplies() -> void:
	items.initialize_supplies()


func refresh_panel_rows() -> void:
	panels.refresh_panel_rows()


func open_look() -> void:
	panels.open_look()


func open_business(title: String, form: Control, validate: Callable) -> void:
	panels.open_business(title, form, validate)


func open_character() -> void:
	panels.open_character()


func open_martial_arts() -> void:
	panels.open_martial_arts()


func martial_arts_page() -> MartialArtsPage:
	return arts_page


func open_supplies() -> void:
	panels.open_supplies()


func conjure_void_sense() -> void:
	panels.conjure_void_sense()


func open_drift_sense() -> void:
	panels.open_drift_sense()


func cast_self(function_id: StringName) -> void:
	panels.cast_self(function_id)


func dismiss_current_panel() -> void:
	panels.dismiss_current_panel()


func close_business(form: Control) -> void:
	panels.close_business(form)


# --- forwarded to SharedUiQuestions (questions) ---


func ask_first(text: String, choice: String, action: Callable, still_valid: Callable = Callable(), on_cancel: Callable = Callable(), about: String = "") -> void:
	questions.ask_first(text, choice, action, still_valid, on_cancel, about)


## ask_first() for a choice that can cost the player dearly: its button in dark lacquer.
func ask_danger(text: String, choice: String, action: Callable, still_valid: Callable = Callable(), on_cancel: Callable = Callable(), about: String = "") -> void:
	questions.ask_danger(text, choice, action, still_valid, on_cancel, about)


func is_asking() -> bool:
	return questions.is_asking()


## A question with several answers from `speaker` (an act's `questions`): `on_chosen` gets the
## index picked, 走开 runs `on_cancel` (SharedUiQuestions.ask_choices()).
func ask_choices(speaker: NpcRuntimeState, text: String, choices: Array[String], on_chosen: Callable, on_cancel: Callable = Callable(), greyed: Array[int] = [], in_box: bool = false) -> void:
	questions.ask_choices(speaker, text, choices, on_chosen, on_cancel, greyed, in_box)
