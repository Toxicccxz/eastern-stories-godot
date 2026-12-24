class_name MartialArtsPage
extends VBoxContainer

## The character panel's 武学 page (DECISIONS「武学谱」): the 武学谱 — the player's skills as a tree
## (MartialChart, drawn by MartialChartView) — with 下一步 over it and, beside it, the card of the
## entry chosen: what it is, its level and progress, how it rises (practice.c's reach, who teaches
## it and how far), and its actions — enable.c's 激发 / 停用, 练习 and 连续练习, exert, the 神通
## conjured at oneself (conjure.c: 空识, 游识), the spells cast at oneself (cast.c: 阴阳眼),
## self-learning. The 内力上限 entry's card holds 修炼: exercise, enforce, meditate, respirate.
## 研读 stays under the tree (a book is no entry yet). 练习, 打坐, 冥思 and 修行 also go on and on
## (连续练习 …, TrainingProgress) until something stops them. PlayerMartialArts owns the rules;
## the page shows the state and repeats the lines the log received last. Buttons are rebuilt
## only when the set of actions changes; a level won shows on the tree when the page is in view.

# TRANSLATORS: cmds/usr/skills.c: the rank of a martial skill, one per ten levels.
const SKILL_RANKS: Array[String] = [
	"初学乍练", "粗通皮毛", "半生不熟", "马马虎虎", "驾轻就熟", "出类拔萃",
	"神乎其技", "出神入化", "登峰造极", "一代宗师", "深不可测",
]
# TRANSLATORS: cmds/usr/skills.c: the rank of a knowledge skill (读书识字), one per ten levels.
const KNOWLEDGE_RANKS: Array[String] = [
	"新学乍用", "初窥门径", "略知一二", "马马虎虎", "已有小成", "心领神会",
	"了然於胸", "豁然贯通", "举世无双", "震古铄今", "深不可测",
]

# TRANSLATORS: the 武学 page's title over the tree of the player's skills.
const LOOKS_TITLE: String = "武学谱"
# TRANSLATORS: the 武学谱's three looks, as tabs: 谱 (columns of boards), 经脉 (a seated figure's meridians), 梅枝 (a plum branch).
const LOOK_NAMES: Array[String] = ["谱", "经脉", "梅枝"]

const Scroll := preload("res://ui/world/martial_scroll.gd")
## A look's button and the tree's least height: beside the card, and on a short canvas.
const LOOK_SIZE := Vector2(78, 40)
const COMPACT_LOOK_SIZE := Vector2(64, 32)
const CHART_HEIGHT: float = 300.0
## On the sheet, what an entry is takes this much to what can be done's 1 (two buttons wide).
const INFO_SHARE: float = 1.5
const COMPACT_CHART_HEIGHT: float = 120.0
var _scroll := Scroll.new()
var _looks_title := Label.new()

## 下一步 over the tree.
var steps_box: PanelContainer
## The 武学谱's looks (MartialChartPreference.Value order).
var look_buttons: Array[Button] = []
var steps_text: RichTextLabel
var chart_scroll: ScrollContainer
var chart_view: MartialChartView
## The chosen entry's card.
var card: PanelContainer
var card_scroll: ScrollContainer
var card_title: Label
var card_kind: Label
var card_level: Label
var card_bar: ProgressBar
var card_lines: RichTextLabel
var card_summary: Label
var card_actions: VBoxContainer
var drift_panel := DriftSensePanel.new()
var _tree_rows := VBoxContainer.new()
## DECISIONS「小屏菜单排法」: on a short canvas the page shows one thing at a time. The tree takes
## the whole width with a line about the chosen entry under it (`brief`); 详情, or a press on
## the chosen entry, lays that entry's card over all of it (the sheet) in two columns: what it
## is (`_card_info`) and what can be done (`_card_acts`).
var brief: HBoxContainer
var brief_name: Label
var brief_level: Label
var detail_button: Button
var back_button: Button
var _compact: bool = false
var _sheet: bool = false
var _tree_well: PanelContainer
## 下一步's row; on a short canvas the looks' buttons stand at its end (no 武学谱 heading).
var _top_row: HBoxContainer
var _looks_row: HBoxContainer
var _looks_rule: Control
var _brief_rule: Control
var _card_info: VBoxContainer
var _card_acts: VBoxContainer
var guide_button: Button
## 修炼 (the 内力上限 card): 打坐, 加力, 冥思, 修行.
var cultivation: VBoxContainer
var force_text: StatCell
## How far 打坐 / 冥思 / 修行 can raise their maximum (CultivationService's caps).
var force_cap_text: Label
var mana_cap_text: Label
var atman_cap_text: Label
var bellicosity_text: StatCell
var exercise_amount: SpinBox
var exercise_button: Button
var exercise_run_button: Button
## 练到 N 再停 (前两小时 A): the max_force a 连续打坐 runs on to; the id is the number, 0 不限 (with
## 快结算: on to the bottleneck). 连续冥思 and 连续修行 have theirs with 快结算 (DECISIONS「快结算」).
var exercise_target: OptionButton
var meditate_target: OptionButton
var respirate_target: OptionButton
## 快结算: the runs of this section watched step by step, as before (跟着练).
var reminder_button: Button
var watch_toggle: CheckButton
## 快结算: the slip before a 连续练习 (how far; 练, 跟着练一会儿 or 算了), on the card in its buttons' place.
var slip: TrainingSlip
var _slip_use: StringName = &""
var _slip_button: Button
const EXERCISE_TARGETS: Array[int] = [0, 10, 25, 50, 100, 200, 300, 500]
var enforce_amount: SpinBox
var enforce_button: Button
var mana_text: StatCell
var meditate_amount: SpinBox
var meditate_button: Button
var meditate_run_button: Button
var atman_text: StatCell
var respirate_amount: SpinBox
var respirate_button: Button
var respirate_run_button: Button
## DECISIONS「数值用到才出现」: the 冥思 and 修行 sections, there once 法力 and 灵力 are.
var meditate_rows: Array[Control] = []
var respirate_rows: Array[Control] = []
var _study_head := HBoxContainer.new()
## The book's last answer belongs by 研读, even while the sheet is closed.
var _study_lines: Array[ColoredLine] = []
var study_row: HFlowContainer
var feedback: Label
## The continuous 练习 / 打坐 / 冥思 / 修行 under way, under the row that started it.
var progress: TrainingProgress
## 歇到回满 (DECISIONS「歇到回满」), under the tree while 精, 气 or 神 is below full.
var rest_button: Button
## Action -> its button: enable:<use>:<skill>, disable:<use>, practice:<use>,
## practice_run:<use>, exert:<function>, conjure:<function>, cast:<function>,
## self_learn:<skill>, study:<item instance>.
var buttons: Dictionary[String, Button] = {}
## Each entry's row of buttons on the card (only the chosen one's shows).
var action_rows: Dictionary[String, HFlowContainer] = {}
## Action -> the entry whose card has it.
var _action_entry: Dictionary[String, String] = {}
var chart: MartialChart
var chosen: String = ""
var _session: WorldSessionController
var _layout_key: String = "-"
var _shown_factor: int = -1
## The 神通's lines after a 神通 button, else null (the page repeats PlayerMartialArts').
var _last_lines: Variant = null
## The button that started the run under way (it takes the focus back).
var _run_button: Button
## Each entry's level as last shown: a rise shows on the tree.
var _levels: Dictionary[String, int] = {}
## While the page is built: where rows go.
var _into: Container = self
## Where 指路 leads for the chosen entry: [map_id, zone_id, who] or [].
var _guide: Array = []
var _steps: Array[MartialSteps.Step] = []
## The chart's teachers who are nowhere to be found now: 下一步 names none of them.
var _away: Array[StringName] = []
var _guide_key: String = "-"
## The card's rows (what the D-pad walks, top to bottom).
var _card_rows: BoxContainer
var _wire_queued: bool = false
## The card's first control the D-pad reaches: back on it, the card shows its top again.
var _card_first: Control
var _viewport: Viewport

# TRANSLATORS: the 武学 page's 神通 buttons' tooltips (daemon/class/bonze/essencemagic/): their costs and what may come of them.
const CONJURE_HINTS: Dictionary[StringName, String] = {
	&"void_sense": "施展「空识神通」：静思入定，有机会把灵力化为潜能（50 灵力、50 精）；也可能潜能降低，或一无所获。",
	&"drift_sense": "施展「游识神通」：去到一个你见过的人身边，可以跨地图（75 灵力、30 精）。对方的灵力越强，越难感应得到。",
}
# TRANSLATORS: the 武学谱 card: what kind of entry is chosen.
const KIND_NAMES: Dictionary[int, String] = {
	MartialChart.Kind.BASIC: "基本功",
	MartialChart.Kind.SPECIAL: "特殊武功",
	MartialChart.Kind.PERFORM: "绝招",
	MartialChart.Kind.EXERT: "运功",
	MartialChart.Kind.CONJURE: "神通",
	MartialChart.Kind.CAST: "法术",
	MartialChart.Kind.CAP: "修炼",
}


