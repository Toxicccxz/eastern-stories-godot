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
## Whether 了结 / 放过 stood on the screen at the last refresh (the focus is given once as they come).
var _hud_asked: bool = false
## Everyone in the fight in the order they are shown and stepped through: the player, those
## beside them, the other side.
var _shown_participants: Array[StringName] = []
## Homonyms keep their numbers until the fight ends, including when one leaves or rejoins.
var _namesakes: Dictionary[String, Array] = {}
## 战斗演出 A: the shade over the scene in the mode's look (BattleModeLook); the mode shown now
## (-1 none yet).
var _shade: ColorRect
var _shown_mode: int = -1
## kill_ob()'s 看起来X想杀死你！ lines (the report tells each as it is said, the log keeps it):
## kept on the mode word's hover for the whole fight, with why the last order was not taken.
var _warnings := PackedStringArray()
var _receipt: String = ""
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
## The plates and the bars take the finished fight's last 气 once its last lines are told.
var _final_cards: bool = false
## A fighter who no longer has a body may have fallen or simply gone home.
var _departed_falls: Dictionary[StringName, String] = {}
## The 胜 / 败 stamp over the fight during the end hold.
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
var _special_for: BattleNarrationLine
var _special_bannered: BattleNarrationLine
static var specials_seen: Dictionary[String, int] = {}
var _opening_pending: bool = false
var _shade_tween: Tween
var _last_beat: Array = []
## How many waiting lines line_aside() looks through.
const LOOKS_AHEAD: int = 30
## How much of the time a line had to wait for its two is made up for by those after it, in a crowd (seconds).
const MADE_UP: float = 0.3
var _paused_for: BattleNarrationLine = null
var _earned_told: bool = false
var _round_was_running: bool = false
var _stamp_tween: Tween
# TRANSLATORS: the stamp over the fight when it is won.
const STAMP_WON: String = "胜"
# TRANSLATORS: the stamp over the fight when it is lost.
const STAMP_LOST: String = "败"
## 胜 / 败: its size, its red, how large it starts before it slams down.
const STAMP_SIZE: int = 120
const STAMP_RED: Color = Color(0.70, 0.23, 0.18, 0.78)
const STAMP_SLAM_FROM: float = 1.3
## The keys held with another, and how a key pressed with them says so.
const MODIFIERS: Dictionary[Key, int] = {KEY_CTRL: KEY_MASK_CTRL, KEY_ALT: KEY_MASK_ALT, KEY_SHIFT: KEY_MASK_SHIFT, KEY_META: KEY_MASK_META}
var _fade: Tween
## 战斗拍数 C: the pauses between beats scaled to fit the round (1: as the feel says).
var _pause_scale: float = 1.0
var _yielded_hud: CanvasLayer
var _saved_focus: WeakRef
var _flow := CombatBattleFlow.new()
## DECISIONS「画面停下，钮才变「继续」」 (_settle_flow()): 连战 ran at the last look; it has stopped and
## the picture is not at rest yet (for how much longer, once it is); 接管 was pressed meanwhile.
var _flow_ran: bool = false
var _settling: bool = false
var _settle_left: float = 0.0
var _taken_over: bool = false
var _speed_before: int = -1
var _speed_set: int = -1
var log_panel: BattleLogPanel
## 战斗界面重做 (DECISIONS「战斗界面 · 图画」): the fight's interface — two portrait plates, the
## deck of move tiles and medals, the bars over heads in a crowd. It shows what the projection
## says and sends what is pressed here; the rules are the fight's.
var hud: BattleHud


