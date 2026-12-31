class_name BattleHud
extends Control

## 战斗界面重做 (DECISIONS「战斗界面 · 图画」): a fight's interface, in pictures. Two plates at
## the top (the player's, the one fought), the deck at the foot, two sheets on the scene
## (BattleHudLayer) and, when more than two fight, the others' bars and faces between them
## (BattleHudCrowd). The controller presents it from the fight's projection and takes what is
## pressed on it.
##
## Words stand in five places only (计划一): the pointed thing's name and its slip, the names
## and numbers over heads (the fight's own), the two names and the mode's word, the choices of
## life and death, and the one line of the report.

signal finish_requested(participant_id: StringName)
signal spare_requested(participant_id: StringName)
## One of the other side was clicked (群战): the controller's to make the target, or to bring
## their choice to the plate.
signal target_requested(participant_id: StringName)

const Person := preload("res://presentation/voxel/actors/voxel_person.gd")
const CANVAS := BattleHudPaint.CANVAS
## The report's line on the deck's canvas (it goes down with the tiles as they sink).
const REPORT_BOX := Rect2(260, 536, 760, 30)
## The mode's word at the top middle, with its round number (what its hover covers).
const EMBLEM_BOX := Rect2(530, 10, 220, 82)
## How far the tiles have sunk when the seal over the head and a stop's marks go away.
const QUIET_FROM: float = 0.3
## Held: every tile has its name written on it (按键一览「战斗：按住看招名」).
const NAMES_ACTION: StringName = &"battle_names"

var mine: BattleHudPlate
var theirs: BattleHudPlate
var deck: BattleHudDeck
var under: BattleHudLayer
var crowd: BattleHudCrowd
var over: BattleHudLayer
var card: BattleMoveCard
## The keys' and the pad's place on the mode's word, up from the deck: what its hover says then stands
## under it (FocusTip). It takes no pointer: the hover is _emblem_tip's.
var emblem_spot: BattleHudPlate.Tip
var report: RichTextLabel
var downed: PanelContainer
var downed_note: Label
var finish_button: Button
var spare_button: Button
## 群战: the keys that step the target, under the other's plate (the controller gives them).
var target_hints: InputHintRow
var _hint_bed: PanelContainer
var _hint_row := Vector3(-1, -1, -1)
## Whether 了结 / 放过 take the confirm key now (the controller sets it each frame).
var confirm_ready: bool = true
var now: float = 0.0
var k: float = 1.0
## () -> WorldVoxelView: the map the fight stands on.
var view_of: Callable
## (participant id, hostile) -> Texture2D: a fighter's face.
var portrait_of: Callable
## The fight's own names of the moves over the heads: the 起手印 gives way to one over its head.
var titles: BattleMoveTitles
## The one of the other side the controller wants on the right plate (one held for 了结 / 放过
## before the target: BattlePresentationController._foe_shown()); &"": the plate's own rule.
var foe_wanted: StringName = &""
## A line that stays in the report's place whatever is told (a fight that could not end): "" none.
var notice: String = "":
	set(value):
		if value != notice:
			notice = value
			tell(value)
var _projection: BattlePresentationProjection
var _flow: CombatBattleFlow
var _foe_id: StringName = &""
var _my_head: Variant = null
var _aimed: StringName = &""
var _seen_spent: int = -1
var _seen_round: int = -1
var _told_at: float = -99.0
## How long the line stays, and whether it was said as the fight began: such a one is told once and
## matters (a blade in a 切磋, who means to kill), so it stays longer, and what stands in its
## place meanwhile (a pointed tile's name) takes none of its time.
var _told_for: float = 0.0
var _told_opening: bool = false
var _told: String = ""
var _way: float = 0.0
var _held_confirm: bool = false
var _seal_tip: BattleHudPlate.Tip
var _emblem_tip: BattleHudPlate.Tip
var _downed_id: StringName = &""
var _downed_pulse: Tween
var _faces: Dictionary[StringName, Texture2D] = {}


