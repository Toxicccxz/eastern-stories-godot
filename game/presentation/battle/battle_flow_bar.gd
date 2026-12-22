class_name BattleFlowBar
extends HBoxContainer

## 一行战况，随时看得到停下来的缘由。头像顺序取自本轮调度，数字是还可出的拍。
## Closed up (DECISIONS「战斗一排」) the bar is not a row of its own: its stamp, 锁定, the turn
## order and 连战选招 as one button (it names the preference held; a press takes the next) stand
## in the panel's strip row (`lend`), and what the stop is about goes into the strip's one
## sentence (`strip_note`).
signal target_requested(id: StringName)
signal strategy_requested(strategy: int)
## 师娘线修补二 乙: 蓄势 switched (whether 连战 holds the blade for a 蓄 school).
signal holds_requested(on: bool)

## Whether the fight has a flow to show (the bar itself is hidden while its pieces are lent).
var shown: bool = false
## Lent: what the stop is about, for the strip's sentence ("" for the plain hints, which the
## stamp's own word and the button beside the moves already say).
var strip_note: String = ""
var strip_art: String = ""
## Whether the turn order has room by the bar's own measure. Lent, the strip row has the last
## word (`allow_order`): its sentence comes first.
var order_wanted: bool = false
var _order_allowed: bool = true
var _lock_wanted: bool = false
## 连战选招 as one button, lent with the rest.
var _cycle: Button
## 蓄势: shown only to one whose school holds (鬼笠刀法's 按刀), ticked while 连战 holds for them.
var _hold_chip: Button
## Its word in the language now, and whether it is written (lent to a row too short for it and
## the sentence beside it, a switch stands alone; the hover names it all the same).
var _hold_word: String = ""
var _hold_worded: bool = true
var _hold_wanted: bool = false
var _held: int = 0
var _manual: bool = false
var _host: BoxContainer = null
## The patch behind the stamp's word.
var _seal: Control
var _stamp: Label
var _reason: Label
var _lock: Button
var _lock_id: StringName
var _order: HBoxContainer
var _strategy_label: Label
var _picks: Array[Button] = []
var _ids: Array[StringName] = []
var _strategies: Array[Button] = []
var _colour := Color("903b1f")
var _pulse: Tween
var _reason_key: StringName
var _narrow: bool = false
var _last_encounter: StringName

const STAMP_LEAST: float = 82.0


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	_seal = Control.new()
	_seal.name = "Stamp"
	_seal.custom_minimum_size.x = STAMP_LEAST
	_seal.size_flags_vertical = Control.SIZE_FILL
	_seal.draw.connect(_draw_seal)
	add_child(_seal)
	_stamp = Label.new()
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.add_theme_color_override("font_color", UiPalette.LANTERN)
	_stamp.add_theme_font_size_override("font_size", GameTheme.BODY_SIZE)
	_stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp.mouse_filter = Control.MOUSE_FILTER_PASS
	_seal.add_child(_stamp)
	_stamp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reason = Label.new()
	_reason.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reason.size_flags_vertical = Control.SIZE_FILL
	_reason.clip_text = true
	_reason.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason.max_lines_visible = 2
	_reason.add_theme_constant_override("line_spacing", 0)
	_reason.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_reason.mouse_filter = Control.MOUSE_FILTER_PASS
	_reason.resized.connect(_fit_reason)
	_reason.add_theme_color_override("font_color", UiPalette.BONE)
	add_child(_reason)
	_lock = _chip()
	BattleMovePlaque.dress_plain(_lock)
	_lock.pressed.connect(func() -> void: target_requested.emit(_lock_id))
	_order = HBoxContainer.new()
	_order.add_theme_constant_override("separation", 3)
	_order.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_order)
	_strategy_label = Label.new()
	_strategy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_strategy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_strategy_label.add_theme_font_size_override("font_size", 12)
	_strategy_label.add_theme_constant_override("line_spacing", 0)
	_strategy_label.add_theme_color_override("font_color", UiPalette.LORE)
	add_child(_strategy_label)
	for i: int in CombatStance.Value.size():
		var button: Button = _chip()
		dress_strategy(button)
		button.toggle_mode = true
		button.pressed.connect(_select.bind(i))
		_strategies.append(button)
	_cycle = _chip()
	_cycle.name = "Preference"
	dress_strategy(_cycle, false)
	_cycle.draw.connect(_cycle_mark)
	_cycle.visible = false
	_cycle.pressed.connect(func() -> void: strategy_requested.emit((_held + 1) % _strategies.size()))
	_hold_chip = _chip()
	_hold_chip.name = "Holds"
	dress_strategy(_hold_chip)
	_hold_chip.toggle_mode = true
	_hold_chip.visible = false
	_hold_chip.pressed.connect(func() -> void: holds_requested.emit(_hold_chip.button_pressed))
	_words()
	resized.connect(queue_redraw)