func _enter_tree() -> void:
	if is_instance_valid(hud):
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
	_settle_when_landed()
	_owe_blows()
	_arm_choice(delta)
	_give_way(_wants_way())
	_follow_flow()
	# The veil dims the map round the fight; the panel's own shade keeps its share.
	_shade.modulate.a = opening.shade_share()
	if _holding():
		_hold_age += delta
		_count_to_still(delta)
		_hold_left -= delta
		if _hold_left <= 0.0 and _line_queue.is_empty() and not _final_cards:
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
	# Nothing is waited for any more: the last blow is heard now.
	scene_show.land_now()
	_line_wait = 0.0
	_paused_for = null
	if _told.size() > BattleFeedbackReader.RECENT_LINES:
		_told = _told.slice(_told.size() - BattleFeedbackReader.RECENT_LINES)
	_tell_hud(_told)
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
	if scene_show.exchanging():
		# 打斗动作: what a 重 left behind shows as the two come apart, whatever is told in between
		# (what comes after another 重 of theirs in the queue is that one's).
		var to_come: Dictionary[StringName, bool] = {}
		for later: BattleNarrationLine in _line_queue.duplicate():
			if later.has_blow and later.tag == CombatMoveTags.HEAVY:
				to_come[later.actor_id] = true
				to_come[later.target_id] = true
			elif not to_come.has(later.actor_id) and scene_show.aftermath_due(later):
				_line_queue.erase(later)
				_told.append(later)
				_show_line(later)
	while not _line_queue.is_empty() and (spacing <= 0.0 or _line_wait <= 0.0):
		# 战斗拍数 C: a new beat's first blow waits the pause between beats, a 重's the windup
		# too (the attacker crouches meanwhile); the clap of the beat landing comes with it.
		var next: BattleNarrationLine = _line_queue[0]
		# 打斗动作: not over an exchange still on that it has to do with; the pause between beats runs
		# meanwhile, a 重's windup only from its end.
		if scene_show.holding_lines(next, BattleSounds.mine(next, _projection.player_id)):
			# (Another two's blow meanwhile, if one waits further on.)
			var aside: BattleNarrationLine = line_aside(_line_queue, _projection.player_id, _choice_line, scene_show.holding_lines.bind(false))
			if aside != null:
				_line_queue.erase(aside)
				_told.append(aside)
				_show_line(aside, true)
				_line_wait = maxf(_line_wait, 0.0) + spacing
				continue
			_line_wait = made_up(_line_wait, spacing, next.tag == CombatMoveTags.HEAVY, scene_show.crowded())
			break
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
					scene_show.windup(next.actor_id, next.way)
				if _line_wait > 0.0:
					break
		var line: BattleNarrationLine = _line_queue.pop_front()
		_paused_for = null
		_told.append(line)
		_show_line(line)
		if spacing > 0.0:
			_line_wait += spacing
	if _told.size() > BattleFeedbackReader.RECENT_LINES:
		_told = _told.slice(_told.size() - BattleFeedbackReader.RECENT_LINES)
	_tell_hud(_told)
	if _line_queue.is_empty():
		_line_wait = 0.0
		if _projection.active:
			_present_participants()
		else:
			_settle_when_landed()


## 打斗动作: how long after a line that has to wait (`heavy`: a 重's blow, which has its windup first) the next
## is due (below 0: that much of the wait is made up for). Two alone keep their beat; in a crowd the lines
## behind catch up, or each wait would put the whole round back.
static func made_up(wait: float, spacing: float, heavy: bool, crowded: bool) -> float:
	return maxf(wait, 0.0 if heavy else -maxf(spacing, MADE_UP) if crowded else -spacing)


## 打斗动作: while the line at the head waits for its two to be done with each other, the first one behind it
## about others altogether: a blow between two of whom no line before it tells, the words that lead up to such a
## blow, or what is said after one. Never one the player is in, a special or what comes of one, or anything past
## a line about nobody.
## (`player_id`; `last`: the line a choice stands on, nothing is told past it; `held`: whether one must wait yet.)
static func line_aside(queue: Array[BattleNarrationLine], player_id: StringName, last: BattleNarrationLine, held: Callable) -> BattleNarrationLine:
	var waiting: Dictionary[StringName, bool] = {}
	for index: int in mini(queue.size(), LOOKS_AHEAD):
		var line: BattleNarrationLine = queue[index]
		if line.actor_id.is_empty() or line == last:
			return null
		if index > 0 and not waiting.has(line.actor_id) and _is_plain(line) and not BattleSounds.mine(line, player_id) and not held.call(line):
			var blow: BattleNarrationLine = _blow_about(queue, index)
			if blow == null or (_is_plain(blow) and not BattleSounds.mine(blow, player_id) and not waiting.has(blow.actor_id) and not waiting.has(blow.target_id) and not held.call(blow)):
				return line
		for id: StringName in [line.actor_id, line.target_id, line.art_target]:
			if not id.is_empty():
				waiting[id] = true
	return null


static func _is_plain(line: BattleNarrationLine) -> bool:
	return not line.is_special and not line.in_special and line.cue.is_empty() and line.art.is_empty()


## The blow the line at `index` tells of, or that its words lead up to (null: they come after one).
static func _blow_about(queue: Array[BattleNarrationLine], index: int) -> BattleNarrationLine:
	var who: StringName = queue[index].actor_id
	for next: int in range(index, queue.size()):
		var line: BattleNarrationLine = queue[next]
		if line.has_blow:
			return line if line.actor_id == who or line.target_id == who else null
		if line.actor_id != who:
			break
	return null


## The fight's lines are all told and the last blow has landed: how it ended (the stamp and its thud
## come with the blow or after it, never before).
func _settle_when_landed() -> void:
	if _final_cards and _line_queue.is_empty() and not scene_show.on_its_way():
		_settle_final_cards()


