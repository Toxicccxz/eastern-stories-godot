class_name TrainingSlip
extends VBoxContainer

## The slip before a 请教 settled at once (练功 一; DECISIONS「快结算」): what is there to spend, how
## far to go (练到) and the most to spend on it (最多花), what that likely comes to (LearnEstimate:
## nothing drawn), where the teacher's teaching ends; then 练, 跟着练一会儿 (the same run watched
## lesson by lesson, as before) or 算了 (B / Esc). Two sliders, so the keys, the pad and the mouse
## set them alike. The host fills it (ask()), shows it in its own page and starts the run.
## 练习 (练功 二; DECISIONS「练习快结算」) asks with the same slip (ask_practice()): how far, what that
## comes to (PracticeEstimate: the count is exact), no potential to set aside.
## 修炼帖 (练功 三; DECISIONS「修炼帖」): a road of several skills asks with it too (ask_plan()): one
## level aimed at and one potential set aside for all of them, each skill's line saying where it
## likely ends and how (请教, or 练习 for nothing), what stands in a skill's way said in so many
## words (not enabled, no sword, 实战经验), nothing done about it for the player.
signal chosen(target: int, budget: int, watched: bool)
signal cancelled
## 改成练习: the host asks again with ask_practice().
signal swapped

const Book := preload("res://ui/common/settings_book_controls.gd")
## The target offered first: up to the next level that is a multiple of this.
const FIRST_GOAL: int = 5
## A press of ← / → moves the spending by about this share of it.
const BUDGET_NOTCHES: int = 20
const LINE_GAP: int = 5

var heading: Label
## 修炼帖: the road's skills, a line each.
var plan_text: Label
var target: HSlider
var target_text: Label
var budget: HSlider
var budget_text: Label
var estimate_text: Label
var estimate_details: Label
var bound_text: Label
var actions := HFlowContainer.new()
var go_button: Button
var watch_button: Button
var swap_button: Button
var cancel_button: Button
var _estimate: Callable = Callable()
var _potential: int = 0
## The slip asks about a 练习: no potential is spent, `budget` and its line are away.
var _practice: bool = false
## The slip asks about a road (ask_plan()), with the teacher's name as authored.
var _plan: TrainingPlan
var _teacher: String = ""
## 修炼帖 remembers what the player kept back last time (-1: nothing yet); it spends nothing by itself.
var _kept_back: int = -1


func _init() -> void:
	name = "TrainingSlip"
	add_theme_constant_override("separation", LINE_GAP)
	heading = _label("Heading")
	target_text = _label("TargetText")
	target = _slider("Target")
	budget_text = _label("BudgetText")
	budget = _slider("Budget")
	estimate_text = _label("Estimate")
	estimate_details = _label("EstimateDetails")
	plan_text = _label("PlanSkills")
	plan_text.hide()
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
	cancel_button.theme_type_variation = &"QuietButton"
	# 改成练习 on a row of its own under them: 练 / 跟着练一会儿 / 算了 stay one row.
	swap_button = _button(self, "Swap", "")
	swap_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Last in the scroll: the sliders come first even with a long explanation.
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


## The teacher's paper keeps the decisions below the scroll. Put 练 and 算了
## together so only the longer 跟着练一会儿 needs a second line on narrow paper.
func pin_actions(foot: Control) -> void:
	# Leave room for both rails above two rows of buttons at 960 × 540.
	add_theme_constant_override("separation", 4 if foot != null else LINE_GAP)
	if foot != null:
		# Keep the expected outcome next to the skill even if the terms wrap.
		move_child(estimate_text, heading.get_index() + 1)
		actions.reparent(foot, false)
		actions.move_child(cancel_button, 1)
		actions.visible = visible
	else:
		move_child(estimate_text, budget.get_index())
		actions.reparent(self, false)
		move_child(actions, swap_button.get_index())
		actions.move_child(cancel_button, 2)
		actions.show()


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
	_plan = null
	plan_text.hide()
	watch_button.show()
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
	_wire_focus()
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
	_plan = null
	plan_text.hide()
	estimate_details.hide()
	estimate_text.theme_type_variation = &""
	watch_button.show()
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
	_wire_focus()
	go_button.grab_focus()


## Shows the slip for a road (TrainingPlan): `title` its name and `teacher` the teacher's, in the
## shown language. The level offered first is the next multiple of FIRST_GOAL over its lowest
## skill (the whole of 「都补上」); the potential all there is, less what was kept back last time.
func ask_plan(plan: TrainingPlan, title: String, teacher: String) -> void:
	_estimate = Callable()
	_plan = plan
	_teacher = teacher
	_potential = plan.potential
	_practice = false
	swap_button.hide()
	watch_button.hide()
	budget.visible = _potential > 0
	budget_text.visible = _potential > 0
	plan_text.show()
	# TRANSLATORS: the head of the 修炼帖 (the slip before a run along a road of a teacher's 请教 page): {path} the road, {potential} the points to spend.
	heading.text = ShownText.of(tr("「{path}」 · 可用潜能 {potential} 点").format({"path": title, "potential": _potential}))
	_range(target, plan.bottom(), plan.top(), 1)
	target.value = plan.first_target(FIRST_GOAL)
	_range(budget, 1, maxi(1, _potential), 1)
	budget.value = _potential - _kept_back if _kept_back > 0 and _kept_back < _potential else _potential
	_estimate = plan.estimate
	_tell()
	show()
	_wire_focus()
	go_button.grab_focus()