func _notification(what: int) -> void:
	# The panel is built with the world, often long before the first fight.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_words()


func _words() -> void:
	_lock.text = tr("锁定")
	# TRANSLATORS: which moves to pick automatically in continuous combat. Switching is free.
	_strategy_label.text = tr("连战选招") + "\n" + tr("不耗拍")
	var labels: Array[String] = [tr("抢攻"), tr("稳守"), tr("应变")]
	var notes: Array[String] = [tr("有破绽就打重招，遇重招先用快招。"), tr("优先守招应敌，见破绽再追打。"), tr("看清起手就克制，平时偏用快、虚。")]
	for i: int in _strategies.size():
		_strategies[i].text = labels[i]
		_strategies[i].tooltip_text = notes[i] + "\n" + tr("仅影响自动选招，切换不耗拍。")
	# The one button keeps the width of its longest word: the row does not shift as it changes.
	var widest: float = 0.0
	for word: String in labels:
		widest = maxf(widest, _cycle.get_theme_font("font").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _cycle.get_theme_font_size("font_size")).x)
	_cycle.custom_minimum_size.x = ceilf(widest + _cycle.get_theme_stylebox("normal").get_minimum_size().x)
	# TRANSLATORS: a switch on the 连战 (continuous combat) bar, shown to a 鬼笠馆 fighter: on, 连战 holds the blade (按刀) for them in a round with no held move. Keep it short (a chip).
	_hold_word = tr("蓄势", "连战")
	# TRANSLATORS: hover of the 蓄势 switch on the 连战 bar. 按刀 = holding one move back this round to get one more next round (鬼笠馆's way).
	var hold_hint: String = tr("各偏好分别记住开关，抢攻默认关。开启后只在首拍按刀，应变会优先克招、打断或趁虚而入。蓄满时停下，点继续优先出重招。")
	var free_note: String = tr("仅影响自动选招，切换不耗拍。")
	_hold_chip.accessibility_name = _hold_word
	_hold_chip.tooltip_text = _hold_tooltip(_hold_word + "\n" + hold_hint + "\n" + free_note)
	_size_hold()
	_show_cycle()


## Godot chooses the side of the pointer before an autowrapping label settles its height.
## Break the translated hint ahead of time, so the whole popup can go above the strip.
func _hold_tooltip(hint: String) -> String:
	var paragraph := TextParagraph.new()
	paragraph.width = FocusTip.MAX_WIDTH
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(hint, get_theme_font("font", &"TooltipLabel"), get_theme_font_size("font_size", &"TooltipLabel"))
	var lines := PackedStringArray()
	for i: int in paragraph.get_line_count():
		var span: Vector2i = paragraph.get_line_range(i)
		lines.append(hint.substr(span.x, span.y - span.x).strip_edges())
	return "\n".join(lines)


## 蓄势 as wide as a preference button, or as its own word needs (a language's longer one);
## without its word, the switch fits in the same margins.
func _size_hold() -> void:
	_hold_chip.text = _hold_word if _hold_worded else ""
	_hold_chip.custom_minimum_size.x = _hold_width(_hold_worded)


func _hold_width(worded: bool) -> float:
	var rims: float = _hold_chip.get_theme_stylebox("normal").get_minimum_size().x
	if not worded:
		return rims
	var ink: float = _hold_chip.get_theme_font("font").get_string_size(_hold_word, HORIZONTAL_ALIGNMENT_LEFT, -1, _hold_chip.get_theme_font_size("font_size")).x
	return maxf(56.0 if _narrow else 76.0, ceilf(ink + rims))


## Lent: what 蓄势 asks of the row with its word, and what it gives back without (0, 0 when it
## is not shown); the row then says which it is to be.
func hold_asks() -> Vector2:
	if not _hold_chip.visible:
		return Vector2.ZERO
	return Vector2(_hold_width(true), _hold_width(true) - _hold_width(false))


func hold_box() -> Control:
	return _hold_chip


func word_hold(on: bool) -> void:
	if _hold_worded == on:
		return
	_hold_worded = on
	_size_hold()


func _show_cycle() -> void:
	_cycle.text = _strategies[_held].text
	_cycle.tooltip_text = tr("连战选招") + "\n" + _strategies[_held].tooltip_text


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
	add_child(button)
	return button