func _init() -> void:
	name = "MartialArts"
	# The tree takes the height the menu has.
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	_top_row = HBoxContainer.new()
	_top_row.name = "Top"
	_top_row.add_theme_constant_override("separation", 10)
	add_child(_top_row)
	steps_box = PanelContainer.new()
	steps_box.name = "Steps"
	steps_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_row.add_child(steps_box)
	steps_text = RichTextLabel.new()
	steps_text.name = "StepsText"
	steps_text.add_theme_color_override("default_color", UiPalette.LIGHT_TEXT)
	steps_text.add_theme_font_size_override("normal_font_size", GameTheme.BODY_SIZE)
	steps_text.bbcode_enabled = true
	steps_text.fit_content = true
	steps_text.scroll_active = false
	steps_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	steps_text.meta_clicked.connect(_on_step_clicked)
	steps_box.add_child(steps_text)
	var body := HBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 0)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)
	var tree_well := PanelContainer.new()
	tree_well.name = "TreeWell"
	tree_well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_well.size_flags_stretch_ratio = 2.04
	body.add_child(tree_well)
	_tree_well = tree_well
	_tree_rows.name = "TreeRows"
	_tree_rows.add_theme_constant_override("separation", 0)
	tree_well.add_child(_tree_rows)
	tree_well.add_child(drift_panel)
	var switch_row := HBoxContainer.new()
	switch_row.name = "Looks"
	switch_row.add_theme_constant_override("separation", 4)
	_tree_rows.add_child(switch_row)
	_looks_row = switch_row
	_looks_title.name = "LooksTitle"
	_looks_title.text = LOOKS_TITLE
	_looks_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	switch_row.add_child(_looks_title)
	var looks := ButtonGroup.new()
	for style: int in LOOK_NAMES.size():
		var look := Button.new()
		look.name = "Look%d" % style
		look.text = LOOK_NAMES[style]
		look.toggle_mode = true
		look.button_group = looks
		look.set_meta(TitleMenuFx.NO_ARROW, true)
		look.custom_minimum_size = LOOK_SIZE
		# _lay_out() sizes it.
		look.set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
		Scroll.button(look)
		look.pressed.connect(_switch_look.bind(style))
		switch_row.add_child(look)
		look_buttons.append(look)
	_looks_rule = Scroll.divider(23)
	_looks_rule.set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	_tree_rows.add_child(_looks_rule)
	chart_scroll = ScrollContainer.new()
	chart_scroll.name = "ChartScroll"
	chart_scroll.custom_minimum_size = Vector2(0, CHART_HEIGHT)
	chart_scroll.set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	chart_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_scroll.follow_focus = true
	_tree_rows.add_child(chart_scroll)
	chart_view = MartialChartView.new()
	chart_view.entry_chosen.connect(_choose)
	chart_view.entry_pressed.connect(_on_entry_pressed)
	# DECISIONS「手柄焦点区」: past the picture's top the looks, past its right the card, under it 研读.
	chart_view.focus_exits = {SIDE_TOP: _pressed_look, SIDE_RIGHT: _tree_right, SIDE_BOTTOM: _tree_under}
	chart_scroll.add_child(chart_view)
	# Recompute after the scroll has finished sorting its children and measuring its bars.
	chart_scroll.resized.connect(_size_chart, CONNECT_DEFERRED)
	_brief_rule = Scroll.divider(9)
	_tree_rows.add_child(_brief_rule)
	brief = HBoxContainer.new()
	brief.name = "Brief"
	brief.add_theme_constant_override("separation", 12)
	_tree_rows.add_child(brief)
	brief_name = Label.new()
	brief_name.name = "BriefName"
	brief_name.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	Scroll.lettering(brief_name, Scroll.PEN, GameTheme.BODY_SIZE)
	brief.add_child(brief_name)
	brief_level = Label.new()
	brief_level.name = "BriefLevel"
	brief_level.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	brief_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brief_level.clip_text = true
	brief_level.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	Scroll.lettering(brief_level, Color("873a1f"), GameTheme.BODY_SIZE)
	brief.add_child(brief_level)
	# TRANSLATORS: the 武学 page on a small screen: under the tree, beside the chosen entry's name and level; opens that entry's card (what it is, 练习, 打坐 …) over the tree.
	detail_button = _button(brief, "Detail", "详情", BrushLook.Role.MAIN)
	detail_button.custom_minimum_size = Vector2(80, 32)
	detail_button.pressed.connect(open_sheet)
	FocusZone.mark(brief, {SIDE_TOP: _chosen_node, SIDE_BOTTOM: _first_study})
	card = PanelContainer.new()
	card.name = "Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 290
	body.add_child(card)
	card_scroll = ScrollContainer.new()
	card_scroll.name = "CardScroll"
	card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card_scroll.follow_focus = true
	# The right stick scrolls a card taller than its place.
	card_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	card.add_child(card_scroll)
	# Zones (DECISIONS「手柄焦点区」): ← and ↑ past the card, and B on it, go back to its entry on
	# the tree; so do ↓ from the looks and ↑ from 研读.
	FocusZone.mark(card, {SIDE_LEFT: _card_out, SIDE_TOP: _card_out}, _card_back)
	FocusZone.mark(switch_row, {SIDE_BOTTOM: _under_looks})
	# One column beside the tree; two side by side as the sheet (_lay_out()).
	var rows := BoxContainer.new()
	rows.name = "Rows"
	rows.vertical = true
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 5)
	card_scroll.add_child(rows)
	_card_rows = rows
	_card_info = _card_column("Info", INFO_SHARE)
	_card_acts = _card_column("Acts", 1.0)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 8)
	_card_info.add_child(head)
	back_button = _button(head, "Back", "返回", BrushLook.Role.QUIET)
	back_button.custom_minimum_size = Vector2(80, 32)
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_button.pressed.connect(step_back)
	InputGlyphs.decorate(back_button, &"ui_cancel")
	back_button.hide()
	_into = head
	card_kind = _label("Kind")
	# Leave the whole kind and its seal beside 返回 before sharing out the remaining width.
	card_kind.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	card_kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Scroll.kind_label(card_kind)
	_into = _card_info
	card_title = _label("Title")
	_headings()
	card_level = _label("Level")
	Scroll.lettering(card_level, Color("873a1f"))
	card_bar = ProgressBar.new()
	card_bar.name = "LevelBar"
	card_bar.show_percentage = false
	card_bar.custom_minimum_size = Vector2(0, 7)
	card_bar.add_theme_stylebox_override("background", Scroll.Paper.box(Color("cbb183"), Color("b99866")))
	card_bar.add_theme_stylebox_override("fill", Scroll.Paper.box(UiPalette.LACQUER, UiPalette.LACQUER, 0))
	_card_info.add_child(card_bar)
	card_lines = RichTextLabel.new()
	card_lines.name = "Lines"
	card_lines.add_theme_color_override("default_color", Scroll.PEN)
	card_lines.add_theme_font_size_override("normal_font_size", GameTheme.BODY_SIZE)
	card_lines.bbcode_enabled = true
	card_lines.fit_content = true
	card_lines.scroll_active = false
	card_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_info.add_child(card_lines)
	_into = _card_acts
	card_actions = VBoxContainer.new()
	card_actions.name = "Actions"
	_card_acts.add_child(card_actions)
	slip = TrainingSlip.new()
	_card_acts.add_child(slip)
	slip.chosen.connect(_slip_chosen)
	slip.cancelled.connect(_slip_cancelled)
	for label: Label in [slip.heading, slip.target_text, slip.budget_text, slip.estimate_text]:
		Scroll.lettering(label)
	Scroll.lettering(slip.bound_text, UiPalette.INK_SOFT)
	Scroll.button(slip.go_button, BrushLook.Role.MAIN)
	Scroll.button(slip.watch_button)
	Scroll.button(slip.cancel_button, BrushLook.Role.QUIET)
	drift_panel.bind_card(_card_acts)
	reminder_button = _button(_card_acts, "ArtReminder", "")
	reminder_button.toggle_mode = true
	Scroll.button(reminder_button)
	reminder_button.toggled.connect(_toggle_reminder)
	guide_button = _button(_card_acts, "Guide", "")
	guide_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	guide_button.pressed.connect(_point_the_way)
	_build_cultivation(_card_acts)
	_into = _card_acts
	card_summary = _label("Summary")
	Scroll.lettering(card_summary, UiPalette.INK_SOFT)
	# Not "Feedback": SharedGameplayUI copies a panel's Feedback label into the log,
	# and these lines are there already.
	feedback = _label("LastLines")
	rest_button = _button(_card_acts, "Rest", RestLines.BUTTON)
	rest_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rest_button.pressed.connect(_rest)
	_study_head.name = "StudyHead"
	_study_head.add_theme_constant_override("separation", 16)
	add_child(_study_head)
	var study_title := Label.new()
	study_title.name = "StudyTitle"
	study_title.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	study_title.text = "研读"
	study_title.theme_type_variation = &"HeadingLabel"
	_study_head.add_child(study_title)
	_into = self
	study_row = HFlowContainer.new()
	study_row.name = "Study"
	study_row.add_theme_constant_override("h_separation", 8)
	study_row.add_theme_constant_override("v_separation", 8)
	add_child(study_row)
	FocusZone.mark(study_row, {SIDE_TOP: _over_study})
	progress = TrainingProgress.new()
	_card_acts.add_child(progress)
	progress.finished.connect(_run_finished)
	Scroll.lettering(progress.status)
	Scroll.button(progress.stop_button)
	for bar: ScrollBar in [card_scroll.get_v_scroll_bar(), chart_scroll.get_v_scroll_bar(), chart_scroll.get_h_scroll_bar()]:
		Scroll.scroll_bar(bar)
	add_child(_scroll)
	_scroll.bind_panels(body, tree_well, card, steps_box)
	_lay_out()


