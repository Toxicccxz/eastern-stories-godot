class_name BattleHud
extends Control

## 战斗界面重做 包 2 (单挑): the picture interface of a fight, built beside the old panels and
## shown in their place while BattleFace.picture() is on (development builds only until the
## group fights are done: 计划九). Two plates at the top (the player's, the one fought), the
## deck at the foot, two sheets on the scene (BattleHudLayer). The controller presents it from
## the projection the old panels read and takes its orders by the same handlers.
##
## Words stand in five places only (计划一): the pointed thing's name and its slip, the names
## and numbers over heads (the fight's own), the two names and the mode's word, the choices of
## life and death, and the one line of the report.

signal finish_requested(participant_id: StringName)
signal spare_requested(participant_id: StringName)

const CANVAS := BattleHudPaint.CANVAS
## The report's line on the deck's canvas (it goes down with the tiles as they sink).
const REPORT_BOX := Rect2(260, 536, 760, 30)
const REPORT_STAYS: float = 4.0
## How far the tiles have sunk when the seal over the head and a stop's marks go away.
const QUIET_FROM: float = 0.3

var mine: BattleHudPlate
var theirs: BattleHudPlate
var deck: BattleHudDeck
var under: BattleHudLayer
var over: BattleHudLayer
var card: BattleMoveCard
var report: RichTextLabel
var downed: PanelContainer
var finish_button: Button
var spare_button: Button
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
var _projection: BattlePresentationProjection
var _flow: CombatBattleFlow
var _foe_id: StringName = &""
var _my_head: Variant = null
var _aimed: StringName = &""
var _seen_spent: int = -1
var _seen_round: int = -1
var _told_at: float = -99.0
var _told: String = ""
var _way: float = 0.0
var _held_confirm: bool = false
var _seal_tip: BattleHudPlate.Tip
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
	add_child(deck)
	over = BattleHudLayer.new()
	over.name = "Over"
	over.over = true
	add_child(over)
	_build_downed()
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
	report.scale = Vector2(k, k)
	downed.scale = Vector2(k, k)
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
		_told_at = -99.0
		_told = ""
		report.text = ""
		over.clear()
		under.clear()
		card.put_away()
		mine.forget()
		theirs.forget()
	var me: BattleParticipantProjection = p.participant(p.player_id)
	var foe: BattleParticipantProjection = _foe_of(p)
	_foe_id = &"" if foe == null else foe.participant_id
	mine.present(me, _face_of(me), p.player_beats, p.beat_rules, p.last_round_beats)
	theirs.present(foe, _face_of(foe), null if foe == null else foe.beats, p.beat_rules, p.last_round_beats)
	var beats: CombatRoundBeats = p.player_beats
	mine.earnable = beats != null and not p.player_earn.is_empty() and p.beat_rules != null and beats.earned.size() < p.beat_rules.earned_beat_cap
	mine.earn_hint = TranslationServer.translate(CombatSchoolSkeleton.EARN_HINTS.get(p.player_earn, ""))
	deck.basic = _basic_of(me)
	deck.names_shown = _names_wanted()
	var told: BattleFlowReason = null if flow == null else BattleFlowReason.of(p, flow)
	# (While the blows are told a stop's marks wait: they are about what to do next.)
	_present_marks(told if _way <= QUIET_FROM else null)
	deck.present(p, flow)
	deck.set_reason(told)
	under.mode_word = tr(BattleModeLook.of(p.mode).title)
	under.friendly = BattleModeLook.friendly(p.mode)
	under.round_number = p.round_number if p.beats_shown() else 0
	over.flight = flight_seconds()
	_present_seal(foe)
	_present_downed(foe)
	_fly_spent(p)


## The one the right plate shows: the one aimed at, else the one the first blow would go to,
## else whoever of the other side is there.
func _foe_of(p: BattlePresentationProjection) -> BattleParticipantProjection:
	for id: StringName in [p.focused_target_id, p.opening_target_id, _foe_id]:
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


## Every name written on its tile: while the key is held (Alt, the pad's left trigger), and
## until the newcomer has been through the tip on choosing a move.
func _names_wanted() -> bool:
	if NewcomerTips.shown and not NewcomerTips.is_learned(&"fight_move"):
		return true
	if Input.is_key_pressed(KEY_ALT):
		return true
	for pad: int in Input.get_connected_joypads():
		if Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) > 0.5:
			return true
	return false


## What 连战's stop is about, marked on the thing itself (the slip beside 战 names it).
func _present_marks(told: BattleFlowReason) -> void:
	var key: StringName = &"" if told == null or not told.about else told.key
	mine.mark_won = key in [&"earned", &"full"]
	mine.mark_low = key == &"low"
	under.mark = &"danger" if key in [&"special", &"heavy"] else (&"exposed" if key in [&"exposed", &"target"] else &"")
	var lit: Array[StringName] = []
	if key in [&"school", &"held"]:
		for id: StringName in deck.action_buttons:
			if BattleHudDeck._is_special(id):
				lit.append(id)
	elif key == BattleFlowReason.ART and _flow != null and not _flow.reminder.is_empty():
		lit.append(_flow.reminder)
	deck.lit_ids = lit