## Whose bars wait: those a blow not told yet, or on its way, is going to hurt.
func _owe_blows() -> void:
	var ids: Dictionary[StringName, bool] = {}
	for line: BattleNarrationLine in _line_queue:
		if BattleHud.hurts(line):
			ids[line.target_id] = true
	if scene_show.on_its_way():
		for id: StringName in scene_show.landing_on():
			ids[id] = true
	hud.blows_due(ids)


func _settle_final_cards() -> void:
	_final_cards = false
	scene_show.lines_told(true)
	for plate: BattleHudPlate in [hud.mine, hud.theirs]:
		var left: CharacterResourceState = null if plate.who == null else _session.encounter_vitality(plate.who.participant_id)
		if left != null:
			plate.show_final(left)
	# 群战: everyone's bar, and who lies there now.
	for value: BattleParticipantProjection in _projection.participants():
		var fell: String = _final_fallen(value.participant_id)
		hud.crowd.show_final(value.participant_id, _session.encounter_vitality(value.participant_id), 0 if fell.is_empty() else 2 if fell == tr(BattleWords.STAMP_DEAD) else 1)
	_show_end_stamp()
	if _holding():
		var feel: FeelDefinition = GameContent.catalog().pacing().feel
		# The bars' fall and the stamp's slam (the last blow's damage number may still be fading:
		# waiting for it too would lengthen the closing the stamp's 0.6 s sets).
		_still_left = maxf(feel.bar_tween_seconds, feel.end_stamp_seconds if end_stamp.visible else 0.0)
		# The hold lasts past it: the autosave's capture comes on the session's next frame.
		_hold_left = maxf(_hold_left, _still_left + STILL_TAIL_SECONDS)


## 倒 / 亡 for one as the finished fight left them (the fight's last blow felled them after
## the last look at it): "" standing.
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
			return tr(BattleWords.STAMP_DEAD)
		CharacterRuntimeLifeStatus.Value.UNCONSCIOUS:
			return tr(BattleWords.STAMP_UNCONSCIOUS)
	return ""


## DECISIONS「战斗演出」: the line told now plays on the cards it concerns (the attacker's
## title, the one hit's float, flash, shake and the bar stepping down). 战斗拍数 C: and in the
## scene (BattleSceneShow) and the sounds (BattleSounds), the same frame; a blow that fells
## its target is told as fatal (the hit-stop, the drum, the camera's last move).
## (`aside`: told before its turn, line_aside(): the beat at the head goes on after it as if it had not been.)
func _show_line(line: BattleNarrationLine, aside: bool = false) -> void:
	if line == _choice_line:
		_choice_line = null
		if _choice_told_for < 0.0:
			_choice_told_for = 0.0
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
	if line.has_blow and not aside and _starts_beat(line) and not (line.actor_id == _projection.player_id and _projection.manual):
		# The beat landing: the player's own beat clapped when its button was pressed.
		sounds.play(BattleSounds.CLAPPER)
	if line.has_blow and not aside:
		_last_beat = [line.actor_id, line.beat_index]
	# 战斗演出 C (DECISIONS「战斗演出 C」): the move's name over the attacker's head — only for the
	# player's own blows, those at them, a felling blow and a special's opening. Others' blows
	# sound thinner.
	var mine: bool = BattleSounds.mine(line, _projection.player_id)
	if mine or fatal or line.is_special:
		# A special's line (its opening, or its first blow when the blow comes first) carries its
		# name, in gold; any other blow its move's.
		if line == _special_bannered:
			# Its name is written over the fight already.
			_special_bannered = null
		else:
			move_titles.show_title(_voxel_view(), line, line.special_title if line.is_special else line.move, line.is_special, mine)
	scene_show.play_line(line, fatal, mine)
	var heard: Callable = sounds.play_all.bind(BattleSounds.for_line(line, fatal, false, mine, scene_show.rings(line)), BattleSounds.priority_of(line, fatal, _projection.player_id))
	# 打斗动作: heard as the blow lands, not as it sets off.
	scene_show.at_landing(heard)