## One of the card's two columns.
func _card_column(node_name: String, share: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = node_name
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = share
	column.add_theme_constant_override("separation", 5)
	_card_rows.add_child(column)
	return column


func _headings() -> void:
	Scroll.heading(_looks_title, 39)
	Scroll.lettering(card_title, Scroll.PEN, GameTheme.PIXEL_SIZE if MessageGrammar.shows_chinese() else GameTheme.BODY_SIZE)


## 修炼: the 打坐, 加力, 冥思 and 修行 rows, on the 内力上限 card.
func _build_cultivation(parent: Container) -> void:
	cultivation = VBoxContainer.new()
	cultivation.name = "Cultivation"
	cultivation.add_theme_constant_override("separation", 6)
	parent.add_child(cultivation)
	_into = cultivation
	force_text = _stat_line("Force")
	force_cap_text = _label("ForceCap")
	bellicosity_text = _stat_line("Bellicosity")
	_label("ExerciseCost").text = "每次花费的气"
	var exercise := HFlowContainer.new()
	exercise.name = "Exercise"
	exercise.add_theme_constant_override("h_separation", 8)
	exercise.add_theme_constant_override("v_separation", 8)
	cultivation.add_child(exercise)
	exercise_amount = SpinBox.new()
	exercise_amount.name = "ExerciseAmount"
	# exercise.c's minimum; its help gives 30 as the usual amount.
	exercise_amount.min_value = 10
	exercise_amount.max_value = 100000
	exercise_amount.step = 1
	exercise_amount.value = 30
	exercise.add_child(exercise_amount)
	exercise_button = _button(exercise, "ExerciseButton", "打坐")
	exercise_button.pressed.connect(_exercise)
	# TRANSLATORS: the 武学 page's button that does 打坐 again and again until something stops it (DECISIONS「连续修炼」).
	exercise_run_button = _button(exercise, "ExerciseRunButton", "连续打坐")
	exercise_run_button.pressed.connect(_cultivate.bind(TrainingRun.Kind.EXERCISE))
	exercise_target = _target_box(exercise, "Exercise")
	# TRANSLATORS: native (DECISIONS「快结算」): a switch under 打坐: the runs of 打坐, 冥思 and 修行 are shown step by step instead of settled at once.
	watch_toggle = CheckButton.new()
	watch_toggle.name = "Watch"
	watch_toggle.text = "跟着练"
	# TRANSLATORS: the hover of the 跟着练 switch.
	watch_toggle.tooltip_text = "一遍一遍看着练，想停随时停。花费和规则都一样，没有额外好处。"
	watch_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	watch_toggle.toggled.connect(func(_on: bool) -> void: _label_exercise_targets())
	cultivation.add_child(watch_toggle)
	for state_colour: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		watch_toggle.add_theme_color_override(state_colour, Scroll.PEN)
	var enforce_title: Label = _label("EnforceTitle")
	enforce_title.text = "加力"
	Scroll.lettering(enforce_title, UiPalette.LACQUER)
	var enforce := HBoxContainer.new()
	enforce.name = "Enforce"
	enforce.add_theme_constant_override("separation", 8)
	cultivation.add_child(enforce)
	enforce_amount = SpinBox.new()
	enforce_amount.name = "EnforceAmount"
	# enforce.c: 0 (none) to query_skill("force") / 2 points of force a hit.
	enforce_amount.min_value = 0
	enforce_amount.step = 1
	enforce.add_child(enforce_amount)
	enforce_button = _button(enforce, "EnforceButton", "加力")
	enforce_button.pressed.connect(_enforce)
	var meditate_title: Label = _label("MeditateTitle")
	meditate_title.text = "冥思"
	Scroll.lettering(meditate_title, UiPalette.LACQUER)
	mana_text = _stat_line("Mana")
	mana_cap_text = _label("ManaCap")
	var meditate_cost: Label = _label("MeditateCost")
	meditate_cost.text = "每次花费的神"
	meditate_amount = _cost_box("Meditate")
	meditate_rows.append_array([meditate_title, mana_text, mana_cap_text, meditate_cost, meditate_amount.get_parent()])
	meditate_button = _button(meditate_amount.get_parent(), "MeditateButton", "冥思")
	meditate_button.pressed.connect(_meditate)
	# TRANSLATORS: the 武学 page's button that does 冥思 again and again until something stops it.
	meditate_run_button = _button(meditate_amount.get_parent(), "MeditateRunButton", "连续冥思")
	meditate_run_button.pressed.connect(_cultivate.bind(TrainingRun.Kind.MEDITATE))
	meditate_target = _target_box(meditate_amount.get_parent(), "Meditate")
	var respirate_title: Label = _label("RespirateTitle")
	respirate_title.text = "修行"
	Scroll.lettering(respirate_title, UiPalette.LACQUER)
	atman_text = _stat_line("Atman")
	atman_cap_text = _label("AtmanCap")
	var respirate_cost: Label = _label("RespirateCost")
	respirate_cost.text = "每次花费的精"
	respirate_amount = _cost_box("Respirate")
	respirate_rows.append_array([respirate_title, atman_text, atman_cap_text, respirate_cost, respirate_amount.get_parent()])
	respirate_button = _button(respirate_amount.get_parent(), "RespirateButton", "修行")
	respirate_button.pressed.connect(_respirate)
	# TRANSLATORS: the 武学 page's button that does 修行 again and again until something stops it.
	respirate_run_button = _button(respirate_amount.get_parent(), "RespirateRunButton", "连续修行")
	respirate_run_button.pressed.connect(_cultivate.bind(TrainingRun.Kind.RESPIRATE))
	respirate_target = _target_box(respirate_amount.get_parent(), "Respirate")
	_label_exercise_targets()
	for spin: SpinBox in [exercise_amount, enforce_amount, meditate_amount, respirate_amount]:
		Scroll.number(spin)
	for target: OptionButton in _target_boxes():
		Scroll.button(target)
		target.add_theme_constant_override("modulate_arrow", 1)
	for single: Button in [exercise_button, meditate_button, respirate_button]:
		Scroll.button(single, BrushLook.Role.MAIN)


## How far a run of `kind` goes: 不限 and the 练到 N beside its 连续 button.
func _target_box(parent: Node, kind: String) -> OptionButton:
	var box := OptionButton.new()
	box.name = kind + "Target"
	box.custom_minimum_size = Vector2(120, 40)
	for target: int in EXERCISE_TARGETS:
		box.add_item("", target)
	parent.add_child(box)
	return box


func _target_boxes() -> Array[OptionButton]:
	return [exercise_target, meditate_target, respirate_target]


## The runs go to their goal at once (快结算), not watched.
func _settles() -> bool:
	return GameContent.catalog().pacing().training_settle and not watch_toggle.button_pressed


func configure(session: WorldSessionController) -> void:
	_session = session


## The menu's keys and pad start on the chosen entry of the tree.
func focus_target() -> Control:
	if drift_panel.visible:
		return drift_panel.focus_target()
	var item: MartialChartNode = chart_view.node(chosen) if chart_view != null else null
	return item if item != null and item.is_visible_in_tree() else FocusNav.first_focusable(self)


## The targets are filled in (练到 25): a language switch writes them again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE:
		_viewport = get_viewport()
		if not _viewport.gui_focus_changed.is_connected(_on_focus_changed):
			_viewport.gui_focus_changed.connect(_on_focus_changed)
	elif what == NOTIFICATION_EXIT_TREE:
		if _viewport != null and _viewport.gui_focus_changed.is_connected(_on_focus_changed):
			_viewport.gui_focus_changed.disconnect(_on_focus_changed)
		_viewport = null
	elif what == NOTIFICATION_TRANSLATION_CHANGED and respirate_target != null:
		_label_exercise_targets()
		_headings()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and chart_view != null and not is_visible_in_tree():
		if drift_panel.visible:
			end_drift()
		slip.cancel()
		# The page opens on the tree again.
		close_sheet()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and chart_view != null and is_visible_in_tree():
		_scroll.unroll()
		# Each time the page is opened the tree draws itself out again.
		chart_view.replay_reveal()
		_queue_wire()


func _label_exercise_targets() -> void:
	var settles: bool = _settles()
	# TRANSLATORS: a run's target when it is settled at once (DECISIONS「快结算」): on to the bottleneck (the most the basic skill allows).
	var open_end: String = tr("到瓶颈") if settles else tr("不限")
	for box: OptionButton in _target_boxes():
		if box == exercise_target:
			# TRANSLATORS: the 武学 page beside 连续打坐: how far it runs (前两小时 A); 不限 stops at the first raised maximum.
			box.tooltip_text = "" if settles else "连续打坐练到这个内力上限再停；不限则上限每涨一点就停"
		for index: int in box.item_count:
			var target: int = box.get_item_id(index)
			# TRANSLATORS: 连续打坐's target: 不限 (stop at the first raise) or 练到 {target} (a max_force number).
			box.set_item_text(index, open_end if target == 0 else tr("练到 {target}").format({"target": target}))


## Fills the page from the current state, in the shown language.
func refresh() -> void:
	if drift_panel.visible:
		return
	if _session == null or not _session.is_initialized() or _session.player_runtime() == null:
		return
	var arts: PlayerMartialArts = _session.martial_arts()
	var state: CharacterState = _session.player_runtime().state
	var catalog: ContentCatalog = GameContent.catalog()
	var modifiers: Dictionary[StringName, int] = {}
	for use_id: StringName in SkillUseIds.KINDS:
		modifiers[use_id] = arts.apply_modifier(use_id)
	chart = MartialChart.of(state, catalog, modifiers)
	_away = WorldStoryPresence.away(_session, chart.teachers())
	_steps = chart.next_steps(2, _session.player_runtime().armor.occupied_slots(), _away)
	if chosen.is_empty() or chart.entry(chosen) == null:
		chosen = _first_choice()
	_show_numbers(state, catalog)
	var caps: Array = [
		[force_cap_text, TrainingRun.Kind.EXERCISE, state.recovery.inner_force.maximum, CultivationService.exercise_cap(state, arts.apply_modifier(&"force")), SkillIds.FORCE],
		[mana_cap_text, TrainingRun.Kind.MEDITATE, state.recovery.mana.maximum, CultivationService.meditate_cap(state), SkillIds.SPELLS],
		[atman_cap_text, TrainingRun.Kind.RESPIRATE, state.recovery.atman.maximum, CultivationService.respirate_cap(state), SkillIds.MAGIC],
	]
	for cap: Array in caps:
		(cap[0] as Label).text = _cap_line(cap[1], cap[2], cap[3], catalog.skill(cap[4]))
	# What 打坐, 冥思 and 修行 need before they grow anything stands where the bottleneck would
	# (DECISIONS「打坐做不了就说」), and their keys are greyed below.
	var wanting: Array[String] = [arts.cultivation_hint(SkillIds.FORCE), arts.cultivation_hint(SkillIds.SPELLS), arts.cultivation_hint(SkillIds.MAGIC)]
	for which: int in caps.size():
		var line := caps[which][0] as Label
		if not wanting[which].is_empty():
			line.text = wanting[which]
		Scroll.lettering(line, UiPalette.LACQUER if not wanting[which].is_empty() else Scroll.PEN)
	enforce_amount.max_value = arts.enforce_limit()
	# The amount follows the factor whenever the factor changes.
	if state.attributes.force_factor != _shown_factor:
		_shown_factor = state.attributes.force_factor
		enforce_amount.set_value_no_signal(mini(_shown_factor, arts.enforce_limit()))
	var functions: Array[StringName] = arts.exert_functions()
	var conjures: Array[StringName] = _session.essence_magic().self_conjures()
	var spells: Array[StringName] = arts.self_spells()
	var learnable: Array[StringName] = []
	for skill_id: StringName in SelfLearningService.SELF_LEARNABLE:
		if state.skills.raw_level(skill_id) > 0 and catalog.skill(skill_id) != null:
			learnable.append(skill_id)
	var books: Array[PlayerInventoryRowProjection] = arts.study_items()
	var placed: Dictionary[String, PackedStringArray] = _place_actions(state, functions, conjures, spells, learnable)
	var keys: PackedStringArray = []
	for key: String in placed:
		keys.append(key + "=" + ",".join(placed[key]))
	for book: PlayerInventoryRowProjection in books:
		keys.append("study:%s" % book.item_instance_id)
	var key: String = "|".join(keys)
	if key != _layout_key:
		_layout_key = key
		_rebuild(placed, books)
	_label_buttons(learnable, books, catalog)
	for use_id: StringName in SkillUseIds.KINDS:
		var practice: String = "practice:%s" % use_id
		if buttons.has(practice):
			buttons[practice].tooltip_text = arts.practice_hint(use_id)
			buttons["practice_run:%s" % use_id].tooltip_text = arts.practice_hint(use_id)
	# While a run goes on, only its 停止 can be pressed; while the slip asks, only the slip.
	var running: bool = progress.running() or slip.visible
	for button: Button in buttons.values() + [exercise_button, exercise_run_button, enforce_button, meditate_button, meditate_run_button, respirate_button, respirate_run_button, guide_button]:
		button.disabled = running
	for which: int in wanting.size():
		for sitting: Button in [[exercise_button, exercise_run_button], [meditate_button, meditate_run_button], [respirate_button, respirate_run_button]][which]:
			sitting.disabled = running or not wanting[which].is_empty()
			sitting.tooltip_text = wanting[which]
	for amount: SpinBox in [exercise_amount, enforce_amount, meditate_amount, respirate_amount]:
		amount.editable = not running
	var maxima: Array[int] = [state.recovery.inner_force.maximum, state.recovery.mana.maximum, state.recovery.atman.maximum]
	for which: int in _target_boxes().size():
		var box: OptionButton = _target_boxes()[which]
		box.disabled = running
		# 快结算: what is reached already is no target any more.
		for index: int in box.item_count:
			box.set_item_disabled(index, GameContent.catalog().pacing().training_settle and box.get_item_id(index) > 0 and box.get_item_id(index) <= maxima[which])
		if box.selected > 0 and box.is_item_disabled(box.selected):
			box.select(0)
	watch_toggle.visible = GameContent.catalog().pacing().training_settle
	watch_toggle.disabled = running
	meditate_target.visible = watch_toggle.visible
	respirate_target.visible = watch_toggle.visible
	rest_button.visible = WorldSessionController.rest_offered() and not RestRules.rested(state)
	var refused: String = _session.rest_refusal()
	rest_button.disabled = running or not refused.is_empty()
	rest_button.tooltip_text = _session.rest_hint() if refused.is_empty() else refused
	_show_feedback(_last_lines if _last_lines != null else arts.last_lines)
	var before: Vector2 = chart_view.canvas()
	for style: int in look_buttons.size():
		look_buttons[style].set_pressed_no_signal(style == MartialChartPreference.style)
		look_buttons[style].disabled = running
	chart_view.female = state.gender == CharacterState.GENDER_FEMALE
	chart_view.set_style(MartialChartPreference.style as MartialChartView.Style)
	chart_view.show_chart(chart, chosen)
	if chart_view.canvas() != before:
		_rest_the_scroll.call_deferred()
	_show_steps()
	_fill_card()
	_celebrate_rises()


## Keep a single copy of the latest result beside its controls. A book has no chart entry.
func _show_feedback(lines: Array[ColoredLine]) -> void:
	var study: bool = _study_head.visible and is_same(lines, _study_lines)
	var home: Container = _study_head if study else _card_acts
	if feedback.get_parent() != home:
		feedback.reparent(home, false)
		feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL if study else Control.SIZE_FILL
		feedback.add_theme_color_override("font_color", UiPalette.LIGHT_TEXT if study else Scroll.PEN)
		if not study:
			home.move_child(feedback, rest_button.get_index())
	feedback.text = "\n".join(ColoredLine.texts(lines))
	feedback.visible = not feedback.text.is_empty()


## The player picks another look for the 武学谱: kept with the settings (the shell, when there is one).
func _switch_look(style: int) -> void:
	if style == MartialChartPreference.style or not MartialChartPreference.is_valid(style):
		return
	if not close_sheet():
		look_buttons[MartialChartPreference.style].set_pressed_no_signal(true)
		return
	MartialChartPreference.style = style
	var host: Node = get_tree().get_first_node_in_group(GameMenu.HOST_GROUP) if is_inside_tree() else null
	if host != null and host.has_method(&"persist_martial_chart_style"):
		host.call(&"persist_martial_chart_style", style)
	refresh()


## A new picture: the scroll where the picture wants it (经脉: the figure in the middle).
func _rest_the_scroll() -> void:
	var at: Vector2 = chart_view.preferred_scroll(chart_scroll.size)
	chart_scroll.scroll_horizontal = int(at.x)
	chart_scroll.scroll_vertical = int(at.y)
	# In a wider translation the selected label can be beyond the centred view.
	var item: MartialChartNode = chart_view.node(chosen)
	if item != null and chart_scroll.is_visible_in_tree():
		chart_scroll.ensure_control_visible(item)


## The entry chosen when the page first opens: the one 下一步 is about, else the first learned special skill.
func _first_choice() -> String:
	if not _steps.is_empty() and chart.entry(_steps[0].key) != null:
		return _steps[0].key
	for item: MartialChart.Entry in chart.entries():
		if item.kind == MartialChart.Kind.SPECIAL and item.status == MartialChart.Status.LEARNED:
			return item.key
	var all: Array[MartialChart.Entry] = chart.entries()
	return all[0].key if not all.is_empty() else ""


## Which buttons go on which entry's card: key -> actions.
func _place_actions(state: CharacterState, functions: Array[StringName], conjures: Array[StringName], spells: Array[StringName], learnable: Array[StringName]) -> Dictionary[String, PackedStringArray]:
	var out: Dictionary[String, PackedStringArray] = {}
	for item: MartialChart.Entry in chart.entries():
		var actions := PackedStringArray()
		if item.kind == MartialChart.Kind.SPECIAL and item.status == MartialChart.Status.LEARNED:
			for use_id: StringName in item.uses:
				if not SkillUseIds.KINDS.has(use_id) or GameContent.catalog().skill(use_id) == null:
					continue # a use the game does not model as a skill yet (move)
				if state.skills.mapped_skill(use_id) == item.id:
					actions.append("practice:%s" % use_id)
					actions.append("practice_run:%s" % use_id)
					actions.append("disable:%s" % use_id)
				else:
					actions.append("enable:%s:%s" % [use_id, item.id])
		if item.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] and learnable.has(item.id):
			actions.append("self_learn:%s" % item.id)
		if item.kind == MartialChart.Kind.EXERT and functions.has(item.id) and _owns_function(item):
			actions.append("exert:%s" % item.id)
		if item.kind == MartialChart.Kind.CONJURE and conjures.has(item.id):
			actions.append("conjure:%s" % item.id)
		if item.kind == MartialChart.Kind.CAST and spells.has(item.id):
			actions.append("cast:%s" % item.id)
		out[item.key] = actions
	# A function the tree has twice (the basic skill's and the special skill's) takes its button
	# once, on the entry of the skill enabled for its use.
	for action_kind: Array in [["exert:", functions], ["conjure:", conjures], ["cast:", spells]]:
		for function_id: StringName in action_kind[1]:
			var action: String = action_kind[0] + String(function_id)
			var holders: Array[String] = []
			for key: String in out:
				if out[key].has(action):
					holders.append(key)
			if holders.is_empty():
				# Not on the tree (a function the skills list does not name): on the force or magic root.
				var host: String = _host_for(action_kind[0])
				if not host.is_empty() and out.has(host):
					out[host].append(action)
			var keep: String = holders[0] if not holders.is_empty() else ""
			for holder: String in holders:
				var parent: MartialChart.Entry = chart.entry(chart.entry(holder).parent)
				if parent != null and not parent.mapped_uses.is_empty():
					keep = holder
					break
			for holder: String in holders:
				if holder != keep:
					out[holder].remove_at(out[holder].find(action))
	return out