func _init() -> void:
	name = "BattleHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	under = BattleHudLayer.new()
	under.name = "Under"
	add_child(under)
	# (Under the crowd: one whose head stands behind the fight's name is still picked by a click.)
	_emblem_tip = BattleHudPlate.Tip.new()
	_emblem_tip.name = "ModeTip"
	add_child(_emblem_tip)
	emblem_spot = BattleHudPlate.Tip.new()
	emblem_spot.name = "ModeSpot"
	emblem_spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"focus_neighbor_left", &"focus_neighbor_right", &"focus_neighbor_top", &"focus_neighbor_bottom"]:
		emblem_spot.set(side, NodePath("."))
	emblem_spot.focus_entered.connect(_present_spot)
	add_child(emblem_spot)
	crowd = BattleHudCrowd.new()
	crowd.head_of = _seated_head
	crowd.feet_of = _feet_of
	crowd.target_requested.connect(func(id: StringName) -> void: target_requested.emit(id))
	add_child(crowd)
	_seal_tip = BattleHudPlate.Tip.new()
	_seal_tip.name = "IntentTip"
	_seal_tip.visible = false
	add_child(_seal_tip)
	mine = BattleHudPlate.new()
	mine.name = "Mine"
	add_child(mine)
	theirs = BattleHudPlate.new()
	theirs.name = "Theirs"
	theirs.right = true
	add_child(theirs)
	report = RichTextLabel.new()
	report.name = "Report"
	report.bbcode_enabled = true
	report.scroll_active = false
	report.autowrap_mode = TextServer.AUTOWRAP_OFF
	report.mouse_filter = Control.MOUSE_FILTER_IGNORE
	report.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	report.size = REPORT_BOX.size
	report.modulate.a = 0.0
	report.add_theme_font_size_override("normal_font_size", 18)
	report.add_theme_constant_override("outline_size", 6)
	report.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.92))
	report.add_theme_color_override("default_color", BattleHudPaint.LIGHT)
	add_child(report)
	deck = BattleHudDeck.new()
	deck.name = "Deck"
	deck.target_requested.connect(func(id: StringName) -> void: target_requested.emit(id))
	add_child(deck)
	over = BattleHudLayer.new()
	over.name = "Over"
	over.over = true
	add_child(over)
	_build_downed()
	# The keys that step the target, on a wash of ink (the ground under them may be pale stone).
	_hint_bed = PanelContainer.new()
	_hint_bed.name = "TargetHintBed"
	_hint_bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wash := StyleBoxFlat.new()
	wash.bg_color = Color(BattleHudPaint.INKED, 0.62)
	wash.set_corner_radius_all(3)
	wash.content_margin_left = 8.0
	wash.content_margin_right = 8.0
	wash.content_margin_top = 3.0
	wash.content_margin_bottom = 3.0
	_hint_bed.add_theme_stylebox_override("panel", wash)
	add_child(_hint_bed)
	target_hints = InputHintRow.new()
	target_hints.name = "TargetHints"
	target_hints.alignment = FlowContainer.ALIGNMENT_END
	_hint_bed.add_child(target_hints)
	card = BattleMoveCard.new()
	card.name = "MoveSlip"
	add_child(card)


func _ready() -> void:
	resized.connect(layout)
	layout()


## Where the parts stand in a window of this size: the plates at the top corners, the deck at
## the foot's middle, each drawn at `k` of its 1280×720 canvas.
func layout() -> void:
	var area: Vector2 = size
	if area.x <= 0.0 or area.y <= 0.0:
		return
	k = minf(1.0, minf(area.x / CANVAS.x, area.y / CANVAS.y))
	var middle: float = (area.x - CANVAS.x * k) * 0.5
	for part: Control in [mine, theirs, deck]:
		part.scale = Vector2(k, k)
	mine.position = Vector2.ZERO
	theirs.position = Vector2(area.x - CANVAS.x * k, 0.0)
	deck.position = Vector2(middle, area.y - CANVAS.y * k)
	for sheet: BattleHudLayer in [under, over]:
		sheet.k = k
		sheet.canvas_at = Vector2(middle, 0.0)
	crowd.k = k
	report.scale = Vector2(k, k)
	downed.scale = Vector2(k, k)
	_hint_bed.scale = Vector2(k, k)
	_emblem_tip.position = Vector2(middle, 0.0) + EMBLEM_BOX.position * k
	_emblem_tip.size = EMBLEM_BOX.size * k
	_place_report()
	_place_downed()


## The parts the opening slides in: [control, where from, when (a share of the slide)].
func slide_parts() -> Array:
	return [[mine, Vector2(-80, 0), 0.0], [theirs, Vector2(80, 0), 0.0], [deck, Vector2(0, 60), 0.3]]


# ---------------------------------------------------------------- what is shown

func present(p: BattlePresentationProjection, flow: CombatBattleFlow) -> void:
	var fresh: bool = _projection == null or p == null or _projection.encounter_id != p.encounter_id
	_projection = p
	_flow = flow
	if p == null:
		return
	if fresh:
		_faces.clear()
		_seen_spent = -1
		_seen_round = -1
		_aimed = &""
		# (The report's line is the controller's to clear: a fight's opening words are told
		# before its first look comes here.)
		over.clear()
		under.clear()
		card.put_away()
		mine.forget()
		theirs.forget()
	var me: BattleParticipantProjection = p.participant(p.player_id)
	var foe: BattleParticipantProjection = _foe_of(p)
	_foe_id = &"" if foe == null else foe.participant_id
	# (Before the plate is shown: what its row of beats says when pointed at is written there.)
	var beats: CombatRoundBeats = p.player_beats
	mine.earnable = beats != null and not p.player_earn.is_empty() and p.beat_rules != null and beats.earned.size() < p.beat_rules.earned_beat_cap
	mine.earn_hint = TranslationServer.translate(CombatSchoolSkeleton.EARN_HINTS.get(p.player_earn, ""))
	mine.present(me, _face_of(me), p.player_beats, p.beat_rules, p.last_round_beats)
	theirs.present(foe, _face_of(foe), null if foe == null else foe.beats, p.beat_rules, p.last_round_beats)
	deck.basic = _basic_of(me)
	deck.names_shown = _names_wanted()
	var told: BattleFlowReason = null if flow == null else BattleFlowReason.of(p, flow)
	# (While the blows are told a stop's marks wait: they are about what to do next.)
	_present_marks(told if _way <= QUIET_FROM else null)
	deck.present(p, flow)
	var pick: BattleParticipantProjection = _stopped_for(p, told)
	deck.set_reason(told, &"" if pick == null else pick.participant_id, "" if pick == null else pick.fighter_name())
	var mode_look: BattleModeLook = BattleModeLook.of(p.mode)
	under.mode_word = tr(mode_look.title)
	under.emblem = mode_look.emblem
	under.round_number = p.round_number if p.beats_shown() else 0
	over.flight = flight_seconds()
	_present_seal(foe)
	_present_downed(foe)
	var queued: CombatQueuedAction = p.queued_action()
	crowd.present(p, _foe_id, &"" if queued == null else queued.resolved_target_id, _face_of)
	_fly_spent(p)
	_present_spot()


