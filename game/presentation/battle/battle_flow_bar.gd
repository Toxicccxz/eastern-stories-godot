class_name BattleFlowBar
extends HBoxContainer

## 一行战况，随时看得到停下来的缘由。头像顺序取自本轮调度，数字是还可出的拍。
signal target_requested(id: StringName)
signal strategy_requested(strategy: int)

var _stamp: Label
var _reason: Label
var _lock: Button
var _lock_id: StringName
var _order: HBoxContainer
var _picks: Array[Button] = []
var _ids: Array[StringName] = []
var _strategies: Array[Button] = []
var _colour := Color("903b1f")
var _pulse: Tween
var _reason_key: StringName
var _narrow: bool = false
var _last_encounter: StringName


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	_stamp = Label.new()
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.add_theme_font_override("font", GameTheme.brush_font())
	_stamp.add_theme_color_override("font_color", UiPalette.LANTERN)
	_stamp.add_theme_font_size_override("font_size", GameTheme.brush_size(24))
	_stamp.custom_minimum_size.x = 82
	_stamp.clip_text = true
	add_child(_stamp)
	_reason = Label.new()
	_reason.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reason.clip_text = true
	_reason.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_reason.mouse_filter = Control.MOUSE_FILTER_PASS
	_reason.add_theme_font_size_override("font_size", GameTheme.text_size(16))
	_reason.add_theme_color_override("font_color", UiPalette.BONE)
	add_child(_reason)
	_lock = _chip()
	_lock.pressed.connect(func() -> void: target_requested.emit(_lock_id))
	_order = HBoxContainer.new()
	_order.add_theme_constant_override("separation", 3)
	_order.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_order)
	for i: int in CombatStance.Value.size():
		var button: Button = _chip()
		button.toggle_mode = true
		button.clip_text = true
		button.pressed.connect(_select.bind(i))
		_strategies.append(button)
	_words()
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	# The panel is built with the world, often long before the first fight.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_words()


func _words() -> void:
	_lock.text = tr("锁定")
	var labels: Array[String] = [tr("抢攻"), tr("稳守"), tr("游斗")]
	var notes: Array[String] = [tr("有破绽就打重招，遇重招先用快招。"), tr("优先守招应敌，见破绽再追打。"), tr("看清起手就克制，平时偏用快、虚。")]
	for i: int in _strategies.size():
		_strategies[i].text = labels[i]
		_strategies[i].tooltip_text = notes[i] + "\n" + tr("仅影响自动选招，切换不耗拍。")


func _select(index: int) -> void:
	strategy_requested.emit(index)


func _chip() -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ChipButton"
	button.focus_mode = Control.FOCUS_CLICK
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.custom_minimum_size = Vector2(64, 30)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", GameTheme.text_size(16))
	BattleMovePlaque.dress_plain(button)
	add_child(button)
	return button


func present(p: BattlePresentationProjection, flow: CombatBattleFlow, portrait: Callable, width: float, compact: bool) -> void:
	visible = flow.available and p.completion_outcome < 0
	if not visible:
		return
	_narrow = compact or width < 980
	_lock_id = flow.actor_id
	var foe: BattleParticipantProjection = p.participant(_lock_id)
	_lock.visible = foe != null and foe.targetable and _lock_id != p.focused_target_id and not flow.running
	var who: String = foe.fighter_name() if foe != null else tr("对手")
	var victim: BattleParticipantProjection = p.participant(flow.victim_id)
	var to: String = " → " + victim.fighter_name() if victim != null else ""
	var stamp: String = tr("交锋")
	var note: String = tr("随时接管，在下一拍选招。")
	var alarm: bool = false
	if flow.takeover:
		stamp = tr("接管")
		note = tr("等这一招落定。")
	elif not flow.waiting and not flow.running:
		note = tr("等这一招落定。")
	elif not flow.running:
		stamp = tr("候招")
		note = tr("点招出手，或继续交锋。")
		match flow.reason:
			&"opening":
				stamp = tr("起势")
				note = tr("点「开战」连续过招，也可直接点招。")
			&"special", &"heavy":
				alarm = true
				stamp = tr("危机")
				var move: String = tr("重招") if flow.reason == &"heavy" else tr("蓄势")
				if flow.reason == &"special" and foe != null and not foe.telegraph.is_empty():
					move = foe.telegraph
				note = who + " · " + move + to
			&"earned":
				stamp = tr("得拍")
				note = tr("赢得一拍，趁势出招。")
			&"low":
				stamp = tr("危急")
				note = tr("精、气或神告急。")
				alarm = true
			&"exposed":
				stamp = tr("破绽")
				note = tr("%s 露出破绽。") % who
			&"target":
				stamp = tr("换敌")
				note = tr("选下一位对手。")
			&"school":
				stamp = tr("追招")
				note = tr("有招可接，趁现在。")
			&"blocked":
				note = tr("没有可用的普通招式。")
			&"takeover":
				stamp = tr("接管")
		if flow.manual and flow.reason in [&"choose", &"opening", &"takeover", &""]:
			note = tr("逐拍手动")
	_colour = Color("ae301a") if alarm else Color("226758") if flow.running else Color("813c20")
	_stamp.text = stamp
	_stamp.tooltip_text = stamp
	_reason.text = note
	_reason.tooltip_text = note
	if _reason_key != flow.reason:
		_reason.add_theme_color_override("font_color", Color("ffbe89") if alarm else UiPalette.BONE)
		_reason_key = flow.reason
		if _pulse != null:
			_pulse.kill()
		_stamp.modulate = Color.WHITE
		if not flow.running and BattlePace.hit_flash:
			_pulse = create_tween()
			_pulse.tween_property(_stamp, "modulate", Color.WHITE, 0.35).from(Color(1.5, 1.3, 0.7))
		queue_redraw()
	for i: int in _strategies.size():
		var button: Button = _strategies[i]
		button.set_pressed_no_signal(flow.strategy == i)
		button.visible = not flow.manual
		button.custom_minimum_size.x = 56 if _narrow else 76
	_roster(p, portrait, width)