## An exert function hangs on the skill enabled for 内功 (or 内功 itself when none is).
func _owns_function(item: MartialChart.Entry) -> bool:
	var parent: MartialChart.Entry = chart.entry(item.parent)
	if parent == null:
		return false
	return parent.status == MartialChart.Status.LEARNED


func _host_for(kind: String) -> String:
	match kind:
		"exert:":
			return "skill:%s" % SkillUseIds.FORCE
		"cast:":
			return "skill:%s" % SkillUseIds.SPELLS
		"conjure:":
			return "skill:%s" % SkillUseIds.MAGIC
	return ""


## The page's numbers (DECISIONS「数值用到才出现」): 内力 (and 加力), 杀气 and 定力, 法力 with
## its 冥思 section and 灵力 with its 修行 section. Two on a line share its hover.
func _show_numbers(state: CharacterState, catalog: ContentCatalog) -> void:
	var force_line := PackedStringArray([tr("内力 {force} / {max_force}").format({"force": state.recovery.inner_force.current, "max_force": state.recovery.inner_force.maximum})])
	var force_hints := PackedStringArray([StatCell.stat_hint(&"force")])
	if catalog.stat_shown(&"enforce", state):
		force_line.append("%s %d" % [StatCell.stat_name(&"enforce"), state.attributes.force_factor])
		force_hints.append(StatCell.stat_hint(&"enforce"))
	force_text.show_stat(" · ".join(force_line), "\n".join(force_hints))
	var calm_line := PackedStringArray()
	var calm_hints := PackedStringArray()
	if catalog.stat_shown(&"bellicosity", state):
		calm_line.append("%s %d" % [StatCell.stat_name(&"bellicosity"), state.attributes.bellicosity])
		calm_hints.append(StatCell.stat_hint(&"bellicosity"))
	calm_line.append("%s %d" % [StatCell.stat_name(&"composure"), state.attributes.composure])
	calm_hints.append(StatCell.stat_hint(&"composure"))
	bellicosity_text.show_stat(" · ".join(calm_line), "\n".join(calm_hints))
	# TRANSLATORS: score.c: mana (法力) and its maximum, what meditate (冥思) builds.
	mana_text.show_stat(tr("法力 {mana} / {max_mana}").format({"mana": state.recovery.mana.current, "max_mana": state.recovery.mana.maximum}), StatCell.stat_hint(&"mana"))
	# TRANSLATORS: score.c: atman (灵力) and its maximum, what respirate (修行) builds.
	atman_text.show_stat(tr("灵力 {atman} / {max_atman}").format({"atman": state.recovery.atman.current, "max_atman": state.recovery.atman.maximum}), StatCell.stat_hint(&"atman"))
	var mana_shown: bool = catalog.stat_shown(&"mana", state)
	for row: Control in meditate_rows:
		row.visible = mana_shown
	var atman_shown: bool = catalog.stat_shown(&"atman", state)
	for row: Control in respirate_rows:
		row.visible = atman_shown


# --- 下一步 ----------------------------------------------------------------------------------------

# TRANSLATORS: the 武学谱's 下一步 when nothing waits (every skill as high as it goes for now).
const STEPS_NONE: String = "眼下没有现成能练的：去找人请教，或去江湖上走走。"
# TRANSLATORS: the 武学谱's 下一步's lead word, before one or two steps.
const STEPS_LEAD: String = "下一步"


func _show_steps() -> void:
	var lines := PackedStringArray()
	for index: int in _steps.size():
		var told: String = _steps[index].told()
		# One about nothing on the chart (潜能用完了) leads nowhere: no link.
		lines.append("[url=%d]%s[/url]" % [index, told] if chart.entry(_steps[index].key) != null else told)
	var colour: String = UiPalette.GOLD.to_html(false)
	var body: String = "  ·  ".join(lines) if not lines.is_empty() else tr(STEPS_NONE)
	steps_text.text = "[color=#%s]%s[/color]  %s" % [colour, tr(STEPS_LEAD), body]