## The one 连战 stopped for, when the player's blows go to another and could go to them; else null.
func _stopped_for(p: BattlePresentationProjection, told: BattleFlowReason) -> BattleParticipantProjection:
	if told == null or told.who_id.is_empty():
		return null
	var aimed: StringName = p.focused_target_id if not p.focused_target_id.is_empty() else p.opening_target_id
	var foe: BattleParticipantProjection = p.participant(told.who_id)
	return foe if foe != null and foe.hostile_to_player and foe.targetable and told.who_id != aimed else null


## The mode's word as a place of the keys: there while the tiles are or 了结 / 放过 stand (not while
## blows are told or a question stands) and it has something to say; up from either, down back to
## where the keys were.
func _present_spot() -> void:
	var box: Rect2 = under.emblem_box()
	emblem_spot.position = under.canvas_at + box.position * k
	emblem_spot.size = box.size * k
	var there: bool = not emblem_spot.tooltip_text.is_empty() and (not under.quiet or asks_downed()) and not deck.is_asking()
	emblem_spot.focus_mode = Control.FOCUS_ALL if there else Control.FOCUS_NONE
	deck.wire_over(emblem_spot if there else null)
	for button: Button in [finish_button, spare_button]:
		button.focus_neighbor_top = button.get_path_to(emblem_spot if there else button)
	var back: Button = spare_button if asks_downed() else deck.way_back()
	if back != null:
		emblem_spot.focus_neighbor_bottom = emblem_spot.get_path_to(back)


## The one the right plate shows: the one the controller wants there, else the one aimed at,
## else the one the first blow would go to, else whoever of the other side is there.
func _foe_of(p: BattlePresentationProjection) -> BattleParticipantProjection:
	for id: StringName in [foe_wanted, p.focused_target_id, p.opening_target_id, _foe_id]:
		var value: BattleParticipantProjection = p.participant(id) if not id.is_empty() else null
		if value != null and value.hostile_to_player:
			return value
	for value: BattleParticipantProjection in p.participants():
		if value.hostile_to_player and value.participant_id != p.player_id:
			return value
	return null


## The one the right plate shows now (&"" none).
func foe_id() -> StringName:
	return _foe_id


func _face_of(value: BattleParticipantProjection) -> Texture2D:
	if value == null or not portrait_of.is_valid():
		return null
	# The player's portrait is already cached by outfit, which can change during a fight.
	if value.participant_id == _projection.player_id:
		return portrait_of.call(value.participant_id, value.hostile_to_player)
	if not _faces.has(value.participant_id):
		_faces[value.participant_id] = portrait_of.call(value.participant_id, value.hostile_to_player)
	return _faces[value.participant_id]


## The basic skill the player's school is used with: the picture of a move not drawn yet.
static func _basic_of(me: BattleParticipantProjection) -> StringName:
	if me == null:
		return &"unarmed"
	if not me.school.is_empty():
		var skill: SkillDefinition = GameContent.catalog().skill(me.school)
		var basic: StringName = &"" if skill == null else BattlePictures.shared().basic_of(skill)
		if not basic.is_empty():
			return basic
	return me.weapon_skill if not me.weapon_skill.is_empty() else &"unarmed"


## Every name written on its tile: while the key is held (the action NAMES_ACTION: Alt, the
## pad's left trigger), and until the newcomer has been through the tip on choosing a move.
func _names_wanted() -> bool:
	if NewcomerTips.shown and not NewcomerTips.is_learned(&"fight_move"):
		return true
	return Input.is_action_pressed(NAMES_ACTION)


## What 连战's stop is about, marked on the thing itself (the slip beside 战 names it).
func _present_marks(told: BattleFlowReason) -> void:
	var key: StringName = &"" if told == null or not told.about else told.key
	mine.mark_won = key in [&"earned", &"full"]
	mine.mark_low = key == &"low"
	# (Its mark stands on the one it is about: the plate's foe, or another of a crowd at their bar.)
	var other: bool = told != null and not told.who_id.is_empty() and told.who_id != _foe_id
	crowd.called = told.who_id if other and not key.is_empty() else &""
	crowd.called_alarm = other and told.alarm
	under.mark = &"" if other else (&"danger" if key in [&"special", &"heavy"] else (&"exposed" if key in [&"exposed", &"target"] else &""))
	var lit: Array[StringName] = []
	if key in [&"school", &"held"]:
		for id: StringName in deck.action_buttons:
			if BattleHudDeck._is_special(id):
				lit.append(id)
	elif key == BattleFlowReason.ART and _flow != null and not _flow.reminder.is_empty():
		lit.append(_flow.reminder)
	deck.lit_ids = lit


