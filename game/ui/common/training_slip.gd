class_name TrainingSlip
extends VBoxContainer

## The slip before a 请教 settled at once (练功 一; DECISIONS「快结算」): what is there to spend, how
## far to go (练到) and the most to spend on it (最多花), what that likely comes to (LearnEstimate:
## nothing drawn), where the teacher's teaching ends; then 练, 跟着练一会儿 (the same run watched
## lesson by lesson, as before) or 算了 (B / Esc). Two sliders, so the keys, the pad and the mouse
## set them alike. The host fills it (ask()), shows it in its own page and starts the run.
signal chosen(target: int, budget: int, watched: bool)
signal cancelled

const Book := preload("res://ui/common/settings_book_controls.gd")
## The target offered first: up to the next level that is a multiple of this.
const FIRST_GOAL: int = 5
## A press of ← / → moves the spending by about this share of it.
const BUDGET_NOTCHES: int = 20

var heading: Label
var target: HSlider
var target_text: Label
var budget: HSlider
var budget_text: Label
var estimate_text: Label
var bound_text: Label
var go_button: Button
var watch_button: Button
var cancel_button: Button
var _estimate: Callable = Callable()
var _potential: int = 0


func _init() -> void:
	name = "TrainingSlip"
	add_theme_constant_override("separation", 5)
	heading = _label("Heading")
	target_text = _label("TargetText")
	target = _slider("Target")
	budget_text = _label("BudgetText")
	budget = _slider("Budget")
	estimate_text = _label("Estimate")
	var actions := HFlowContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	add_child(actions)
	# TRANSLATORS: on the slip before 请教 (DECISIONS「快结算」): begins the training, settled at once.
	go_button = _button(actions, "Go", "练")
	go_button.theme_type_variation = &"PrimaryButton"
	# TRANSLATORS: on the same slip: trains the same way but shows every lesson as it happens, for as long as the player likes.
	watch_button = _button(actions, "Watch", "跟着练一会儿")
	# TRANSLATORS: the hover of 跟着练一会儿: {nothing more is gained or spent that way}.
	watch_button.tooltip_text = "一招一式看着练，升一级就停，想走随时走。花费和规则都一样，没有额外好处。"
	# TRANSLATORS: on the same slip: goes back without training.
	cancel_button = _button(actions, "Cancel", "算了")
	# Last: where the page is narrow (a language with long words) the sliders and 练 stay in view.
	bound_text = _label("Bound")
	bound_text.theme_type_variation = &"MutedLabel"
	go_button.pressed.connect(_choose.bind(false))
	watch_button.pressed.connect(_choose.bind(true))
	cancel_button.pressed.connect(cancel)
	InputGlyphs.decorate(cancel_button, &"ui_cancel")
	target.value_changed.connect(func(_value: float) -> void: _tell())
	budget.value_changed.connect(func(_value: float) -> void: _tell())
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


## Whether a run can be asked about at all: a level left to reach and potential to spend.
static func has_choice(level: int, ceiling: int, potential: int) -> bool:
	return ceiling > level and potential > 0


## Shows the slip for `skill` (in the shown language) at `level`, taught up to `ceiling`, with
## `potential` to spend; `bound`: why no further; `estimate`: (target, budget) -> LearnEstimate.
func ask(skill: String, level: int, ceiling: int, potential: int, bound: String, estimate: Callable) -> void:
	_estimate = Callable()
	_potential = potential
	# TRANSLATORS: the head of the slip before 请教: {skill}, its {level} now and the {potential} points to spend.
	heading.text = ShownText.of(tr("「{skill}」{level} 级，可用潜能 {potential} 点").format({"skill": skill, "level": level, "potential": potential}))
	bound_text.text = ShownText.of(bound)
	bound_text.visible = not bound.is_empty()
	_range(target, level + 1, ceiling, 1)
	@warning_ignore("integer_division")
	target.value = mini(ceiling, (level / FIRST_GOAL + 1) * FIRST_GOAL)
	_range(budget, 1, potential, 1)
	budget.value = potential
	_estimate = estimate
	_tell()
	show()
	go_button.grab_focus()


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
	# TRANSLATORS: on the slip before 请教, over a slider: the level to stop at.
	target_text.text = ShownText.of(tr("练到 {level} 级").format({"level": int(target.value)}))
	# TRANSLATORS: on the slip before 请教, over a slider: the most potential to spend and what is kept at least.
	budget_text.text = ShownText.of(tr("最多花 {budget} 点潜能，至少留 {left} 点").format({"budget": int(budget.value), "left": _potential - int(budget.value)}))
	var likely: LearnEstimate = _estimate.call(int(target.value), int(budget.value))
	var words: Dictionary = {"level": likely.level, "count": likely.lessons, "time": RestLines.duration(likely.minutes)}
	var text: String
	if likely.minutes > 0:
		# TRANSLATORS: on the slip before 请教, what it likely comes to (an average, not a promise): the {level}, the {count} points of potential, the {time} the rests on the way take (半个时辰 …).
		text = tr("多半到 {level} 级，大约花 {count} 点潜能，连练带歇约{time}。")
	else:
		# TRANSLATORS: the same for a run with no rest on the way.
		text = tr("多半到 {level} 级，大约花 {count} 点潜能。")
	estimate_text.text = ShownText.of(text.format(words))


func _choose(watched: bool) -> void:
	if not visible:
		return
	hide()
	chosen.emit(int(target.value), int(budget.value), watched)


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
		return
	# The spending goes by shares of itself, not point by point, under the keys and the pad.
	var by: int = int(event.is_action_pressed(&"ui_right", true)) - int(event.is_action_pressed(&"ui_left", true))
	if by != 0 and budget.has_focus():
		@warning_ignore("integer_division")
		var notch: int = maxi(1, _potential / BUDGET_NOTCHES)
		var value: int = int(budget.value)
		budget.value = _potential - notch if by < 0 and value == _potential else value + by * notch
		get_viewport().set_input_as_handled()