func _on_step_clicked(meta: Variant) -> void:
	if drift_panel.visible:
		return
	var index: int = int(str(meta))
	if index >= 0 and index < _steps.size() and chart.entry(_steps[index].key) != null:
		# The step is shown on the tree: a sheet over it goes first.
		if not close_sheet():
			return
		_choose(_steps[index].key)
		var item: MartialChartNode = chart_view.node(_steps[index].key)
		if item != null:
			item.grab_focus()


# --- the card ------------------------------------------------------------------------------------

func _choose(key: String) -> void:
	# While a run goes on the card stays (hiding 修炼's rows would stop a 连续打坐 under them).
	if chart == null or chart.entry(key) == null or progress.running():
		return
	if key != chosen:
		slip.cancel()
	var other: bool = key != chosen
	chosen = key
	chart_view.choose(key)
	var item: MartialChartNode = chart_view.node(key)
	if item != null and chart_scroll.is_inside_tree():
		chart_scroll.ensure_control_visible(item)
	_fill_card()
	if other:
		_show_card_top()
		if is_visible_in_tree():
			_scroll.turn_card(card_scroll)


## Pressing an entry (click, the pad's confirm) takes the focus to its card; a card with nothing
## to press puts it on the entry: a click on a folded bead took none, and the skill it folded
## away may have held it (DECISIONS「手柄焦点区」). While a run goes on another entry is not chosen.
func _on_entry_pressed(key: String) -> void:
	if key != chosen:
		_choose(key)
	if key != chosen:
		return
	if _compact and not drift_panel.visible:
		# The click that chose it shows its line under the tree (and has the focus, as a folded
		# bead takes none); the next one, or A, its sheet.
		if chart_view.press_chose:
			FocusNav.give(_chosen_node())
		else:
			open_sheet()
		return
	var entry: Control = _card_entry()
	FocusNav.give(entry if entry != null else _chosen_node())


# --- 小屏: the tree, or the chosen entry's sheet -------------------------------------------------

## On short or narrow canvases (GameMenu._reflow()) the chart and its sheet take turns.
func set_compact(on: bool) -> void:
	if on == _compact:
		return
	_compact = on
	# Hiding the card cancels a run. Keep it open while training or choosing a target.
	_sheet = on and (progress.running() or slip.visible)
	_lay_out()


func compact() -> bool:
	return _compact


## Whether the chosen entry's card lies over the tree.
func sheet_open() -> bool:
	return _compact and _sheet and not drift_panel.visible


## 详情, a press on the chosen entry: its card over the tree, the focus on what can be done there.
func open_sheet() -> void:
	if not _compact or drift_panel.visible or chart == null or chart.entry(chosen) == null:
		return
	_sheet = true
	_lay_out()
	card_scroll.scroll_vertical = 0
	if is_visible_in_tree():
		_scroll.turn_card(card_scroll)
	var entry: Control = _card_entry()
	FocusNav.give(entry if entry != null else back_button)


## Back to the tree (返回, B). Not while a run goes on: its 停止 is on the sheet.
func close_sheet() -> bool:
	if not _sheet:
		return true
	if progress.running():
		return false
	slip.cancel()
	_sheet = false
	_lay_out()
	return true


## 返回, Esc, B: the tree again, on the entry the sheet was about.
func step_back() -> void:
	if close_sheet():
		FocusNav.give(_chosen_node())


## What shows where: beside each other (a tall canvas, and while 游识 asks where to), or one at
## a time.
func _lay_out() -> void:
	var sheet: bool = sheet_open()
	var both: bool = not _compact or drift_panel.visible
	_tree_well.visible = both or not sheet
	card.visible = both or sheet
	_card_rows.vertical = not sheet
	_card_rows.add_theme_constant_override("separation", 18 if sheet else 5)
	back_button.visible = sheet
	brief.visible = _compact and not drift_panel.visible
	_brief_rule.visible = brief.visible
	# The looks: over the tree under its heading, or at the end of 下一步's row.
	var looks_home: Container = _top_row if _compact else _tree_rows
	if _looks_row.get_parent() != looks_home:
		_looks_row.get_parent().remove_child(_looks_row)
		looks_home.add_child(_looks_row)
		if looks_home == _tree_rows:
			looks_home.move_child(_looks_row, 0)
	_looks_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER if _compact else Control.SIZE_FILL
	_looks_row.visible = not (_compact and drift_panel.visible)
	_looks_title.visible = not _compact
	_looks_rule.visible = not _compact
	chart_scroll.custom_minimum_size.y = COMPACT_CHART_HEIGHT if _compact else CHART_HEIGHT
	_size_chart()
	# The paper's own margin over and under the tree.
	var paper: StyleBox = _tree_well.get_theme_stylebox("panel")
	paper.content_margin_top = 8 if _compact else 14
	paper.content_margin_bottom = 8 if _compact else 14
	_brief_rule.custom_minimum_size.y = 7
	var sheet_paper: StyleBox = card.get_theme_stylebox("panel")
	sheet_paper.content_margin_top = 8 if _compact else 16
	sheet_paper.content_margin_bottom = 8 if _compact else 16
	for look: Button in look_buttons:
		look.custom_minimum_size = COMPACT_LOOK_SIZE if _compact else LOOK_SIZE
	# On the sheet what the skill is reads in one column, under its lines.
	var home: Container = _card_info if sheet else _card_acts
	if card_summary != null and card_summary.get_parent() != home:
		card_summary.get_parent().remove_child(card_summary)
		home.add_child(card_summary)
		if home == _card_acts:
			home.move_child(card_summary, feedback.get_index() if feedback.get_parent() == home else rest_button.get_index())
	_queue_wire()


func _size_chart() -> void:
	# Keep room for a vertical scrollbar even before the rows have been placed.
	var room: Vector2 = chart_scroll.size
	room.x -= chart_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	chart_view.set_room(room, _compact)


## ← and ↑ past the card: its entry on the tree. From the sheet the tree is under it: stay.
func _card_out() -> Control:
	return null if sheet_open() else _chosen_node()


## ↓ from the looks: the chosen entry, or the sheet over it.
func _under_looks() -> Control:
	if not sheet_open():
		return _chosen_node()
	var entry: Control = _card_entry()
	return entry if entry != null else back_button


## B on the card: back to its entry; the sheet closes first.
func _card_back() -> Control:
	if sheet_open() and not close_sheet():
		return null
	return _chosen_node()


## → past the tree: the card beside it; on a short canvas 详情 under it.
func _tree_right() -> Control:
	return detail_button if _compact and not drift_panel.visible else _card_entry()


## ↑ from 研读: the chosen entry; on a short canvas what is right over it (详情, or the sheet).
func _over_study() -> Control:
	if not _compact or drift_panel.visible:
		return _chosen_node()
	return _under_looks() if sheet_open() else detail_button


## ↓ past the tree: 详情 on a short canvas, else 研读.
func _tree_under() -> Control:
	return detail_button if _compact and not drift_panel.visible else _first_study()


## The spell's lines: under the level bar; in a long language, while 游识 asks, under its last
## answer so that stays above the fold.
func _place_lines(under_answer: bool) -> void:
	var home: Container = _card_acts if under_answer else _card_info
	if card_lines.get_parent() != home:
		card_lines.get_parent().remove_child(card_lines)
		home.add_child(card_lines)
	home.move_child(card_lines, drift_panel.last_lines.get_index() + 1 if under_answer else card_bar.get_index() + 1)


## Where the focus goes into the card (A on its entry, → past the tree): its first button that
## can be pressed, 修炼's 打坐, 指路, 歇, else the card's first control; null when it has none.
func _card_entry() -> Control:
	var row: HFlowContainer = action_rows.get(chosen)
	if row != null:
		var first: Control = FocusNav.first_focusable(row)
		if first != null:
			return first
	if cultivation.visible and not exercise_button.disabled:
		return exercise_button
	if guide_button.visible and not guide_button.disabled:
		return guide_button
	if rest_button.visible and not rest_button.disabled:
		return rest_button
	var controls: Array[Control] = []
	_card_controls(_card_rows, controls)
	for control: Control in controls:
		if FocusNav.can_focus(control):
			return control
	return null


## DECISIONS「手柄焦点区」: the card shows its top again (kind, title, level, lines) when another
## entry is chosen and when the focus comes back to its first control or to its entry; a
## focused control further down stays in view.
func _show_card_top() -> void:
	if not card_scroll.is_inside_tree():
		return
	var reach: float = 0.0
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and _card_rows.is_ancestor_of(focused):
		var into_rows: Transform2D = _card_rows.get_global_transform().affine_inverse() * focused.get_global_transform()
		reach = (into_rows * Vector2(0.0, focused.size.y)).y - card_scroll.size.y
	card_scroll.scroll_vertical = maxi(0, ceili(reach))


## Back on the card's first control or the chosen entry: after the card's own scroll followed.
func _on_focus_changed(control: Control) -> void:
	if control != null and is_visible_in_tree() and (control == _card_first or control == _chosen_node()):
		_show_card_top.call_deferred()


## The chosen entry on the tree, where the card steps back to (DECISIONS「手柄焦点区」).
func _chosen_node() -> Control:
	if drift_panel.visible:
		return drift_panel.focus_target()
	return chart_view.node(chosen)


## The look shown, over the tree.
func _pressed_look() -> Control:
	return look_buttons[MartialChartPreference.style] if MartialChartPreference.is_valid(MartialChartPreference.style) else null


## The first 研读 button, when there is a book.
func _first_study() -> Control:
	if not study_row.visible:
		return null
	for child: Node in study_row.get_children():
		if child is Button and (child as Button).visible:
			return child as Button
	return null