## What the tag `mine` does to `his`: 1 beats it, -1 is beaten by it, 0 neither (or one of them
## is not known).
static func verdict_of(mine: StringName, his: StringName) -> int:
	if CombatMoveTags.beats(mine, his):
		return 1
	return -1 if CombatMoveTags.beats(his, mine) else 0


## Whether `value` is out of the fight for now: fallen, dead, or held for the player's choice.
static func is_down(value: BattleParticipantProjection) -> bool:
	return value == null or value.knockout != null or value.life_status in [CombatSliceLifeStatus.Value.DEAD, CombatSliceLifeStatus.Value.UNCONSCIOUS] or value.threshold in [CharacterState.LifeThreshold.DEAD, CharacterState.LifeThreshold.UNCONSCIOUS]


## The seal of what `foe` (one with a plan) does next: [key, word, sign, tint] — `key` names
## it (a change turns the seal over), the word for the languages written in them, the sign for
## the others and for a move not read.
static func seal_face(foe: BattleParticipantProjection) -> Array:
	if foe.holds_next():
		return ["hold", BattleWords.plan_word(foe), &"sign:order.hold", BattleHudPaint.bright(CombatMoveTags.NONE)]
	if foe.beat_plan_tags[0].is_empty() and not foe.telegraph.is_empty():
		return ["special:" + foe.telegraph, BattleWords.plan_word(foe), &"sign:order.charge", BattleHudPaint.bright(BattleHudPaint.PERFORM)]
	if foe.next_move_guard:
		return ["guard", BattleWords.plan_word(foe), &"sign:stance.guard", BattleHudPaint.bright(CombatMoveTags.GUARD)]
	if not foe.next_move_known:
		return ["?", "", BattlePictures.unread_sign(), BattleHudPaint.bright(CombatMoveTags.NONE)]
	var tag: StringName = foe.beat_plan_tags[0]
	return [String(tag), BattleWords.plan_word(foe), BattlePictures.tag_sign(tag), BattleHudPaint.bright(tag)]


## What the one fought is about to do, for the seal over its head and what it says when
## pointed at (BattleWords').
func _present_seal(foe: BattleParticipantProjection) -> void:
	under.seal_wanted = not is_down(foe) and not foe.beat_plan_tags.is_empty()
	_seal_tip.tooltip_text = ""
	if not under.seal_wanted:
		return
	var face: Array = seal_face(foe)
	under.seal_key = face[0]
	under.seal_word = face[1]
	under.seal_sign = face[2]
	under.seal_tint = face[3]
	_seal_tip.tooltip_text = "\n".join(BattleWords.intent_lines(foe))


## How long a pressed tile takes to its beat (0: none — the feel's beat fill is off).
static func flight_seconds() -> float:
	if GameContent.catalog().pacing().feel.beat_fill_seconds <= 0.0:
		return 0.0
	return BattleHudPaint.seconds("flight_ms", 720.0)


## 飞牌盖印: the pressed move's tile flies to the first free beat and is stamped on it.
func fill_beat(id: StringName) -> bool:
	var slot: BattleHudDeck.Slot = deck.slot_of(id)
	var seconds: float = flight_seconds()
	if slot == null or _projection == null or seconds <= 0.0 or not deck.is_visible_in_tree() or not mine.visible:
		return false
	var key: StringName = slot.tag if slot.tag != CombatMoveTags.NONE else CombatBeatRules.COST_PLAIN
	var run: Array[int] = mine.hold(key, _projection.move_costs.get(id, 1), seconds)
	if run.is_empty():
		return false
	_seen_spent = maxi(_seen_spent, run[0] + run[1])
	over.fly(deck.tile_rect(id), mine.get_global_transform() * mine.beat_at(run[0]), slot.tag, slot.art, slot.cost, false, true)
	deck.leave(id, seconds)
	return true


## A beat spent without a press here (连战 chose): its tile flies all the same.
func _fly_spent(p: BattlePresentationProjection) -> void:
	var slots: Array[StringName] = mine.record_slots()
	var spent: int = BattleHudPlate.spent_count(slots)
	if _seen_spent < 0:
		# The first look at this fight: what is spent already lies there.
		_seen_spent = spent
		_seen_round = p.round_number
		return
	if p.round_number != _seen_round or spent < _seen_spent:
		_seen_round = p.round_number
		_seen_spent = mini(_seen_spent, spent) if spent < _seen_spent else 0
	if spent <= _seen_spent:
		return
	var first: int = _seen_spent
	_seen_spent = spent
	var slot: BattleHudDeck.Slot = deck.slot_of(p.chosen_action_id)
	var seconds: float = flight_seconds()
	var key: StringName = slots[first]
	var mine_key: StringName = &"-" if slot == null else (slot.tag if slot.tag != CombatMoveTags.NONE else CombatBeatRules.COST_PLAIN)
	if slot == null or slot.kind != BattleHudDeck.Kind.MOVE or key != mine_key or seconds <= 0.0 or _way > 0.5 or not is_visible_in_tree():
		mine.landing(first, spent - first, 0.0)
		return
	var count: int = 0
	while first + count < spent and slots[first + count] == key and count < maxi(1, slot.cost):
		count += 1
	mine.landing(first, count, seconds)
	over.fly(deck.tile_rect(slot.id), mine.get_global_transform() * mine.beat_at(first), slot.tag, slot.art, slot.cost, false, true)
	deck.leave(slot.id, seconds)


