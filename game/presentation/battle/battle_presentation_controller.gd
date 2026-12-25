class_name BattlePresentationController
extends Control

## Session-owned projection/intent adapter. Never executes or advances combat.
signal intent_submitting

# TRANSLATORS: asked before 天邪虎啸 (roar.c) in a fight: everyone here who does not withstand it turns on the player to the death; {force} the 内力 it costs, {beats} the moves (拍) it takes in all.
const ROAR_QUESTION: String = "天邪虎啸要耗 {force} 点内力，一共占你 {beats} 拍：这几拍里你出不了手，也难躲难架。啸声会震伤这里每一个人的神；没能抵住的人，不管是谁，都会对你下杀手，切磋也会变成生死相搏。\n确定要发出虎啸吗？"
# TRANSLATORS: asked before 压制杀气 (powerfade.c) in a fight; {odds} is how likely the player is to fall unconscious (约有 6 成会昏倒).
const POWERFADE_QUESTION: String = "在战斗中运功压制杀气，可能当场昏倒：以你现在的定力和内功，{odds}。昏倒以后，要杀你的人不会停手。\n确定要压制杀气吗？"
# TRANSLATORS: asked before 召天将 (saveme.c) in a spar: the soldier kills the sparring partner, who kills it back; its kills count as the player's (combatd.c killer_reward()); {mana} 法力 and {sen} 神 it costs.
const SAVEME_QUESTION: String = "召天将要耗 {mana} 点法力和 {sen} 点神。天将一来就会对你的对手下杀手，对手也会杀它，切磋就变成生死相搏，你的对手可能会死。天将杀的人都算在你头上，杀了师父便是弑师。\n确定要召唤天将吗？"
# TRANSLATORS: asked before 召护法 (invocation.c) in a spar: the 天将 or 阴鬼卒 kills the sparring partner, who kills it back; its kills count as the player's; {mana} 法力 and {sen} 神 it costs.
const INVOCATION_QUESTION: String = "召护法要耗 {mana} 点法力和 {sen} 点神。来的天将或阴鬼卒会对你的对手下杀手，对手也会杀它，切磋就变成生死相搏，你的对手可能会死。它杀的人都算在你头上，杀了师父便是弑师。\n确定要召护法吗？"
# TRANSLATORS: 战斗界面重做: the question before 逃跑, which stands behind 「…」 there (buttons: 逃跑 / 取消).
const FLEE_QUESTION: String = "逃跑不耗什么，脱离战斗，人还留在原地。"
# TRANSLATORS: 战斗界面重做: the question before 投降 (surrender.c; buttons: 投降 / 取消); {score} the 综合评价 it costs (50, or what the player has when that is less).
const SURRENDER_QUESTION: String = "要你命的对手还站着，就不让你降。不然双方就此停手，扣你 {score} 点综合评价。"
# TRANSLATORS: asked before 召天将/召护法 while fighting the 观想虫 the player's own practice conjured (mind_bug.c die()): {npc} is its name; killed by anyone but the player, the player faints and learns nothing.
const CONJURED_SUMMON_QUESTION: String = "来相助的护法会替你杀{npc}。{npc}不是你亲手杀的，你会昏倒，也悟不到咒术的道理。\n确定要召唤吗？"
signal intent_received(result: CombatTacticalResult)
signal target_submitting
signal target_received(result: CombatTargetResult)

@export var action_catalog: BattleActionPresentationCatalog
@export var visual_theme: Theme
var _session: WorldSessionController
var _intent: BattleIntentAdapter
var _reader := BattleFeedbackReader.new()
var _projection := BattlePresentationProjection.new()
var _displayed_id: StringName = &""
var _reported_completion_id: StringName = &""
## DECISIONS「战斗界面」: each enemy's 战前预判, read once when it first stands in the fight
## and kept until the fight ends (null: nothing could be read).
var _strengths: Dictionary[StringName, BattleStrength] = {}
var _safe: SafeAreaPresenter
var _content: VBoxContainer
## The cards' area, and the hidden row that holds the cards no side panel shows (战斗演出 E);
## what the layout was last made for is _card_layout_key.
var _card_area: VBoxContainer
var _participants: HBoxContainer
## 战斗演出 E (DECISIONS「战斗演出 E」): the two side panels' slots (left: the player's; right: the
## other side's in focus) with the stage between them, and the name plates on the stage.
var _flanks: HBoxContainer
var _flank_slots: Array[Control] = []
## The head's tools (the 换目标 hint's home in the full layout).
var _tools: VBoxContainer
var nameplates: BattleNameplates
## Those waiting on 了结 / 放过 whose panel the player passed over by picking another target
## (presentation only: the core's target is not changed by showing one of them again).
var _passed_held: Dictionary[StringName, bool] = {}
## Whether the fight waited on 了结 / 放过 with nobody to strike on the last refresh (the
## question is told once as it comes), and the line that told it (its pulse when told).
var _was_awaiting: bool = false
var _choice_line: BattleNarrationLine = null
## How long ago that question was told (seconds of the panel's frames; -1: not told since the
## fight came to wait on it): 了结 / 放过 take the confirm key once it passes the feel's
## knockout_choice_guard_ms (review 2026-11-19).
var _choice_told_for: float = -1.0
## A choice was made since the last refresh: if another still waits, his question is told and
## guarded afresh (the key that chose the first must not choose the next).
var _choice_made: bool = false
## The right panel's card whose 了结 / 放过 the last refresh wired (the focus given once).
var _wired_choice: BattleParticipantCard = null
var _relay_queued: bool = false
## Who each side panel showed last this fight (a new one there lets its banner down).
var _panel_shown: Array[StringName] = [&"", &""]
var _card_layout_key: String = ""
var _compact: bool = false
var _room_width: float = 0.0
var _cards: Array[BattleParticipantCard] = []
var _shown_participants: Array[StringName] = []
## 战斗演出 A: the head — the mode's word, its rule, the line under it — and the shade over
## the scene, all in the mode's look (BattleModeLook); the mode they show now (-1 none yet).
var _title: Label
## The mode's word in blocks over the Label (owner 2026-11-09); the Label keeps the text.
var _voxel_title: BattleModeTitle
var _counts: Array[Label] = []
## Homonyms keep their numbers until the fight ends, including when one leaves or rejoins.
var _namesakes: Dictionary[String, Array] = {}
var _motto: Label
var _shade: ColorRect
var _shown_mode: int = -1
## kill_ob()'s 看起来X想杀死你！ lines, pinned over the strip for the whole fight (closed up
## they have no line of their own: `_pin_warning`).
var _warning: Label
## The recent strip (floating over its slot under the head), whether it shows three lines,
## and how long it stays so without a new line.
var _strip: PanelContainer
var _strip_slot: Control
var _target_summary: Label
var _strip_open: bool = false
var _strip_left: float = 0.0
## The feel (DECISIONS「手感」): a round's lines are told one after another
## (battle_line_ms), the cards follow once they are, and a fight's end holds the panel
## on its last lines (battle_end_hold_ms) before the result and the world come back.
const END_HOLD: StringName = WorldSessionController.BATTLE_END_HOLD
var _line_queue: Array[BattleNarrationLine] = []
var _told: Array[BattleNarrationLine] = []
var _line_wait: float = 0.0
var _line_spacing: float = 0.0
var _hold_left: float = 0.0
## Seconds until the finished fight's picture is still (its stamp landed, the cards' bars
## stopped); < 0 when nothing waits. The session's autosave moment waits for it.
var _still_left: float = -1.0
## The hold goes on this long after the picture is still, so the autosave moment falls in it
## (the session takes it on its next frame; the capture's own long frame then ends the hold).
const STILL_TAIL_SECONDS: float = 0.05
## DECISIONS「打完可跳过」: a key, a pad button or a click during the hold ends it at once (the
## lines left told, the autosave moment kept); not in its first moments, so a key still held
## from the last blow does not pass the result unseen.
const SKIP_GUARD_SECONDS: float = 0.3
## The picture at rest after 连战 stopped, the button is 接管 this much longer (_settle_flow()): a
## press already on its way still stops the fight, not sends it on.
const SETTLE_SECONDS: float = 0.25
var _hold_age: float = 0.0
var _held_result: String = ""
## The finished spar's summary, shown with the result (SparSummaryPanel).
var _held_spar: CombatSparSummary
var _hold_shield: Control
## The cards take the finished fight's last 气 once its last lines are told.
var _final_cards: bool = false
## A fighter who no longer has a body may have fallen or simply gone home.
var _departed_falls: Dictionary[StringName, String] = {}
## 战斗决策层 3 (DECISIONS「战斗演出」): whether the fight waited for the player on the last
## refresh (the chosen move bounces when it comes back to waiting); the 胜 / 败 stamp over
## the cards during the end hold.
var _was_waiting: bool = false
var end_stamp: Label
## 战斗拍数 C (DECISIONS「战斗拍数 C」): the fight in the scene and its sounds, played from the
## told line as the cards are; the beat the last told blow belonged to ([actor, beat]), so
## the strip pauses between beats (feel.beat_pause_ms) and waits the windup before a 重; the
## line the strip waits on now, so it waits once; whether the first beat won this fight had
## its whole ceremony; whether the round was running on the last refresh (回合间归位).
var scene_show: BattleSceneShow
var sounds: BattleSounds
## 战斗演出 B (DECISIONS「战斗演出 B」): the fight's opening (the stage laid, the camera drawn in, the
## panel slid in) and whether it waits for the panel's first layout (it starts the frame after).
var opening: BattleStageOpening
var move_titles: BattleMoveTitles
## 战斗绝招 (DECISIONS「战斗绝招」): a special's name written over the fight as it opens; the line
## its moment was held for, and the one whose name the banner carries (no second name over the
## head). How many times each special's name was seen this run of the game (not saved): the
## first few open in full.
var special_banner: BattleSpecialBanner
## 练功 四 (DECISIONS「入门的一问」): a line that comes back to the player, floated over the fight.
var echo: BattleEcho
## 战斗观感 B (DECISIONS「战斗观感 B」): the burst of a blow that lands with weight, over the scene.
var impact_burst: BattleImpactBurst
## 战斗观感 B: a special's owner cut in across the screen as it opens.
var cut_in: BattleCutIn
## 战斗观感 C: the fight's opening card (who against whom, the fight's word stamped between them).
var versus: BattleVersusCard
## 战斗观感 B (DECISIONS「战斗观感 B」): while the blows are told the panel gives way — the title
## and the hints fade and the camera comes near (BattleStageOpening.focus()); it is all back the
## moment the player is asked to choose. The action panel itself stays where it is (owner
## 2026-12-04: sunk to its beat strip, the buttons looked pushed off the screen).
## _faded: how far gone the title and the hints are (0 shown, 1 gone).
var _given_way: bool = false
var _faded: float = 0.0
var _fade_tween: Tween
const GIVE_WAY_SECONDS: float = 0.18
const COME_BACK_SECONDS: float = 0.22
## The band the fighters stand in while the panel has given way: its top as a share of the
## screen (the title is gone: up to under the recent line); its foot is the action panel's top.
const SHOW_BAND_TOP: float = 0.1
var _special_for: BattleNarrationLine
var _special_bannered: BattleNarrationLine
static var specials_seen: Dictionary[String, int] = {}
var _opening_pending: bool = false
## The development key turned the interface while the opening ran: the camera is framed for the
## new one when the opening is over (_opening_finished()).
var _face_turned_in_opening: bool = false
var _head: VBoxContainer
var _strip_row: VBoxContainer
var _header: HBoxContainer
var _shade_tween: Tween
var _last_beat: Array = []
var _paused_for: BattleNarrationLine = null
var _earned_told: bool = false
var _round_was_running: bool = false
var _stamp_tween: Tween
# TRANSLATORS: the stamp over the battle cards when the fight is won.
const STAMP_WON: String = "胜"
# TRANSLATORS: the stamp over the battle cards when the fight is lost.
const STAMP_LOST: String = "败"
var _fade: Tween
## 战斗拍数 C: the pauses between beats scaled to fit the round (1: as the feel says).
var _pause_scale: float = 1.0
var _recent: VBoxContainer
## The lines the strip shows, and the width each row's was cut to.
var _recent_lines: Array[BattleNarrationLine] = []
var _recent_widths: Array[float] = []
var _receipt: Label
var _yielded_hud: CanvasLayer
var _saved_focus: WeakRef
var action_panel: BattleActionPanel
var flow_bar: BattleFlowBar
var _flow := CombatBattleFlow.new()
## DECISIONS「画面停下，钮才变「继续」」 (_settle_flow()): 连战 ran at the last look; it has stopped and
## the picture is not at rest yet (for how much longer, once it is); 接管 was pressed meanwhile.
var _flow_ran: bool = false
var _settling: bool = false
var _settle_left: float = 0.0
var _taken_over: bool = false
var _mode_button: Button
var _speed_button: Button
var _speed_before: int = -1
var _speed_set: int = -1
var log_panel: BattleLogPanel
var log_button: Button
## The gap between the panel's rows. On a short desktop screen (below
## ApplicationShellLayout.SHORT_HEIGHT: a 16:9 screen at the 界面缩放 150% is 480 high) it closes
## up, as the dialogs do, so the densest view (a planned move with its target) still fits.
const ROW_GAP: int = 8
const SHORT_ROW_GAP: int = 4
## [LB][RB] 换目标 while there is more than one to choose (keys and pad).
var target_hints: InputHintRow
## 战斗界面重做 包 2: the picture interface (BattleHud), built beside the panels and shown in
## their place while BattleFace.picture() says so — a development build's switch until 包 4
## makes it the only one. The panels are presented all the same, hidden, so what is asked of
## them here stays true; what the player presses is asked of the one shown (_asking() …).
var hud: BattleHud
var _pictured: bool = false
var _hud_asked: bool = false


func _enter_tree() -> void:
	if is_instance_valid(_content):
		_attach_metrics.call_deferred() # Same UI survives staging -> current Session.


func _ready() -> void:
	_session = get_parent().get_parent() as WorldSessionController
	# 界面重做 4: the interface's one theme (DECISIONS「界面样式」); a scene may still lend its own.
	theme = visual_theme if visual_theme != null else GameTheme.shared()
	if action_catalog == null:
		action_catalog = BattleActionPresentationCatalog.new()
	_reader.catalog = action_catalog
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_apply_face()
	var blocker := ExplorationPresentationBlocker.new()
	blocker.name = "ExplorationInputContext"
	add_child(blocker)
	_attach_metrics()
	hide()


func _attach_metrics() -> void:
	if not is_inside_tree():
		return
	_safe = SafeAreaPresenter.find_or_create(self)
	if not _safe.metrics_changed.is_connected(_apply_metrics):
		_safe.metrics_changed.connect(_apply_metrics)
	_apply_metrics(_safe.current_metrics())


func _exit_tree() -> void:
	_restore_speed()
	if is_instance_valid(_safe) and _safe.metrics_changed.is_connected(_apply_metrics):
		_safe.metrics_changed.disconnect(_apply_metrics)
	_restore_world_hud()


func _process(delta: float) -> void:
	if _opening_pending and _projection.active:
		_opening_pending = false
		_start_opening()
	_settle_left -= delta
	refresh_projection()
	_tell_lines(delta)
	_arm_choice(delta)
	_give_way(_wants_way())
	_follow_flow()
	# The veil dims the map round the fight; the panel's own shade keeps its share.
	_shade.modulate.a = opening.shade_share()
	if visible:
		_place_strip()
	if _strip_open:
		_strip_left -= delta
		if _strip_left <= 0.0:
			_set_strip_open(false)
	if _holding():
		_hold_age += delta
		_count_to_still(delta)
		_hold_left -= delta
		if _hold_left <= 0.0 and _line_queue.is_empty():
			_end_hold()


## The picture settles (the stamp's slam and the bars' tween played out): told to the session
## once, for its autosave moment (DECISIONS「自动存档」).
func _count_to_still(delta: float) -> void:
	if _still_left < 0.0:
		return
	_still_left -= delta
	if _still_left <= 0.0:
		_still_left = -1.0
		_session.fight_picture_settled()
		# A long frame must not end the hold in the same frame: the session takes the moment on
		# its next frame, and then the panel closes.
		_hold_left = maxf(_hold_left, delta + STILL_TAIL_SECONDS)


## The fight is over and the panel still shows its last lines.
func _holding() -> bool:
	return not _held_result.is_empty()


## DECISIONS「打完可跳过」: the hold ends now — its waiting lines told at once, the cards settled,
## the autosave moment taken on the session's next frame, then the result. False when nothing
## is held or the hold has only just begun (SKIP_GUARD_SECONDS).
func skip_hold() -> bool:
	if not _holding() or _hold_age < SKIP_GUARD_SECONDS:
		return false
	while not _line_queue.is_empty():
		var line: BattleNarrationLine = _line_queue.pop_front()
		_told.append(line)
		_show_line(line)
	_line_wait = 0.0
	_paused_for = null
	if _told.size() > BattleFeedbackReader.RECENT_LINES:
		_told = _told.slice(_told.size() - BattleFeedbackReader.RECENT_LINES)
	_present_recent(_told)
	if _final_cards:
		_settle_final_cards()
	if _still_left >= 0.0:
		_still_left = -1.0
		_session.fight_picture_settled()
	_hold_left = STILL_TAIL_SECONDS
	return true


## 练功 四 (DECISIONS「入门的一问」): a fight that ends while a line is coming back to the player
## keeps its screen until the line has gone (once in a life; the hold can still be skipped).
func _keep_for_echo() -> void:
	if _holding():
		_hold_left = maxf(_hold_left, echo.left())