func _fill_card() -> void:
	_queue_wire()
	var item: MartialChart.Entry = chart.entry(chosen) if chart != null else null
	for key: String in action_rows:
		action_rows[key].visible = key == chosen
	cultivation.visible = item != null and item.kind == MartialChart.Kind.CAP
	detail_button.disabled = item == null
	reminder_button.visible = item != null and item.kind in [MartialChart.Kind.PERFORM, MartialChart.Kind.EXERT, MartialChart.Kind.CAST] and CombatArtReminder.supports(item.id)
	if reminder_button.visible:
		_show_reminder(not CombatArtReminder.muted.has(item.id))
	if item == null:
		brief_name.text = ""
		brief_level.text = ""
		card_title.text = ""
		card_kind.text = ""
		card_level.visible = false
		card_bar.visible = false
		card_lines.text = ""
		card_summary.visible = false
		guide_button.visible = false
		return
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = _session.player_runtime().state
	var skill: SkillDefinition = catalog.skill(item.id) if item.kind in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] else null
	card_kind.text = tr(KIND_NAMES.get(item.kind, ""))
	card_title.text = tr(item.name) if item.status != MartialChart.Status.SEALED else item.name
	var leveled: bool = skill != null and item.status == MartialChart.Status.LEARNED
	card_level.visible = leveled
	card_bar.visible = leveled
	if leveled:
		var ranks: Array[String] = KNOWLEDGE_RANKS if skill.skill_type == SkillDefinition.Type.KNOWLEDGE else SKILL_RANKS
		var percent: int = clampi(int(100.0 * item.progress / maxf(1.0, item.needed)), 0, 99)
		# TRANSLATORS: the 武学谱 card: {level} the skill's level, {rank} its rank (半生不熟 …), {percent} progress to the next level.
		card_level.text = tr("{level} 级 · {rank} · 这一级 {percent}%").format({"level": item.level, "rank": tr(ranks[item.rank_index()]), "percent": percent})
		card_bar.max_value = maxi(1, item.needed)
		card_bar.value = mini(item.progress, item.needed)
	brief_name.text = card_title.text
	brief_level.text = card_level.text if leveled else card_kind.text
	card_lines.text = "\n".join(_card_lines(item, catalog))
	# A 绝招 or 运功 is told of in its skill's entry (封山剑法's 「封」「点」「逐」「缺」).
	var described: SkillDefinition = skill if skill != null else (catalog.skill(item.skill_id) if item.kind != MartialChart.Kind.CAP else null)
	var summary: String = described.summary if described != null else ""
	card_summary.text = tr(summary) if not summary.is_empty() else ""
	card_summary.visible = not summary.is_empty()
	# On the sheet an entry with nothing written about it (修炼) leaves the room to its rows.
	_card_info.size_flags_stretch_ratio = INFO_SHARE if not card_lines.text.is_empty() or card_summary.visible else 0.6
	# 指路 walks the spawns and the roads: only when the card shows another entry, or the player moved.
	var location: WorldLocationState = _session.player_runtime().world_location()
	var guide_key: String = "%s|%s|%s|%s|%s" % [chosen, ",".join(item.teachers), ",".join(_away), location.map_id if location != null else "", location.zone_id if location != null else ""]
	if guide_key != _guide_key:
		_guide_key = guide_key
		_guide = _guide_for(item, state, catalog)
	guide_button.visible = not _guide.is_empty()
	if not _guide.is_empty():
		# TRANSLATORS: the 武学谱 card: 指路 to {who}, who teaches the chosen skill.
		guide_button.text = tr("指路：去找{who}").format({"who": tr(_guide[2])})


func _show_reminder(on: bool) -> void:
	reminder_button.set_pressed_no_signal(on)
	reminder_button.text = tr("连战提醒：开") if on else tr("连战提醒：关")
	reminder_button.tooltip_text = tr("回合开始时，若有机会使出这招，连战会停下来等你选择。每回合最多提醒一次。")


func _toggle_reminder(on: bool) -> void:
	var item: MartialChart.Entry = chart.entry(chosen)
	if item != null and CombatArtReminder.supports(item.id):
		CombatArtReminder.set_enabled(item.id, on)
		_show_reminder(on)


## The D-pad's links once the card has settled (its rows show by entry, by the numbers shown
## and while a run goes on): a press reads them, so they follow every change.
func _queue_wire() -> void:
	if not _wire_queued:
		_wire_queued = true
		_wire_focus.call_deferred()


## DECISIONS「手柄焦点区」: the card's controls one under another in reading order (a control the
## card's scroll has hidden is still the next one; the scroll follows), ↑ from the first back to
## its entry on the tree; the tree's edges lead to the looks, the card and 研读.
func _wire_focus() -> void:
	_wire_queued = false
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var controls: Array[Control] = []
	_card_controls(_card_rows, controls)
	FocusNav.chain(controls)
	_card_first = controls[0] if not controls.is_empty() else null
	# ↑ from the card's first control: its entry on the tree; from the sheet, the looks over it.
	var entry: Control = _pressed_look() if sheet_open() else _chosen_node()
	if not controls.is_empty() and entry != null:
		controls[0].focus_neighbor_top = controls[0].get_path_to(entry)
	chart_view.wire_focus()


## The card's controls a press can land on, top to bottom: a number box by its text field, a run
## under way by its 停止; StatCells too (their hints are read where the focus is).
func _card_controls(node: Node, into: Array[Control]) -> void:
	for child: Node in node.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		if control is SpinBox:
			into.append((control as SpinBox).get_line_edit())
		elif control == progress:
			if progress.stop_button.visible:
				into.append(progress.stop_button)
		elif control.focus_mode == Control.FOCUS_ALL:
			into.append(control)
		else:
			_card_controls(control, into)


func _spell_hint(id: StringName, catalog: ContentCatalog) -> String:
	var refund: int = AstralVisionSpell.closing_refund(_session.player_runtime().state, catalog) if id == CharacterState.ASTRAL_VISION else 0
	return BattleActionPresentationCatalog.new().tooltip_for(CombatCastTacticalPolicy.action_id_for(id, id == CharacterState.ASTRAL_VISION), refund)


func _card_lines(item: MartialChart.Entry, catalog: ContentCatalog) -> PackedStringArray:
	var lines := PackedStringArray()
	match item.kind:
		MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL:
			lines.append_array(_skill_lines(item, catalog))
		MartialChart.Kind.PERFORM:
			if item.status == MartialChart.Status.SEALED:
				# TRANSLATORS: the 武学谱 card of the 绝招 of a skill the player has no way to yet (ES2 never says how): {count} how many.
				lines.append(tr("还有 {count} 招另有机缘，时候到了自然会知道。").format({"count": item.maximum}))
			else:
				var perform: PerformFunction = SpecialFunctions.perform(item.id)
				if perform != null:
					var hint: String = BattleActionPresentationCatalog.perform_hint(perform, catalog)
					if not hint.is_empty():
						lines.append(hint)
				if perform == null or perform.cross_weapon_art.is_empty():
					lines.append_array(_hang_line(item, catalog))
		MartialChart.Kind.EXERT, MartialChart.Kind.CONJURE, MartialChart.Kind.CAST:
			if item.kind == MartialChart.Kind.EXERT:
				# What it does and costs: the fight's own hover for its button.
				var what: String = BattleActionPresentationCatalog.new().tooltip_for(CombatExertTacticalPolicy.action_id_for(item.id))
				if not what.is_empty():
					lines.append(what)
			if item.kind == MartialChart.Kind.CONJURE:
				var conjure: ConjureFunction = SpecialFunctions.conjure(item.id)
				var hint: String = conjure.hint(catalog) if conjure != null else ""
				if hint.is_empty():
					hint = tr(CONJURE_HINTS.get(item.id, ""))
				if not hint.is_empty():
					lines.append(hint)
			if item.kind == MartialChart.Kind.CAST:
				if item.id in [CharacterState.ASTRAL_VISION, CombatArtReminder.IMAGE]:
					lines.append(_spell_hint(item.id, catalog))
			lines.append_array(_hang_line(item, catalog))
		MartialChart.Kind.CAP:
			pass
	return lines


## Where a function comes from and what it waits on (the skill learned, then enabled).
func _hang_line(item: MartialChart.Entry, catalog: ContentCatalog) -> PackedStringArray:
	var lines := PackedStringArray()
	var skill: SkillDefinition = catalog.skill(item.skill_id)
	var skill_name: String = tr(skill.display_name) if skill != null else ""
	var parent: MartialChart.Entry = chart.entry(item.parent)
	if parent != null and parent.status != MartialChart.Status.LEARNED:
		# TRANSLATORS: the 武学谱 card of a 绝招 / 运功: {skill} the art it belongs to, not learned yet.
		lines.append(tr("学会{skill}就有这一招。").format({"skill": skill_name}))
	elif parent != null and parent.kind == MartialChart.Kind.SPECIAL and parent.mapped_uses.is_empty():
		# TRANSLATORS: the same once {skill} is learned but not enabled for any use.
		lines.append(tr("激发{skill}之后才用得出来。").format({"skill": skill_name}))
	else:
		# TRANSLATORS: the 武学谱 card of a 绝招 / 运功: {skill} the art it belongs to.
		lines.append(tr("出自{skill}。").format({"skill": skill_name}))
	return lines


func _skill_lines(item: MartialChart.Entry, catalog: ContentCatalog) -> PackedStringArray:
	var lines := PackedStringArray()
	var uses := PackedStringArray()
	for use_id: StringName in item.uses:
		if SkillUseIds.KINDS.has(use_id):
			uses.append(tr(SkillUseIds.KINDS[use_id]))
	if not uses.is_empty():
		# TRANSLATORS: the 武学谱 card: the uses (剑法、招架 …) a special skill can be enabled for.
		lines.append(tr("可激发为：{uses}").format({"uses": "、".join(uses)}))
	# A basic skill's card: its use as enable.c lists it (what is enabled, the effective level).
	var shown_uses: Array[StringName] = item.mapped_uses.duplicate()
	if item.kind == MartialChart.Kind.BASIC and SkillUseIds.KINDS.has(item.id) and not shown_uses.has(item.id):
		shown_uses.append(item.id)
	for use_id: StringName in shown_uses:
		if not SkillUseIds.KINDS.has(use_id):
			continue
		lines.append(use_text(use_id))
	if item.kind == MartialChart.Kind.SPECIAL and item.status == MartialChart.Status.LEARNED and item.mapped_uses.is_empty():
		# TRANSLATORS: the 武学谱 card of a learned special skill enabled for nothing.
		lines.append(tr("还没激发：激发了才会在战斗里用上它。"))
	var gold: String = UiPalette.LACQUER.to_html(false)
	for teacher: StringName in item.teachers:
		var npc: NpcDefinition = catalog.npc(teacher)
		if npc == null:
			continue
		var cap: int = chart.teacher_level(teacher, item.id)
		if item.status == MartialChart.Status.LEARNED:
			# TRANSLATORS: the 武学谱 card: {teacher} teaches this skill, up to {level} (the teacher's own level).
			lines.append("[color=#%s]%s[/color]" % [gold, tr("{teacher}教这门功夫，自己会到 {level} 级").format({"teacher": tr(npc.display_name), "level": cap})])
		else:
			# TRANSLATORS: the 武学谱 card of a skill not learned yet: ask {teacher}.
			lines.append("[color=#%s]%s[/color]" % [gold, tr("还没学：可以向{teacher}请教").format({"teacher": tr(npc.display_name)})])
	return lines