## 战斗拍数 E (DECISIONS「战斗拍数 E · 重招」): what a 重 left behind — 失衡 over the one it threw
## off balance (red, with the seal's thud), 露空 over the one it left open (pale blue); the scene
## plays the reel or the lurch. (The card's plan seals already show the next beat by the time the
## line is told: the lost beat is not struck there.)
func _show_heavy_aftermath(line: BattleNarrationLine) -> void:
	var staggered: bool = line.cue == BattleNarrationLine.CUE_STAGGER
	# (Its own blow has landed: it waits for nobody else's.)
	var due: bool = scene_show.aftermath_due(line)
	scene_show.play_line(line)
	# TRANSLATORS: over the head of one a 重 move threw off balance (they lose their next move); two or three characters.
	var word: String = tr("失衡")
	if not staggered:
		# TRANSLATORS: over the head of one whose 重 move missed and left them open; two or three characters.
		word = tr("露空")
	move_titles.show_word(_voxel_view(), line.actor_id, word, BattleMoveTitles.STAGGER_COLOUR if staggered else BattleMoveTitles.EXPOSED_COLOUR)
	if staggered and due:
		sounds.play(BattleSounds.SEAL)
	elif staggered:
		scene_show.at_landing(sounds.play.bind(BattleSounds.SEAL))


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
	var target: Vector3 = scene_show.blow_point(line.target_id)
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
				_departed_falls[id] = BattleWords.STAMP_UNCONSCIOUS
			CombatLifecycleAnnouncement.DEAD:
				_departed_falls[id] = BattleWords.STAMP_DEAD
			CombatLifecycleAnnouncement.REVIVE:
				_departed_falls.erase(id)


## The 胜 / 败 stamp over the fight once its last lines are told (the end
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
	# Over the middle of the band the fighters stand in.
	var screen: Vector2 = get_viewport_rect().size
	var band: Rect2 = BattleHud.band(true)
	end_stamp.global_position = Rect2(band.position * screen, band.size * screen).get_center() - end_stamp.size * 0.5
	end_stamp.modulate = Color(1, 1, 1, 0)
	end_stamp.scale = Vector2.ONE * STAMP_SLAM_FROM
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
			return TranslationServer.translate(BattleWords.FLOAT_DODGE)
		CombatAttackResult.Outcome.PARRY:
			return TranslationServer.translate(BattleWords.FLOAT_PARRY)
	return ("−%d" % blow.damage) if blow.has_damage else TranslationServer.translate(BattleWords.FLOAT_NOTHING)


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
		_restore_speed()
		# What 连战 was at in the last fight is over with it: this one opens on 开战.
		_flow_ran = false
		_settling = false
		_taken_over = false
		if not _projection.active:
			_flow.clear()
			hud.deck.set_flow("")
		_strengths.clear()
		_namesakes.clear()
	if _projection.active and _read_strengths():
		_projection = BattleProjectionBuilder.build(_session, _strengths)
	_projection.number_namesakes(_namesakes)
	if changed:
		_displayed_id = _projection.encounter_id
		log_panel.close_log()
		_receipt = ""
		if _projection.active:
			if _holding():
				# A new fight before the last one's lines were done: its result now.
				_end_hold()
			log_panel.clear_entries()
			_warnings = PackedStringArray()
			_line_queue.clear()
			_told.clear()
			hud.tell("")
			_line_wait = 0.0
			special_banner.clear()
			impact_burst.clear()
			cut_in.clear()
			versus.clear()
			_give_way(false, 0.0)
			_special_for = null
			_special_bannered = null
			_shown_mode = -1
			_passed_held.clear()
			_was_awaiting = false
			_choice_line = null
			_choice_told_for = -1.0
			_hud_asked = false
			# 战斗拍数 C: the scene's show begins with the fight (the camera a little nearer).
			_last_beat = []
			_paused_for = null
			_earned_told = false
			_round_was_running = false
			var stage_view: WorldVoxelView = _voxel_view()
			scene_show.begin(stage_view, stage_view != null)
			# 战斗演出 B: the interface's parts wait hidden; the opening starts once they are laid
			# out (the next frame). 关 lays the stage at once, now.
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
			scene_show.end()
			_close_opening()
	var entries: Array[BattleFeedbackProjection] = []
	if _session.is_initialized():
		entries = _reader.read_new(_session.combat_encounter_coordinator(), _projection)
	if not _projection.active:
		return
	# The opening's warnings, and those of anyone who turns on the player later (roar.c).
	_warnings = PackedStringArray(_session.combat_encounter_coordinator().opening_warnings(_projection.encounter_id))
	_show_mode(_projection.mode)
	# A fight that could not end says so where the report stands, and stays.
	hud.notice = tr(STUCK_NOTICE) if _projection.completion_outcome >= 0 else ""
	# On the mode word's hover: the fight's line, who means to kill, why the last order was not taken.
	var hover := PackedStringArray()
	var motto: String = BattleModeLook.of(_projection.mode).motto
	if not motto.is_empty():
		hover.append(tr(motto))
	hover.append_array(_warnings)
	if not _receipt.is_empty():
		hover.append(_receipt)
	hud.set_mode_hint(hover)
	# The round's lines first: its blows wait on the bars until they are told.
	if not entries.is_empty():
		log_panel.append_entries(entries)
		# 战斗拍数 B: the frame's entries are queued as one, so later beats of one actor told
		# together fold (fold_beats), each entry still whole in the log.
		_queue_lines(_lines_of(entries))
	elif changed:
		hud.tell("")
	_present_participants()
	var others: Array[StringName] = _choice_ids()
	others.erase(_shown_choice_id(others))
	hud.target_hints.set_hints([[[&"battle_target_previous", &"battle_target_next"], tr("换目标")]] if not others.is_empty() else [])
	hud.deck.eye_refund = AstralVisionSpell.closing_refund(_session.player_runtime().state, GameContent.catalog())
	hud.foe_wanted = _foe_shown()
	hud.present(_projection, _flow)
	_present_flow()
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
	# The last blow can consume or knock away a weapon without another active projection.
	hud.mine.bust = shared.player_bust()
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
	_settle_when_landed()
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
	# 战斗演出 C: the names over heads, over the interface (a head near a plate still shows its
	# name; it stays a moment and goes).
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
	end_stamp = Label.new()
	end_stamp.name = "EndStamp"
	end_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_stamp.visible = false
	end_stamp.rotation = deg_to_rad(-8.0)
	# 界面重做 4: 胜 / 败 in the title's brush hand (the face and size are put on with the words).
	end_stamp.add_theme_color_override("font_color", STAMP_RED)
	end_stamp.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.08, 0.9))
	end_stamp.add_theme_constant_override("outline_size", 8)
	add_child(end_stamp)
	scene_show = BattleSceneShow.new()
	scene_show.impact.connect(_show_impact)
	scene_show.contact.connect(func(line: BattleNarrationLine, at: Vector2, way: Vector2, seconds: float) -> void: impact_burst.contact(line, at, way, seconds, scene_show.crossed(line.target_id)))
	scene_show.name = "SceneShow"
	add_child(scene_show)
	opening = BattleStageOpening.new()
	opening.name = "StageOpening"
	opening.finished.connect(_opening_finished)
	add_child(opening)
	sounds = BattleSounds.new()
	sounds.name = "Sounds"
	add_child(sounds)
	_build_hud()
	log_panel = BattleLogPanel.new()
	log_panel.name = "CombatLog"
	log_panel.closed.connect(_focus_battle)
	add_child(log_panel)
	# Over the screen while it holds a finished fight's last lines: nothing is pressed then.
	_hold_shield = Control.new()
	_hold_shield.name = "EndHoldShield"
	_hold_shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hold_shield.mouse_filter = Control.MOUSE_FILTER_STOP
	_hold_shield.visible = false
	_hold_shield.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			skip_hold())
	add_child(_hold_shield)