## What the one fought is about to do, for the seal over its head and what it says when
## pointed at (the old banner's 起手 line and its hover).
func _present_seal(foe: BattleParticipantProjection) -> void:
	var down: bool = foe == null or foe.knockout != null or foe.life_status in [CombatSliceLifeStatus.Value.DEAD, CombatSliceLifeStatus.Value.UNCONSCIOUS] or foe.threshold in [CharacterState.LifeThreshold.DEAD, CharacterState.LifeThreshold.UNCONSCIOUS]
	under.seal_wanted = not down and not foe.beat_plan_tags.is_empty()
	_seal_tip.tooltip_text = ""
	if not under.seal_wanted:
		return
	var lines := PackedStringArray()
	if BattleParticipantCard.holds_next(foe):
		under.seal_key = "hold"
		under.seal_word = tr("按")
		under.seal_sign = &"sign:order.hold"
		under.seal_tint = BattleHudPaint.bright(CombatMoveTags.NONE)
		lines.append(tr("起手：按刀"))
		lines.append(tr("按刀：这一拍不出刀，下一回合多出一拍。"))
	elif foe.beat_plan_tags[0].is_empty() and not foe.telegraph.is_empty():
		var named: String = CombatActionDefinition.name_in(foe.telegraph)
		under.seal_key = "special:" + foe.telegraph
		under.seal_word = named.left(1) if not named.is_empty() else tr("绝")
		under.seal_sign = &"sign:order.charge"
		under.seal_tint = BattleHudPaint.bright(BattleHudPaint.PERFORM)
	elif foe.next_move_guard:
		under.seal_key = "guard"
		under.seal_word = tr("守")
		under.seal_sign = &"sign:stance.guard"
		under.seal_tint = BattleHudPaint.bright(CombatMoveTags.GUARD)
		lines.append(tr("起手：守势"))
		lines.append(tr("守势：它在等你打空，打空了就反击。"))
	elif not foe.next_move_known:
		under.seal_key = "?"
		under.seal_word = ""
		under.seal_sign = BattlePictures.unread_sign()
		under.seal_tint = BattleHudPaint.bright(CombatMoveTags.NONE)
		lines.append(tr("起手：？"))
		lines.append(tr("还没看熟这一招。"))
	else:
		var tag: StringName = foe.beat_plan_tags[0]
		under.seal_key = String(tag)
		under.seal_word = CombatMoveTags.label(tag)
		under.seal_sign = BattlePictures.tag_sign(tag)
		under.seal_tint = BattleHudPaint.bright(tag)
		lines.append(tr("起手：%s") % CombatMoveTags.label(tag))
		lines.append(CombatMoveTags.description(tag))
		var weakness: StringName = MoveRecognition.weakness(tag)
		if not weakness.is_empty():
			lines.append(tr("破绽：{tag}招可破。").format({"tag": CombatMoveTags.label(weakness)}))
	if not foe.telegraph.is_empty():
		lines.append(tr("要出 {move}").format({"move": foe.telegraph}))
	_seal_tip.tooltip_text = "\n".join(lines)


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
	deck.set_way(_way)
	_place_report()


## A blow's moment on the screen (BattleSceneShow.contact): the bar falls and the face jolts
## with it; the player hurt, the screen's edges redden; the player's move beating theirs, 克 is
## slammed between the two.
func on_contact(line: BattleNarrationLine) -> void:
	if _projection == null or not line.has_blow or line.outcome != CombatAttackResult.Outcome.HIT or not line.has_damage or line.damage <= 0:
		return
	if line.target_id == _projection.player_id:
		mine.struck()
		under.hurt()
	elif line.target_id == _foe_id:
		theirs.struck()
		if line.actor_id == _projection.player_id and line.ring > 0 and under.head_shown and _my_head != null:
			over.slam((under.head + (_my_head as Vector2)) * 0.5 + Vector2(0, 46.0) * k)


## The newest line of the report, as rich text ("" none).
func tell(rich: String) -> void:
	if rich == _told:
		return
	_told = rich
	report.text = "[center]%s[/center]" % rich if not rich.is_empty() else ""
	_told_at = now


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
	_place_heads()
	deck.names_shown = _names_wanted()
	_present_pointing()
	under.tick(now, delta)
	mine.tick(now, delta)
	theirs.tick(now, delta)
	deck.tick(now, delta)
	over.tick(now, delta)
	var telling: bool = _way > 0.05 or now - _told_at < REPORT_STAYS
	var hidden: bool = not telling or report.text.is_empty() or (_way <= 0.05 and deck.pointed_slot() != null) or deck.is_asking()
	report.modulate.a = move_toward(report.modulate.a, 0.0 if hidden else 1.0, delta * 6.0)