func _end_hold() -> void:
	var text: String = _held_result
	_held_result = ""
	_hold_left = 0.0
	_still_left = -1.0
	_final_cards = false
	_departed_falls.clear()
	_hold_shield.visible = false
	end_stamp.visible = false
	move_titles.clear()
	echo.clear()
	special_banner.clear()
	impact_burst.clear()
	cut_in.clear()
	versus.clear()
	_give_way(false, 0.0)
	_special_for = null
	_special_bannered = null
	action_panel.beat_fill.clear()
	nameplates.clear()
	scene_show.end()
	_close_opening()
	if _stamp_tween != null and _stamp_tween.is_valid():
		_stamp_tween.kill()
	if _session != null:
		_session.hold_presentation(END_HOLD, false)
	if not _projection.active:
		hide()
		_restore_world_hud()
	var shared: SharedGameplayUI = null if _session == null else _session.shared_ui()
	var spar: CombatSparSummary = _held_spar
	_held_spar = null
	if shared != null:
		shared.show_combat_result(text)
		if spar != null:
			shared.show_spar_summary(spar)


## The next waiting line joins the recent strip: battle_line_ms apart, closer when more wait
## than a round leaves time for (they are all told before the next round's).
func _tell_lines(delta: float) -> void:
	# 战斗演出 B: the lines wait while the stage is laid and the panel slides in.
	if _line_queue.is_empty() or _opening_pending or (opening.running() and not opening.instant):
		return
	var spacing: float = _line_spacing
	_line_wait -= delta
	while not _line_queue.is_empty() and (spacing <= 0.0 or _line_wait <= 0.0):
		# 战斗拍数 C: a new beat's first blow waits the pause between beats, a 重's the windup
		# too (the attacker crouches meanwhile); the clap of the beat landing comes with it.
		var next: BattleNarrationLine = _line_queue[0]
		# 战斗绝招: a special that strikes opens with a held moment — its name written, the one
		# who opens it gathering in its school's light — before its first line is told.
		if spacing > 0.0 and next.is_special and _special_for != next:
			_special_for = next
			var moment: float = _special_hold(next)
			if moment > 0.0:
				_open_special(next, moment)
				_line_wait += moment
				# The moment is the pause before its first blow as well (no second wait, no
				# second gathering, when the special's first line is the blow itself).
				_paused_for = next
				if _line_wait > 0.0:
					break
		if spacing > 0.0 and _paused_for != next and _starts_beat(next):
			_paused_for = next
			var pause: float = _beat_pause(next)
			if pause > 0.0:
				_line_wait += pause
				if next.tag == CombatMoveTags.HEAVY:
					scene_show.windup(next.actor_id)
					# 战斗拍数 E: the 气 gathering fills the striker's banner.
					var striker: BattleParticipantProjection = _projection.participant(next.actor_id)
					var banner: BattleParticipantCard = null if striker == null else _panel_card(1 if striker.hostile_to_player else 0)
					if banner != null:
						banner.flap(0.9)
				if _line_wait > 0.0:
					break
		var line: BattleNarrationLine = _line_queue.pop_front()
		_paused_for = null
		_told.append(line)
		if _strip_open:
			_strip_left = STRIP_OPEN_SECONDS # Open, it stays while lines come.
		_show_line(line)
		if spacing > 0.0:
			_line_wait += spacing
	if _told.size() > BattleFeedbackReader.RECENT_LINES:
		_told = _told.slice(_told.size() - BattleFeedbackReader.RECENT_LINES)
	_present_recent(_told)
	if _line_queue.is_empty():
		_line_wait = 0.0
		if _projection.active:
			_present_participants()
		elif _final_cards:
			_settle_final_cards()


func _settle_final_cards() -> void:
	_final_cards = false
	scene_show.lines_told(true)
	for index: int in mini(_cards.size(), _shown_participants.size()):
		var vitality: CharacterResourceState = _session.encounter_vitality(_shown_participants[index])
		if vitality != null:
			_cards[index].show_final_vitality(vitality)
		_cards[index].show_final_fall(_final_fallen(_shown_participants[index]))
	if _pictured:
		for plate: BattleHudPlate in [hud.mine, hud.theirs]:
			var left: CharacterResourceState = null if plate.who == null else _session.encounter_vitality(plate.who.participant_id)
			if left != null:
				plate.show_final(left)
		# 群战: everyone's bar, and who lies there now.
		for value: BattleParticipantProjection in _projection.participants():
			var fell: String = _final_fallen(value.participant_id)
			hud.crowd.show_final(value.participant_id, _session.encounter_vitality(value.participant_id), 0 if fell.is_empty() else 2 if fell == tr(BattleCardStage.STAMP_DEAD) else 1)
	_show_end_stamp()
	if _holding():
		var feel: FeelDefinition = GameContent.catalog().pacing().feel
		# The bars' tween and the stamp's slam (the last blow's damage number may still be fading:
		# waiting for it too would lengthen the closing the stamp's 0.6 s sets).
		_still_left = maxf(feel.bar_tween_seconds, feel.end_stamp_seconds if end_stamp.visible else 0.0)
		# The hold lasts past it: the autosave's capture comes on the session's next frame.
		_hold_left = maxf(_hold_left, _still_left + STILL_TAIL_SECONDS)


## The 倒 / 亡 stamp for one as the finished fight left them (the fight's last blow felled
## them after the cards' last refresh): "" standing.
func _final_fallen(id: StringName) -> String:
	if _departed_falls.has(id):
		return tr(_departed_falls[id])
	var life: int = CharacterRuntimeLifeStatus.Value.ACTIVE
	if id == _session.player_runtime().character_id:
		life = _session.player_runtime().life_status
	else:
		var map := _session.active_map() as WorldMapController
		var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(id)
		if npc != null:
			life = npc.life_status
	match life:
		CharacterRuntimeLifeStatus.Value.DEAD:
			return tr(BattleCardStage.STAMP_DEAD)
		CharacterRuntimeLifeStatus.Value.UNCONSCIOUS:
			return tr(BattleCardStage.STAMP_UNCONSCIOUS)
	return ""


## DECISIONS「战斗演出」: the line told now plays on the cards it concerns (the attacker's
## title, the one hit's float, flash, shake and the bar stepping down). 战斗拍数 C: and in the
## scene (BattleSceneShow) and the sounds (BattleSounds), the same frame; a blow that fells
## its target is told as fatal (the hit-stop, the drum, the camera's last move).
func _show_line(line: BattleNarrationLine) -> void:
	if line == _choice_line:
		_choice_line = null
		if _choice_told_for < 0.0:
			_choice_told_for = 0.0
		var held: BattleParticipantCard = _panel_card(1)
		if held != null:
			held.pulse_choice()
		if _pictured:
			hud.pulse_downed()
		return
	if line.cue == BattleNarrationLine.CUE_EARNED:
		scene_show.play_line(line)
		sounds.play_all(BattleSounds.for_line(line, false, not _earned_told))
		_earned_told = true
		return
	if line.cue == BattleNarrationLine.CUE_STAGGER or line.cue == BattleNarrationLine.CUE_EXPOSED:
		_show_heavy_aftermath(line)
		return
	if line.cue == BattleNarrationLine.CUE_ECHO:
		# 练功 四 (DECISIONS「入门的一问」): it floats over the fight; nothing waits for it.
		echo.present(_voxel_view(), line.actor_id, line.text)
		_keep_for_echo()
		return
	if not line.has_blow and not line.is_special:
		# 战斗运功: an exert or a spell told as a plain line still shows in the scene.
		if not line.art.is_empty():
			scene_show.play_line(line)
		return
	var fatal: bool = _fatal(line)
	if line.has_blow and _starts_beat(line) and not (line.actor_id == _projection.player_id and _projection.manual):
		# The beat landing: the player's own beat clapped when its button was pressed.
		sounds.play(BattleSounds.CLAPPER)
	if line.has_blow:
		_last_beat = [line.actor_id, line.beat_index]
		nameplates.strike(line.actor_id)
	# 战斗演出 C (DECISIONS「战斗演出 C」): the move's name over the attacker's head — only for the
	# player's own blows, those at them, a felling blow and a special's opening; the card shows
	# it only when the figure is not in a scene. Others' blows sound thinner.
	var mine: bool = BattleSounds.mine(line, _projection.player_id)
	var named: bool = mine or fatal or line.is_special
	var overhead: bool = false
	if named:
		# A special's line (its opening, or its first blow when the blow comes first) carries its
		# name, in gold; any other blow its move's.
		var text: String = line.special_title if line.is_special else line.move
		if line == _special_bannered:
			# Its name is written over the fight already.
			_special_bannered = null
			overhead = true
		else:
			overhead = move_titles.show_title(_voxel_view(), line, text, line.is_special, mine)
	for card: BattleParticipantCard in _cards:
		card.show_line(line, named and not overhead)
	scene_show.play_line(line, fatal)
	sounds.play_all(BattleSounds.for_line(line, fatal, false, mine), BattleSounds.priority_of(line, fatal, _projection.player_id))
	# 战斗演出 E: the striking side's banner flaps (a special's or a felling blow's hardest).
	var actor: BattleParticipantProjection = _projection.participant(line.actor_id)
	if actor != null:
		var panel: BattleParticipantCard = _panel_card(1 if actor.hostile_to_player else 0)
		if panel != null:
			panel.flap(1.0 if line.is_special or line.in_special or fatal else (0.75 if line.tag == CombatMoveTags.HEAVY else 0.5))


## 战斗拍数 E (DECISIONS「战斗拍数 E · 重招」): what a 重 left behind — 失衡 over the one it threw
## off balance (red, with the seal's thud), 露空 over the one it left open (pale blue); the scene
## plays the reel or the lurch. (The card's plan seals already show the next beat by the time the
## line is told: the lost beat is not struck there.)
func _show_heavy_aftermath(line: BattleNarrationLine) -> void:
	var staggered: bool = line.cue == BattleNarrationLine.CUE_STAGGER
	scene_show.play_line(line)
	# TRANSLATORS: over the head of one a 重 move threw off balance (they lose their next move); two or three characters.
	var word: String = tr("失衡")
	if not staggered:
		# TRANSLATORS: over the head of one whose 重 move missed and left them open; two or three characters.
		word = tr("露空")
	move_titles.show_word(_voxel_view(), line.actor_id, word, BattleMoveTitles.STAGGER_COLOUR if staggered else BattleMoveTitles.EXPOSED_COLOUR)
	if staggered:
		sounds.play(BattleSounds.SEAL)


## Whether `line` is the first blow of a beat not told yet (a blow of another actor or
## beat than the last told blow's).
func _starts_beat(line: BattleNarrationLine) -> bool:
	return line.has_blow and (_last_beat.is_empty() or _last_beat[0] != line.actor_id or _last_beat[1] != line.beat_index)


## The pause before a beat's first blow: the pause between beats, and the windup before a
## 重; at the strip's pace, scaled down when a round's lines would not fit before the next.
func _beat_pause(line: BattleNarrationLine) -> float:
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	var pause: float = feel.beat_pause_seconds
	if line.tag == CombatMoveTags.HEAVY:
		pause += feel.scene_windup_seconds
	return BattlePace.real_seconds(pause) * _pace_share() * _pause_scale


## 战斗绝招: how long the moment before `line` (a special's first) is held — nothing unless the
## special strikes (its own line a blow, or a blow of its actor's follows before the next
## special), in full the first few times its name is seen this run of the game, short after;
## always short under 自动 (the fight's clock does not wait for it). It is the special's own
## moment: a crowded round's squeeze on the pauses between beats (_pause_scale) leaves it be.
func _special_hold(line: BattleNarrationLine) -> float:
	if not _striking_special(line):
		return 0.0
	var data: Dictionary = BattleArena.data().get("special", {})
	var seen: int = int(specials_seen.get(line.special_title, 0))
	var auto: bool = _projection.turns_offered and not _projection.manual
	var share: float = float(data.get("hold", 0.75)) if seen < int(data.get("full_times", 2)) and not auto else float(data.get("short_hold", 0.3))
	return BattlePace.real_seconds(GameContent.catalog().pacing().feel.special_title_seconds * share) * _pace_share()


## Whether the special `line` opens strikes: the line is a blow itself, or one of its actor's
## special blows waits in the queue before another special opens.
func _striking_special(line: BattleNarrationLine) -> bool:
	if line.has_blow:
		return true
	for later: BattleNarrationLine in _line_queue:
		if later == line:
			continue
		if later.is_special:
			return false
		if later.in_special and later.actor_id == line.actor_id:
			return true
	return false


## 战斗观感 B (DECISIONS「战斗观感 B」): a blow landed with weight — ink flung from the one struck
## the way the blow went, the screen's edges closing in, the wound's number in brush figures; a
## felling blow's name down a paper strip on the side of the one who struck it.
func _show_impact(line: BattleNarrationLine, power: float, fatal: bool) -> void:
	var view: WorldVoxelView = _voxel_view()
	var seconds: float = BattlePace.real_seconds(GameContent.catalog().pacing().feel.impact_burst_seconds) * _pace_share()
	if view == null or not is_instance_valid(view) or view.camera == null or not view.actors.has(line.target_id) or seconds <= 0.0:
		return
	var data: Dictionary = BattleArena.data().get("impact", {}).get("burst", {})
	var target: Vector3 = scene_show.contact_point(line.target_id)
	if not target.is_finite():
		return
	var at: Vector2 = view.camera.unproject_position(target)
	impact_burst.stage_band = _stage_band()
	var direction := Vector2.RIGHT
	if view.actors.has(line.actor_id):
		var striker: Vector3 = scene_show.contact_point(line.actor_id)
		if striker.is_finite():
			direction = at - view.camera.unproject_position(striker)
	var lethal: bool = BattleArena.look_for(_projection.mode) == "lethal"
	var blood: Array = BattleArena.data().get("impact", {}).get("blood", {}).get("colours", [])
	var accent: Color = Color(String(blood[0])) if lethal and not blood.is_empty() else BattleImpactBurst.INK
	var place_seed: int = hash(line.text)
	var glow: Color = Color(scene_show.blow_colour(line), 1.0)
	impact_burst.burst(at, direction, power, seconds, accent, BattlePace.hit_flash, place_seed, data, glow)
	# The scene a painting for the freeze; black and white but for the red after a felling blow
	# (a second pass over the whole screen: not on a phone's 低, GraphicsQuality.stage_lights).
	var painting: Dictionary = data.get("paint", {})
	if BattlePace.hit_flash and not painting.is_empty() and GraphicsQuality.stage_lights():
		impact_burst.paint(seconds * float(painting.get("hold", 0.3)), seconds * float(painting.get("fade", 0.25)), float(painting.get("bands", 4.0)), Color(String(painting.get("line", "f6ecd6"))))
	var mourning: Dictionary = data.get("mourn", {})
	if fatal and not mourning.is_empty() and GraphicsQuality.stage_lights():
		impact_burst.mourn(seconds * float(mourning.get("rise", 0.15)), seconds * float(mourning.get("hold", 1.2)), seconds * float(mourning.get("fade", 0.6)))
	var figures: Dictionary = data.get("number", {})
	if line.has_damage and line.damage > 0:
		var key: String = "fatal" if fatal else "special" if line.in_special else "heavy"
		impact_burst.number(at + Vector2(direction.normalized().x * 46.0, -86.0), str(line.damage), Color(String(figures.get(key, "f6ead2"))), int(round(float(figures.get("size", 54)) * minf(power, 1.4))), seconds * float(figures.get("seconds", 1.5)))
	var strip: Dictionary = data.get("strip", {})
	if fatal and not line.move.is_empty():
		var actor: BattleParticipantProjection = _projection.participant(line.actor_id)
		impact_burst.strip(line.move, actor != null and actor.hostile_to_player, tr(BattleImpactBurst.FELL_SEAL), seconds * float(strip.get("seconds", 2.6)), place_seed)


## The moment a special opens with, `moment` seconds long: the scene gathers (the school's
## light, the ring's flare, the camera's push), the map round the fight darkens, a low drum,
## and the special's name is written over the one who opens it — from their own side inward.
func _open_special(line: BattleNarrationLine, moment: float) -> void:
	specials_seen[line.special_title] = int(specials_seen.get(line.special_title, 0)) + 1
	var data: Dictionary = BattleArena.data().get("special", {})
	scene_show.special_gather(line.actor_id, moment)
	opening.dim(float(data.get("dim", 0.3)), moment)
	sounds.play(BattleSounds.DRUM, 0.75, BattleSounds.DRUM_DB)
	var banner: Dictionary = data.get("banner", {})
	var actor: BattleParticipantProjection = _projection.participant(line.actor_id)
	var theirs: bool = actor != null and actor.hostile_to_player
	var view: WorldVoxelView = _voxel_view()
	var at := Vector2(size.x * (0.68 if theirs else 0.32), size.y * 0.24)
	if view != null and is_instance_valid(view) and view.camera != null and view.actors.has(line.actor_id):
		at = view.camera.unproject_position((view.actors[line.actor_id] as Node3D).global_position + Vector3.UP * float(banner.get("rise", 3.4)))
	var stays: float = moment + BattlePace.real_seconds(GameContent.catalog().pacing().feel.special_title_seconds * float(banner.get("linger", 0.45)))
	# 战斗观感 B: in its full moment (not a short one: seen before, or under 自动) its owner is cut
	# in across the screen, and the name is written in that band instead of over their head.
	var cut: Dictionary = data.get("cut_in", {})
	var full: bool = moment >= BattlePace.real_seconds(GameContent.catalog().pacing().feel.special_title_seconds * float(data.get("push_from", 0.5))) * _pace_share()
	var larger: float = 1.0
	if full and not cut.is_empty() and cut_in.present(_portrait_of(line.actor_id, theirs), not theirs, scene_show.school_colour_of(line.actor_id), stays, cut, hash(line.special_title)):
		at = cut_in.name_place()
		larger = float(cut.get("name_scale", 1.5))
	# (Written over the told line when it is in the band: the band lies across that line.)
	special_banner.z_index = 1 if larger > 1.0 else 0
	if special_banner.present(line.special_title, at, Vector2(float(banner.get("width", 420)), float(banner.get("height", 92))) * larger, stays, not theirs, Color(String(banner.get("stroke", "b3261e"))), Color(String(banner.get("ink", "f6ead2"))), roundi(float(banner.get("font_size", 60)) * larger)):
		_special_bannered = line