## The fight's interface (BattleHud), under the names over heads and everything written across
## the fight: what is pressed on it comes here.
func _build_hud() -> void:
	hud = BattleHud.new()
	hud.view_of = _voxel_view
	hud.titles = move_titles
	hud.portrait_of = _portrait_of
	hud.deck.catalog = action_catalog
	hud.deck.confirm_text = _question_for
	hud.deck.action_requested.connect(_submit_action)
	hud.deck.cancel_requested.connect(_cancel_action)
	hud.deck.enforce_requested.connect(_enforce)
	hud.deck.move_requested.connect(_choose_move)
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
	move_child(hud, _shade.get_index() + 1)




func _apply_metrics(metrics: SafeAreaMetrics) -> void:
	if metrics != null:
		log_panel.apply_metrics(metrics)








































## The opening, plates and specials share the player's dressed bust with the world HUD.
## A final special may still be playing after the active projection has cleared.
func _portrait_of(id: StringName, hostile: bool) -> Texture2D:
	if _session == null or not _session.is_initialized():
		return null
	if id == _session.player_runtime().character_id:
		return _session.shared_ui().player_bust()
	var map: WorldMapController = _active_map()
	var npc: NpcRuntimeState = map.find_resident_npc(id) if map != null else null
	if npc == null:
		return null
	return PersonPortraits.bust(PersonPortraits.npc_id(npc, _session), "angry" if hostile else PersonPortraits.expression(npc))








## Who is in the fight — the player first, then those on the player's side (the soldier they
## called), then the others, each group in the fight's order — and the scene told of them.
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
	# A blow's 气 shows once its line is told (DECISIONS「手感」).
	var told: bool = _line_queue.is_empty()
	_forget_passed(values)
	# 战斗拍数 C: where the figures stand (close or apart), and home again between rounds.
	var stances: Array = []
	for value: BattleParticipantProjection in values:
		stances.append([value.participant_id, value.current_target_id, value.close, String(value.weapon_skill), String(value.school)])
	# Preserve the weapon of an outstanding blow through its release. The
	# equipment slots can already reflect the outcome of the entire round.
	var still_acting: bool = not told or scene_show.on_its_way() or scene_show.blows_playing()
	scene_show.settle(stances, _projection.player_id if still_acting else &"")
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














