class_name TrainingSlip
extends VBoxContainer

## The slip before a 练习 settled at once (练功 二; DECISIONS「练习快结算」): how far to go (练到),
## what that comes to (PracticeEstimate: the count is exact) and where practice ends; then 练,
## 跟着练一会儿 (the same run watched step by step, as before) or 算了 (B / Esc). One slider, so the
## keys, the pad and the mouse set it alike. The host fills it (ask_offer()), shows it in its own
## page and starts the run.
## 请教一页 二: a teacher's page no longer asks through it (DECISIONS「师父的安排」: its plates say
## the price and go); what is left serves the 武学 page.
## `budget` is always -1 (practice spends no potential): kept for the hosts' one handler.
signal chosen(target: int, budget: int, watched: bool)
signal cancelled

const Book := preload("res://ui/common/settings_book_controls.gd")
const LINE_GAP: int = 5

var heading: Label
var target: HSlider
var target_text: Label
var estimate_text: Label
var bound_text: Label
var actions := HFlowContainer.new()
var go_button: Button
var watch_button: Button
var cancel_button: Button
var _estimate: Callable = Callable()


func _init() -> void:
	name = "TrainingSlip"
	add_theme_constant_override("separation", LINE_GAP)
	heading = _label("Heading")
	target_text = _label("TargetText")
	target = _slider("Target")
	estimate_text = _label("Estimate")
	actions.name = "Actions"
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	add_child(actions)
	# TRANSLATORS: on the slip before a continuous 练习 (DECISIONS「练习快结算」): begins the training, settled at once.
	go_button = _button(actions, "Go", "练")
	go_button.theme_type_variation = &"PrimaryButton"
	# TRANSLATORS: on the same slip: trains the same way but shows every lesson as it happens, for as long as the player likes.
	watch_button = _button(actions, "Watch", "跟着练一会儿")
	# TRANSLATORS: the hover of 跟着练一会儿: {nothing more is gained or spent that way}.
	watch_button.tooltip_text = "一招一式看着练，升一级就停，想走随时走。花费和规则都一样，没有额外好处。"
	# TRANSLATORS: on the same slip: goes back without training.
	cancel_button = _button(actions, "Cancel", "算了")
	cancel_button.theme_type_variation = &"QuietButton"
	# Last in the scroll: the slider comes first even with a long explanation.
	bound_text = _label("Bound")
	bound_text.theme_type_variation = &"MutedLabel"
	go_button.pressed.connect(_choose.bind(false))
	watch_button.pressed.connect(_choose.bind(true))
	cancel_button.pressed.connect(cancel)
	InputGlyphs.decorate(cancel_button, &"ui_cancel")
	target.value_changed.connect(func(_value: float) -> void: _tell())
	hide()


func _label(node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(label)
	return label


func _slider(node_name: String) -> HSlider:
	var slider := HSlider.new()
	slider.name = node_name
	slider.custom_minimum_size = Vector2(280, 24)
	slider.focus_mode = Control.FOCUS_ALL
	add_child(slider)
	Book.rail(slider)
	return slider


func _button(parent: Node, node_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(70, 44)
	parent.add_child(button)
	return button


## Shows the slip for the 练习 core offers (PracticeOffer: from which level, how far); `skill` and
## `basic`: the skill's and its basic skill's names in the shown language.
func ask_offer(offer: PracticeOffer, skill: String, basic: String) -> void:
	# The lambda keeps the offer (a method's Callable alone would not hold a RefCounted).
	ask_practice(skill, offer.level, offer.ceiling, practice_bound(offer, basic), func(target: int) -> PracticeEstimate:
		return offer.estimate(target))


## How far the 练习 offered goes, in words: the basic skill's level, or where 内力 / 法力 gives out.
func practice_bound(offer: PracticeOffer, basic: String) -> String:
	match offer.short_of:
		&"force":
			# TRANSLATORS: on the slip before 练习: the 内力 at hand pays for practising up to {level} only.
			return tr("内力只够练到 {level} 级").format({"level": offer.ceiling})
		&"mana":
			# TRANSLATORS: on the slip before 练习: the 法力 at hand pays for practising up to {level} only.
			return tr("法力只够练到 {level} 级").format({"level": offer.ceiling})
	# TRANSLATORS: on the slip before 练习: practice raises the skill to {level}, the level of {basic}.
	return tr("练习可练到 {level} 级（{basic}的等级）").format({"level": offer.ceiling, "basic": basic})


## Shows the slip for a 练习 of `skill` (in the shown language) at `level`, which practice takes up
## to `ceiling` (its basic skill's level); `bound`: that, in words; `estimate`: target ->
## PracticeEstimate. The level offered first is the furthest: practice spends nothing kept.
func ask_practice(skill: String, level: int, ceiling: int, bound: String, estimate: Callable) -> void:
	_estimate = Callable()
	# TRANSLATORS: the head of the slip before 练习: {skill} and its {level} now; practising spends no potential.
	heading.text = ShownText.of(tr("「{skill}」{level} 级，练习不花潜能").format({"skill": skill, "level": level}))
	bound_text.text = ShownText.of(bound)
	bound_text.visible = not bound.is_empty()
	_range(target, level + 1, ceiling, 1)
	target.value = ceiling
	_estimate = estimate
	_tell()
	show()
	_wire_focus()
	go_button.grab_focus()


## From the slider down to 练 and back.
func _wire_focus() -> void:
	var above: NodePath = NodePath()
	if target.visible and target.editable:
		target.focus_neighbor_bottom = target.get_path_to(go_button)
		above = go_button.get_path_to(target)
	for button: Button in [go_button, watch_button, cancel_button]:
		button.focus_neighbor_top = button.get_path_to(target) if not above.is_empty() else NodePath()


## A slider over [from, to]; with one value to choose it cannot be moved, nor take the focus.
func _range(slider: HSlider, from: int, to: int, step: int) -> void:
	slider.min_value = from
	slider.max_value = to
	slider.step = step
	slider.editable = to > from
	slider.focus_mode = Control.FOCUS_ALL if to > from else Control.FOCUS_NONE
	slider.modulate.a = 1.0 if to > from else 0.5


func _tell() -> void:
	if not _estimate.is_valid():
		return
	# TRANSLATORS: on the slip before 练习, over a slider: the level to stop at.
	target_text.text = ShownText.of(tr("练到 {level} 级").format({"level": int(target.value)}))
	var needed: PracticeEstimate = _estimate.call(int(target.value))
	var told: Dictionary = {"count": needed.count, "time": RestLines.duration(needed.minutes)}
	var line: String
	if needed.minutes > 0:
		# TRANSLATORS: on the slip before 练习, what it comes to: the {count} practices and the {time} the rests on the way take (半个时辰 …).
		line = tr("要练 {count} 次，连练带歇约{time}。")
	else:
		# TRANSLATORS: the same for a 练习 with no rest on the way.
		line = tr("要练 {count} 次。")
	estimate_text.text = ShownText.of(line.format(told))


func _choose(watched: bool) -> void:
	if not visible:
		return
	hide()
	chosen.emit(int(target.value), -1, watched)


func cancel() -> void:
	if not visible:
		return
	hide()
	cancelled.emit()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		cancel()
		get_viewport().set_input_as_handled()