## enable.c's line for `use_id`: the skill enabled for it (or 无) and the effective level, coloured
## where apply/* changes it; under it, how far 练习 takes that skill.
func use_text(use_id: StringName) -> String:
	if chart == null or _session == null:
		return ""
	var catalog: ContentCatalog = GameContent.catalog()
	var state: CharacterState = _session.player_runtime().state
	var level: String = str(chart.effective_level(use_id))
	var modifier: int = chart.modifier(use_id)
	if modifier != 0:
		# enable.c colours an effective level that apply/* changes: HIC up, HIR down.
		var colour: Color = SharedGameplayUI.ES2_COLORS[ColoredLine.HIC if modifier > 0 else ColoredLine.HIR]
		level = "[color=#%s]%s[/color]" % [colour.to_html(false), level]
	var mapped: SkillDefinition = catalog.skill(state.skills.mapped_skill(use_id))
	# TRANSLATORS: enable.c: a use (拳脚, 剑法 …), the skill enabled for it (or 无) and the effective level.
	var text: String = tr("{use}：{skill} · 有效等级 {level}").format({"use": tr(SkillUseIds.KINDS[use_id]), "skill": tr(mapped.display_name) if mapped != null else tr("无"), "level": level})
	var practice: String = _practice_line(state, catalog.skill(use_id), mapped)
	return text + ("\n" + practice if not practice.is_empty() else "")


## 指路 to the first teacher of the chosen skill the roads walked lead to: [map, zone, name] or [].
func _guide_for(item: MartialChart.Entry, state: CharacterState, catalog: ContentCatalog) -> Array:
	if item.kind not in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL] or item.teachers.is_empty():
		return []
	var location: WorldLocationState = _session.player_runtime().world_location()
	if location == null:
		return []
	for teacher: StringName in item.teachers:
		for spawn: NpcSpawnDefinition in catalog.spawns():
			if spawn.npc_definition_id != teacher or not WorldStoryPresence.places(_session, spawn):
				continue
			if spawn.map_id == location.map_id and spawn.zone_id == location.zone_id:
				return []
			if MapAtlas.can_walk(catalog, state, location.map_id, spawn.map_id):
				return [spawn.map_id, spawn.zone_id, catalog.npc(teacher).display_name]
	return []


func _point_the_way() -> void:
	if _guide.is_empty() or _session == null:
		return
	MapAtlas.point_to(_session.player_runtime().state, _guide[0], _guide[1])
	# TRANSLATORS: the 武学谱 after 指路: {who} the teacher the marker in the world now leads to.
	var directions: Array[ColoredLine] = [ColoredLine.new(tr("已指路：去找{who}。").format({"who": tr(_guide[2])}))]
	_last_lines = directions
	refresh()


## How far 练习 takes the skill enabled for `basic`'s use (practice.c: no level once
## the basic skill is not above it, feature/skill.c: progress past (level + 1)^2 is lost);
## "" for a skill practice refuses whatever (a force style).
func _practice_line(state: CharacterState, basic: SkillDefinition, special: SkillDefinition) -> String:
	if basic == null or special == null or special.practice_policy() == null or special.practice_policy() is UnpracticeablePracticePolicy:
		return ""
	var basic_level: int = state.skills.raw_level(basic.skill_id)
	var special_level: int = state.skills.raw_level(special.skill_id)
	if basic_level < 1 or special_level < 1:
		return "" # practice.c refuses (一窍不通): nothing to reach.
	var values: Dictionary = {"basic": tr(basic.display_name), "level": basic_level if basic_level > special_level else special_level + 1}
	if basic_level > special_level:
		return tr(PRACTICE_UP_TO).format(values)
	if PracticeService.weak_progress_full(state, basic.skill_id):
		return tr(PRACTICE_FULL).format(values)
	return tr(PRACTICE_BANKING).format(values)


## How far the maximum `kind` builds can grow (`cap`, the bottleneck) and what moves it.
func _cap_line(kind: TrainingRun.Kind, maximum: int, cap: int, basic: SkillDefinition) -> String:
	var values: Dictionary = {
		"resource": tr(TrainingLines.RUN_RESOURCES[kind]), "cap": cap, "basic": tr(basic.display_name) if basic != null else "",
	}
	return tr(CAP_UP_TO if maximum < cap else CAP_REACHED).format(values)


# TRANSLATORS: the 武学 page under 打坐 / 冥思 / 修行: the maximum {resource} (内力 …) can grow to {cap} (the bottleneck).
const CAP_UP_TO: String = "最大{resource}可练到 {cap}"
# TRANSLATORS: the same at the bottleneck {cap}: {basic} (基本内功 …) must grow first.
const CAP_REACHED: String = "最大{resource}已到瓶颈（{cap}），先提高{basic}"
# TRANSLATORS: the 武学 page under an enabled skill: 练习 raises it to {level}, the level of {basic} (practice.c).
const PRACTICE_UP_TO: String = "练习可练到 {level} 级（{basic}的等级）"
# TRANSLATORS: the same once it is not below {basic}: practice only adds progress, the level comes when {basic} reaches {level}.
const PRACTICE_BANKING: String = "练习只攒进度，{basic}到 {level} 级才会升级"
# TRANSLATORS: the same with this level's progress full: {basic} must reach {level} first.
const PRACTICE_FULL: String = "这一级的进度已攒满，先把{basic}提高到 {level} 级"


## A level won since the page last showed: the tree celebrates it (when the page is in view; the
## 成长时刻 banner says the level and rank, the tree shows where).
func _celebrate_rises() -> void:
	var first: bool = _levels.is_empty()
	for item: MartialChart.Entry in chart.entries():
		if item.kind not in [MartialChart.Kind.BASIC, MartialChart.Kind.SPECIAL, MartialChart.Kind.CAP]:
			continue
		var before: int = _levels.get(item.key, -1)
		_levels[item.key] = item.level
		if first or before < 0 or item.level <= before or not is_visible_in_tree():
			continue
		chart_view.celebrate(item.key, item.level, item.kind != MartialChart.Kind.CAP)


func _rebuild(placed: Dictionary[String, PackedStringArray], books: Array[PlayerInventoryRowProjection]) -> void:
	buttons.clear()
	action_rows.clear()
	_action_entry.clear()
	for container: Node in [card_actions, study_row]:
		for child: Node in container.get_children():
			container.remove_child(child)
			child.queue_free()
	for key: String in placed:
		var flow := HFlowContainer.new()
		flow.name = "Actions_" + key.replace(":", "_")
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		card_actions.add_child(flow)
		action_rows[key] = flow
		# Stack a mapped use's three actions together. The D-pad still walks
		# practice → continuous → disable before moving to the next use.
		var stack: VBoxContainer
		var uses: int = 0
		for action: String in placed[key]:
			if action.begins_with("practice:"):
				uses += 1
		for action: String in placed[key]:
			var kind: String = action.get_slice(":", 0)
			if kind == "practice" and uses > 1:
				stack = VBoxContainer.new()
				stack.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
				stack.custom_minimum_size.x = 156
				stack.add_theme_constant_override("separation", 6)
				flow.add_child(stack)
			elif kind != "practice_run" and kind != "disable":
				stack = null
			_action_entry[action] = key
			var parent: Node = stack if stack != null else flow
			var role: BrushLook.Role = BrushLook.Role.MAIN if kind in ["practice", "enable"] else BrushLook.Role.SIDE
			buttons[action] = _button(parent, action.replace(":", "_"), "", role)
			buttons[action].pressed.connect(_act.bind(action))
	for book: PlayerInventoryRowProjection in books:
		var action: String = "study:%s" % book.item_instance_id
		buttons[action] = _button(study_row, action.replace(":", "_"), "")
		buttons[action].pressed.connect(_act.bind(action))
	_study_head.visible = not books.is_empty()
	study_row.visible = not books.is_empty()
	# New buttons get the frame's touch-sized targets too.
	if _session != null and _session.shared_ui() != null and is_visible_in_tree():
		_session.shared_ui().refresh_panel_rows()


func _label_buttons(learnable: Array[StringName], books: Array[PlayerInventoryRowProjection], catalog: ContentCatalog) -> void:
	for key: String in buttons:
		var parts: PackedStringArray = key.split(":")
		match parts[0]:
			"enable":
				# TRANSLATORS: the 武学谱 card: enable the chosen skill for {use} (剑法, 招架 …).
				buttons[key].text = tr("激发为{use}").format({"use": tr(SkillUseIds.KINDS[StringName(parts[1])])})
			"practice":
				buttons[key].text = tr("练习") if _uses_of(parts[1]) < 2 else "%s·%s" % [tr("练习"), tr(SkillUseIds.KINDS[StringName(parts[1])])]
			"practice_run":
				# TRANSLATORS: the 武学 page's button that practises again and again until something stops it (DECISIONS「连续修炼」).
				buttons[key].text = tr("连续练习") if _uses_of(parts[1]) < 2 else "%s·%s" % [tr("连续练习"), tr(SkillUseIds.KINDS[StringName(parts[1])])]
			"disable":
				# TRANSLATORS: the 武学谱 card: stop using the chosen skill for {use}.
				buttons[key].text = tr("停用") if _uses_of(parts[1]) < 2 else tr("停用{use}").format({"use": tr(SkillUseIds.KINDS[StringName(parts[1])])})
			"exert":
				buttons[key].text = tr(ExertFunctions.LABELS[StringName(parts[1])])
			"conjure":
				var conjure: ConjureFunction = SpecialFunctions.conjure(StringName(parts[1]))
				buttons[key].text = tr(conjure.label)
				buttons[key].tooltip_text = tr(CONJURE_HINTS.get(conjure.id, ""))
			"cast":
				var spell: CastFunction = SpecialFunctions.cast(StringName(parts[1]))
				var refund: int = AstralVisionSpell.closing_refund(_session.player_runtime().state, catalog) if spell.id == CharacterState.ASTRAL_VISION else 0
				buttons[key].text = tr("收眼") if refund > 0 else tr(spell.self_label)
				buttons[key].tooltip_text = _spell_hint(spell.id, catalog)
	for skill_id: StringName in learnable:
		if buttons.has("self_learn:%s" % skill_id):
			buttons["self_learn:%s" % skill_id].text = tr("自学%s") % tr(catalog.skill(skill_id).display_name)
	for book: PlayerInventoryRowProjection in books:
		buttons["study:%s" % book.item_instance_id].text = tr("研读%s") % tr(book.display_name)


## How many uses the skill enabled for `use` is enabled for (its 练习 buttons say which use when two).
func _uses_of(use: String) -> int:
	if _session == null:
		return 1
	var skills: CharacterSkillState = _session.player_runtime().state.skills
	var mapped: StringName = skills.mapped_skill(StringName(use))
	var count: int = 0
	for use_id: StringName in skills.enabled_use_ids():
		if skills.mapped_skill(use_id) == mapped:
			count += 1
	return count