## The report's one line: the newest, in its short form (DECISIONS「战斗界面」: ES2's own line
## is in the 战斗记录).
func _tell_hud(lines: Array[BattleNarrationLine]) -> void:
	if lines.is_empty():
		hud.tell("")
		return
	var line: BattleNarrationLine = lines.back()
	var shown: BattleNarrationLine = BattleNarrationLine.new(line.summary, -1, line.color) if line.has_summary else line
	hud.tell(_fitted(shown, hud.report, hud.report.size.x).rich_text(), _reader.opened_with(line))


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




## 战斗演出 A (DECISIONS「战斗演出 A」): the shade in `mode`'s look (a 切磋 that turns into a 死斗
## changes with it; the mode's word is the interface's own).
func _show_mode(mode: int) -> void:
	if mode == _shown_mode:
		return
	# A 切磋 that turns 死斗 mid-fight: the stage restained and the shade deepening with it.
	var turned: bool = _shown_mode >= 0 and BattleModeLook.friendly(_shown_mode) and not BattleModeLook.friendly(mode)
	_shown_mode = mode
	var look: BattleModeLook = BattleModeLook.of(mode)
	if _shade_tween != null and _shade_tween.is_valid():
		_shade_tween.kill()
	if turned:
		opening.restyle(mode)
		_shade_tween = create_tween()
		_shade_tween.tween_property(_shade, "color", look.scrim, BattlePace.real_seconds(GameContent.catalog().pacing().feel.arena_restyle_seconds) * 0.7)
	else:
		_shade.color = look.scrim


## 战斗演出 B: the interface's parts as the opening slides them in — [part, from offset, delay share].
func _slide_parts() -> Array:
	return hud.slide_parts()


## The opening (战斗演出 B), once the panel is laid out: the fighters where their bodies stand,
## the band between the cards and the panel, the parts to slide; under 自动 the short one.
func _start_opening() -> void:
	var map := _active_map()
	var sides: Array = _fighters(map)
	opening.open(_voxel_view(), map, sides[0], _projection.player_id, sides[1], _projection.mode, _stage_band(), _slide_parts(), _projection.turns_offered and not _projection.manual)
	# 打斗动作: the places are known now: two alone with short weapons stand nearer than them.
	_present_participants()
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
	var seal: Color = look.accent if BattleModeLook.friendly(_projection.mode) else BattleHudPaint.RED
	var title_at: Vector2 = versus.get_global_transform().affine_inverse() * hud.emblem_center()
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


## The share of the screen where the fighters should stand while a move is chosen: (left, top)
## to (right, bottom), battle_stage.json `hud.band`.
func _stage_band() -> Rect2:
	return BattleHud.band(false)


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
	var camera_data: Dictionary = BattleLens.data()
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
	return _given_way or _faded > 0.0 or not _line_queue.is_empty() or scene_show.blows_playing() or hud.filling()




## 新手提示 B: the big button beside the moves while it reads 开战, 继续 or 接管, or null (no 连战 in
## this fight; or every beat waits for the player, 逐拍手动, and it reads 连战).
func flow_button() -> Button:
	return hud.deck.flow_button if _flow.available and not _flow.manual else null




func choice_shown() -> bool:
	return hud.asks_downed() and is_visible_in_tree()






## The band the fighters stand in while the blows are told (the tiles sunk): `hud.show_band`.
func _show_band() -> Rect2:
	return BattleHud.band(true)


func _set_faded(share: float) -> void:
	if is_equal_approx(share, _faded):
		return
	_faded = share
	hud.set_way(share)




## The fight's screen goes: its opening is shut wherever it stands. The interface's
## parts are no container's, so nothing would put them home after a slide cut short: they are
## laid out again.
func _close_opening() -> void:
	opening.close()
	_drop_pending_opening()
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
		if not _alone(key):
			return
		if key.keycode < KEY_1 or key.keycode > KEY_8:
			return
		var number: int = key.keycode - KEY_1 + 1
		if not hud.deck.press_number(number):
			return
	else:
		return
	get_viewport().set_input_as_handled()