## A light jade tick and rule for a preference. Only the physical stance uses a lacquer plaque.
## `tick`: one of the three side by side (the one held is ticked); without it the one button
## that names the preference held (closed up).
func dress_strategy(button: Button, tick: bool = true) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var selected: bool = state in ["pressed", "hover_pressed"] or not tick
		var box := StyleBoxFlat.new()
		box.bg_color = Color(UiPalette.OURS, 0.35 if selected and tick else 0.2 if state == "hover" else 0.06)
		box.border_color = UiPalette.BUTTON_GOLD if selected else UiPalette.OURS
		box.border_width_bottom = 2 if selected else 1
		box.content_margin_left = 19 if tick else 22
		box.content_margin_right = 5
		if state == "focus":
			box.draw_center = false
			box.set_border_width_all(1)
		button.add_theme_stylebox_override(state, box)
	button.add_theme_color_override("font_color", UiPalette.LORE)
	for key: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, UiPalette.LORE.lightened(0.65))
	if tick:
		button.draw.connect(_check_mark.bind(button))


## Closed up: the stamp at the head of `row`; 锁定, the turn order and 连战选招's one button after
## `after`. The bar itself is hidden until `take_back`.
func lend(row: BoxContainer, after: Control) -> void:
	if _host == row:
		return
	take_back()
	_host = row
	remove_child(_seal)
	row.add_child(_seal)
	row.move_child(_seal, 0)
	var at: int = after.get_index() + 1
	for piece: Control in _lent_after():
		remove_child(piece)
		row.add_child(piece)
		row.move_child(piece, at)
		at += 1
	visible = false
	_show_lent()


func take_back() -> void:
	if _host == null:
		return
	var at: int = 2
	_host.remove_child(_seal)
	add_child(_seal)
	move_child(_seal, 0)
	for piece: Control in [_lock, _order]:
		_host.remove_child(piece)
		add_child(piece)
		move_child(piece, at)
		at += 1
	_host.remove_child(_cycle)
	add_child(_cycle)
	_cycle.visible = false
	_host.remove_child(_hold_chip)
	add_child(_hold_chip)
	_hold_worded = true
	_size_hold()
	_host = null
	_order_allowed = true
	_seal.visible = true
	visible = shown


func lent() -> bool:
	return _host != null


func order_box() -> Control:
	return _order


## Lent: the row says whether the turn order has room beside its sentence.
func allow_order(on: bool) -> void:
	_order_allowed = on
	_order.visible = order_wanted and on and shown


## The whole bar, or its pieces where they stand, faded out and in (a fight that ended).
func set_alpha(alpha: float) -> void:
	for piece: Control in [self, _seal, _lock, _order, _cycle, _hold_chip]:
		piece.modulate.a = alpha


func _lent_after() -> Array[Control]:
	return [_lock, _order, _cycle, _hold_chip]


func _show_lent() -> void:
	if _host == null:
		return
	_seal.visible = shown
	_lock.visible = shown and _lock_wanted
	_order.visible = shown and order_wanted and _order_allowed
	_cycle.visible = shown and not _manual
	_hold_chip.visible = shown and _hold_wanted


## When 蓄势 gives up its word a tick alone would leave an empty button while off.
func _hold_icon() -> Texture2D:
	return _hold_chip.get_theme_icon(&"checked" if _hold_chip.button_pressed else &"unchecked", &"CheckButton")


func _check_mark(button: Button) -> void:
	if button == _hold_chip and not _hold_worded:
		var icon: Texture2D = _hold_icon()
		var icon_size := Vector2(button.size.x, roundf(button.size.x * icon.get_height() / icon.get_width()))
		button.draw_texture_rect(icon, Rect2(((button.size - icon_size) * 0.5).floor(), icon_size), false)
	elif button.button_pressed:
		var y: float = floorf(button.size.y * 0.5)
		button.draw_polyline(PackedVector2Array([Vector2(5, y), Vector2(9, y + 4), Vector2(16, y - 5)]), UiPalette.LORE.lightened(0.4), 2.5, true)


## Two returning arrows distinguish the cycling preference from a status word. Draw them
## in the margin like the full bar's tick, independent of the locale's font coverage.
func _cycle_mark() -> void:
	var center := Vector2(11, floorf(_cycle.size.y * 0.5))
	var ink: Color = UiPalette.LORE.lightened(0.4)
	for sign: int in [1, -1]:
		var tip := center + Vector2(5, -3) * sign
		_cycle.draw_polyline(PackedVector2Array([center + Vector2(-6, 0) * sign, center + Vector2(-3, -3) * sign, tip]), ink, 2.0, true)
		_cycle.draw_colored_polygon(PackedVector2Array([tip + Vector2(2, 0) * sign, tip + Vector2(-3, -4) * sign, tip + Vector2(-3, 3) * sign]), ink)


## A crowded turn order may leave room for the explanation on two small lines.
func _fit_reason() -> void:
	var font: Font = _reason.get_theme_font("font")
	var wide: float = font.get_string_size(_reason.text, HORIZONTAL_ALIGNMENT_LEFT, -1, GameTheme.BODY_SIZE).x
	var px: int = 12 if wide > _reason.size.x else GameTheme.BODY_SIZE
	if _reason.get_theme_font_size("font_size") != px:
		_reason.add_theme_font_size_override("font_size", px)