## 自动's share of the feel's seconds (the 快 pace); 1 under 手动.
func _pace_share() -> float:
	if _projection.turns_offered and (not _projection.manual or _flow.running):
		return float(BattlePace.percent(BattlePace.Speed.FAST)) / 100.0
	return 1.0


## Whether the blow `line` reports fells its target: they are down in the projection (or the
## finished fight left them so) and no later blow in the queue strikes them.
func _fatal(line: BattleNarrationLine) -> bool:
	if not line.has_blow or line.outcome != CombatAttackResult.Outcome.HIT or line.target_id.is_empty():
		return false
	for later: BattleNarrationLine in _line_queue:
		if later.has_blow and later.target_id == line.target_id:
			return false
	var value: BattleParticipantProjection = _projection.participant(line.target_id)
	if value != null and _projection.active and not _final_cards:
		return value.life_status != CombatSliceLifeStatus.Value.ACTIVE or value.threshold == CharacterState.LifeThreshold.DEAD or value.threshold == CharacterState.LifeThreshold.UNCONSCIOUS or value.knockout != null
	if not _final_cards or _session == null or not _session.is_initialized():
		return false
	return not _final_fallen(line.target_id).is_empty()


## Spared and story-protected fighters can still be down. Only revival undoes a fall.
func _remember_departed_falls(events: Array[CombatLifecycleAnnouncement]) -> void:
	for event: CombatLifecycleAnnouncement in events:
		var id: StringName = event.victim_id
		if id == _session.player_runtime().character_id or _session.encounter_vitality(id) != null:
			continue
		match event.event:
			CombatLifecycleAnnouncement.UNCONSCIOUS:
				_departed_falls[id] = BattleCardStage.STAMP_UNCONSCIOUS
			CombatLifecycleAnnouncement.DEAD:
				_departed_falls[id] = BattleCardStage.STAMP_DEAD
			CombatLifecycleAnnouncement.REVIVE:
				_departed_falls.erase(id)


## The 胜 / 败 stamp over the cards once the finished fight's last lines are told (the end
## hold): won when the other side fell, lost when the player did; nothing for a flight, a
## surrender, a spar that stopped or a fight that just ended.
func _show_end_stamp() -> void:
	var seconds: float = GameContent.catalog().pacing().feel.end_stamp_seconds
	var text: String = _end_stamp_text()
	if seconds <= 0.0 or text.is_empty() or not _holding():
		return
	# The last lines may have taken the hold's time to drain: the hold keeps the stamp's own
	# time from here (Codex, PR #209).
	_hold_left = maxf(_hold_left, seconds)
	end_stamp.text = text
	end_stamp.add_theme_font_override("font", GameTheme.brush_font())
	end_stamp.add_theme_font_size_override("font_size", GameTheme.brush_size(STAMP_SIZE))
	end_stamp.visible = true
	sounds.play(BattleSounds.SEAL)
	end_stamp.reset_size()
	end_stamp.pivot_offset = end_stamp.size * 0.5
	# Over the cards the player sees (they keep to the top of their row since 界面重做 4; a
	# row too wide scrolls, so only its visible part counts), else their row.
	var shown: Rect2 = _participants.get_parent().get_global_rect()
	var area := Rect2()
	for card: BattleParticipantCard in _cards:
		if card.visible:
			area = card.get_global_rect() if not area.has_area() else area.merge(card.get_global_rect())
	area = area.intersection(shown)
	if not area.has_area():
		area = shown
	if _pictured:
		# No cards to stamp over: the middle of the band the fighters stand in.
		var screen: Vector2 = get_viewport_rect().size
		var band: Rect2 = BattleHud.band(true)
		area = Rect2(band.position * screen, band.size * screen)
	end_stamp.global_position = area.get_center() - end_stamp.size * 0.5
	end_stamp.modulate = Color(1, 1, 1, 0)
	end_stamp.scale = Vector2.ONE * BattleCardStage.SLAM_FROM
	if _stamp_tween != null and _stamp_tween.is_valid():
		_stamp_tween.kill()
	_stamp_tween = create_tween().set_parallel(true)
	_stamp_tween.tween_property(end_stamp, "modulate:a", 1.0, seconds * 0.4)
	_stamp_tween.tween_property(end_stamp, "scale", Vector2.ONE, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _end_stamp_text() -> String:
	if _session == null or not _session.is_initialized():
		return ""
	var receipt: CombatEncounterCompletionResult = _session.combat_encounter_coordinator().last_completion()
	if receipt == null or not receipt.succeeded() or receipt.terminal_result == null:
		return ""
	match receipt.terminal_result.kind:
		CombatEncounterResultKind.Value.VICTORY:
			return "" if receipt.terminal_result.losing_side_ids().is_empty() else tr(STAMP_WON)
		CombatEncounterResultKind.Value.DEFEAT:
			return tr(STAMP_LOST)
	return ""


func _queue_lines(lines: Array[BattleNarrationLine]) -> void:
	_line_queue.append_array(fold_beats(lines, _projection))
	# Set as they come: what waits is told within nine tenths of a round. 战斗拍数 B: under
	# 自动 the lines come at the 快 pace (feel.battle_fast_percent) — the show keeps up with
	# the beats filled in by themselves.
	var round_seconds: float = BattlePace.real_seconds(GameContent.catalog().pacing().combat_round_seconds)
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	var line_seconds: float = feel.battle_line_seconds * _pace_share()
	_line_spacing = minf(line_seconds, round_seconds * 0.9 / float(_line_queue.size()))
	# 战斗拍数 C: the pauses between beats fit in the same nine tenths, scaled down when a
	# round's beats would not; the scene plays at the strip's pace.
	scene_show.pace = _pace_share()
	_pause_scale = 1.0
	var pauses: float = 0.0
	var last: Array = _last_beat.duplicate()
	for line: BattleNarrationLine in _line_queue:
		if line.has_blow and (last.is_empty() or last[0] != line.actor_id or last[1] != line.beat_index):
			pauses += BattlePace.real_seconds(feel.beat_pause_seconds + (feel.scene_windup_seconds if line.tag == CombatMoveTags.HEAVY else 0.0)) * _pace_share()
			last = [line.actor_id, line.beat_index]
	var room: float = round_seconds * 0.9 - _line_spacing * float(_line_queue.size())
	if pauses > 0.0 and pauses > room:
		_pause_scale = maxf(0.0, room / pauses)
	_tell_lines(0.0)


## 战斗拍数 B (DECISIONS「战斗拍数」): the strip plays an actor's first beat of the round in
## full; two or more later beats of theirs told together fold into one line, 「野狗又出两招
## −12 −9」, with the lines it stands for on its hover (and in the log, as ever). A single
## later beat is told as it is. The cast gives the names.
static func fold_beats(lines: Array[BattleNarrationLine], cast: BattlePresentationProjection) -> Array[BattleNarrationLine]:
	var result: Array[BattleNarrationLine] = []
	var index: int = 0
	while index < lines.size():
		var line: BattleNarrationLine = lines[index]
		if line.beat_index <= 1 or line.actor_id.is_empty():
			result.append(line)
			index += 1
			continue
		# The run of later-beat lines of this actor (every line of those beats carries the
		# actor): the blows in it decide the fold.
		var run: Array[BattleNarrationLine] = []
		var blows: Array[BattleNarrationLine] = []
		var actor: StringName = line.actor_id
		while index < lines.size() and lines[index].beat_index > 1 and lines[index].actor_id == actor:
			run.append(lines[index])
			if lines[index].has_blow:
				blows.append(lines[index])
			index += 1
		if blows.size() < 2:
			result.append_array(run)
			continue
		var results := PackedStringArray()
		for blow: BattleNarrationLine in blows:
			results.append(_blow_word(blow))
		# TRANSLATORS: the battle strip's folded line for an actor's later beats of the round: {name} who, {count} how many moves (两 / 三), {results} each blow's −N / 闪 / 挡.
		var text: String = TranslationServer.translate("{name}又出{count}招 {results}").format({"name": TranslationServer.translate(cast.display_name(actor)), "count": _count_word(blows.size()), "results": " ".join(results)})
		result.append(BattleNarrationLine.new(text, -1, blows[0].color).with_beat(blows[0].beat_index).with_folded(run))
	return result


static func _blow_word(blow: BattleNarrationLine) -> String:
	match blow.outcome:
		CombatAttackResult.Outcome.DODGE:
			return TranslationServer.translate(BattleCardStage.FLOAT_DODGE)
		CombatAttackResult.Outcome.PARRY:
			return TranslationServer.translate(BattleCardStage.FLOAT_PARRY)
	return ("−%d" % blow.damage) if blow.has_damage else TranslationServer.translate(BattleCardStage.FLOAT_NOTHING)


static func _count_word(count: int) -> String:
	# Only Chinese writes them in words; elsewhere digits.
	if not MessageGrammar.shows_chinese():
		return str(count)
	if count == 2:
		# 两 without a context is the tael (items.json), so the number has its own.
		# TRANSLATORS: the count of moves in a folded battle line: 两 / 三 / 四 / 五, digits beyond. The number two, not the tael.
		return TranslationServer.translate("两", "count")
	# TRANSLATORS: the count of moves in a folded battle line: 两 / 三 / 四 / 五, digits beyond.
	var words: Dictionary[int, String] = {3: "三", 4: "四", 5: "五"}
	return TranslationServer.translate(words[count]) if words.has(count) else str(count)


static func _lines_of(entries: Array[BattleFeedbackProjection]) -> Array[BattleNarrationLine]:
	var lines: Array[BattleNarrationLine] = []
	for entry: BattleFeedbackProjection in entries:
		lines.append_array(entry.lines())
	return lines


func current_projection() -> BattlePresentationProjection:
	return _projection


func feedback_reader() -> BattleFeedbackReader:
	return _reader


func refresh_projection() -> void:
	_present_completed_result()
	_projection = BattleProjectionBuilder.build(_session, _strengths, _flow)
	var changed: bool = _displayed_id != _projection.encounter_id
	if changed:
		_apply_face()
		_restore_speed()
		# What 连战 was at in the last fight is over with it: this one opens on 开战.
		_flow_ran = false
		_settling = false
		_taken_over = false
		if not _projection.active:
			_flow.clear()
			flow_bar.set_alpha(0.0)
			action_panel.set_flow("")
			if hud != null:
				hud.deck.set_flow("")
			nameplates.threads(&"", &"", &"", false)
		else:
			flow_bar.set_alpha(1.0)
		_strengths.clear()
		_namesakes.clear()
	if _projection.active and _read_strengths():
		_projection = BattleProjectionBuilder.build(_session, _strengths)
	_projection.number_namesakes(_namesakes)
	if changed:
		_displayed_id = _projection.encounter_id
		log_panel.close_log()
		_receipt.text = ""
		if _projection.active:
			if _holding():
				# A new fight before the last one's lines were done: its result now.
				_end_hold()
			log_panel.clear_entries()
			_warning.text = ""
			_warning.visible = false
			_line_queue.clear()
			_told.clear()
			_line_wait = 0.0
			special_banner.clear()
			impact_burst.clear()
			cut_in.clear()
			versus.clear()
			_give_way(false, 0.0)
			_special_for = null
			_special_bannered = null
			_shown_mode = -1
			_card_layout_key = ""
			_passed_held.clear()
			_was_awaiting = false
			_choice_line = null
			_choice_told_for = -1.0
			_wired_choice = null
			_panel_shown = [&"", &""]
			_strip_open = false
			_strip_left = 0.0
			# 战斗拍数 C: the scene's show begins with the fight (the camera a little nearer).
			_last_beat = []
			_paused_for = null
			_earned_told = false
			_round_was_running = false
			var stage_view: WorldVoxelView = _voxel_view()
			scene_show.begin(stage_view, stage_view != null)
			# 战斗演出 B: the panel's parts wait hidden; the opening starts once they are laid out
			# (the next frame). 关 lays the stage at once, now.
			if BattleStageOpening.next_instant(_projection.turns_offered and not _projection.manual):
				_present_participants()
				_start_opening()
			else:
				_opening_pending = true
				for part: Array in _slide_parts():
					(part[0] as Control).modulate.a = 0.0
			if _intent == null:
				_intent = BattleIntentAdapter.new(_session.combat_encounter_coordinator(), _projection.player_id)
			if not visible:
				_yield_world_hud()
				_fade_in()
			show()
		elif not _holding():
			hide()
			_restore_world_hud()
			move_titles.clear()
			echo.clear()
			special_banner.clear()
			impact_burst.clear()
			cut_in.clear()
			versus.clear()
			_give_way(false, 0.0)
			_special_for = null
			_special_bannered = null
			nameplates.clear()
			scene_show.end()
			_close_opening()
	var entries: Array[BattleFeedbackProjection] = []
	if _session.is_initialized():
		entries = _reader.read_new(_session.combat_encounter_coordinator(), _projection)
	if not _projection.active:
		return
	# The opening's warnings, and those of anyone who turns on the player later (roar.c).
	var warnings: Array[String] = _session.combat_encounter_coordinator().opening_warnings(_projection.encounter_id)
	var warning_text: String = "  ".join(PackedStringArray(warnings))
	if warning_text != _warning.text:
		_warning.text = warning_text
		_warning.tooltip_text = "\n".join(PackedStringArray(warnings))
		_pin_warning()
	_show_mode(_projection.mode)
	if _projection.completion_outcome >= 0:
		_title.text = tr("战斗无法正常结束，不会自动重试。")
		_title.add_theme_font_size_override("font_size", GameTheme.text_size(20))
		_voxel_title.present("", -1)
		_title.add_theme_color_override("font_color", UiPalette.BONE)
	# The last order's receipt, and the target, on the title's hover (the gold border shows
	# the target; the receipt says why an order was not taken).
	var target_name: String = _projection.fighter_name(_projection.focused_target_id)
	_target_summary.text = tr("普通出招 → %s　·　点名牌指定对手") % target_name if _projection.previews_one_of_many() else tr("目标：%s") % target_name
	var hover := PackedStringArray([_target_summary.text])
	# Closed up the warning has no line of its own: who means to kill is on this hover.
	if not _warning.visible and not _warning.text.is_empty():
		hover.append(_warning.tooltip_text)
	if not _receipt.text.is_empty():
		hover.append(_receipt.text)
	_title.tooltip_text = "\n".join(hover)
	# The round's lines first: its blows wait on the cards until they are told.
	if not entries.is_empty():
		log_panel.append_entries(entries)
		# 战斗拍数 B: the frame's entries are queued as one, so later beats of one actor told
		# together fold (fold_beats), each entry still whole in the log.
		_queue_lines(_lines_of(entries))
	elif changed:
		_present_recent([BattleNarrationLine.new(tr("战斗描写会显示在这里。"))])
		if _pictured:
			hud.tell("")
	_present_participants()
	var others: Array[StringName] = _choice_ids()
	others.erase(_shown_choice_id(others))
	var step_hints: Array = [[[&"battle_target_previous", &"battle_target_next"], tr("换目标")]] if not others.is_empty() else []
	target_hints.set_hints(step_hints)
	action_panel.eye_refund = AstralVisionSpell.closing_refund(_session.player_runtime().state, GameContent.catalog())
	action_panel.present(_projection)
	if _pictured:
		hud.deck.eye_refund = action_panel.eye_refund
		hud.foe_wanted = _foe_shown()
		hud.target_hints.set_hints(step_hints)
		hud.present(_projection, _flow)
	_present_flow()
	# DECISIONS「战斗演出」: back to waiting for the player: the chosen move bounces.
	var waiting: bool = _projection.waiting and _projection.manual
	if waiting and not _was_waiting and not changed:
		action_panel.bounce_chosen(GameContent.catalog().pacing().feel.turn_cue_seconds)
	_was_waiting = waiting
	_ask_choice_when_stuck()
	if changed:
		_focus_battle.call_deferred()
	elif not log_panel.visible:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused == null or not focused.is_visible_in_tree():
			_focus_battle()


## The 战前预判 of each enemy not read yet (the fight's first frame, one who joined later):
## the player against that one alone, as the map stands now. True when any was read.
func _read_strengths() -> bool:
	var map := _session.active_map() as WorldMapController
	var read: bool = false
	for value: BattleParticipantProjection in _projection.participants():
		if not value.hostile_to_player or _strengths.has(value.participant_id):
			continue
		var npc: NpcRuntimeState = null if map == null else map.find_resident_npc(value.participant_id)
		_strengths[value.participant_id] = BattleStrength.read(map, npc, tr(Es2CombatMessages.pronoun(value.gender)), _projection.mode in [CombatEncounterMode.Value.SPAR, CombatEncounterMode.Value.LESSON])
		read = true
	return read


func _present_completed_result() -> void:
	if _session == null or not _session.is_initialized():
		return
	var receipt: CombatEncounterCompletionResult = _session.combat_encounter_coordinator().last_completion()
	if receipt == null or receipt.encounter_id == _reported_completion_id:
		return
	var coordinator: CombatEncounterCoordinator = _session.combat_encounter_coordinator()
	var text: String = BattleFeedbackReader.completion_text(
		receipt, _session.player_runtime().life_status, coordinator.departed(receipt.encounter_id),
		coordinator.npc_walked_out(receipt.encounter_id), BattleFeedbackReader.left_a_corpse(coordinator.completed_feedback(), receipt.encounter_id, _hostile_to_player),
		coordinator.concluded_trial(receipt.encounter_id),
	)
	if text.is_empty():
		return
	var shared: SharedGameplayUI = _session.shared_ui()
	if shared == null:
		return

	_reported_completion_id = receipt.encounter_id
	# Parent Session finishes before this child processes. Drain the final suffix
	# using the last display names before replacing the now-inactive projection.
	var feedback_projection: BattlePresentationProjection = _projection
	if feedback_projection.encounter_id != receipt.encounter_id:
		# A large first frame can finish before the first UI refresh: take the
		# player, names and genders from the Session instead.
		feedback_projection = BattleProjectionBuilder.completed_cast(_session, receipt.encounter_id)
		log_panel.clear_entries()
	var entries: Array[BattleFeedbackProjection] = _reader.read_new(_session.combat_encounter_coordinator(), feedback_projection)
	log_panel.append_entries(entries)
	for line: BattleNarrationLine in _reader.recent_events():
		# A line come back to the player is the fight's own (its record keeps it), not the result's.
		if line.cue != BattleNarrationLine.CUE_ECHO:
			text += "\n" + line.text
	var hold: float = GameContent.catalog().pacing().feel.battle_end_hold_seconds
	if _holding():
		# Another fight ended before the last one's result was out: that one first.
		_end_hold()
	var spar: CombatSparSummary = coordinator.spar_summary(receipt.encounter_id)
	if hold <= 0.0 or not visible:
		shared.show_combat_result(text)
		if spar != null:
			shared.show_spar_summary(spar)
		return
	_held_spar = spar
	# The panel stays on the fight's last lines, the world held, then the result (the hold
	# is set before the lines: the cards settle and the stamp shows under it). An opening still
	# waiting to begin never will: the panel shows as it is.
	_drop_pending_opening()
	if opening.running():
		opening.skip()
	_final_cards = true
	_held_result = text
	_hold_left = hold
	_hold_age = 0.0
	_keep_for_echo()
	_hold_shield.visible = true
	# Summoned figures can be removed before the last blow is told. Keep only those
	# actually felled, never a helper who simply went home.
	var completed: CombatCompletedFeedback = coordinator.completed_feedback()
	var view: WorldVoxelView = _voxel_view()
	if completed != null and completed.encounter_id == receipt.encounter_id:
		_remember_departed_falls(completed.announcements_after(0))
		if view != null:
			for id: StringName in _departed_falls:
				view.linger_fallen(id)
	_queue_lines(_lines_of(entries))
	if _line_queue.is_empty():
		_settle_final_cards()
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	_session.hold_presentation(END_HOLD, true)


func _build() -> void:
	_shade = ColorRect.new()
	_shade.name = "FrozenWorldShade"
	_shade.color = UiPalette.SCRIM_LETHAL
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_content = VBoxContainer.new()
	_content.name = "SafeBattleContent"
	_content.add_theme_constant_override("separation", ROW_GAP)
	_content.minimum_size_changed.connect(_refit_content.call_deferred)
	add_child(_content)
	# 战斗演出 C: the names over heads, over the panel (a head near the cards' foot still shows its
	# name; it stays a moment and goes).
	# 战斗演出 E: the name plates under the fighters' feet (over the panel's rows: a plate is
	# clicked to pick a target).
	nameplates = BattleNameplates.new()
	nameplates.name = "Nameplates"
	nameplates.target_requested.connect(_pick)
	add_child(nameplates)
	move_titles = BattleMoveTitles.new()
	move_titles.name = "MoveTitles"
	move_titles.stage_band = _stage_band
	add_child(move_titles)
	echo = BattleEcho.new()
	echo.name = "Echo"
	echo.stage_band = _stage_band
	add_child(echo)
	cut_in = BattleCutIn.new()
	cut_in.name = "CutIn"
	cut_in.z_index = 1
	add_child(cut_in)
	versus = BattleVersusCard.new()
	versus.name = "VersusCard"
	versus.z_index = 2
	versus.struck.connect(func() -> void: sounds.play(BattleSounds.SEAL))
	versus.parting.connect(func() -> void: opening.release())
	add_child(versus)
	special_banner = BattleSpecialBanner.new()
	special_banner.name = "SpecialBanner"
	add_child(special_banner)
	impact_burst = BattleImpactBurst.new()
	add_child(impact_burst)
	# One band, even with a crowd: mode and numbers, warnings and narration, log and controls.
	_header = HBoxContainer.new()
	_header.name = "BattleHeader"
	_header.add_theme_constant_override("separation", 18)
	_header.draw.connect(_draw_header)
	_header.resized.connect(_header.queue_redraw)
	_content.add_child(_header)
	var head := VBoxContainer.new()
	head.name = "ModeHead"
	head.add_theme_constant_override("separation", 0)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(head)
	_head = head
	var score := HBoxContainer.new()
	score.add_theme_constant_override("separation", 2)
	head.add_child(score)
	var sides: Dictionary = BattleArena.data().get("sides", {})
	for key: String in ["name_mine", "name_theirs"]:
		var count := Label.new()
		count.custom_minimum_size.x = 32.0
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.add_theme_font_size_override("font_size", GameTheme.text_size(24))
		count.add_theme_color_override("font_color", Color(String(sides[key])))
		score.add_child(count)
		_counts.append(count)
	_title = Label.new()
	_title.name = "ModeTitle"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.add_theme_font_override("font", GameTheme.brush_font())
	_title.add_theme_font_size_override("font_size", GameTheme.brush_size(TITLE_SIZE))
	_title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.9))
	_title.mouse_filter = Control.MOUSE_FILTER_PASS
	score.add_child(_title)
	score.move_child(_title, 1)
	_voxel_title = BattleModeTitle.new()
	_title.add_child(_voxel_title)
	_motto = Label.new()
	_motto.name = "ModeMotto"
	_motto.mouse_filter = Control.MOUSE_FILTER_PASS
	_motto.clip_text = true
	_motto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_motto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_motto.add_theme_color_override("font_color", UiPalette.MUTED)
	_motto.add_theme_font_size_override("font_size", GameTheme.text_size(14))
	head.add_child(_motto)
	_strip_row = VBoxContainer.new()
	_strip_row.name = "StripRow"
	_strip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip_row.add_theme_constant_override("separation", 3)
	_strip_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.add_child(_strip_row)
	_header.move_child(_strip_row, 0)
	# A reinforcement must not push the fighters down. The full list stays in the hover and log.
	_warning = Label.new()
	_warning.name = "KillWarning"
	_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning.clip_text = true
	_warning.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_warning.mouse_filter = Control.MOUSE_FILTER_PASS
	_warning.add_theme_color_override("font_color", Color("ffa084"))
	_warning.add_theme_font_size_override("font_size", GameTheme.text_size(16))
	_warning.visible = false
	_strip_row.add_child(_warning)
	# The recent strip under the head (owner: the bottom lines took room): one line, the
	# newest; a click opens it to three, over the cards, and it closes by itself. The 战斗记录
	# chip at its end. The strip itself floats (built after the content, placed over its slot).
	_strip_slot = Control.new()
	_strip_slot.name = "StripSlot"
	_strip_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip_slot.custom_minimum_size.y = STRIP_ROW_HEIGHT
	_strip_row.add_child(_strip_slot)
	var tools := VBoxContainer.new()
	tools.name = "BattleTools"
	tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	_header.add_child(tools)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 5)
	controls.alignment = BoxContainer.ALIGNMENT_END
	tools.add_child(controls)
	_mode_button = _tool_button("FlowMode", controls, _toggle_flow)
	_speed_button = _tool_button("FlowSpeed", controls, _cycle_speed)
	log_button = Button.new()
	log_button.name = "CombatLogButton"
	log_button.text = "战斗记录"
	log_button.theme_type_variation = &"ChipButton"
	log_button.custom_minimum_size = Vector2(0, STRIP_ROW_HEIGHT)
	log_button.add_theme_font_size_override("font_size", GameTheme.text_size(14))
	# Y opens it; the D-pad never walks out of the panel onto it (DECISIONS「手柄焦点区」).
	log_button.focus_mode = Control.FOCUS_CLICK
	log_button.pressed.connect(_open_log)
	log_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	BrushLook.dress(log_button, BrushLook.Role.SIDE, false, BattleMovePlaque.PLAIN_PAD)
	controls.add_child(log_button)
	InputGlyphs.decorate(log_button, &"battle_log")
	# Cards hang at the sides. The stage between them is the nameplates' safe area.
	_card_area = VBoxContainer.new()
	_card_area.name = "CardArea"
	nameplates.titles = move_titles
	_card_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_area.resized.connect(_fit_cards)
	_content.add_child(_card_area)
	_participants = HBoxContainer.new()
	_participants.name = "CardRow"
	_participants.alignment = BoxContainer.ALIGNMENT_CENTER
	_participants.add_theme_constant_override("separation", CARD_GAP)
	_card_area.add_child(_participants)
	_flanks = HBoxContainer.new()
	_flanks.name = "Flanks"
	_flanks.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_flanks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_area.add_child(_flanks)
	for side: int in 2:
		# A plain Control: the panel in it is laid by _lay_panels() (its height never holds the
		# battle's rows open; the bust shrinks to the room there is).
		var slot := Control.new()
		slot.name = "Mine" if side == 0 else "Theirs"
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.resized.connect(_lay_panels)
		_flank_slots.append(slot)
		if side == 1:
			var middle := Control.new()
			middle.name = "Stage"
			middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_flanks.add_child(middle)
			nameplates.field = middle
		_flanks.add_child(slot)
	target_hints = InputHintRow.new()
	target_hints.alignment = FlowContainer.ALIGNMENT_END
	target_hints.draw.connect(_back_target_hints)
	target_hints.child_order_changed.connect(_target_hints_changed)
	target_hints.sort_children.connect(target_hints.queue_redraw)
	_tools = tools
	tools.add_child(target_hints)
	flow_bar = BattleFlowBar.new()
	flow_bar.name = "FlowBar"
	flow_bar.target_requested.connect(_pick)
	flow_bar.strategy_requested.connect(_prefer)
	flow_bar.holds_requested.connect(_prefer_holds)
	_content.add_child(flow_bar)
	flow_bar.hide()
	action_panel = BattleActionPanel.new()
	action_panel.name = "QuickActions"
	action_panel.catalog = action_catalog
	action_panel.confirm_text = _question_for
	action_panel.action_requested.connect(_submit_action)
	action_panel.cancel_requested.connect(_cancel_action)
	action_panel.enforce_requested.connect(_enforce)
	action_panel.move_requested.connect(_choose_move)
	action_panel.stance_requested.connect(_set_stance)
	action_panel.manual_toggled.connect(_set_manual)
	action_panel.flow_requested.connect(_flow_pressed)
	action_panel.yield_requested.connect(_yield_round)
	action_panel.hold_requested.connect(_hold_blade)
	action_panel.card_room = _move_card_room
	_content.add_child(action_panel)
	_receipt = Label.new()
	_receipt.name = "IntentReceipt"
	_receipt.visible = false # Its text goes to the title's hover, not an extra narrow-screen row.
	_receipt.add_theme_font_size_override("font_size", GameTheme.text_size(14))
	_content.add_child(_receipt)
	_strip = PanelContainer.new()
	_strip.name = "RecentStrip"
	var strip_style := StyleBoxFlat.new()
	# Open, the strip lies over the cards: nearly opaque so their rows do not read through.
	strip_style.bg_color = Color(UiPalette.EBONY_SIDE, 0.85)
	strip_style.content_margin_left = 10
	strip_style.content_margin_right = 10
	strip_style.content_margin_top = 1
	strip_style.content_margin_bottom = 1
	_strip.add_theme_stylebox_override("panel", strip_style)
	_strip.gui_input.connect(_strip_input)
	add_child(_strip)
	_recent = VBoxContainer.new()
	_recent.name = "RecentFeedback"
	_recent.add_theme_constant_override("separation", 0)
	_recent.mouse_filter = Control.MOUSE_FILTER_PASS
	_strip.add_child(_recent)
	_target_summary = Label.new()
	_target_summary.visible = false
	_target_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_summary.clip_text = true
	_target_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_target_summary.add_theme_color_override("font_color", UiPalette.LANTERN)
	_strip.add_child(_target_summary)
	for index: int in BattleFeedbackReader.RECENT_LINES:
		# One row per line, written as the battle log writes it (BattleNarrationLine
		# rich_text()): the damage small and grey right after the words (owner, modern
		# fixes II), a long line cut at the row's edge.
		var row := HBoxContainer.new()
		_recent.add_child(row)
		var line := RichTextLabel.new()
		line.name = "Text"
		line.bbcode_enabled = true
		# One line high, as wide as the row gives it (fit_content would make a long line
		# as wide as its words); _fitted() cuts a long line before its damage.
		line.fit_content = false
		line.custom_minimum_size.y = 22
		line.scroll_active = false
		line.autowrap_mode = TextServer.AUTOWRAP_OFF
		line.clip_contents = true
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_theme_font_size_override("normal_font_size", GameTheme.text_size(16))
		# Plain battle text a light grey, so HIW lines stand out.
		line.add_theme_color_override("default_color", SharedGameplayUI.PLAIN_LOG_COLOR)
		# 战斗拍数 B: a folded line opens the log (its hover already lists what it stands for).
		line.gui_input.connect(_recent_input.bind(index))
		row.add_child(line)
	end_stamp = Label.new()
	end_stamp.name = "EndStamp"
	end_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_stamp.visible = false
	end_stamp.rotation = deg_to_rad(-8.0)
	# 界面重做 4: 胜 / 败 in the title's brush hand (the face and size are put on with the words).
	end_stamp.add_theme_color_override("font_color", BattleCardStage.STAMP_RED)
	end_stamp.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.08, 0.9))
	end_stamp.add_theme_constant_override("outline_size", 8)
	add_child(end_stamp)
	scene_show = BattleSceneShow.new()
	scene_show.impact.connect(_show_impact)
	scene_show.contact.connect(impact_burst.contact)
	scene_show.name = "SceneShow"
	add_child(scene_show)
	opening = BattleStageOpening.new()
	opening.name = "StageOpening"
	opening.finished.connect(_opening_finished)
	opening.sliding.connect(_unfurl_panels)
	add_child(opening)
	sounds = BattleSounds.new()
	sounds.name = "Sounds"
	add_child(sounds)
	log_panel = BattleLogPanel.new()
	log_panel.name = "CombatLog"
	log_panel.closed.connect(_focus_battle)
	add_child(log_panel)
	# Over the panel while it holds a finished fight's last lines: nothing is pressed then.
	_hold_shield = Control.new()
	_hold_shield.name = "EndHoldShield"
	_hold_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hold_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_hold_shield.visible = false
	_hold_shield.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			skip_hold())
	add_child(_hold_shield)