func _act(action: String) -> void:
	if _session == null:
		return
	var arts: PlayerMartialArts = _session.martial_arts()
	var kind: String = action.get_slice(":", 0)
	# What follows the kind; an item instance ID may itself contain colons.
	var subject: String = action.substr(kind.length() + 1)
	_last_lines = null
	# The card stays on what was acted on (a button pressed by a key the card did not show).
	if _action_entry.has(action):
		chosen = _action_entry[action]
	match kind:
		"enable":
			arts.enable(StringName(subject.get_slice(":", 0)), StringName(subject.get_slice(":", 1)))
		"disable":
			arts.disable(StringName(subject))
		"practice":
			arts.practice(StringName(subject))
		"practice_run":
			_run_practice(StringName(subject), buttons[action])
			return
		"exert":
			arts.exert(StringName(subject))
		"conjure":
			_conjure(StringName(subject))
			return
		"cast":
			_session.shared_ui().cast_self(StringName(subject))
		"self_learn":
			arts.self_learn(StringName(subject))
		"study":
			if arts.study(StringName(subject)) != null:
				_study_lines = arts.last_lines
	refresh()
	_refocus(action)


## After a rebuild the pressed button may be gone (激发 becomes 停用): focus the same
## action, else the use's other buttons, else the chosen entry on the tree.
func _refocus(action: String) -> void:
	var use: String = action.get_slice(":", 1)
	var wanted: Array[String] = [action, "disable:" + use, "practice:" + use]
	for key: String in buttons:
		if key.begins_with("enable:%s:" % use):
			wanted.append(key)
	for key: String in wanted:
		if buttons.has(key) and buttons[key].is_visible_in_tree():
			buttons[key].grab_focus()
			return
	var item: MartialChartNode = chart_view.node(chosen)
	if item != null and item.is_visible_in_tree():
		item.grab_focus()


## 空识 asks first when it would knock the player out; 游识 asks whom to go to. Both
## run through the HUD (its questions); the page shows their lines while it stays open.
func _conjure(function_id: StringName) -> void:
	var magic: PlayerEssenceMagic = _session.essence_magic()
	magic.last_lines = []
	match function_id:
		PlayerEssenceMagic.VOID_SENSE:
			_session.shared_ui().conjure_void_sense()
		PlayerEssenceMagic.DRIFT_SENSE:
			_session.shared_ui().open_drift_sense()
	_last_lines = magic.last_lines
	if is_visible_in_tree() and not drift_panel.visible:
		refresh()
		_refocus("conjure:%s" % function_id)


## Keep the same scroll and spell card while the player picks a destination.
func show_drift(names: Array[String], lines: Array[ColoredLine]) -> void:
	_fill_card()
	drift_panel.custom_minimum_size.y = _tree_rows.get_combined_minimum_size().y
	# Longer translations wrap both 下一步 and the spell over several lines.
	# Keep the page controls, cancel and the last answer above the fold.
	if not drift_panel.visible and not MessageGrammar.shows_chinese():
		steps_box.hide()
		_place_lines(true)
	_tree_rows.hide()
	card_actions.hide()
	guide_button.hide()
	rest_button.hide()
	_study_head.hide()
	study_row.hide()
	feedback.hide()
	drift_panel.show_names(names, lines)
	_lay_out()
	if drift_panel.last_lines.visible:
		card_summary.hide()
	card_scroll.scroll_vertical = 0


func end_drift() -> void:
	drift_panel.finish()
	_lay_out()
	steps_box.show()
	_place_lines(false)
	_tree_rows.show()
	card_actions.show()
	_study_head.visible = study_row.get_child_count() > 0
	study_row.visible = _study_head.visible
	if is_visible_in_tree():
		refresh()
		_refocus("conjure:drift_sense")


## 修炼's rows are on the 内力上限 card: pressing one brings that card up (a key the card did not show).
func _to_cultivation() -> void:
	var key: String = "cap:%s" % MartialChart.FORCE_CAP
	if chart != null and chart.entry(key) != null and chosen != key:
		_choose(key)


## 连续打坐 / 冥思 / 修行 with the amount in its box.
func _cultivate(kind: TrainingRun.Kind) -> void:
	if _session == null:
		return
	_to_cultivation()
	var rows: Dictionary[TrainingRun.Kind, Array] = {
		# TRANSLATORS: a continuous 打坐 / 冥思 / 修行 under way.
		TrainingRun.Kind.EXERCISE: [exercise_amount, exercise_run_button, "连续打坐", exercise_target],
		TrainingRun.Kind.MEDITATE: [meditate_amount, meditate_run_button, "连续冥思", meditate_target],
		TrainingRun.Kind.RESPIRATE: [respirate_amount, respirate_run_button, "连续修行", respirate_target],
	}
	var row: Array = rows[kind]
	var amount: SpinBox = row[0]
	var run: PlayerTrainingRun = PlayerTrainingRun.cultivate(_session, kind, int(amount.value))
	if watch_toggle.button_pressed:
		run.settles = false
	var goal: OptionButton = row[3]
	if goal.visible:
		run.training.target_maximum = goal.get_selected_id()
	_start_run(run, tr(row[2]), row[1], amount.get_parent() as Control)


## 连续练习 through `use_id`. With 快结算 (pacing training_settle) the slip asks first how far
## (PracticeOffer: no further than the use's basic skill, nor than the 内力 or 法力 at hand pays
## for). With nothing to choose (only this level's progress to fill, or practice refusing for more
## than 气 or 神 short: no weapon, no 内力 …), the run begins at once and says so itself, as before.
func _run_practice(use_id: StringName, button: Button) -> void:
	if progress.running() or slip.visible:
		return
	var catalog: ContentCatalog = GameContent.catalog()
	var offer: PracticeOffer = null
	if catalog.pacing().training_settle:
		var spot: PracticeSpotDefinition = _session.practice_spot(&"practice", use_id)
		offer = PracticeOffer.through(_session.player_runtime().state, catalog, use_id, _session.martial_arts().preview_practice(use_id), 100 if spot == null else spot.percent)
	if offer == null:
		_begin_practice(use_id, button)
		return
	_slip_use = use_id
	_slip_button = button
	card_actions.hide()
	slip.ask_offer(offer, tr(catalog.skill(offer.skill_id).display_name), tr(catalog.skill(use_id).display_name))
	refresh()
	_slip_in_view()


## The slip just shown, whole in the card's view: once it is laid out (the focus on its 练 scrolled
## the card by where the slip was before it had a size, which a long card gets wrong).
func _slip_in_view() -> void:
	for frame: int in 2:
		await get_tree().process_frame
	if slip.is_visible_in_tree():
		card_scroll.ensure_control_visible(slip)
		card_scroll.ensure_control_visible(slip.go_button)


func _slip_chosen(target: int, _budget: int, watched: bool) -> void:
	card_actions.show()
	if is_visible_in_tree() and is_instance_valid(_slip_button):
		_begin_practice(_slip_use, _slip_button, target, watched)
	else:
		refresh()


func _slip_cancelled() -> void:
	card_actions.show()
	if _session == null or not is_visible_in_tree():
		return
	refresh()
	if is_instance_valid(_slip_button) and _slip_button.is_visible_in_tree():
		_slip_button.grab_focus()


## The run itself: to level `target` (0: until practice gives no more); `watched` (跟着练一会儿):
## step by step as before, to the next level.
func _begin_practice(use_id: StringName, button: Button, target: int = 0, watched: bool = false) -> void:
	var special: SkillDefinition = GameContent.catalog().skill(_session.player_runtime().state.skills.mapped_skill(use_id))
	var run: PlayerTrainingRun = PlayerTrainingRun.practice(_session, use_id)
	run.training.target_level = target
	if watched:
		run.settles = false
	# TRANSLATORS: a continuous 练习 under way: %s the skill practised.
	_start_run(run, tr("连续练习%s") % (tr(special.display_name) if special != null else ""), button, card_actions)


func _start_run(run: PlayerTrainingRun, what: String, button: Button, after: Control) -> void:
	if progress.running():
		return
	_last_lines = null
	_run_button = button
	# 自动歇: the menu holds world time; a rest of the run's own lifts that hold.
	run.window_holds.assign([SharedGameplayUI.MENU_TIME_HOLD])
	progress.start(run, what, after)
	if is_visible_in_tree():
		refresh()


func _run_finished(_lines: Array[ColoredLine]) -> void:
	_last_lines = null
	if not is_visible_in_tree():
		return
	refresh()
	# Stopped for want of 精, 气 or 神 (the step refused): the rest is the next thing to do.
	if progress.last_stop in [TrainingRun.Stop.REFUSED, TrainingRun.Stop.WASTE_ESSENCE] and rest_button.visible and not rest_button.disabled:
		rest_button.grab_focus()
	elif is_instance_valid(_run_button) and _run_button.is_visible_in_tree():
		_run_button.grab_focus()


## 歇到回满: the menu closes, the player rests, and it opens again on this page once full.
func _rest() -> void:
	if _session == null or progress.running() or _session.shared_ui() == null:
		return
	_session.shared_ui().rest(_session.shared_ui().menu.open.bind(GameMenu.Tab.MARTIAL_ARTS))


func _exercise() -> void:
	_last_lines = null
	_to_cultivation()
	if _session != null:
		_session.martial_arts().exercise(int(exercise_amount.value))
		refresh()


func _enforce() -> void:
	_last_lines = null
	_to_cultivation()
	if _session != null:
		_session.martial_arts().enforce(int(enforce_amount.value))
		refresh()


func _meditate() -> void:
	_last_lines = null
	_to_cultivation()
	if _session != null:
		_session.martial_arts().meditate(int(meditate_amount.value))
		refresh()


func _respirate() -> void:
	_last_lines = null
	_to_cultivation()
	if _session != null:
		_session.martial_arts().respirate(int(respirate_amount.value))
		refresh()


## A row with the amount meditate.c and respirate.c spend: at least 10, 30 as their help gives.
func _cost_box(node_name: String) -> SpinBox:
	var row := HFlowContainer.new()
	row.name = node_name
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_into.add_child(row)
	var amount := SpinBox.new()
	amount.name = node_name + "Amount"
	amount.min_value = 10
	amount.max_value = 100000
	amount.step = 1
	amount.value = 30
	row.add_child(amount)
	return amount


func _stat_line(node_name: String) -> StatCell:
	var cell := StatCell.new(node_name)
	cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Scroll.lettering(cell)
	_into.add_child(cell)
	return cell


func _label(node_name: String) -> Label:
	var label := Label.new()
	if not node_name.is_empty():
		label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _into != self:
		Scroll.lettering(label)
	_into.add_child(label)
	return label


func _button(parent: Node, node_name: String, text: String, role: BrushLook.Role = BrushLook.Role.SIDE) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(80, 40)
	Scroll.button(button, role)
	parent.add_child(button)
	return button