## Whether `key` is pressed by itself: with Ctrl, Alt, Shift or the system key held it is
## another's shortcut — unless that is the key held to read the moves' names (NAMES_ACTION, Alt
## as shipped) and it is reading them: then the tiles just read are ordered as ever.
static func _alone(key: InputEventKey) -> bool:
	var held: int = key.get_modifiers_mask() & (KEY_MASK_CTRL | KEY_MASK_ALT | KEY_MASK_SHIFT | KEY_MASK_META)
	if held != 0 and Input.is_action_pressed(BattleHud.NAMES_ACTION):
		for event: InputEvent in InputMap.action_get_events(BattleHud.NAMES_ACTION):
			var reads := event as InputEventKey
			if reads != null:
				held &= ~int(MODIFIERS.get(reads.keycode if reads.keycode != KEY_NONE else reads.physical_keycode, 0))
	return held == 0


## Those Q / E and the plates step through, in the cards' order: the ones the player can
## target and those waiting on 了结 / 放过 (picking one of them brings their panel back).
func _choice_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in _shown_participants:
		var value: BattleParticipantProjection = _projection.participant(id)
		if value != null and id != _projection.player_id and (value.targetable or value.knockout != null):
			ids.append(id)
	return ids


## 群战: the one of the other side the right plate shows — one waiting on 了结 / 放过 (unless
## the player picked another since they fell), else the current target (&"": the plate's own rule).
func _foe_shown() -> StringName:
	for value: BattleParticipantProjection in _projection.participants():
		if value.hostile_to_player and value.knockout != null and not _passed_held.has(value.participant_id):
			return value.participant_id
	return _projection.focused_target_id


## Who the right plate stands for among `ids`: the one held it shows, else the current target.
func _shown_choice_id(ids: Array[StringName]) -> StringName:
	var plate: BattleParticipantProjection = _projection.participant(_foe_shown())
	return plate.participant_id if plate != null and plate.knockout != null and ids.has(plate.participant_id) else _projection.focused_target_id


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
	hud.foe_wanted = _foe_shown()
	hud.present(_projection, _flow)


## The right plate goes to `id`; the others waiting on 了结 / 放过 give it up (their marks
## still show them fallen; picking them back brings their choice back).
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
	_receipt = tr("换目标：%s") % BattleFeedbackReader.target_reason(result.code)
	if result.code == CombatTargetResult.Code.CHANGED or result.code == CombatTargetResult.Code.UNCHANGED:
		_pass_others(id)
	else:
		# Why it was not taken, where the player looks (the mode word's hover holds it too).
		_tell_refusal(_receipt)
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
	# 逃跑 and 投降 stand behind 「…」 and ask first (DECISIONS「战斗界面 · 图画」: what costs the
	# player is never one press on a picture).
	if id == CombatFleeTacticalPolicy.ACTION_ID:
		return PackedStringArray([tr(FLEE_QUESTION), "逃跑"])
	if id == CombatSurrenderTacticalPolicy.ACTION_ID:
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
	_receipt = tr("下令：%s") % BattleFeedbackReader.reason(result.code)
	_tell_tactical_refusal(result)
	intent_received.emit(result)


## An order refused before the fight took it (no sequence: no 「你无法……」 line will tell it).
func _tell_tactical_refusal(result: CombatTacticalResult) -> void:
	if not result.accepted() and result.code != CombatTacticalResult.Code.CANCELLED and result.sequence == 0:
		_tell_refusal(_receipt)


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
		scene_show.spare(_session.player_runtime().character_id, id)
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
	# The fight waits on 了结 / 放过 and nobody else is there to strike: a move would go
	# nowhere — the question said again, its buttons calling for the eye. With someone still
	# standing the move goes on: the fight turns it on them.
	if _awaiting_choice():
		_tell_choice()
		return
	if _session.combat_encounter_coordinator().choose_attack(action_id):
		_flow.ordered(automatic)
		sounds.play(BattleSounds.CLAPPER)
		# 飞牌盖印 (战斗观感 C): the move's tile flies onto the player's beats and is stamped there.
		if not automatic:
			hud.fill_beat(action_id)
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


## The buttons told now (also as the fight comes to wait or a choice is made, wherever the refresh
## runs from: the focus never reaches 「放过」 before its buttons know to hold the key).
func _push_ready() -> void:
	hud.confirm_ready = _confirm_ready()


## The question in the strip (after the lines still to tell); the buttons pulse as it is told.
func _tell_choice() -> void:
	_withdraw_choice()
	_choice_line = BattleNarrationLine.new(tr(CHOOSE_FIRST))
	_queue_lines([_choice_line])