## The bar casts a little ink over busy scenery. Keep the ground clear below its brass rule.
func _draw_header() -> void:
	var width: float = _header.size.x
	var foot: float = _header.size.y + 3.0
	var ink := Color("4a2f1df2")
	var fade := Color(ink, 0.0)
	_header.draw_rect(Rect2(-64, -64, width + 128, foot + 64), ink)
	_header.draw_polygon(PackedVector2Array([
		Vector2(-64, foot), Vector2(width + 64, foot), Vector2(width + 64, foot + 30), Vector2(-64, foot + 30)
	]), PackedColorArray([ink, ink, fade, fade]))
	for side: int in 2:
		var x: float = width if side else 0.0
		var step: float = -1.0 if side else 1.0
		var accent: Color = _counts[side].get_theme_color("font_color")
		var run: float = _head.custom_minimum_size.x
		_header.draw_line(Vector2(x, foot), Vector2(x + step * run, foot), accent, 2.0)
		var tip := Vector2(x + step * (run + 8), foot)
		_header.draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, 0), tip + Vector2(0, -3), tip + Vector2(5, 0), tip + Vector2(0, 3)]), UiPalette.GOLD)
		_header.draw_line(tip + Vector2(step * 8, 0), Vector2(width / 2, foot), Color(UiPalette.GOLD, 0.55))


func _apply_metrics(metrics: SafeAreaMetrics) -> void:
	if metrics == null:
		return
	var short: bool = not metrics.touch_sized() and metrics.content_rect().size.y < ApplicationShellLayout.SHORT_HEIGHT
	_content.add_theme_constant_override("separation", SHORT_ROW_GAP if short else ROW_GAP)
	# 战斗拍数 B: the panel closes up on any screen under SHORT_HEIGHT (a desktop 16:9 at 150%
	# is 480 high and counts as compact for the touch rule), not only a non-touch one.
	var compact: bool = metrics.content_rect().size.y < ApplicationShellLayout.SHORT_HEIGHT
	action_panel.set_compact(compact)
	action_panel.host_flow(flow_bar)
	# 战斗演出 A: a short screen takes a smaller title and lower cards; the motto stays.
	_compact = compact
	_pin_warning()
	_place_target_hints()
	_fit_title()
	# The short screen drops the line under the title (the word and its colour say the mode).
	_motto.visible = not _motto.text.is_empty() and not compact
	_head.custom_minimum_size.x = 168.0 if compact else 204.0
	_mode_button.custom_minimum_size.x = 84 if compact else 112
	_speed_button.custom_minimum_size.x = 56 if compact else 76
	_room_width = metrics.content_rect().size.x
	_content.position = _content_rect(metrics).position
	_content.size = _content_rect(metrics).size
	log_panel.apply_metrics(metrics)
	_fit_cards()


## The head and the panel stand this far from a short screen's top and bottom edge.
const SHORT_EDGE: float = 8.0


## Where the battle's rows stand. A short screen gives the scene the room (DECISIONS「小屏战斗
## 场景过半」): the head and the panel stand SHORT_EDGE from its edges, not the shell's padding
## (the sides keep theirs, and a touch screen its whole safe area).
func _content_rect(metrics: SafeAreaMetrics) -> Rect2:
	var rect: Rect2 = metrics.content_rect()
	if metrics.touch_sized() or rect.size.y >= ApplicationShellLayout.SHORT_HEIGHT:
		return rect
	var give: float = clampf(rect.position.y - metrics.safe_rect().position.y - SHORT_EDGE, 0.0, SafeAreaMetrics.PADDING)
	return rect.grow_individual(0.0, give, 0.0, give)


## The 换目标 hint: under the head's tools; closed up at the foot of the other side's slot,
## under its panel (DECISIONS「小屏战斗场景过半」: a second line under the tools held the head
## open). There it reaches left past the slot (a long word in one line) and has a dark back.
func _place_target_hints() -> void:
	if _tools == null or _flank_slots.size() < 2:
		return
	var home: Control = _flank_slots[1] if _compact else _tools
	if target_hints.get_parent() == home:
		return
	target_hints.get_parent().remove_child(target_hints)
	home.add_child(target_hints)
	if _compact:
		target_hints.anchor_left = 0.0
		target_hints.anchor_right = 1.0
		target_hints.anchor_top = 1.0
		target_hints.anchor_bottom = 1.0
		target_hints.offset_left = -TARGET_HINT_REACH
		target_hints.offset_right = -TARGET_HINT_INSET
		target_hints.offset_top = 0.0
		target_hints.offset_bottom = 0.0
		target_hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	target_hints.queue_redraw()
	_relay_panels()