## From the sliders down to 练 and back. On the teacher's paper 改成练习
## stays in the scroll between the sliders and the decisions at the foot.
func _wire_focus() -> void:
	var steps: Array[Control] = []
	for slider: HSlider in [target, budget]:
		if slider.visible and slider.editable:
			steps.append(slider)
	swap_button.focus_neighbor_bottom = NodePath()
	swap_button.focus_neighbor_top = swap_button.get_path_to(steps.back()) if not steps.is_empty() else NodePath()
	if actions.get_parent() != self and swap_button.visible:
		steps.append(swap_button)
	for index: int in steps.size():
		var below: Control = steps[index + 1] if index + 1 < steps.size() else go_button
		steps[index].focus_neighbor_bottom = steps[index].get_path_to(below)
	for button: Button in [go_button, watch_button, cancel_button]:
		button.focus_neighbor_top = button.get_path_to(steps.back()) if not steps.is_empty() else NodePath()



## The road's skills, a line each (where each likely ends and how), and under them what stands in
## a skill's way and what the potential set aside likely leaves undone.
func _tell_plan() -> void:
	var aim: int = int(target.value)
	var purse: int = int(budget.value) if _potential > 0 else 0
	var likely: TrainingPlan.Estimate = _plan.estimate(aim, purse)
	var catalog: ContentCatalog = GameContent.catalog()
	var rows: PackedStringArray = []
	var notes: PackedStringArray = []
	var behind: PackedStringArray = []
	for member: TrainingPlan.Member in _plan.members:
		var skill: SkillDefinition = catalog.skill(member.skill_id)
		var skill_name: String = tr(skill.display_name)
		var to: int = likely.levels.get(member.skill_id, member.level)
		match member.how:
			TrainingPlan.How.LEARN:
				# TRANSLATORS: a skill's line on the 修炼帖: {skill} from level {from} likely to {to}, by lessons.
				rows.append(tr("{skill} {from} → {to} 级 · 请教").format({"skill": skill_name, "from": member.level, "to": to}))
				if to < mini(aim, member.ceiling):
					behind.append(skill_name)
				elif member.ceiling < aim:
					notes.append(LearnLines.quote_line(member.quote, _teacher, skill))
			TrainingPlan.How.PRACTICE:
				# TRANSLATORS: a skill's line on the 修炼帖: {skill} from level {from} to {to}, by practice, which spends no potential.
				rows.append(tr("{skill} {from} → {to} 级 · 练习，不花潜能").format({"skill": skill_name, "from": member.level, "to": to}))
				var basic: String = tr(catalog.skill(member.practice_use).display_name)
				match likely.short_of.get(member.skill_id, &""):
					&"force":
						# TRANSLATORS: under the 修炼帖's lines: the 内力 at hand pays for practising {skill} up to {level} only.
						notes.append(tr("「{skill}」：内力只够练到 {level} 级。").format({"skill": skill_name, "level": to}))
					&"mana":
						# TRANSLATORS: under the 修炼帖's lines: the 法力 at hand pays for practising {skill} up to {level} only.
						notes.append(tr("「{skill}」：法力只够练到 {level} 级。").format({"skill": skill_name, "level": to}))
					_:
						if to < aim and not likely.tired:
							# TRANSLATORS: under the 修炼帖's lines: practice takes {skill} no higher than {basic}, the basic skill under it.
							notes.append(tr("「{skill}」：练习最多练到和{basic}一样高。").format({"skill": skill_name, "basic": basic}))
			_:
				# TRANSLATORS: a skill's line on the 修炼帖 that this run leaves as it is: {skill} at {level}.
				rows.append(tr("{skill} {level} 级 · 这一趟不动").format({"skill": skill_name, "level": member.level}))
				if member.quote != null:
					notes.append(LearnLines.quote_line(member.quote, _teacher, skill))
		if member.how != TrainingPlan.How.PRACTICE and member.unmapped:
			# TRANSLATORS: under the 修炼帖's lines: {skill} is enabled on nothing, so it cannot be practised; the game does not enable it for the player.
			notes.append(tr("「{skill}」没有激发，练习不了；激发以后练习不花潜能。").format({"skill": skill_name}))
		elif member.how != TrainingPlan.How.PRACTICE and member.refused != null:
			notes.append_array(PackedStringArray(ColoredLine.texts(TrainingLines.practice(member.refused, skill))))
	plan_text.text = ShownText.of("\n".join(rows))
	if _potential > 0:
		budget_text.text = ShownText.of(_budget_line(purse))
	var line: String
	if not behind.is_empty():
		if likely.exact:
			# TRANSLATORS: above the sliders of the 修炼帖, where the price is exact (DECISIONS「请教的价钱是准的」): the run spends {count} points of potential and still falls short of the level aimed at. The details below say which skills.
			line = tr("花 {count} 点潜能，还到不了目标。").format({"count": likely.lessons})
		else:
			# TRANSLATORS: brief forecast above the sliders. The details below say which skills fall short.
			line = tr("约花 {count} 点潜能，可能达不到目标。").format({"count": likely.lessons})
	elif likely.lessons <= 0:
		# TRANSLATORS: on the 修炼帖, a run of practice alone.
		line = tr("只练习，不花潜能。")
	elif likely.exact:
		# TRANSLATORS: the cost of the whole training plan, in points of potential; the number is exact (what the run will spend).
		line = tr("花 {count} 点潜能。").format({"count": likely.lessons})
	else:
		# TRANSLATORS: estimated cost of the whole training plan, in points of potential.
		line = tr("大约花 {count} 点潜能。").format({"count": likely.lessons})
	estimate_text.text = ShownText.of(line)
	estimate_text.theme_type_variation = &"" if behind.is_empty() and not likely.tired else &"WarningLabel"
	var warning: String = ""
	if likely.tired:
		# No rest to take: why, in the run's own words.
		warning = tr(likely.bar) if not likely.bar.is_empty() else ""
	elif not behind.is_empty() and (likely.short or not likely.exact):
		# TRANSLATORS: joins the names of skills in a sentence (基本剑法、基本招架).
		var joint: String = tr("、")
		if likely.exact:
			# TRANSLATORS: added on the 修炼帖 when the potential set aside gives out (exact): {skills} (joined) fall short of {level}. The lowest skill is always raised first.
			warning = tr("潜能不够：{skills}到不了 {level} 级（先补等级最低的）。").format({"skills": joint.join(behind), "level": aim})
		else:
			# TRANSLATORS: added on the 修炼帖 when the potential set aside likely gives out: {skills} (joined) fall short of {level}. The lowest skill is always raised first.
			warning = tr("潜能多半不够：{skills}到不了 {level} 级（先补等级最低的）。").format({"skills": joint.join(behind), "level": aim})
	_details(likely.minutes, warning)
	var seen: PackedStringArray = []
	for note: String in notes:
		if not note.is_empty() and not seen.has(note):
			seen.append(note)
	bound_text.text = ShownText.of("\n".join(seen))
	bound_text.visible = not seen.is_empty()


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
	if _plan != null:
		_tell_plan()
		return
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
	budget_text.text = ShownText.of(_budget_line(int(budget.value)))
	var likely: LearnEstimate = _estimate.call(int(target.value), int(budget.value))
	estimate_text.theme_type_variation = &"WarningLabel" if likely.level < int(target.value) else &""
	if likely.exact:
		# TRANSLATORS: on the slip before 请教, where the price is exact (DECISIONS「请教的价钱是准的」): the level the run reaches and the potential it spends, which can differ from the target and spending limit.
		estimate_text.text = ShownText.of(tr("到 {level} 级，花 {count} 点潜能。").format({"level": likely.level, "count": likely.lessons}))
	else:
		# TRANSLATORS: the likely level and estimated cost, which can differ from the target and spending limit.
		estimate_text.text = ShownText.of(tr("多半到 {level} 级，大约花 {count} 点潜能。").format({"level": likely.level, "count": likely.lessons}))
	_details(likely.minutes, tr(likely.bar) if likely.tired and not likely.bar.is_empty() else "")