func _head_of(id: StringName) -> Variant:
	var view: WorldVoxelView = view_of.call() if view_of.is_valid() else null
	if id.is_empty() or view == null or not is_instance_valid(view) or view.camera == null or not view.camera.is_inside_tree() or not view.actors.has(id):
		return null
	var actor: Node3D = view.actors[id]
	var body: Node3D = actor.get_child(0) as Node3D if actor.get_child_count() > 0 else actor
	# The body's place on the ground: a lunge moves the seal with it, a leap does not.
	var base := Vector3(body.global_position.x, actor.global_position.y, body.global_position.z)
	var rise: float = float(BattleHudPaint.look().get("head_rise", 2.15))
	if view.camera.is_position_behind(base):
		return null
	return get_global_transform().affine_inverse() * view.camera.unproject_position(base + Vector3.UP * rise)


func _place_heads() -> void:
	_my_head = _head_of(_projection.player_id)
	var head: Variant = _head_of(_foe_id)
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
		over.aim_verdict = BattleCounterRing.verdict_of(slot.tag, foe.next_move_tag) if foe.next_move_known and not foe.next_move_guard and not foe.next_move_tag.is_empty() else 0
	else:
		_aimed = &""
		over.aim_since = -1.0
	if slot != null and not deck.is_asking() and deck.pointed_for() >= BattleHudPaint.seconds("slip_ms", 500.0):
		_show_slip(slot, pointing)
	else:
		card.put_away()


## 招式签: everything the old panel said about a move or an order, on one slip beside its name.
func _show_slip(slot: BattleHudDeck.Slot, pointing: bool) -> void:
	var p: BattlePresentationProjection = _projection
	var title: String = slot.name
	var sub: String = ""
	var text: String = ""
	var takes: int = 0
	if slot.kind == BattleHudDeck.Kind.MOVE:
		var move: CombatActionDefinition = BattleActionPanel._move_of(p, slot.id)
		if move == null:
			card.put_away()
			return
		sub = BattleActionPanel.sub_line(move.tag, p.move_costs.get(slot.id, 1), p.beats_shown())
		text = BattleActionPanel.move_tooltip(move)
	else:
		var kind: String = tr("运功") if slot.kind == BattleHudDeck.Kind.EXERT else tr("绝招")
		sub = kind if slot.cost <= 0 else TranslationServer.translate("{tag} · {cost} 拍").format({"tag": kind, "cost": slot.cost})
		text = deck.order_lines(slot.id)
		takes = slot.cost
	if pointing and slot.pay > 0:
		# What the old strip's sentence said: what is left after it, this round and the next.
		var rest: int = maxi(0, p.player_beats.remaining - mine.pending_count())
		var line: String = BattleActionPanel.pointed_line(title, slot.pay, rest, _target_beats_left(p), takes, _links(p, slot))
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
## sentence then names no one) or unknown (BattleActionPanel._target_beats_left()).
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
## again, 0 the question does not arise (BattleActionPanel._pointed_links()).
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
	var row := HBoxContainer.new()
	row.name = "KnockoutChoice"
	row.add_theme_constant_override("separation", 8)
	downed.add_child(row)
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
	var button := BattleActionPanel.OrderButton.new()
	button.name = node_name
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2(112, 48)
	BattleMovePlaque.dress_plain(button)
	button.gui_input.connect(_hold_confirm.bind(button))
	row.add_child(button)
	return button


func _present_downed(foe: BattleParticipantProjection) -> void:
	var knockout: BattleKnockoutProjection = null if foe == null else foe.knockout
	downed.visible = knockout != null
	_downed_id = &"" if knockout == null else foe.participant_id
	if knockout == null:
		return
	var who: String = foe.fighter_name()
	var marks := PackedStringArray()
	if knockout.quest_target:
		marks.append(tr("任务目标"))
	if knockout.own_master:
		marks.append(tr("弑师"))
	finish_button.text = tr(BattleParticipantCard.FINISH_LABEL) if marks.is_empty() else tr("了结（{marks}）").format({"marks": tr("、").join(marks)})
	finish_button.tooltip_text = tr("了结{name}：下一招就会要了{name}的命。").format({"name": who})
	spare_button.text = tr(BattleParticipantCard.SPARE_LABEL)
	# The old card's two lines (退场的话): one who leaves when spared is not said to come to there.
	if knockout.leaves:
		spare_button.tooltip_text = tr("放{name}一条生路：你这一方不再出手，打完这一仗{name}就走，不再回来。").format({"name": who})
	else:
		spare_button.tooltip_text = tr("放{name}一条生路：你这一方不再出手，{name}昏在原地，到时自己醒来。").format({"name": who})
	_place_downed()


func _place_downed() -> void:
	downed.reset_size()
	downed.position = Vector2(size.x - (downed.size.x + 24.0) * k, 168.0 * k)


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
## pressed to order a move never chooses (BattleParticipantCard._hold_confirm). A click counts.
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