func present(p: BattlePresentationProjection, flow: CombatBattleFlow, portrait: Callable, width: float, compact: bool) -> void:
	strip_art = ""
	shown = flow.available and p.completion_outcome < 0
	visible = shown and _host == null
	if not shown:
		strip_note = ""
		_show_lent()
		return
	_narrow = compact or width < 980
	_lock_id = flow.actor_id
	var foe: BattleParticipantProjection = p.participant(_lock_id)
	_lock_wanted = foe != null and foe.targetable and _lock_id != p.focused_target_id and not flow.running
	_lock.visible = _lock_wanted
	# What the stop is about (a plain hint is not: the stamp's word says as much).
	var about: bool = false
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
				about = true
			&"earned":
				stamp = tr("得拍")
				note = tr("赢得一拍，趁势出招。")
				about = true
			&"full":
				# TRANSLATORS: the 连战 bar's stamp when the move a 鬼笠馆 fighter held back (按刀) has come: this round they have one more.
				stamp = tr("蓄满")
				# TRANSLATORS: the 连战 bar's note under 蓄满: the held move has come; the player chooses this round's moves (or lets 连战 go on).
				note = tr("按着的那一拍到了，这一回合怎么出由你定。")
				about = true
			&"low":
				stamp = tr("危急")
				note = tr("精、气或神告急。")
				about = true
				alarm = true
			&"exposed":
				stamp = tr("破绽")
				note = tr("%s 露出破绽。") % who
				about = true
			&"target":
				stamp = tr("换敌")
				note = tr("选下一位对手。")
				about = true
			&"school":
				stamp = tr("追招")
				note = tr("有招可接，趁现在。")
				about = true
			&"held":
				alarm = true
				# TRANSLATORS: the 连战 bar's stamp when the player is held by an enemy (off balance, sealed, trapped) and has a move that answers it.
				stamp = tr("受制")
				# TRANSLATORS: the 连战 bar's note under 受制: the player may answer the hold with the one move that is lit (寂识·止念, once a fight) or let it pass with 收势.
				note = tr("被制住了：出手解开，或收势硬挨。")
				about = true
			&"blocked":
				note = tr("没有可用的普通招式。")
				about = true
			&"takeover":
				stamp = tr("接管")
		if not flow.manual and not flow.reminder.is_empty():
			var art: String = BattleActionPresentationCatalog.art_name(flow.reminder)
			var ready: String = tr("{art}可用").format({"art": art})
			if not about:
				stamp = tr("绝学")
				strip_art = art
			note = note + " · " + ready if about else ready
			about = true
		if flow.manual and flow.reason in [&"choose", &"opening", &"takeover", &""]:
			note = tr("逐拍手动")
	strip_note = note if about else ""
	_colour = Color("ae301a") if alarm else Color("7a5a26") if flow.running else Color("813c20")
	_stamp.text = stamp
	# Lent, the plain hint is the stamp's (the row has one sentence, the strip's).
	_stamp.tooltip_text = note if _host != null else stamp
	_seal.custom_minimum_size.x = maxf(STAMP_LEAST, ceilf(_stamp.get_minimum_size().x))
	_seal.queue_redraw()
	if _reason.text != note:
		_reason.text = note
		_fit_reason()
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
	_strategy_label.visible = not flow.manual
	_manual = flow.manual
	_held = flow.strategy
	_show_cycle()
	for i: int in _strategies.size():
		var button: Button = _strategies[i]
		button.set_pressed_no_signal(flow.strategy == i)
		button.visible = not flow.manual
		button.custom_minimum_size.x = 56 if _narrow else 76
	# 师娘线修补二 乙: 蓄势, only for one whose school holds and while 连战 picks at all.
	_hold_wanted = p.hold_offered and not flow.manual
	_hold_chip.set_pressed_no_signal(flow.holds)
	_hold_chip.visible = _hold_wanted
	_size_hold()
	_roster(p, portrait, width)
	_show_lent()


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
	# On the bar itself 蓄势 stands in the same row: the order is weighed against what is left.
	var room: float = width - (_hold_width(true) if _hold_wanted and _host == null else 0.0)
	order_wanted = ids.size() * (side + 3) <= room * 0.35
	_order.visible = order_wanted and (_host == null or _order_allowed)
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
		var colour: Color = Color("bb5133") if value.hostile_to_player else UiPalette.OURS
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


func _draw_seal() -> void:
	var patch := BattleMovePlaque.cut_box(Rect2(Vector2(1, 1), _seal.size - Vector2(2, 2)), 5, 6)
	_seal.draw_colored_polygon(patch, _colour)