func _target_hints_changed() -> void:
	target_hints.queue_redraw()
	if _flank_slots.size() == 2 and target_hints.get_parent() == _flank_slots[1]:
		_relay_panels()


## Over the scene the hint has a dark back (under the tools the head's board is behind it).
func _back_target_hints() -> void:
	if _flank_slots.size() < 2 or target_hints.get_parent() != _flank_slots[1]:
		return
	var back := Rect2()
	for child: Node in target_hints.get_children():
		var item := child as Control
		if item != null and item.visible and not item.is_queued_for_deletion():
			back = item.get_rect() if back.size == Vector2.ZERO else back.merge(item.get_rect())
	if back.size != Vector2.ZERO:
		target_hints.draw_rect(back.grow_individual(6.0, 1.0, 6.0, 1.0), Color(0.05, 0.03, 0.02, 0.72))


const TARGET_HINT_GAP: float = 4.0
const TARGET_HINT_REACH: float = 120.0
const TARGET_HINT_INSET: float = 6.0


## The title's size. Closed up its line is no higher than the brush's (a face with a taller
## line, the Cyrillic one, held the head 15 higher for a word drawn no bigger: the blocks are
## fitted to the word's width). Measured on the label itself: the word it shows may be drawn
## in a face it falls back to.
func _fit_title() -> void:
	var px: int = GameTheme.brush_size(SHORT_TITLE_SIZE if _compact else TITLE_SIZE)
	_title.add_theme_font_size_override("font_size", px)
	if not _compact:
		return
	while px > GameTheme.BODY_SIZE and _title.get_minimum_size().y > SHORT_TITLE_LINE:
		px -= 1
		_title.add_theme_font_size_override("font_size", px)


## The kill warning's own line over the strip. Closed up it has none (the head is one line):
## the strip tells it when it is said, the log opens with it, the title's hover keeps it.
func _pin_warning() -> void:
	_warning.visible = not _warning.text.is_empty() and not _compact


func _refit_content() -> void:
	# Initial text/container minimums can temporarily grow the Control. Restore the
	# same SafeArea bounds after native layout converges, without a second sampler.
	if not is_inside_tree() or not is_instance_valid(_safe):
		return
	var metrics: SafeAreaMetrics = _safe.current_metrics()
	if metrics != null:
		_content.position = _content_rect(metrics).position
		_content.size = _content_rect(metrics).size


## The gap in the hidden row of cards (its cards are never shown there since 战斗演出 E).
const CARD_GAP: int = 16
## The head: the mode's word (brush), the rule under it.
const TITLE_SIZE: int = 42
const SHORT_TITLE_SIZE: int = 32
## The short title's line at most (the brush's own at SHORT_TITLE_SIZE).
const SHORT_TITLE_LINE: float = 34.0
## 胜 / 败 (界面重做 4).
const STAMP_SIZE: int = 120
## The recent strip: its row's height, how long it stays open untouched.
const STRIP_ROW_HEIGHT: float = 28.0
const STRIP_OPEN_SECONDS: float = 5.0


func _fit_cards() -> void:
	if _cards.is_empty() or _flanks == null:
		return
	# 战斗演出 E: no row of cards — the player's card a side panel on the left, the other side's
	# one in focus (one waiting on 了结 / 放过 first, else the current target) on the right; every
	# other card unshown (their name plates on the stage stand for them; 换目标 still reaches them).
	_participants.visible = false
	var panels: Dictionary = BattleArena.data().get("panels", {})
	var style: String = PANEL_STYLE
	var width: float = float(panels.get("compact_width" if _compact else "width", 164.0 if _compact else 196.0))
	var mine: BattleParticipantCard = null
	for card: BattleParticipantCard in _side_cards(0):
		if mine == null or card.participant_id() == _projection.player_id:
			mine = card
			if card.participant_id() == _projection.player_id:
				break
	var theirs: BattleParticipantCard = _focus_card(_side_cards(1))
	var placement: Array = []
	for card: BattleParticipantCard in _cards:
		if card == mine:
			placement.append([card, _flank_slots[0]])
		elif card == theirs:
			placement.append([card, _flank_slots[1]])
		else:
			placement.append([card, null])
	_place_cards(placement)
	var sides: Dictionary = BattleArena.data().get("sides", {})
	for side: int in 2:
		var card: BattleParticipantCard = mine if side == 0 else theirs
		if card == null:
			continue
		# A panel showing someone new mid-fight (a new target) lets its banner down; at the fight's start
		# the opening's slide does (_unfurl_panels()). One who joined does not (the cards are made
		# again then, the people on the panels the same).
		var fresh: bool = card.participant_id() != _panel_shown[side]
		_panel_shown[side] = card.participant_id()
		var key: String = "mine" if side == 0 else "theirs"
		var picture: Texture2D = _portrait_of(card.participant_id(), side == 1)
		card.custom_minimum_size = Vector2(width, 0)
		card.set_panel(style, side, picture, _portrait_size(width) if picture != null else Vector2.ZERO, Color(String(sides.get(key, "b0793c"))), Color(String(sides.get("name_" + key, "f2deb2"))))
		if fresh and not _opening_pending and not opening.running():
			card.unfurl(BattlePace.real_seconds(PANEL_UNFURL_SECONDS))
	for slot: Control in _flank_slots:
		slot.custom_minimum_size.x = width
	_lay_panels()


## 战斗演出 E: each side panel in its slot — at the slot's outer edge under room for the banner's
## pole, its bust the largest whole multiple of its pixels that leaves the rows and the cords room
## (none when not even one fits), as tall as its rows.
func _lay_panels() -> void:
	var screen_scale: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	# The two busts one size: the smaller of what each panel has room for.
	var panels: Array = []
	var fit := Vector2.INF
	for side: int in _flank_slots.size():
		var slot: Control = _flank_slots[side]
		for child: Node in slot.get_children():
			var card := child as BattleParticipantCard
			if card == null or not card.visible or card.panel_style().is_empty():
				continue
			# The rows' height is the same with the bust and without it: were the room to change
			# with the bust, one that just fits would be put up and taken down without end.
			var room := Vector2(slot.custom_minimum_size.x + 12.0, slot.size.y - FLANK_TOP - _flank_foot(slot) - card.rows_height() - BattleParticipantCard.PORTRAIT_GAP)
			var each: Vector2 = _portrait_fit(room, screen_scale)
			if card.portrait_texture() != null and each.x < fit.x:
				fit = each
			panels.append([side, slot, card])
	for entry: Array in panels:
		var card: BattleParticipantCard = entry[2]
		card.fit_portrait(fit if fit.is_finite() else Vector2.ZERO)
		var panel_size: Vector2 = card.get_combined_minimum_size()
		var slot: Control = entry[1]
		# Its foot never below the slot's (the hints and the panel below draw over it and take clicks).
		var top: float = maxf(0.0, minf(FLANK_TOP, slot.size.y - panel_size.y - _flank_foot(slot)))
		card.place_panel(Vector2(0.0 if entry[0] == 0 else slot.size.x - panel_size.x, top), panel_size)


## The card in the side panel (0 left, 1 right), or null.
func _panel_card(side: int) -> BattleParticipantCard:
	if side >= _flank_slots.size():
		return null
	for child: Node in _flank_slots[side].get_children():
		var card := child as BattleParticipantCard
		if card != null and card.visible and not card.panel_style().is_empty():
			return card
	return null


## 战斗演出 E: the opening's panel slides in — both banners let down from their poles over the
## first part of it (quick: owner, the opening is short).
func _unfurl_panels(seconds: float) -> void:
	# As the card area begins to show (its share of the slide's delay, _slide_parts()).
	var delay: float = seconds * CARD_AREA_SLIDE_DELAY
	for side: int in 2:
		var card: BattleParticipantCard = _panel_card(side)
		if card != null:
			card.unfurl(minf(seconds, BattlePace.real_seconds(PANEL_UNFURL_SECONDS)), delay)


## Room under a side panel for its banner's swallowtail (its cords may hang past it).
func _flank_foot(slot: Control) -> float:
	var brick: float = slot.custom_minimum_size.x / float(BattleVoxelBanner.COLUMNS)
	var foot: float = maxf(FLANK_FOOT, float(BattleVoxelBanner.TAIL_ROWS + 1) * brick)
	# Closed up the 换目标 hint stands under the other side's panel.
	if target_hints.get_parent() == slot and target_hints.get_child_count() > 0:
		foot += target_hints.get_combined_minimum_size().y + TARGET_HINT_GAP
	return foot


## A side panel's rows changed size (了结 / 放过 came, a row grew): laid again, once a frame.
func _relay_panels() -> void:
	if _relay_queued:
		return
	_relay_queued = true
	# By name, not a lambda: the hint row losing its hints while the battle is freed queues this
	# too, and a queued lambda reads the freed `self` (a crash); a freed object's method is skipped.
	_relay_queued_panels.call_deferred()


func _relay_queued_panels() -> void:
	_relay_queued = false
	_lay_panels()


## The bust's size in `room` (canvas units): the largest whole multiple of its pixels, zero when
## not even one fits.
static func _portrait_fit(room: Vector2, screen_scale: float) -> Vector2:
	var times: int = floori(minf(room.x, room.y) * screen_scale / float(PersonPortraits.BUST_SIZE.x) + 0.001)
	return Vector2.ZERO if times < 1 else Vector2(PersonPortraits.BUST_SIZE) * times / maxf(screen_scale, 0.001)


## 战斗演出 E: the other side's card in the right panel — one waiting on 了结 / 放过 (unless the
## player picked another target since they fell), else the current target, else the first.
func _focus_card(members: Array[BattleParticipantCard]) -> BattleParticipantCard:
	for card: BattleParticipantCard in members:
		var value: BattleParticipantProjection = _projection.participant(card.participant_id())
		if value != null and value.knockout != null and not _passed_held.has(card.participant_id()):
			return card
	for card: BattleParticipantCard in members:
		if card.participant_id() == _projection.focused_target_id:
			return card
	return members[0] if not members.is_empty() else null


## The bust a side panel shows for `id`: the player's by their gender, an NPC's by its
## definition (an enemy's angry face when it has one); null when there is none.
func _portrait_of(id: StringName, hostile: bool) -> Texture2D:
	if _session == null or not _session.is_initialized():
		return null
	if id == _projection.player_id:
		var player: WorldPlayerRuntimeState = _session.player_runtime() as WorldPlayerRuntimeState
		return PersonPortraits.bust(PersonPortraits.player_id(String(player.state.gender))) if player != null else null
	var map: WorldMapController = _active_map()
	var npc: NpcRuntimeState = map.find_resident_npc(id) if map != null else null
	if npc == null:
		return null
	return PersonPortraits.bust(PersonPortraits.npc_id(npc, _session), "angry" if hostile else PersonPortraits.expression(npc))


## The bust's size in a panel `width` wide: a whole multiple of its pixels.
func _portrait_size(width: float) -> Vector2:
	var screen_scale: float = get_viewport().get_final_transform().get_scale().x if is_inside_tree() else 1.0
	# The panel may grow a little for the next whole multiple (the bust reads from across the screen).
	var room: float = width + 12.0
	return PersonPortraits.fitted(PersonPortraits.BUST_SIZE, Vector2(room, room) * screen_scale, screen_scale)


## The cards of the player's side (0: the player and those beside them) or the enemies' (1),
## in the cards' order.
func _side_cards(side: int) -> Array[BattleParticipantCard]:
	var members: Array[BattleParticipantCard] = []
	for index: int in mini(_cards.size(), _shown_participants.size()):
		var value: BattleParticipantProjection = _projection.participant(_shown_participants[index])
		var hostile: bool = value != null and value.hostile_to_player
		if (side == 1) == hostile:
			members.append(_cards[index])
	return members


## Each card into its slot (null: no card shown) in `placement`'s order; a card that moves
## keeps the focus it had.
func _place_cards(placement: Array) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var counts: Dictionary = {}
	for entry: Array in placement:
		var card: BattleParticipantCard = entry[0]
		var row: Control = entry[1]
		if row == null:
			card.visible = false
			continue
		card.visible = true
		var at: int = counts.get(row, 0)
		counts[row] = at + 1
		if card.get_parent() != row:
			var had_focus: bool = focused != null and card.is_ancestor_of(focused)
			if card.get_parent() != null:
				card.get_parent().remove_child(card)
			row.add_child(card)
			if had_focus:
				FocusNav.give(card.target_button)
		if card.get_index() != at:
			row.move_child(card, at)
		card.size_flags_horizontal = Control.SIZE_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN


## The player's card first, then those on the player's side (the soldier they called),
## then the others, each group in the fight's order.
func _present_participants() -> void:
	var values: Array[BattleParticipantProjection] = []
	for group: int in 3:
		for value: BattleParticipantProjection in _projection.participants():
			var rank: int = 0 if value.participant_id == _projection.player_id else 2 if value.hostile_to_player else 1
			if rank == group:
				values.append(value)
	var ids: Array[StringName] = []
	for value: BattleParticipantProjection in values:
		ids.append(value.participant_id)
	if ids != _shown_participants:
		_shown_participants = ids
		# One who joined gets a place round the fight's middle.
		var sides: Array = _fighters(_active_map())
		opening.seat(sides[0], sides[1])
		for card: BattleParticipantCard in _cards:
			if card.get_parent() != null:
				card.get_parent().remove_child(card)
			card.queue_free()
		_cards.clear()
		for id: StringName in ids:
			var card := BattleParticipantCard.new()
			card.name = "Participant%d" % _cards.size()
			card.target_requested.connect(_pick)
			card.minimum_size_changed.connect(_relay_panels)
			card.finish_requested.connect(_finish_downed)
			card.spare_requested.connect(_spare_downed)
			_participants.add_child(card)
			_cards.append(card)
	# A blow's 气 shows once its line is told (DECISIONS「手感」).
	var told: bool = _line_queue.is_empty()
	var queued: CombatQueuedAction = _projection.queued_action()
	var planned: StringName = &"" if queued == null else queued.resolved_target_id
	var standing: Array[int] = [0, 0]
	for index: int in values.size():
		var card: BattleParticipantCard = _cards[index]
		var value: BattleParticipantProjection = values[index]
		card.present(value, _projection.player_id, _projection.focused_target_id, planned, not told)
		if card.fallen_text().is_empty():
			standing[1 if value.hostile_to_player else 0] += 1
	for side: int in 2:
		_counts[side].visible = values.size() > 2
		_counts[side].text = str(standing[side])
	_forget_passed(values)
	# Where each card stands (the current target or one held for the choice takes the right panel).
	var key: String = "%s|%s|%s|%s" % [ids, _projection.focused_target_id, _held_ids(values), _passed_held.keys()]
	if key != _card_layout_key:
		_card_layout_key = key
		_fit_cards()
	# 战斗演出 E: the name plates on the stage (each with its card's 气 and hover).
	nameplates.present(values, _cards, _projection.focused_target_id, planned, _voxel_view(), opening)
	# 战斗拍数 C: where the figures stand (close or apart), and home again between rounds.
	var stances: Array = []
	for value: BattleParticipantProjection in values:
		stances.append([value.participant_id, value.current_target_id, value.close, String(value.weapon_skill), String(value.school)])
	scene_show.settle(stances)
	scene_show.lines_told(told)
	# 战斗特效: the ground that answers the blows, and the dark chips of the fight's look as it
	# stands now (a 切磋 turned 死斗 has them from then on).
	scene_show.stage = opening.arena
	scene_show.blood_chips = BattleSceneShow.blood_for(_projection.mode)
	if _projection.round_running:
		_round_was_running = true
	elif _round_was_running and told:
		# Home again once the round's last lines are told, not before.
		_round_was_running = false
		scene_show.round_over()


## The ids of those held for 了结 / 放过 now.
static func _held_ids(values: Array[BattleParticipantProjection]) -> Array[StringName]:
	var held: Array[StringName] = []
	for value: BattleParticipantProjection in values:
		if value.knockout != null:
			held.append(value.participant_id)
	return held


## 战斗演出 A: the strip over its slot under the head, as wide as the slot and as tall as its
## lines; open, it reaches down over the cards. Followed each frame while the panel shows and
## set only when it moved (a signal from the slot's rect fed a layout loop while sessions were
## built off screen).
func _place_strip() -> void:
	if _strip == null or _strip_slot == null or not _strip_slot.is_inside_tree():
		return
	var slot: Rect2 = _strip_slot.get_global_rect()
	var wanted := Rect2(slot.position - get_global_rect().position, Vector2(slot.size.x, _strip.get_combined_minimum_size().y))
	if not _strip.get_rect().is_equal_approx(wanted):
		_strip.position = wanted.position
		_strip.size = wanted.size
	_refit_recent()


## A line is cut to the width its row had when it was told: at the opening that is before the
## first layout, and a new window size changes it. Cut again when a shown row's width moved
## (the words never move the width back).
func _refit_recent() -> void:
	if not _recent.is_visible_in_tree():
		return
	for index: int in _recent_widths.size():
		var row: Control = _recent.get_child(index)
		if row.visible and not is_equal_approx((row.get_node("Text") as Control).size.x, _recent_widths[index]):
			_present_recent(_recent_lines)
			return


## Whether the strip shows its three lines (else the newest alone).
func strip_open() -> bool:
	return _strip_open


func _set_strip_open(open: bool) -> void:
	_strip_open = open
	_strip_left = STRIP_OPEN_SECONDS if open else 0.0
	_present_recent(_told)


## A click on the strip: a folded line opens the log (战斗拍数 B); otherwise the strip opens
## to three lines, or closes.
func _strip_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	_set_strip_open(not _strip_open)
	accept_event()