## The time and any shortfall may take several lines. Keep them below the
## sliders so that wrapping never pushes the projected cost off the paper.
func _details(minutes: int, warning: String = "") -> void:
	var lines: PackedStringArray = []
	if not warning.is_empty():
		lines.append(warning)
	if minutes > 0:
		# TRANSLATORS: approximate elapsed time for a lesson or a whole training plan, including rests.
		lines.append(tr("连练带歇约{time}。").format({"time": RestLines.duration(minutes)}))
	estimate_details.text = ShownText.of("\n".join(lines))
	estimate_details.visible = not lines.is_empty()


func _budget_line(purse: int) -> String:
	# TRANSLATORS: on the slip before 请教, over a slider: the most potential to spend and what is kept at least.
	return tr("最多花 {budget} 点潜能，至少留 {left} 点").format({"budget": purse, "left": _potential - purse})


func _choose(watched: bool) -> void:
	if not visible:
		return
	hide()
	if _plan != null:
		# What was kept back is remembered for the next slip; nothing is spent by that.
		_kept_back = _potential - int(budget.value) if _potential > 0 else _kept_back
		chosen.emit(int(target.value), int(budget.value) if _potential > 0 else 0, false)
		return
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
	if by != 0 and budget.has_focus() and not _practice and _potential > 0:
		@warning_ignore("integer_division")
		var notch: int = maxi(1, _potential / BUDGET_NOTCHES)
		var value: int = int(budget.value)
		budget.value = _potential - notch if by < 0 and value == _potential else value + by * notch
		get_viewport().set_input_as_handled()