## Whether a pressed tile is still on its way.
func filling() -> bool:
	return over.flying()


## The blows are being told: the tiles sink out of their way (`share`: 0 up … 1 away).
func set_way(share: float) -> void:
	_way = clampf(share, 0.0, 1.0)
	under.quiet = _way > QUIET_FROM
	_present_spot()
	deck.set_way(_way)
	_place_report()


## The blows still to be told or to land hurt `ids`: their bars wait for them.
func blows_due(ids: Dictionary[StringName, bool]) -> void:
	for plate: BattleHudPlate in [mine, theirs]:
		plate.blow_due = plate.who != null and ids.has(plate.who.participant_id)
	crowd.blows_due = ids


## Whether `line` is a blow that takes from the 气 of the one it is at.
static func hurts(line: BattleNarrationLine) -> bool:
	return line.has_blow and line.outcome == CombatAttackResult.Outcome.HIT and line.has_damage and line.damage > 0


## A blow's moment on the screen (BattleSceneShow.contact): the bar falls and the face jolts
## with it; the player hurt, the screen's edges redden (the jolt and the red under the setting
## 受击闪红与震动); the player's move beating theirs, 克 is
## slammed between the two.
func on_contact(line: BattleNarrationLine) -> void:
	if _projection == null or not hurts(line):
		return
	if line.target_id == _projection.player_id:
		mine.struck()
		# (受击闪红与震动 off: the bar falls; no jolt, no red on the face — BattleHudPaint.jolt_of() —
		# and the screen's edges stay as they are.)
		if BattlePace.hit_flash:
			under.hurt()
		return
	crowd.struck(line.target_id)
	if line.target_id == _foe_id:
		theirs.struck()
		if line.actor_id == _projection.player_id and line.ring > 0 and under.head_shown and _my_head != null:
			over.slam((under.head + (_my_head as Vector2)) * 0.5 + Vector2(0, 46.0) * k)


## What the mode's word says when pointed at: the fight's line (点到为止 …), who means to kill
## the player (kill_ob()'s 「看起来 X 想杀死你！」, said once in the report as it happens and kept
## here), why the last order was not taken.
func set_mode_hint(lines: PackedStringArray) -> void:
	var text: String = "\n".join(lines)
	if _emblem_tip.tooltip_text != text:
		_emblem_tip.tooltip_text = text
		emblem_spot.tooltip_text = text
		_present_spot()


func mode_hint() -> String:
	return _emblem_tip.tooltip_text


## The newest line of the report, as rich text ("" none); `opening`: said as the fight began.
func tell(rich: String, opening: bool = false) -> void:
	if not notice.is_empty():
		rich = notice
	if rich == _told:
		return
	_told = rich
	report.text = "[center]%s[/center]" % rich if not rich.is_empty() else ""
	_told_at = now
	_told_opening = opening
	_told_for = BattleHudPaint.seconds("report_opening_ms", 6000.0) if opening else BattleHudPaint.seconds("report_ms", 4000.0)


## Where the mode's word stands (the opening's seal lands on it).
func emblem_center() -> Vector2:
	return under.get_global_transform() * under.emblem_center()


## The share of the screen the fighters stand in while a move is chosen, and while the blows
## are told (the tiles sunk): battle_stage.json `hud`.
static func band(told: bool) -> Rect2:
	var numbers: Array = BattleHudPaint.look().get("show_band" if told else "band", [0.05, 0.1, 0.9, 0.72 if not told else 0.78])
	return Rect2(float(numbers[0]), float(numbers[1]), float(numbers[2]), float(numbers[3]))


# ---------------------------------------------------------------- each frame

func _process(delta: float) -> void:
	if _projection == null or not is_visible_in_tree():
		return
	now += delta
	# (The bars first: the seal of the one aimed at stands on theirs.)
	crowd.quiet = under.quiet
	crowd.tick(now, delta)
	_place_heads()
	deck.names_shown = _names_wanted()
	_present_pointing()
	under.tick(now, delta)
	mine.tick(now, delta)
	theirs.tick(now, delta)
	deck.tick(now, delta)
	over.tick(now, delta)
	var aside: bool = (_way <= 0.05 and deck.pointed_slot() != null) or deck.is_asking()
	if aside and _told_opening:
		_told_at += delta
	var telling: bool = _way > 0.05 or now - _told_at < _told_for
	var hidden: bool = notice.is_empty() and (not telling or report.text.is_empty() or aside)
	under.emblem_held = emblem_spot.has_focus()
	report.modulate.a = move_toward(report.modulate.a, 0.0 if hidden else 1.0, delta * 6.0)