func _roster(p: BattlePresentationProjection, portrait: Callable, width: float) -> void:
	var ids: Array[StringName] = []
	for id: StringName in p.beat_order:
		if p.participant(id) != null:
			ids.append(id)
	if ids != _ids or _last_encounter != p.encounter_id:
		_last_encounter = p.encounter_id
		_ids = ids
		for pick: Button in _picks:
			_order.remove_child(pick)
			pick.queue_free()
		_picks.clear()
		for id: StringName in ids:
			var value: BattleParticipantProjection = p.participant(id)
			var pick := Button.new()
			pick.focus_mode = Control.FOCUS_CLICK
			pick.flat = true
			pick.clip_text = true
			pick.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			for kind: String in ["normal", "hover", "pressed", "disabled", "focus"]:
				pick.add_theme_stylebox_override(kind, StyleBoxEmpty.new())
			var texture: Texture2D = portrait.call(id, value.hostile_to_player)
			var face := TextureRect.new()
			face.texture = texture
			face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pick.add_child(face)
			face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			face.offset_left = 2
			face.offset_top = 2
			face.offset_right = -2
			face.offset_bottom = -2
			var count := Label.new()
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			count.add_theme_font_size_override("font_size", GameTheme.text_size(14))
			count.add_theme_color_override("font_color", UiPalette.LANTERN)
			count.add_theme_color_override("font_outline_color", UiPalette.INK)
			count.add_theme_constant_override("outline_size", 5)
			count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			pick.add_child(count)
			count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			pick.draw.connect(_frame.bind(pick))
			pick.pressed.connect(_pick.bind(id))
			_picks.append(pick)
			_order.add_child(pick)
	var side: int = 28 if _narrow else 38
	_order.visible = ids.size() * (side + 3) <= width * 0.35
	for i: int in _picks.size():
		var value: BattleParticipantProjection = p.participant(ids[i])
		var pick: Button = _picks[i]
		pick.custom_minimum_size = Vector2(side, side)
		pick.disabled = not value.targetable and value.knockout == null
		pick.tooltip_text = value.fighter_name()
		var left: int = value.beats.remaining if value.beats != null else 0
		pick.modulate.a = 1.0 if left > 0 or value.knockout != null else 0.55
		if value.beats != null:
			pick.tooltip_text += " · " + tr("剩 %d 拍") % left
		var count := pick.get_child(1) as Label
		count.text = str(left) if value.beats != null else ""
		var colour: Color = Color("bb5133") if value.hostile_to_player else Color("37887a")
		if ids[i] == p.focused_target_id:
			colour = UiPalette.LANTERN
		if pick.self_modulate != colour:
			pick.self_modulate = colour
			pick.queue_redraw()


func _pick(id: StringName) -> void:
	target_requested.emit(id)


func _frame(pick: Button) -> void:
	var box := Rect2(Vector2.ONE, pick.size - Vector2(2, 2))
	var outline: PackedVector2Array = BattleMovePlaque.cut_box(box, 5, 3)
	pick.draw_colored_polygon(outline, Color(0.48, 0.48, 0.48))
	outline.append(outline[0])
	pick.draw_polyline(outline, Color.WHITE, 2.0)


func _draw() -> void:
	var box := Rect2(Vector2(-6, -2), size + Vector2(12, 4))
	draw_rect(box, Color("22170ff5"))
	for y: float in [box.position.y, box.end.y]:
		draw_line(Vector2(-6, y), Vector2(box.end.x, y), Color(UiPalette.GOLD, 0.64))
	var patch := BattleMovePlaque.cut_box(Rect2(Vector2(1, 1), _stamp.size - Vector2(2, 2)), 5, 6)
	draw_colored_polygon(patch, _colour)
