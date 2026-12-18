class_name TrainingSlip
extends VBoxContainer

## The slip before a 请教 settled at once (练功 一; DECISIONS「快结算」): what is there to spend, how
## far to go (练到) and the most to spend on it (最多花), what that likely comes to (LearnEstimate:
## nothing drawn), where the teacher's teaching ends; then 练, 跟着练一会儿 (the same run watched
## lesson by lesson, as before) or 算了 (B / Esc). Two sliders, so the keys, the pad and the mouse
## set them alike. The host fills it (ask()), shows it in its own page and starts the run.
## 练习 (练功 二; DECISIONS「练习快结算」) asks with the same slip (ask_practice()): how far, what that
## comes to (PracticeEstimate: the count is exact), no potential to set aside.
signal chosen(target: int, budget: int, watched: bool)
signal cancelled
## 改成练习: the host asks again with ask_practice().
signal swapped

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
var swap_button: Button
var cancel_button: Button
var _estimate: Callable = Callable()
var _potential: int = 0
## The slip asks about a 练习: no potential is spent, `budget` and its line are away.
var _practice: bool = false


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
	# 改成练习 on a row of its own under them: 练 / 跟着练一会儿 / 算了 stay one row.
	swap_button = _button(self, "Swap", "")
	swap_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# Last: where the page is narrow (a language with long words) the sliders and 练 stay in view.
	bound_text = _label("Bound")
	bound_text.theme_type_variation = &"MutedLabel"
	go_button.pressed.connect(_choose.bind(false))
	watch_button.pressed.connect(_choose.bind(true))
	cancel_button.pressed.connect(cancel)
	swap_button.pressed.connect(func() -> void: swapped.emit())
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
## `practice_to` above `level`: practising takes the skill there for no potential (`basic`: the
## basic skill under it, in the shown language), and the slip offers 改成练习.
func ask(skill: String, level: int, ceiling: int, potential: int, bound: String, estimate: Callable, practice_to: int = 0, basic: String = "") -> void:
	_estimate = Callable()
	_potential = potential
	_practice = false
	budget.show()
	budget_text.show()
	swap_button.visible = practice_to > level
	# TRANSLATORS: a button on the slip before 请教 a skill that practising raises as well: asks about 练习 instead, which takes it to {level} and spends no potential. Keep it short: one row of the slip.
	swap_button.text = tr("改成练习（到 {level} 级，不花潜能）").format({"level": practice_to})
	# TRANSLATORS: that button's hint: practice raises a skill as far as {basic}, the basic skill under it.
	swap_button.tooltip_text = ShownText.of(tr("练习最多练到和{basic}一样高。").format({"basic": basic}))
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
	_potential = 0
	_practice = true
	budget.hide()
	budget_text.hide()
	swap_button.hide()
	# TRANSLATORS: the head of the slip before 练习: {skill} and its {level} now; practising spends no potential.
	heading.text = ShownText.of(tr("「{skill}」{level} 级，练习不花潜能").format({"skill": skill, "level": level}))
	bound_text.text = ShownText.of(bound)
	bound_text.visible = not bound.is_empty()
	_range(target, level + 1, ceiling, 1)
	target.value = ceiling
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
	if _practice:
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
		return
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
	chosen.emit(int(target.value), -1 if _practice else int(budget.value), watched)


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
	if by != 0 and budget.has_focus() and not _practice:
		@warning_ignore("integer_division")
		var notch: int = maxi(1, _potential / BUDGET_NOTCHES)
		var value: int = int(budget.value)
		budget.value = _potential - notch if by < 0 and value == _potential else value + by * notch
		get_viewport().set_input_as_handled()