## 了结 / 放过 under the other's plate in the keys' and pad's way: left and right between them,
## down to the first tile, the tiles' up to 「放过」; the focus given to 「放过」 once as the choice
## comes while nobody is left to strike (`newly`: the fight just came to wait so; buttons shown
## earlier while someone still stood get it then too).
func _wire_choice(awaiting: bool, newly: bool) -> void:
	var asked: bool = hud.asks_downed()
	hud.deck.wire_above(hud.spare_button if asked else null)
	var first: Button = _first_battle_button()
	for button: Button in [hud.finish_button, hud.spare_button]:
		# No move and no order: down stays.
		button.focus_neighbor_bottom = button.get_path_to(first if first != null else button)
	var fresh_ask: bool = asked and (not _hud_asked or newly)
	_hud_asked = asked
	if fresh_ask and awaiting and is_visible_in_tree() and not log_panel.visible and not _asking() and not get_tree().paused:
		hud.spare_button.grab_focus()


# TRANSLATORS: the battle's report line, when the player picks a move while one who fell waits on their choice (the two buttons stand under the other's portrait at the top right of the screen).
const CHOOSE_FIRST: String = "对手倒下了，先在右上角选「了结」或「放过」。"
# TRANSLATORS: where the battle's report stands, when a fight could not come to its end (a fault; the screen stays readable).
const STUCK_NOTICE: String = "战斗无法正常结束，不会自动重试。"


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


## The key or the pad's button of `action` on the input in use, as the tips write one (【Y】);
## "" on touch, or bound to none.
static func _key_of(action: StringName) -> String:
	var glyph: InputGlyphs.Glyph = InputGlyphs.glyph_for(action)
	var name: String = "" if glyph == null else InputGlyphs.shown_name(glyph)
	return "" if name.is_empty() else TranslationServer.translate("【{key}】").format({"key": name})


## 「战」 as the fight stands (开战 / 继续 / 接管 / 连战), and what the small medals round it say.
func _present_flow() -> void:
	_settle_flow()
	var label: String = ""
	var stops: bool = false
	if _flow.available and _projection.completion_outcome < 0 and not _awaiting_choice() and _flow.reason not in [&"blocked", &"held"]:
		if _flow.manual and not _flow.takeover:
			label = tr("连战")
		elif _flow.running or _flow.takeover or _settling:
			label = tr("接管")
			stops = true
		else:
			label = tr("继续") if _flow.started else tr("开战")
	# TRANSLATORS: hover of the battle's mode medal while the exchange goes on by itself (连战) and stops at what matters (关键时停).
	hud.deck.mode_hint = tr("关键时停：连战替你一拍拍打下去，遇险、得拍、换对手时停下来等你。点一下改成「逐拍手动」，每一拍都等你选招。") if not _flow.manual else tr(
		# TRANSLATORS: hover of the battle's mode medal while every move waits for the player's choice (逐拍手动).
		"逐拍手动：每一拍都等你选招。点一下改成「关键时停」，由连战替你一拍拍打下去，遇险、得拍、换对手时停下来等你。")
	hud.deck.speed_hint = "%s\n%s" % [tr("战斗速度"), [tr("慢速"), tr("常速"), tr("快速")][BattlePace.speed]]
	hud.deck.log_hint = tr("战斗记录") + _key_of(&"battle_log")
	hud.deck.back_key = _key_of(&"battle_back")
	hud.deck.set_flow(label, not _flow.takeover and not _taken_over and (_flow.running or _flow.waiting), stops)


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
	_receipt = tr("下令：%s") % BattleFeedbackReader.reason(result.code)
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
	_receipt = tr("取消：%s") % BattleFeedbackReader.reason(result.code)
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
	# Waiting on 了结 / 放过 with nobody to strike: 「放过」.
	if _awaiting_choice() and hud.asks_downed():
		hud.spare_button.grab_focus()
		return
	# No move and no order: 「放过」 if asked, 战斗记录 last.
	var tile: Button = _first_battle_button()
	# (One with no order of their own yet, while the blows are told: the keys have no place until the
	# next hand brings the moves back — on 战斗记录 they would stay there.)
	if tile == null and _projection.manual and not _projection.waiting and not hud.deck.move_order().is_empty() and not hud.asks_downed():
		return
	if tile == null:
		tile = hud.spare_button if hud.asks_downed() else hud.deck.log_button
	if tile != null:
		hud.deck.focus_quietly(tile)


## 等你出招: the first move (DECISIONS「战斗界面」), else the first quick action (null: neither).
func _first_battle_button() -> Button:
	var tile: Button = hud.deck.first_move_button() if _projection.waiting and _projection.manual else null
	return tile if tile != null else hud.deck.first_action_button()


## The deck asks about an order now; has a list of them open; its question.
func _asking() -> bool:
	return hud.deck.is_asking()


func _menu_open() -> bool:
	return hud.deck.menu_open()


func _prompt() -> ConfirmPrompt:
	return hud.deck.prompt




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