func _present_recent(lines: Array[BattleNarrationLine]) -> void:
	_recent_lines = lines.duplicate()
	if _pictured:
		_tell_hud(lines)
	_recent_widths.resize(_recent.get_child_count())
	# Closed, the strip shows the newest line alone (the rows keep their lines).
	var newest: int = mini(lines.size(), _recent.get_child_count()) - 1
	# When the latest line is already pinned above, use this space to identify the target.
	# Expanding the strip still shows the unabridged history in order.
	_target_summary.visible = not _strip_open and newest >= 0 and _warning.visible and _warning.tooltip_text.split("\n").has(lines[newest].text)
	_recent.visible = not _target_summary.visible
	for index: int in _recent.get_child_count():
		var row: Control = _recent.get_child(index)
		row.visible = _strip_open or index == maxi(newest, 0)
		var line: BattleNarrationLine = lines[index] if index < lines.size() else null
		var text: RichTextLabel = row.get_node("Text")
		_recent_widths[index] = text.size.x
		if line == null:
			text.text = ""
			text.tooltip_text = ""
			continue
		# DECISIONS「战斗界面」: a blow's short form in the strip, ES2's line on hover; a folded
		# line's hover lists the lines it stands for.
		var shown: BattleNarrationLine = BattleNarrationLine.new(line.summary, -1, line.color) if line.has_summary else line
		text.text = _fitted(shown, text, text.size.x).rich_text()
		if line.is_folded:
			var texts := PackedStringArray()
			for inner: BattleNarrationLine in line.folded:
				texts.append(inner.text + ((" " + tr("（-%d）") % inner.damage) if inner.has_damage else ""))
			text.tooltip_text = "\n".join(texts)
		else:
			text.tooltip_text = line.text + ((" " + tr("（-%d）") % line.damage) if line.has_damage else "")


## The picture interface's one line of the report: the newest, short as the strip has it.
func _tell_hud(lines: Array[BattleNarrationLine]) -> void:
	if lines.is_empty():
		hud.tell("")
		return
	var line: BattleNarrationLine = lines.back()
	var shown: BattleNarrationLine = BattleNarrationLine.new(line.summary, -1, line.color) if line.has_summary else line
	hud.tell(_fitted(shown, hud.report, hud.report.size.x).rich_text())