func _head_of(id: StringName) -> Variant:
	var rise: float = float(BattleHudPaint.look().get("head_rise", 2.15))
	var view: WorldVoxelView = view_of.call() if view_of.is_valid() else null
	var actor: Node3D = view.actors.get(id) if view != null and is_instance_valid(view) and not id.is_empty() else null
	var person: Person = actor.get_child(0) as Person if actor != null and actor.get_child_count() > 0 else null
	if person == null or person.frame == null or view.camera == null or not view.camera.is_inside_tree() or is_zero_approx(person.frame.rotation.x):
		return _over_feet(id, rise)
	# One fallen lies away from where they stood: over the middle of them.
	var flat: float = clampf(absf(person.frame.rotation.x) / (PI / 2.0), 0.0, 1.0)
	var over: Vector3 = person.frame.global_transform * Vector3(0.0, rise * lerpf(1.0, 0.5, flat), 0.0) + Vector3.UP * float(BattleHudPaint.look().get("lie_rise", 0.35)) * flat
	if view.camera.is_position_behind(over):
		return null
	return get_global_transform().affine_inverse() * view.camera.unproject_position(over)


## `id` on the screen, `rise` of the scene's units over their feet (null: not to be seen).
func _over_feet(id: StringName, rise: float) -> Variant:
	return BattleHudPaint.over_feet(view_of.call() if view_of.is_valid() else null, id, rise, self)


## 群战's marks: the head of one on the fight's stage (one never seated stands on the map under
## the stage, and wears none).
func _seated_head(id: StringName) -> Variant:
	var view: WorldVoxelView = view_of.call() if view_of.is_valid() else null
	if view == null or not is_instance_valid(view) or not view.actors.has(id) or view.placed_at(id) == null:
		return null
	return _head_of(id)


func _feet_of(id: StringName) -> Variant:
	return _over_feet(id, 0.0)


func _place_heads() -> void:
	_my_head = _head_of(_projection.player_id)
	var head: Variant = _head_of(_foe_id)
	var bar: BattleHudCrowd.Mark = crowd.mark_of(_foe_id) if crowd.crowded() else null
	if head != null and bar != null and bar.seen:
		# 群战: their bar hangs close over their hair; the seal stands on the bar.
		head = bar.at + Vector2(0.0, crowd.seal_drop() * k)
	for sheet: BattleHudLayer in [under, over]:
		sheet.head_shown = head != null
		if head != null:
			sheet.head = head
	under.covered = head != null and titles != null and titles.covers(get_global_transform() * under.seal_rect().grow(14.0 * k))
	_seal_tip.visible = head != null and under.seal_wanted and not under.quiet and not under.covered and not _seal_tip.tooltip_text.is_empty()
	if _seal_tip.visible:
		var box: Rect2 = under.seal_rect()
		_seal_tip.position = box.position
		_seal_tip.size = box.size


## What is pointed at: its price over the player's beats, the ink line to the one it is aimed
## at with what its tag does to theirs, and after a moment its slip.
func _present_pointing() -> void:
	var slot: BattleHudDeck.Slot = deck.pointed_slot()
	var pointing: bool = slot != null and deck.pointing()
	mine.preview_cost = slot.pay if pointing else 0
	mine.preview_tag = slot.tag if slot != null else &""
	var foe: BattleParticipantProjection = _projection.participant(_foe_id) if not _foe_id.is_empty() else null
	# (A move only: a 绝招 may not be aimed at them at all, and has no tag to set against theirs.)
	if pointing and slot.kind == BattleHudDeck.Kind.MOVE and under.head_shown and foe != null and foe.targetable:
		if _aimed != slot.id:
			_aimed = slot.id
			over.aim_since = now
		over.aim_from = get_global_transform().affine_inverse() * deck.aim_start(slot, get_global_transform() * under.head)
		over.aim_tag = slot.tag
		over.aim_judged = true
		over.aim_verdict = verdict_of(slot.tag, foe.next_move_tag) if foe.next_move_known and not foe.next_move_guard and not foe.next_move_tag.is_empty() else 0
	else:
		_aimed = &""
		over.aim_since = -1.0
	if slot != null and not deck.is_asking() and deck.pointed_for() >= BattleHudPaint.seconds("slip_ms", 500.0):
		_show_slip(slot, pointing)
	else:
		card.put_away()


## 招式签: everything said about a move or an order, on one slip beside its name.
func _show_slip(slot: BattleHudDeck.Slot, pointing: bool) -> void:
	var p: BattlePresentationProjection = _projection
	var title: String = slot.name
	var sub: String = ""
	var text: String = ""
	var takes: int = 0
	if slot.kind == BattleHudDeck.Kind.MOVE:
		var move: CombatActionDefinition = p.move(slot.id)
		if move == null:
			card.put_away()
			return
		sub = BattleWords.sub_line(move.tag, p.move_costs.get(slot.id, 1), p.beats_shown())
		text = BattleWords.move_tooltip(move)
	else:
		var kind: String = tr(BattleWords.EXERT) if slot.kind == BattleHudDeck.Kind.EXERT else tr(BattleWords.SPECIAL)
		sub = kind if slot.cost <= 0 else BattleWords.tag_cost(kind, slot.cost)
		text = deck.order_lines(slot.id)
		takes = slot.cost
	if pointing and slot.pay > 0:
		# What the old strip's sentence said: what is left after it, this round and the next.
		var rest: int = maxi(0, p.player_beats.remaining - mine.pending_count())
		var line: String = BattleWords.pointed_line(title, slot.pay, rest, _target_beats_left(p), takes, _links(p, slot))
		text = line if text.is_empty() else text + "\n" + line
	# At the screen's edge on the tile's side, over the name and whatever stands at the foot
	# there: the middle is the fighters', and the line to the one aimed at runs across it.
	var banner: Rect2 = deck.banner_box(slot)
	var screen: Vector2 = get_viewport_rect().size
	var wide: float = BattleMoveCard.WIDTH
	var left: bool = banner.get_center().x < screen.x * 0.5
	var foot: float = minf(deck.banner_top(slot), deck.column_top(left)) - 6.0 * k
	var middle: float = 12.0 * k + wide * 0.5 if left else screen.x - 12.0 * k - wide * 0.5
	card.show_for(Rect2(middle - 1.0, foot, 2.0, 2.0), Rect2(4.0, foot + BattleMoveCard.GAP, screen.x - 8.0, 10.0), title, sub, BattleHudPaint.bright(slot.tag), slot.why, text, 0)


## The beats the one fought still holds this round; -1 when more than one of them stands (the
## sentence then names no one) or unknown.
func _target_beats_left(p: BattlePresentationProjection) -> int:
	var hostile: int = 0
	for value: BattleParticipantProjection in p.participants():
		if value.hostile_to_player and value.available:
			hostile += 1
	var foe: BattleParticipantProjection = p.participant(_foe_id) if not _foe_id.is_empty() else null
	if hostile != 1 or foe == null or foe.beats == null:
		return -1
	return foe.beats.remaining


## 1 the move changes the player's last one and their school wins 连 by it, -1 the same move
## again, 0 the question does not arise.
static func _links(p: BattlePresentationProjection, slot: BattleHudDeck.Slot) -> int:
	if slot.kind != BattleHudDeck.Kind.MOVE or p.player_earn != CombatSchoolSkeleton.EARN_CHAIN_CHANGED_MOVE:
		return 0
	if p.player_chain_last.is_empty() or p.beat_rules == null or p.player_beats == null:
		return 0
	if p.player_beats.earned.size() >= p.beat_rules.earned_beat_cap:
		return 0
	return 1 if slot.id != p.player_chain_last else -1


# ---------------------------------------------------------------- 战报的一行

func _place_report() -> void:
	var sink: float = _way * float(BattleHudPaint.look().get("sink_px", 86.0))
	report.position = deck.position + (REPORT_BOX.position + Vector2(0, sink)) * k


# ---------------------------------------------------------------- 了结 / 放过

## One down and held for the player's choice: 了结 and 放过 under their plate, with their words
## (a choice of life and death is never a picture alone).
func _build_downed() -> void:
	downed = PanelContainer.new()
	downed.name = "Downed"
	downed.visible = false
	add_child(downed)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 4)
	downed.add_child(column)
	var row := HBoxContainer.new()
	row.name = "KnockoutChoice"
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	# Under the two: when they come to, or that 放过 sends them away (what the choice turns on).
	downed_note = Label.new()
	downed_note.name = "Note"
	downed_note.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	downed_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	downed_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	downed_note.add_theme_font_size_override("font_size", GameTheme.SMALL_SIZE)
	downed_note.add_theme_color_override("font_color", BattleHudPaint.PAPER)
	column.add_child(downed_note)
	finish_button = _choice_button(row, "FinishButton")
	finish_button.pressed.connect(func() -> void: finish_requested.emit(_downed_id))
	spare_button = _choice_button(row, "SpareButton")
	spare_button.pressed.connect(func() -> void: spare_requested.emit(_downed_id))
	finish_button.focus_neighbor_right = finish_button.get_path_to(spare_button)
	finish_button.focus_neighbor_left = finish_button.get_path_to(finish_button)
	spare_button.focus_neighbor_left = spare_button.get_path_to(finish_button)
	spare_button.focus_neighbor_right = spare_button.get_path_to(spare_button)
	for button: Button in [finish_button, spare_button]:
		button.focus_neighbor_top = button.get_path_to(button)


func _choice_button(row: HBoxContainer, node_name: String) -> Button:
	var button := BattleHudDeck.Word.new()
	button.name = node_name
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2(112, 48)
	BattleHudPaint.dress_plain(button)
	button.gui_input.connect(_hold_confirm.bind(button))
	row.add_child(button)
	return button


func _present_downed(foe: BattleParticipantProjection) -> void:
	var knockout: BattleKnockoutProjection = null if foe == null else foe.knockout
	downed.visible = knockout != null
	_downed_id = &"" if knockout == null else foe.participant_id
	if knockout == null:
		# (Only when the hint's row changed: nothing is laid out again frame after frame.)
		var row := Vector3(target_hints.get_combined_minimum_size().x, 1.0 if target_hints.visible else 0.0, float(target_hints.get_child_count()))
		if row != _hint_row:
			_hint_row = row
			_place_downed()
		return
	_hint_row = Vector3(-1, -1, -1)
	# The words are BattleWords' (退场的话: one who leaves when spared is
	# not said to come to there).
	var who: String = foe.fighter_name()
	finish_button.text = BattleWords.finish_label(knockout)
	finish_button.tooltip_text = BattleWords.finish_hover(who)
	spare_button.text = BattleWords.spare_label()
	spare_button.tooltip_text = BattleWords.spare_hover(who, knockout.leaves)
	downed_note.text = BattleWords.downed_line(knockout)
	_place_downed()