## The line cut short with an ellipsis so that it and its damage fit `width` (the row's
## label; 0 before the first layout: the line as it is).
func _fitted(line: BattleNarrationLine, label: RichTextLabel, width: float) -> BattleNarrationLine:
	var font: Font = label.get_theme_font("normal_font")
	if font == null or width <= 0.0:
		return line
	var size: int = label.get_theme_font_size("normal_font_size")
	# TRANSLATORS: the damage behind a battle line, as BattleNarrationLine.rich_text() shows it.
	var damage: String = (" " + tr("（-%d）") % line.damage) if line.has_damage else ""
	var budget: float = width - font.get_string_size(damage, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x - 4.0
	if font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= budget:
		return line
	var words: String = line.text
	while words.length() > 1 and font.get_string_size(words + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > budget:
		words = words.left(words.length() - 1)
	return BattleNarrationLine.new(words + "…", line.damage, line.color)


## A click on a folded strip line opens the log, where every beat's line stands.
func _recent_input(event: InputEvent, index: int) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if index < _told.size() and _told[index].is_folded:
		_open_log()
	else:
		_set_strip_open(not _strip_open)


## 战斗演出 A (DECISIONS「战斗演出 A」): the head and the shade in `mode`'s look (a 切磋 that
## turns into a 死斗 changes with it).
func _show_mode(mode: int) -> void:
	if mode == _shown_mode and _projection.completion_outcome < 0:
		return
	# A 切磋 that turns 死斗 mid-fight: the stage restained and the shade deepening with it.
	var turned: bool = _shown_mode >= 0 and BattleModeLook.friendly(_shown_mode) and not BattleModeLook.friendly(mode)
	_shown_mode = mode
	var look: BattleModeLook = BattleModeLook.of(mode)
	_title.text = tr(look.title)
	_title.add_theme_font_override("font", GameTheme.brush_font())
	_fit_title()
	# The word in blocks when the pixel face draws it; the Label's own letters then hidden.
	var built: bool = _projection.completion_outcome < 0 and _voxel_title.present(_title.text, mode)
	_title.add_theme_color_override("font_color", Color(look.title_color, 0.0) if built else look.title_color)
	_title.add_theme_constant_override("outline_size", 6 if look.outlined and not built else 0)
	_motto.text = tr(look.motto)
	_motto.tooltip_text = _motto.text
	_motto.visible = not look.motto.is_empty() and not _compact
	if _shade_tween != null and _shade_tween.is_valid():
		_shade_tween.kill()
	if turned:
		opening.restyle(mode)
		_shade_tween = create_tween()
		_shade_tween.tween_property(_shade, "color", look.scrim, BattlePace.real_seconds(GameContent.catalog().pacing().feel.arena_restyle_seconds) * 0.7)
	else:
		_shade.color = look.scrim


## 战斗演出 B: the panel's parts as the opening slides them in — [part, from offset, delay share]:
## the title from above, then the strip and the cards (down), the hints and the panel (up).
func _slide_parts() -> Array:
	if _pictured:
		return hud.slide_parts()
	return [
		[_header, Vector2(0, -30), 0.0], [_head, Vector2.ZERO, 0.0], [_strip, Vector2.ZERO, 0.12],
		[_card_area, Vector2(0, -24), CARD_AREA_SLIDE_DELAY], [flow_bar, Vector2(0, 36), 0.3], [action_panel, Vector2(0, 40), 0.3],
	]


## The opening (战斗演出 B), once the panel is laid out: the fighters where their bodies stand,
## the band between the cards and the panel, the parts to slide; under 自动 the short one.
func _start_opening() -> void:
	var map := _active_map()
	var sides: Array = _fighters(map)
	# (Opened under the interface that is on now: nothing to follow.)
	_face_turned_in_opening = false
	opening.open(_voxel_view(), map, sides[0], _projection.player_id, sides[1], _projection.mode, _stage_band(), _slide_parts(), _projection.turns_offered and not _projection.manual)
	_present_versus()


## 战斗观感 C: the opening card over the opening — the player against the other side (the one
## faced first, then the rest), each with its bust, the forecast under the other's name, the
## fight's word stamped between them; the panel slides in as the card's bands draw back. Whole
## in a full opening, shorter in a short one, none when the opening puts everything in place at
## once (battle_stage.json `versus`; seconds 0: none).
func _present_versus() -> void:
	versus.clear()
	var data: Dictionary = BattleArena.data().get("versus", {})
	if not opening.running() or opening.instant or opening.kind == BattleStageOpening.Kind.OFF:
		return
	var player: BattleParticipantProjection = _projection.participant(_projection.player_id)
	if player == null:
		return
	var seconds: float = BattlePace.real_seconds(float(data.get("seconds", 0.0))) * (float(data.get("short", 0.5)) if opening.kind == BattleStageOpening.Kind.SHORT else 1.0)
	var colours: Dictionary = BattleArena.data().get("sides", {})
	var mine: Dictionary = {"name": player.display_name, "line": "", "bust": _portrait_of(player.participant_id, false), "colour": Color(String(colours.get("mine", "b0793c")))}
	var theirs: Array[Dictionary] = []
	for value: BattleParticipantProjection in _projection.participants():
		if not value.hostile_to_player:
			continue
		var entry: Dictionary = {"name": value.display_name, "line": value.strength_line if value.strength >= 0 else "", "bust": _portrait_of(value.participant_id, true), "colour": Color(String(colours.get("theirs", "c8402a")))}
		if value.participant_id == _projection.focused_target_id:
			theirs.push_front(entry)
		else:
			theirs.append(entry)
	var look: BattleModeLook = BattleModeLook.of(_projection.mode)
	var seal: Color = look.accent if BattleModeLook.friendly(_projection.mode) else BattleMovePlaque.VERMILION
	var title_at: Vector2 = versus.get_global_transform().affine_inverse() * (hud.emblem_center() if _pictured else _title.get_global_rect().get_center())
	if versus.present(mine, theirs, tr(look.title), seal, seconds, title_at, data):
		opening.hold()


func _active_map() -> WorldMapController:
	return _session.active_map() as WorldMapController if _session != null and _session.is_initialized() else null


## 战斗观感 A: [each fighter's 2D point by id, those on the other side (the player's target first)].
func _fighters(map: WorldMapController) -> Array:
	var fighters: Dictionary[StringName, Vector2] = {}
	var foes: Array[StringName] = []
	if map != null:
		for value: BattleParticipantProjection in _projection.participants():
			var body: Node2D = map.player_body if value.participant_id == _projection.player_id else map.runtime_body_for_character(value.participant_id)
			if body == null:
				continue
			fighters[value.participant_id] = body.global_position
			if value.hostile_to_player and value.participant_id != _projection.player_id:
				if value.participant_id == _projection.focused_target_id:
					foes.push_front(value.participant_id)
				else:
					foes.append(value.participant_id)
	return [fighters, foes]


## The share of the screen where the fighters should stand: (left, top) to (right, bottom) —
## 战斗演出 E: between the two side panels, from under the recent strip to the panel's top.
func _stage_band() -> Rect2:
	if _pictured:
		return BattleHud.band(false)
	var screen: Vector2 = get_viewport_rect().size
	if screen.y <= 0.0 or screen.x <= 0.0:
		return DEFAULT_BAND
	var top: float = _card_area.get_global_rect().position.y
	var bottom: float = _deck_top()
	var left: float = 0.0
	var right: float = screen.x
	if _flank_slots.size() == 2:
		left = _flank_slots[0].get_global_rect().end.x
		right = _flank_slots[1].get_global_rect().position.x
		for slot: Control in _flank_slots:
			for child: Node in slot.get_children():
				var card := child as BattleParticipantCard
				if card != null and card.visible:
					if slot == _flank_slots[0]:
						left = maxf(left, card.get_global_rect().end.x)
					else:
						right = minf(right, card.get_global_rect().position.x)
	# Not laid out yet (关 starts at once): where the band stands on a 16:9 screen.
	if bottom - top < screen.y * 0.1 or right - left < screen.x * 0.3:
		return DEFAULT_BAND
	return Rect2(left / screen.x, top / screen.y, (right - left) / screen.x, (bottom - top) / screen.y)


## 战斗观感 B: whether the panel should have given way now — the blows of a round the player
## chose are being told (or the fight's last lines are held); never under 自动 (its switch stays
## in reach), never while the opening runs.
func _wants_way() -> bool:
	if not visible or _opening_pending or opening.running():
		return false
	if _holding():
		return true
	if not _projection.active or not _projection.turns_offered or not _projection.manual or _asking() or _flow.running:
		return false
	# (The fight may ask for the next move while the last blow is still in its swing.)
	return not _projection.waiting or not _line_queue.is_empty() or scene_show.blows_playing()


## The panel gives way (`on`: its title and hints fade) or comes back, over `seconds` (below 0:
## its own time), the camera with it.
func _give_way(on: bool, seconds: float = -1.0) -> void:
	if on == _given_way and seconds < 0.0:
		return
	var changed: bool = on != _given_way
	_given_way = on
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	var time: float = seconds
	if time < 0.0:
		time = 0.0 if opening.instant else BattlePace.real_seconds(GIVE_WAY_SECONDS if on else COME_BACK_SECONDS)
	var to: float = 1.0 if on else 0.0
	if time <= 0.0 or not is_inside_tree():
		_set_faded(to)
	else:
		_fade_tween = create_tween()
		_fade_tween.tween_method(_set_faded, _faded, to, time)
	# (Put back at once: the fight is over or another begins — the camera is the opening's then.)
	if not changed or seconds == 0.0:
		return
	var camera_data: Dictionary = BattleArena.data().get("camera", {})
	var ease: float = 0.0 if opening.instant else BattlePace.real_seconds(float(camera_data.get("focus_in_ms" if on else "focus_out_ms", 350)) / 1000.0)
	opening.focus(_show_band() if on else _stage_band(), on, ease)


## Whether the panel has given way to the blows now (tests).
func given_way() -> bool:
	return _given_way


## 新手提示 B (DECISIONS「新手提示」): the fight waits for the player's move and the panel stands
## to be read — the opening and its card over, nothing being told or played, the panel back from
## giving way, no question, the log shut, nobody waiting on 了结 / 放过 alone.
func awaits_move() -> bool:
	if not is_visible_in_tree() or not _projection.active or not _projection.turns_offered or not _projection.manual or not _projection.waiting:
		return false
	if _opening_pending or opening.running() or versus.showing() or _holding() or _telling():
		return false
	return not _asking() and not _menu_open() and not log_panel.visible and not _awaiting_choice()


## The picture still tells the round: the panel away for its blows or on its way back, lines
## waiting their turn, a blow or a stamp still in its swing.
func _telling() -> bool:
	return _given_way or _faded > 0.0 or not _line_queue.is_empty() or scene_show.blows_playing() or (hud.filling() if _pictured else action_panel.filling())


## 新手提示 B: the fight waits on 了结 / 放过 with nobody else to strike, the question told and its
## buttons up (the card that holds them, or null).
func choice_card() -> BattleParticipantCard:
	if not is_visible_in_tree() or not _awaiting_choice() or not is_instance_valid(_wired_choice) or not _wired_choice.choice_row.is_visible_in_tree():
		return null
	return _wired_choice


## 新手提示 B: the big button beside the moves while it reads 开战, 继续 or 接管, or null (no 连战 in
## this fight; or every beat waits for the player, 逐拍手动, and it reads 连战).
func flow_button() -> Button:
	return (hud.deck.flow_button if _pictured else action_panel.flow_button) if _flow.available and not _flow.manual else null


## 新手提示: whether the picture interface is the one shown (its parts are BattleHud's:
## tip_part()), and whether 了结 / 放过 stand on the screen in whichever is.
func pictured() -> bool:
	return _pictured and hud != null


func choice_shown() -> bool:
	return (hud.asks_downed() and is_visible_in_tree()) if pictured() else choice_card() != null


## 新手提示 B: the side panels' cards (0: the player's, 1: the other side's in focus), or null.
func side_card(side: int) -> BattleParticipantCard:
	return _panel_card(side)


## Where a move's card stands on the short screen (DECISIONS「小屏战斗排法」): over the action
## panel, between the two side panels — both 气 and his 起手 stay in sight while a move is read.
func _move_card_room() -> Rect2:
	var room: Rect2 = action_panel.get_global_rect()
	var left: float = room.position.x
	var right: float = room.end.x
	var mine: BattleParticipantCard = side_card(0)
	var theirs: BattleParticipantCard = side_card(1)
	if mine != null and mine.is_visible_in_tree():
		left = maxf(left, mine.laid_global_rect().end.x + 4.0)
	if theirs != null and theirs.is_visible_in_tree():
		# Measure the widest seal from the banner's resting edge. Its inset inside
		# the banner leaves room for the cloth to sway without moving the card.
		var edge: float = theirs.laid_global_rect().position.x
		if not theirs.stamps.first_text().is_empty():
			edge += theirs.stamps.first_rect().position.x
		right = minf(right, edge - 4.0)
	return Rect2(left, room.position.y, maxf(right - left, 0.0), room.size.y)


## The band the fighters stand in while the panel has given way: between the side panels, from
## under the recent line (the title is gone) down to the action panel's top (the hints are gone).
func _show_band() -> Rect2:
	if _pictured:
		return BattleHud.band(true)
	var band: Rect2 = _stage_band()
	var screen: Vector2 = get_viewport_rect().size
	if screen.y <= 0.0:
		return band
	var bottom: float = clampf(_deck_top() / screen.y, band.end.y, 0.96)
	var top: float = minf(band.position.y, SHOW_BAND_TOP)
	return Rect2(band.position.x, top, band.size.x, bottom - top)


func _set_faded(share: float) -> void:
	if is_equal_approx(share, _faded):
		return
	_faded = share
	if _pictured:
		hud.set_way(share)
	_head.modulate.a = 1.0 - share
	_warning.modulate.a = 1.0 - share
	target_hints.modulate.a = 1.0 - share


## The band the fighters stand in before the panel is laid out: between the side panels, under
## the head, over the panel.
const DEFAULT_BAND: Rect2 = Rect2(0.17, 0.2, 0.66, 0.48)
## Room over a side panel for the banner's pole.
const FLANK_TOP: float = 14.0
## Room under a side panel at least (the banner's swallowtail asks more: _flank_foot()).
const FLANK_FOOT: float = 26.0
## 战斗演出 E: the side panels are banners (owner 2026-11-09 chose 阵旗); how long one takes to come
## down from its pole.
const PANEL_STYLE: String = "banner"
const PANEL_UNFURL_SECONDS: float = 0.35
const CARD_AREA_SLIDE_DELAY: float = 0.18


## The fight's screen goes: its opening is shut wherever it stands. The picture interface's
## parts are no container's, so nothing would put them home after a slide cut short: they are
## laid out again.
func _close_opening() -> void:
	opening.close()
	_drop_pending_opening()
	if hud != null:
		hud.layout()


## A fight over before its opening began: the panel's parts shown again (they waited hidden).
func _drop_pending_opening() -> void:
	if not _opening_pending:
		return
	_opening_pending = false
	for part: Array in _slide_parts():
		(part[0] as Control).modulate.a = 1.0


func _opening_finished() -> void:
	# (Skipped: the card goes with it. Run through: it has drawn back by now.)
	versus.clear()
	if _face_turned_in_opening:
		_face_turned_in_opening = false
		if _projection.active and is_visible_in_tree():
			opening.focus(_show_band() if _given_way else _stage_band(), _given_way, 0.0)
	if _projection.active:
		_present_participants()
		_tell_lines(0.0)
		_focus_battle()


## The look the head shows now (tests, kits): the mode it was made for.
func shown_mode() -> int:
	return _shown_mode


## The battle's keys and pad (owner, gamepad support): LB / RB (Q / E) step the target,
## Y (L) opens or closes the log, B (Backspace) goes back: the log closes, a question is
## answered 取消, else the planned action is dropped. Esc stays the pause.
func _unhandled_input(event: InputEvent) -> void:
	# A development build's key: the picture interface in the panels' place, or back (in a
	# fight that is running: over the end hold it is a key like any other).
	if BattleFace.switches(event) and is_visible_in_tree() and _projection.active and not _holding():
		BattleFace.turn(not BattleFace.picture())
		_apply_face(true)
		get_viewport().set_input_as_handled()
		return
	# The end hold takes every key but the pause; a key or pad button pressed ends it
	# (DECISIONS「打完可跳过」).
	if _holding() and is_visible_in_tree():
		if not event.is_action(&"pause_game"):
			if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton) and not get_tree().paused:
				skip_hold()
			get_viewport().set_input_as_handled()
		return
	if not is_visible_in_tree() or not _projection.active or event.is_echo() or not event.is_pressed() or get_tree().paused:
		return
	if event.is_action_pressed(&"battle_log"):
		if log_panel.visible:
			log_panel.close_log()
		else:
			_open_log()
	elif event.is_action_pressed(&"battle_back") and not event.is_action(&"pause_game"):
		if log_panel.visible:
			log_panel.close_log()
		elif _asking():
			_prompt().cancel()
		elif not _pictured:
			action_panel.cancel_planned()
		elif not hud.deck.close_menus():
			hud.deck.cancel_planned()
	elif log_panel.visible:
		return
	elif event.is_action_pressed(&"battle_target_previous"):
		step_target(-1)
	elif event.is_action_pressed(&"battle_target_next"):
		step_target(1)
	elif event is InputEventKey and not _asking() and not _menu_open() and not (get_viewport().gui_get_focus_owner() is LineEdit):
		var key := event as InputEventKey
		if key.is_command_or_control_pressed() or key.alt_pressed or key.shift_pressed:
			return
		if key.keycode < KEY_1 or key.keycode > KEY_8:
			return
		var number: int = key.keycode - KEY_1 + 1
		if not (hud.deck.press_number(number) if _pictured else action_panel.press_number(number)):
			return
	else:
		return
	get_viewport().set_input_as_handled()


## Those Q / E and the plates step through, in the cards' order: the ones the player can
## target and those waiting on 了结 / 放过 (picking one of them brings their panel back).
func _choice_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _shown_participants:
		var value: BattleParticipantProjection = _projection.participant(id)
		if value != null and id != _projection.player_id and (value.targetable or value.knockout != null):
			ids.append(id)
	return ids


## 群战: the one of the other side the picture interface's right plate shows — one waiting on
## 了结 / 放过 (unless the player picked another since they fell), else the current target
## (&"": the plate's own rule; _focus_card() is the old panels' same rule).
func _foe_shown() -> StringName:
	for value: BattleParticipantProjection in _projection.participants():
		if value.hostile_to_player and value.knockout != null and not _passed_held.has(value.participant_id):
			return value.participant_id
	return _projection.focused_target_id


## Who the right panel stands for among `ids`: the one held it shows, else the current target.
func _shown_choice_id(ids: Array[StringName]) -> StringName:
	if _pictured:
		var plate: BattleParticipantProjection = _projection.participant(_foe_shown())
		return plate.participant_id if plate != null and plate.knockout != null and ids.has(plate.participant_id) else _projection.focused_target_id
	var panel: BattleParticipantCard = _panel_card(1)
	var shown: BattleParticipantProjection = null if panel == null else _projection.participant(panel.participant_id())
	if shown != null and shown.knockout != null and ids.has(shown.participant_id):
		return shown.participant_id
	return _projection.focused_target_id


## The next (1) or previous (-1) one after the one shown now.
func step_target(direction: int) -> void:
	var ids: Array[StringName] = _choice_ids()
	if ids.is_empty():
		return
	var at: StringName = _shown_choice_id(ids)
	var index: int = ids.find(at)
	var next: StringName = ids[0] if index < 0 else ids[posmod(index + direction, ids.size())]
	# A single foe can still be explicitly selected before the first blow.
	if next != at or next == _projection.opening_target_id:
		_pick(next)


## A plate, a card or Q / E picked `id`: one waiting on 了结 / 放过 gets the right panel back
## (the presentation's alone: the fight's target stays), anyone else becomes the target.
func _pick(id: StringName) -> void:
	var value: BattleParticipantProjection = _projection.participant(id)
	if value == null or value.knockout == null:
		_change_target(id)
		return
	_pass_others(id)
	_present_participants()
	if _pictured:
		hud.foe_wanted = _foe_shown()
		hud.present(_projection, _flow)


## 战斗演出 E: the right panel goes to `id`; the others waiting on 了结 / 放过 give it up (their
## plates still show them fallen; picking them back brings their choice back).
func _pass_others(id: StringName) -> void:
	for value: BattleParticipantProjection in _projection.participants():
		if value.knockout != null and value.participant_id != id:
			_passed_held[value.participant_id] = true
	_passed_held.erase(id)


## The marks of those no longer waiting (they came to, were finished or spared) go; with nobody
## left to strike, one still waiting takes the right panel back.
func _forget_passed(values: Array[BattleParticipantProjection]) -> void:
	var held: Array[StringName] = _held_ids(values)
	for id: StringName in _passed_held.keys():
		if not held.has(id):
			_passed_held.erase(id)
	if not held.is_empty() and _passed_held.size() == held.size() and _awaiting_choice():
		_passed_held.erase(held[0])


func _change_target(id: StringName) -> void:
	if _intent == null:
		return
	target_submitting.emit()
	var result: CombatTargetResult = _intent.change_target(_projection.encounter_id, id)
	_receipt.text = tr("换目标：%s") % BattleFeedbackReader.target_reason(result.code)
	if result.code == CombatTargetResult.Code.CHANGED or result.code == CombatTargetResult.Code.UNCHANGED:
		_pass_others(id)
	else:
		# Why it was not taken, where the player looks (the title's hover holds it too).
		_tell_refusal(_receipt.text)
	target_received.emit(result)


## A refusal no battle line tells (the order never reached the fight): in the strip now.
func _tell_refusal(text: String) -> void:
	_queue_lines([BattleNarrationLine.new(text)])


## The 观想虫 the player's practice conjured, standing in this fight; null otherwise.
func _conjured_enemy() -> NpcRuntimeState:
	var player: WorldPlayerRuntimeState = _session.player_runtime()
	var encounter: CombatEncounter = _session.combat_encounter_coordinator().active_encounter()
	var map := _session.active_map() as WorldMapController
	if player.conjured_npc_id.is_empty() or encounter == null or map == null or encounter.participant_for(player.conjured_npc_id) == null:
		return null
	var npc: NpcRuntimeState = map.find_resident_npc(player.conjured_npc_id)
	return npc if npc != null and npc.life_status != CharacterRuntimeLifeStatus.Value.DEAD else null


## Owner (2026-10-06): 天邪虎啸 and powerfade in a fight are asked first, when they
## would run now: [question, choice], or empty for an action asked nothing.
func _question_for(id: StringName) -> PackedStringArray:
	if _session == null or not _session.is_initialized() or _session.player_runtime() == null:
		return PackedStringArray()
	var state: CharacterState = _session.player_runtime().state
	# 战斗界面重做: 逃跑 and 投降 stand behind 「…」 there and ask first (计划一: what costs the
	# player is never one press on a picture). The old row's two chips run at a press, as ever.
	if _pictured and id == CombatFleeTacticalPolicy.ACTION_ID:
		return PackedStringArray([tr(FLEE_QUESTION), "逃跑"])
	if _pictured and id == CombatSurrenderTacticalPolicy.ACTION_ID:
		return PackedStringArray([tr(SURRENDER_QUESTION).format({"score": mini(SurrenderCommand.SCORE_LOSS, state.progression.score)}), "投降"])
	# saveme.c's (invocation.c's) soldier kills the sparring partner: the spar goes on to the
	# death. Against the player's own 观想虫 its kill makes the player faint (mind_bug.c die()).
	var spell: StringName = CombatCastTacticalPolicy.function_for(id)
	if (
		(spell == &"saveme" and state.recovery.mana.current >= SavemeSpell.MANA_COST and state.spirit.current >= SavemeSpell.SEN_COST)
		or (spell == &"invocation" and state.recovery.mana.current >= InvocationSpell.MANA_COST and state.spirit.current >= InvocationSpell.SEN_COST)
	):
		var choice: String = "召唤天将" if spell == &"saveme" else "召护法"
		if _projection.mode == CombatEncounterMode.Value.SPAR:
			return PackedStringArray([spar_summon_question(spell), choice])
		var conjured: NpcRuntimeState = _conjured_enemy()
		if conjured != null:
			return PackedStringArray([tr(CONJURED_SUMMON_QUESTION).format({"npc": tr(conjured.definition().display_name)}), choice])
	# A spell at oneself whose sen would knock the player out (astral_vision.c's 5).
	var at_self: CastFunction = SpecialFunctions.cast(spell) if CombatCastTacticalPolicy.is_self(id) else null
	if at_self != null and not _session.martial_arts().forbids_magic() and state.spirit.current < at_self.self_sen_cost(state):
		return PackedStringArray([tr(SharedUiPanels.SPELL_FAINT_WARNING).format({"spell": tr(at_self.self_label), "sen": at_self.self_sen_cost(state)}), "确定施展"])
	# kill.c at the player's own master (beside the zombie a sheet sent): 弑师, as 攻击 asks.
	if id == CombatKillTacticalPolicy.ACTION_ID:
		var map := _session.active_map() as WorldMapController
		var victim: NpcRuntimeState = null if map == null else map.find_resident_npc(_session.combat_encounter_coordinator().kill_target())
		if victim != null and PlayerKillerReward.is_own_master(state, victim.definition()):
			var family: FamilyDefinition = GameContent.catalog().family(victim.definition().teaching().family_id)
			return PackedStringArray([tr(SharedGameplayUI.MASTER_ATTACK_WARNING).format({
				"master": tr(victim.definition().display_name), "family": tr(family.display_name) if family != null else "",
				"score": state.progression.score, "next": state.apprenticeship.betrayer_count + 1,
			}), "确定攻击"])
	match CombatExertTacticalPolicy.function_for(id):
		&"roar":
			if RoarExertFunction.would_run(state, true):
				return PackedStringArray([tr(ROAR_QUESTION).format({"force": RoarExertFunction.COST, "beats": _projection.action_beats.get(id, 1 + RoarExertFunction.BUSY)}), "发出虎啸"])
		&"powerfade":
			var chance: float = PowerfadeExertFunction.faint_chance(_session.martial_arts().force_level(), state.attributes.composure)
			if PowerfadeExertFunction.would_run(state) and chance > 0.0:
				return PackedStringArray([tr(POWERFADE_QUESTION).format({"odds": _faint_odds(chance)}), "压制杀气"])
	return PackedStringArray()


## The question before 召天将 / 召护法 (`spell`: saveme / invocation) in a spar, with what it
## costs (saveme.c's, invocation.c's numbers).
static func spar_summon_question(spell: StringName) -> String:
	if spell == &"saveme":
		return TranslationServer.translate(SAVEME_QUESTION).format({"mana": SavemeSpell.MANA_COST, "sen": SavemeSpell.SEN_COST})
	return TranslationServer.translate(INVOCATION_QUESTION).format({"mana": InvocationSpell.MANA_COST, "sen": InvocationSpell.SEN_COST})


## powerfade.c's random(skill) < cps * 3, in words: 一定, 约 N 成, or 很小.
func _faint_odds(chance: float) -> String:
	if chance >= 1.0:
		return tr("一定会昏倒")
	var tenths: int = mini(roundi(chance * 10.0), 9)
	if tenths <= 0:
		return tr("昏倒的可能很小")
	# TRANSLATORS: the chance that powerfade knocks the player out, in tenths (成): 约有 6 成会昏倒 is about 60%.
	return tr("约有 {tenths} 成会昏倒").format({"tenths": tenths})


func _submit_action(id: StringName) -> void:
	# The log open over the panel: a press behind its shade orders nothing.
	if _intent == null or log_panel.visible:
		return
	var target: StringName = &""
	for info: CombatTacticalActionInfo in _projection.actions():
		if info.action_id == id and info.target_rule == CombatTacticalRequest.TargetRule.SINGLE_HOSTILE:
			target = _projection.current_target_id # Declared displayed intent, not validity/retargeting.
	intent_submitting.emit()
	var result: CombatTacticalResult = _intent.submit(id, target)
	if result.accepted():
		_flow.ordered()
	_receipt.text = tr("下令：%s") % BattleFeedbackReader.reason(result.code)
	_tell_tactical_refusal(result)
	intent_received.emit(result)


## An order refused before the fight took it (no sequence: no 「你无法……」 line will tell it).
func _tell_tactical_refusal(result: CombatTacticalResult) -> void:
	if not result.accepted() and result.code != CombatTacticalResult.Code.CANCELLED and result.sequence == 0:
		_tell_refusal(_receipt.text)


## Whether `id` fought against the player in the fight the panel last showed (one it never
## showed: anyone but the player).
func _hostile_to_player(id: StringName) -> bool:
	var value: BattleParticipantProjection = _projection.participant(id)
	return value.hostile_to_player if value != null else id != _session.player_runtime().character_id


## DECISIONS「了结 / 放过」: the button is the choice (no second question).
func _finish_downed(id: StringName) -> void:
	if _intent != null and _projection.active:
		_chose()
		_intent.finish_downed(id)


func _spare_downed(id: StringName) -> void:
	if _intent != null and _projection.active:
		_chose()
		_intent.spare_downed(id)


## A choice made: its question withdrawn if not told yet, and the buttons take no confirm key
## until the next one waiting (if any) has been asked afresh.
func _chose() -> void:
	_withdraw_choice()
	_choice_told_for = -1.0
	_choice_made = true
	_push_ready()


## The question not told yet comes out of the strip's queue: the choice is made (or nobody waits
## on it any more), and it would only lengthen the fight's closing pause.
func _withdraw_choice() -> void:
	if _choice_line != null:
		_line_queue.erase(_choice_line)
		_choice_line = null


## 战斗决策层 1B: the move for this round (the round runs on it). 战斗拍数 C: the clap of the
## beat as it is pressed.
func _choose_move(action_id: StringName, automatic: bool = false) -> void:
	# As an order (_submit_action): nothing is chosen behind the open log.
	if not _projection.active or _session == null or not _session.is_initialized() or log_panel.visible:
		return
	# 战斗演出 E: the fight waits on 了结 / 放过 and nobody else is there to strike: a move would go
	# nowhere — the question said again, its buttons calling for the eye. With someone still
	# standing the move goes on: the fight turns it on them.
	if _awaiting_choice():
		_tell_choice()
		return
	if _session.combat_encounter_coordinator().choose_attack(action_id):
		_flow.ordered(automatic)
		sounds.play(BattleSounds.CLAPPER)
		# 飞牌盖印 (战斗观感 C): the move's plaque flies from its button into the strip and is stamped onto its slot.
		if not automatic and _pictured:
			hud.fill_beat(action_id)
		elif not automatic:
			action_panel.fill_beat(action_id)
		refresh_projection()
	elif automatic:
		_flow.request_takeover()


## Whether the fight waits on the player's 了结 / 放过 with no one else to strike (nobody the
## player could target).
func _awaiting_choice() -> bool:
	# Nobody is targetable either while the fight takes no input (a session swap, a frozen world):
	# that is no waiting on the choice.
	if not _projection.active or _session == null or not _session.application_gameplay_allows_encounter_advance():
		return false
	var held: bool = false
	for value: BattleParticipantProjection in _projection.participants():
		if value.knockout != null:
			held = true
		elif value.targetable and value.participant_id != _projection.player_id:
			return false
	return held


## owner 2026-11-09「战斗结束不知为何卡住了」: as the fight comes to wait on 了结 / 放过 with
## nobody to strike (every move dimmed), the question is told in the strip and its buttons
## pulse, without waiting for a press; the focus goes to 「放过」 (keys and pad reach it).
func _ask_choice_when_stuck() -> void:
	var awaiting: bool = _awaiting_choice()
	# Newly waiting, or another still waiting after a choice: the question told and guarded afresh.
	var newly: bool = awaiting and (not _was_awaiting or _choice_made)
	_choice_made = false
	if newly:
		_choice_told_for = -1.0
		_tell_choice()
	elif not awaiting and _was_awaiting:
		_withdraw_choice()
		_choice_told_for = -1.0
	_was_awaiting = awaiting
	_wire_choice(awaiting, newly)
	_push_ready()


## Whether 了结 / 放过 take the confirm key now (review 2026-11-19): always while someone still
## stands (the focus reaches them only by the player's own walking); while the fight waits on
## the choice, once its question has been told and the feel's knockout_choice_guard_ms passed —
## the focus goes to 「放过」 as he falls, and a key pressed to order a move must not choose.
func _confirm_ready() -> bool:
	if not _was_awaiting:
		return true
	return _choice_told_for >= 0.0 and _choice_told_for >= GameContent.catalog().pacing().feel.knockout_choice_guard_seconds


## The choice buttons told whether they take the confirm key (each frame).
func _arm_choice(delta: float) -> void:
	if _choice_told_for >= 0.0:
		_choice_told_for += delta
	_push_ready()


## The cards told now (also as the fight comes to wait or a choice is made, wherever the refresh
## runs from: the focus never reaches 「放过」 before its buttons know to hold the key).
func _push_ready() -> void:
	var ready: bool = _confirm_ready()
	for card: BattleParticipantCard in _cards:
		card.confirm_ready = ready
	if hud != null:
		hud.confirm_ready = ready


## The question in the strip (after the lines still to tell); the buttons pulse as it is told.
func _tell_choice() -> void:
	_withdraw_choice()
	_choice_line = BattleNarrationLine.new(tr(CHOOSE_FIRST_PICTURED if _pictured else CHOOSE_FIRST))
	_queue_lines([_choice_line])


## 了结 / 放过 on the right panel in the keys' and pad's way: left and right between them, down
## to the panel's first button, the moves' and orders' up to 「放过」; the focus given to
## 「放过」 once as the choice comes while nobody is left to strike (`newly`: the fight just came
## to wait so; a panel shown earlier while someone still stood gets it then too).
func _wire_choice(awaiting: bool, newly: bool) -> void:
	if _pictured:
		# The picture interface's own two buttons, under the other's plate: down to the first
		# tile, and the focus to 「放过」 as the fight comes to wait on them.
		var asked: bool = hud.asks_downed()
		hud.deck.wire_above(hud.spare_button if asked else null)
		var first: Button = _first_battle_button()
		for button: Button in [hud.finish_button, hud.spare_button]:
			button.focus_neighbor_bottom = button.get_path_to(first if first != null else button)
		var fresh_ask: bool = asked and (not _hud_asked or newly)
		_hud_asked = asked
		if fresh_ask and awaiting and is_visible_in_tree() and not log_panel.visible and not _asking() and not get_tree().paused:
			hud.spare_button.grab_focus()
		return
	var panel: BattleParticipantCard = _panel_card(1)
	var card: BattleParticipantCard = panel if panel != null and panel.choice_row.visible else null
	action_panel.wire_above(card.spare_button if card != null else null)
	if card != null:
		var below: Button = _first_battle_button()
		for button: Button in [card.finish_button, card.spare_button]:
			# No move and no order: down stays (战斗记录 takes a click, DECISIONS「手柄焦点区」).
			button.focus_neighbor_bottom = button.get_path_to(below if below != null else button)
			button.focus_neighbor_top = button.get_path_to(button)
		card.finish_button.focus_neighbor_right = card.finish_button.get_path_to(card.spare_button)
		card.finish_button.focus_neighbor_left = card.finish_button.get_path_to(card.finish_button)
		card.spare_button.focus_neighbor_left = card.spare_button.get_path_to(card.finish_button)
		card.spare_button.focus_neighbor_right = card.spare_button.get_path_to(card.spare_button)
	var fresh: bool = card != null and (card != _wired_choice or newly)
	_wired_choice = card
	if fresh and awaiting and is_visible_in_tree() and not log_panel.visible and not _asking() and not get_tree().paused:
		action_panel.focus_quietly(card.spare_button)


# TRANSLATORS: the battle's line strip, when the player picks a move while one who fell waits on their choice (the buttons are on the right side's banner).
const CHOOSE_FIRST: String = "对手倒下了，先在右边的旗上选「了结」或「放过」。"
# TRANSLATORS: 战斗界面重做: the same line in the picture interface, where the two buttons stand under the other's portrait at the top right of the screen.
const CHOOSE_FIRST_PICTURED: String = "对手倒下了，先在右上角选「了结」或「放过」。"


## The stance: set at once; enforce.c's lines (攻's 加力) join the battle log.
func _set_stance(value: int) -> void:
	if not _projection.active or _session == null or not _session.is_initialized():
		return
	var lines: Array[BattleNarrationLine] = []
	for line: ColoredLine in _session.combat_encounter_coordinator().set_stance(value):
		lines.append(BattleNarrationLine.new(line.text, -1, line.color))
	if not lines.is_empty():
		log_panel.append_entries([BattleFeedbackProjection.new(_reader.last_consumed_order, lines)])
		_reader.note(lines)
		_queue_lines(lines)
	refresh_projection()


## 战斗拍数 B: 收势 — the beats left this round given up; the round goes on.
func _yield_round() -> void:
	if not _projection.active or _session == null or not _session.is_initialized():
		return
	if _session.combat_encounter_coordinator().yield_round():
		_flow.ordered()
		refresh_projection()


## 师娘彩蛋 番坊 G1 (DECISIONS「鬼笠馆的打法：蓄」): 按刀 — the next beat held; the round goes on.
func _hold_blade() -> void:
	if not _projection.active or _session == null or not _session.is_initialized():
		return
	# As a move (_choose_move): the fight waits on 了结 / 放过 with nobody to strike — say it again.
	if _awaiting_choice():
		_tell_choice()
		return
	if _session.combat_encounter_coordinator().hold_blade():
		_flow.ordered()
		refresh_projection()


func _tool_button(tag: String, parent: Control, handler: Callable) -> Button:
	var button := Button.new()
	button.name = tag
	button.theme_type_variation = &"ChipButton"
	button.focus_mode = Control.FOCUS_CLICK
	# The compact sizes are floors. Let the button reserve the translated word and both rims.
	button.custom_minimum_size.y = STRIP_ROW_HEIGHT
	button.add_theme_font_size_override("font_size", GameTheme.text_size(14))
	BrushLook.dress(button, BrushLook.Role.SIDE, false, BattleMovePlaque.PLAIN_PAD)
	button.pressed.connect(handler)
	parent.add_child(button)
	return button


func _deck_top() -> float:
	return (flow_bar if flow_bar.visible else action_panel).get_global_rect().position.y


## DECISIONS「画面停下，钮才变「继续」」: 连战 stops in the fight's time and the picture tells the round
## after it. Until it has, the button stays 接管: whoever reaches for it means to stop, and stopped
## it is. A round the player ordered by hand has nothing to take over.
func _settle_flow() -> void:
	if _flow.running:
		_flow_ran = true
		_settling = false
		# Asked for before the fight could stop: the button rests from the press on.
		_taken_over = _flow.takeover
		return
	if _flow_ran:
		_flow_ran = false
		_settling = _telling()
		_taken_over = _taken_over and _settling
	if _settling and _telling():
		_settle_left = SETTLE_SECONDS
	if _settling and (_settle_left <= 0.0 or not _flow.available or _flow.manual or _flow.reason.is_empty()):
		_settling = false
		_taken_over = false


func _present_flow() -> void:
	_settle_flow()
	_mode_button.visible = _flow.available
	_mode_button.text = tr("逐拍手动") if _flow.manual else tr("关键时停")
	# TRANSLATORS: hover of the battle's mode button while it reads 关键时停 (the exchange goes on by itself, 连战, and stops at what matters).
	_mode_button.tooltip_text = tr("关键时停：连战替你一拍拍打下去，遇险、得拍、换对手时停下来等你。点一下改成「逐拍手动」，每一拍都等你选招。") if not _flow.manual else tr(
		# TRANSLATORS: hover of the battle's mode button while it reads 逐拍手动 (every move waits for the player's choice).
		"逐拍手动：每一拍都等你选招。点一下改成「关键时停」，由连战替你一拍拍打下去，遇险、得拍、换对手时停下来等你。")
	_speed_button.text = [tr("慢速"), tr("常速"), tr("快速")][BattlePace.speed]
	_speed_button.tooltip_text = tr("战斗速度")
	flow_bar.present(_projection, _flow, _portrait_of, _room_width, _compact)
	action_panel.flow_changed()
	nameplates.threads(_projection.player_id, _flow.actor_id, _flow.victim_id, flow_bar.shown and not _flow.running and _projection.waiting)
	var label: String = ""
	var stops: bool = false
	if flow_bar.shown and not _awaiting_choice() and _flow.reason not in [&"blocked", &"held"]:
		if _flow.manual and not _flow.takeover:
			label = tr("连战")
		elif _flow.running or _flow.takeover or _settling:
			label = tr("接管")
			stops = true
		else:
			label = tr("继续") if _flow.started else tr("开战")
	action_panel.set_flow(label, not _flow.takeover and not _taken_over and (_flow.running or _flow.waiting))
	if _pictured:
		hud.deck.mode_hint = _mode_button.tooltip_text
		hud.deck.speed_hint = "%s\n%s" % [_speed_button.tooltip_text, _speed_button.text]
		hud.deck.log_hint = tr("战斗记录")
		hud.deck.set_flow(label, not _flow.takeover and not _taken_over and (_flow.running or _flow.waiting), stops)
	if _projection.turns_offered and not _compact and _projection.completion_outcome < 0:
		_motto.visible = true
		_motto.text = tr("第 %d 回合") % _projection.round_number


func _toggle_flow() -> void:
	if _flow.available and not log_panel.visible and not _asking():
		_flow.set_manual(not _flow.manual)
		_present_flow()


func _prefer(strategy: int) -> void:
	if _flow.available and not log_panel.visible:
		_flow.strategy = strategy
		_present_flow()


## 师娘线修补二 乙: 蓄势 on or off (whether 连战 holds the blade for a 蓄 school); free, as 连战选招.
func _prefer_holds(on: bool) -> void:
	if _flow.available and not log_panel.visible:
		_flow.holds = on
	# Taken or not, the switch shows what 连战 holds to.
	_present_flow()


func _flow_pressed() -> void:
	if not _flow.available or not _projection.active or log_panel.visible or _asking() or _awaiting_choice():
		return
	if _settling:
		# Stopped already; the button rests till the picture does.
		_taken_over = true
	elif _flow.running:
		_flow.request_takeover()
		_taken_over = true
	else:
		_flow.set_manual(false)
		_flow.resume()
	_present_flow()


## Wait for the same playable window as a human, including the opening, log and
## knockout question. Only the encounter can accept an order or advance its clock.
func _follow_flow() -> void:
	if not _flow.running or not _flow.waiting or not awaits_move() or get_tree().paused:
		return
	# 师娘线修补二 甲: in the busy the player's own perform left, 连战 gives its answer (「回锋」).
	var answer: StringName = _flow.next_answer(_session.combat_encounter_coordinator())
	if not answer.is_empty():
		_answer_busy(answer)
		return
	# 师娘线修补二 乙: for a 蓄 school it holds the blade in a round no held hand came to.
	if _flow.next_hold(_session.combat_encounter_coordinator()):
		if _session.combat_encounter_coordinator().hold_blade():
			_flow.ordered(true)
			refresh_projection()
		else:
			_flow.request_takeover()
		return
	var move: StringName = _flow.next_move(_session.combat_encounter_coordinator())
	if not move.is_empty():
		_choose_move(move, true)


## 师娘线修补二 甲: 连战's one order besides a move — the answer to the player's own busy. Refused
## (no inner force for it), 连战 stops there for the player.
func _answer_busy(id: StringName) -> void:
	if _intent == null:
		_flow.refused()
		return
	intent_submitting.emit()
	var result: CombatTacticalResult = _intent.submit(id, &"")
	if result.accepted():
		_flow.ordered(true)
	else:
		_flow.refused()
	_receipt.text = tr("下令：%s") % BattleFeedbackReader.reason(result.code)
	_tell_tactical_refusal(result)
	intent_received.emit(result)


func _cycle_speed() -> void:
	if not _projection.active or log_panel.visible:
		return
	if _speed_before < 0 or BattlePace.speed != _speed_set:
		_speed_before = BattlePace.speed
	_speed_set = (BattlePace.speed + 1) % BattlePace.Speed.size()
	BattlePace.speed = _speed_set


func _restore_speed() -> void:
	if _speed_before >= 0 and BattlePace.speed == _speed_set:
		BattlePace.speed = _speed_before
	_speed_before = -1
	_speed_set = -1


func _set_manual(on: bool) -> void:
	if _session == null or not _session.is_initialized():
		return
	_session.combat_encounter_coordinator().set_manual_turns(on)
	refresh_projection()


## enforce.c in the fight: set now; its lines join the battle log.
func _enforce(points: int) -> void:
	if not _projection.active or _session == null or not _session.is_initialized():
		return
	var lines: Array[BattleNarrationLine] = []
	for line: ColoredLine in _session.martial_arts().enforce(points):
		lines.append(BattleNarrationLine.new(line.text, -1, line.color))
	if lines.is_empty():
		return
	log_panel.append_entries([BattleFeedbackProjection.new(_reader.last_consumed_order, lines)])
	_reader.note(lines)
	_queue_lines(lines)


func _cancel_action(expected_request_id: StringName) -> void:
	if _intent == null:
		return
	intent_submitting.emit()
	var result: CombatTacticalResult = _intent.cancel(expected_request_id)
	_receipt.text = tr("取消：%s") % BattleFeedbackReader.reason(result.code)
	_tell_tactical_refusal(result)
	intent_received.emit(result)


func _open_log() -> void:
	log_panel.open_log()


## The panel fades in over the feel's menu_fade_ms, as the menu does.
func _fade_in() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	var seconds: float = GameContent.catalog().pacing().feel.menu_fade_seconds
	modulate.a = 0.0 if seconds > 0.0 else 1.0
	if seconds > 0.0:
		_fade = create_tween()
		_fade.tween_property(self, "modulate:a", 1.0, seconds)


func _focus_battle() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or get_tree().paused or log_panel.visible:
		return
	# A question stands in for the buttons: the focus goes back to its 取消.
	if _asking():
		_prompt().focus_default()
		return
	if _pictured:
		if _awaiting_choice() and hud.asks_downed():
			hud.spare_button.grab_focus()
			return
		var tile: Button = _first_battle_button()
		if tile == null:
			tile = hud.spare_button if hud.asks_downed() else hud.deck.log_button
		if tile != null:
			hud.deck.focus_quietly(tile)
		return
	# Waiting on 了结 / 放过 with nobody to strike: 「放过」.
	var held: BattleParticipantCard = _panel_card(1)
	var spare: Button = held.spare_button if held != null and held.choice_row.visible else null
	if _awaiting_choice() and spare != null:
		action_panel.focus_quietly(spare)
		return
	# No move and no order: 「放过」 if asked, 战斗记录 (a click's, DECISIONS「手柄焦点区」) last.
	var first: Button = _first_battle_button()
	if first == null:
		first = spare if spare != null else log_button
	action_panel.focus_quietly(first)


## 等你出招: the first move (DECISIONS「战斗界面」), else the first quick action (null: neither).
func _first_battle_button() -> Button:
	if _pictured:
		var tile: Button = hud.deck.first_move_button() if _projection.waiting and _projection.manual else null
		return tile if tile != null else hud.deck.first_action_button()
	var move: Button = action_panel.first_move_button() if _projection.waiting and _projection.manual else null
	return move if move != null else action_panel.first_action_button()


## The orders' surface in use — the picture interface's deck, or the panel — asks about an
## order now; has a list of them open; its question.
func _asking() -> bool:
	return hud.deck.is_asking() if _pictured else action_panel.is_asking()


func _menu_open() -> bool:
	return hud.deck.menu_open() if _pictured else action_panel.menu_open()


func _prompt() -> ConfirmPrompt:
	return hud.deck.prompt if _pictured else action_panel.prompt


## The picture interface in the panels' place, or the panels back (BattleFace: a development
## build's project setting, the battle lab's switch, F9 during a fight). The one not shown is
## hidden whole: nothing of it takes a press. `during`: changed in the middle of a fight (F9),
## so the camera and the focus follow at once; a fight that starts frames for itself.
func _apply_face(during: bool = false) -> void:
	var on: bool = BattleFace.picture()
	if on and hud == null:
		hud = BattleHud.new()
		hud.view_of = _voxel_view
		hud.titles = move_titles
		hud.portrait_of = _portrait_of
		hud.deck.catalog = action_catalog
		hud.deck.confirm_text = _question_for
		hud.deck.action_requested.connect(_submit_action)
		hud.deck.cancel_requested.connect(_cancel_action)
		hud.deck.enforce_requested.connect(_enforce)
		# (Through the panel's own signal: whoever counts the moves chosen hears these too.)
		hud.deck.move_requested.connect(func(id: StringName) -> void: action_panel.move_requested.emit(id))
		hud.deck.stance_requested.connect(_set_stance)
		hud.deck.manual_toggled.connect(_set_manual)
		hud.deck.flow_requested.connect(_flow_pressed)
		hud.deck.yield_requested.connect(_yield_round)
		hud.deck.hold_requested.connect(_hold_blade)
		hud.deck.mode_requested.connect(_toggle_flow)
		hud.deck.strategy_requested.connect(_prefer)
		hud.deck.holds_requested.connect(_prefer_holds)
		hud.deck.speed_requested.connect(_cycle_speed)
		hud.deck.log_requested.connect(_open_log)
		hud.finish_requested.connect(_finish_downed)
		hud.spare_requested.connect(_spare_downed)
		hud.target_requested.connect(_pick)
		scene_show.contact.connect(func(line: BattleNarrationLine, _at: Vector2, _way: Vector2, _seconds: float) -> void: hud.on_contact(line))
		opening.finished.connect(hud.layout)
		add_child(hud)
		move_child(hud, _content.get_index() + 1)
	if on == _pictured and (hud == null or hud.visible == on):
		return
	_pictured = on
	_hud_asked = false
	if hud != null:
		hud.visible = on
	_content.visible = not on
	nameplates.visible = not on
	_strip.visible = not on
	if on:
		hud.set_way(_faded)
	if during and is_visible_in_tree() and _projection.active:
		if opening.running() or _opening_pending:
			# (The opening is framed for the interface it began under: the camera follows when it is over.)
			_face_turned_in_opening = true
		else:
			opening.focus(_show_band() if _given_way else _stage_band(), _given_way, 0.0)
			_focus_battle.call_deferred()


func _yield_world_hud() -> void:
	var focus: Control = get_viewport().gui_get_focus_owner()
	_saved_focus = weakref(focus) if focus != null else null
	if focus != null:
		focus.release_focus()
	_yielded_hud = _session.shared_ui()
	if _yielded_hud != null:
		_yielded_hud.hide()


## The voxel view of the map the fight is on (null: no scene to show the fight in).
func _voxel_view() -> WorldVoxelView:
	if _session == null or not _session.is_initialized():
		return null
	var map := _session.active_map() as WorldMapController
	return null if map == null else map.get_node_or_null("MapView") as WorldVoxelView


func _restore_world_hud() -> void:
	if is_instance_valid(_yielded_hud):
		_yielded_hud.visible = _session.can_process() and not _session.is_restore_candidate_staged() and _session.application_gameplay_allows_encounter_advance()
	_yielded_hud = null
	if _saved_focus != null:
		FocusNav.give(_saved_focus.get_ref() as Control)
	_saved_focus = null