func _place_downed() -> void:
	downed.reset_size()
	downed.position = Vector2(size.x - (downed.size.x + 24.0) * k, 168.0 * k)
	# The keys that step the target: under the plate, under the choice while it shows.
	# (As wide as its words: every language's row ends at the same margin.)
	_hint_bed.visible = target_hints.visible and target_hints.get_child_count() > 0
	_hint_bed.reset_size()
	_hint_bed.position = Vector2(size.x - (_hint_bed.size.x + 24.0) * k, (168.0 + (downed.size.y + 8.0 if downed.visible else 0.0)) * k)


## 新手提示 (TipFight): the part of this interface a tip's `target` names — [where it stands on
## the screen (an empty rectangle: not shown now), the control there (or null)].
func tip_part(target: StringName) -> Array:
	var control: Control = null
	var rect := Rect2()
	match target:
		&"fight_hands":
			control = mine
			rect = mine.part_rect([&"beats"])
		&"fight_self":
			control = mine
			rect = mine.part_rect([&"face", &"bars", &"beats"])
		&"fight_foe":
			control = theirs
			rect = theirs.part_rect([&"face", &"bars", &"forecast", &"beats"])
		&"fight_moves", &"fight_ring":
			# A locked move can be first, or none may be affordable. Only ask for a press
			# with a tile the player can choose, and give that one the focus.
			for tile: Button in deck.move_buttons.values():
				if FocusNav.can_focus(tile):
					control = tile
					break
			rect = deck.rect_of(deck.move_buttons.values())
		&"fight_stances":
			rect = deck.rect_of(deck.stance_buttons.values())
			control = null if deck.stance_buttons.is_empty() else deck.stance_buttons.values()[0] as Control
		&"fight_exert":
			control = null if deck.exert_button == null or deck.exert_button.disabled else deck.exert_button
		&"fight_flow":
			control = null if deck.flow_button == null or deck.flow_button.disabled else deck.flow_button
		&"fight_flee":
			# Behind 「…」 until its list is opened.
			control = deck.action_buttons.get(CombatFleeTacticalPolicy.ACTION_ID) as Control
			if control == null or not control.is_visible_in_tree():
				control = deck.more_button
		&"fight_choice":
			control = downed if asks_downed() else null
	if control != null and not control.is_visible_in_tree():
		control = null
	if control != null and not rect.has_area():
		rect = control.get_global_rect()
	return [rect if control != null else Rect2(), control]


## What a tip about `target` speaks of besides the part it points at, on the screen (an empty
## rectangle: nothing): the tip's words keep off it and the dim leaves it in the light.
func tip_reads(target: StringName) -> Rect2:
	if target in [&"fight_foe", &"fight_ring"] and _seal_tip.is_visible_in_tree():
		return _seal_tip.get_global_rect()
	if target == &"fight_self" and deck.more_button != null and deck.more_button.is_visible_in_tree():
		return deck.more_button.get_global_rect()
	return Rect2()


## Whether `control` is one of the controls a tip's `target` names: any of the tiles for the
## moves, any of the three for the stances (they are no one container's children), else the
## part tip_part() answers or something in it.
func tip_holds(target: StringName, control: Control) -> bool:
	if control == null:
		return false
	match target:
		&"fight_moves", &"fight_ring":
			return deck.move_buttons.values().has(control)
		&"fight_stances":
			return deck.stance_buttons.values().has(control)
	var part: Control = tip_part(target)[1]
	return part != null and (part == control or part.is_ancestor_of(control))


## Whether the choice of one held shows now.
func asks_downed() -> bool:
	return downed.visible


## 了结 / 放过 call for the eye (a move was pressed while the fight waits on them).
func pulse_downed() -> void:
	if not downed.visible:
		return
	if _downed_pulse != null and _downed_pulse.is_valid():
		_downed_pulse.kill()
	_downed_pulse = create_tween()
	for step: int in 3:
		_downed_pulse.tween_property(downed, "modulate", Color(1.8, 1.6, 1.0), 0.12)
		_downed_pulse.tween_property(downed, "modulate", Color.WHITE, 0.18)


## The confirm key on 了结 / 放过 before confirm_ready: swallowed, press and release, so a key
## pressed to order a move never chooses. A click counts.
func _hold_confirm(event: InputEvent, button: Button) -> void:
	if event is InputEventMouse or not event.is_action(&"ui_accept"):
		return
	if event.is_pressed() and not event.is_echo():
		_held_confirm = not confirm_ready
	elif event.is_pressed() and not confirm_ready:
		_held_confirm = true
	if not _held_confirm:
		return
	button.accept_event()
	if not event.is_pressed():
		_held_confirm = false
