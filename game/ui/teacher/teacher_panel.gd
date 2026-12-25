class_name TeacherPanel
extends CanvasLayer

## A teacher's panel: apprenticeship when the NPC takes apprentices, a learn button
## and a continuous one per skill it teaches (连续请教, TrainingProgress). The
## TeacherService owns the rules; this only presents them and repeats the last lines
## the log received. Enabling a skill is on the character panel's 武学 page.
## In play it is the interaction popup's 请教 page (DECISIONS「交互窗口」): the teacher's reply
## at the paper's foot, 歇到回满 under the 精 line, the paper's own 返回 for 离开. Opened by itself (the
## suites call the service) it is the panel it was.
var _contact: TeacherService
var _rows: VBoxContainer
var _title: Label
var panel: TeacherPage
var status: Label
## The teacher's last lines, in a box with a red bar (on paper at its foot, as 打听's answer).
var feedback: Label
var _reply: SharedUiAskPanel.AnswerScroll
## The reply: the page's foot on paper (TeacherPage.page_foot()); under the lines, before 离开,
## when the panel is by itself.
var _foot: VBoxContainer
var _close: Button
## The last 拜师, oath or test's lines, right above their buttons (the test's blows read at once).
var apprentice_feedback: Label
var apprentice_button: Button
var cancel_button: Button
## 萧辟尘's oath (owner: a fixed button, no typing) while he waits for it.
var oath_button: Button
## 於兰天武's accept test, asked first (owner).
var trial_button: Button
## Asked before 拜师 makes the player betray their family (owner, DECISIONS 3B) or
## takes their first master (owner, 2026-10-06): the shared ConfirmPrompt.
var confirm_box: ConfirmPrompt
var confirm_text: Label
var confirm_button: Button
var keep_button: Button
## Skill ID -> its learn button.
var learn_buttons: Dictionary[StringName, Button] = {}
## Skill ID -> its 连续请教 button.
var run_buttons: Dictionary[StringName, Button] = {}
## Skill ID -> the line above its buttons: how far the player can learn it here and why
## not further (LearnQuote).
var quote_labels: Dictionary[StringName, Label] = {}
## The quote lines are put together again on the next refresh (after an act, on opening).
var _quotes_dirty: bool = true
## The continuous 请教 under way, shown under its skill's row.
var progress: TrainingProgress
## 快结算: the slip before a run (how far, how much potential), asked in the page's place.
var slip: TrainingSlip
## 歇到回满 (DECISIONS「歇到回满」): while 精, 气 or 神 is below full; the page opens again after.
var rest_button: Button
## The 连续请教 button to return to, empty when 接着练习 opened the practice slip.
var _run_skill: StringName = &""
## The skill last asked for, once or on and on (`_last_ran`): its line has the focus when the
## page comes back after 歇到回满.
var _last_skill: StringName = &""
var _last_ran: bool = false
## The use a 练习 asked from the slip goes through (&"": the slip asks about 请教), and the skill
## it raises.
var _practice_use: StringName = &""
var _practice_skill: StringName = &""
## 接着练习 (练功 二; DECISIONS「练习快结算」): after a 请教, the skill practice now raises for no
## potential — the one just asked for, or the one enabled on the basic skill just asked for.
var follow_button: Button
## 歇到回满 and 接着练习 side by side: one row over the skills, not two.
var _asides: HFlowContainer
var _follow: PracticeOffer
## One nudge per teacher panel, only when the player can actually follow it.
var _practice_hint_shown: bool = false
## 修炼帖 (练功 三; DECISIONS「修炼帖」): over the skills, what the master asks (where his family has
## the words) and the roads open now (TeacherService.training_plans()), a line each; pressed, the
## slip asks how far and how much for the whole road. 「我自己分」 unfolds the skills, a line each
## as before, and is all there is where no road is open (or 快结算 is off).
var paths_box: VBoxContainer
var ask_label: Label
var path_rows: Array[LedgerRow] = []
var own_row: LedgerRow
var _plans: Array[TrainingPlan] = []
var _plans_dirty: bool = true
## The skills' lines show under the roads.
var _own_open: bool = false
## The road on the slip or under way, and the one last taken (its line has the focus back).
var _plan: TrainingPlan
var _last_road: String = ""
## The last thing asked for was a road (the focus goes back to its line, not to a skill's).
var _last_was_road: bool = false
## What 确定 does for the question showing.
var _on_confirm: Callable = Callable()

# TRANSLATORS: asked before 拜师 makes the player leave their family (recruit.c's betrayal): {title} is the player's title now (封山剑派第十四代弟子), {master} the new master, {family} the new family, {score} the player's 综合评价 now, {next} how many times they will have betrayed a family, {lines} the LINE_ENDS / LINE_CLOSES lines (or nothing).
const BETRAYAL_WARNING: String = "你现在是{title}。改投{master}门下，就是背叛师门：\n· 综合评价清零（现在是 {score}）。\n· 背叛师门的次数变成 {next} 次。以后能收徒的师父教你武功，只教到他自己的等级减去 20 × 背叛次数为止。\n· 门派、师父和称号都换成{family}的；已经学会的武功保留。\n· 日后再改投别派，又算一次背叛。\n{lines}确定要改投吗？"
# TRANSLATORS: asked before the player, who has no family yet, takes their first master: changing family later is a betrayal (recruit.c, master.c). {master} the new master, {family} the new family, {lines} the LINE_ENDS / LINE_CLOSES lines (or nothing).
const FIRST_MASTER_WARNING: String = "拜{master}为师，便成为{family}的弟子。日后若再改投别派，就是背叛师门：\n· 综合评价清零。\n· 背叛师门的次数加一。以后能收徒的师父教你武功，只教到他自己的等级减去 20 × 背叛次数为止。\n{lines}确定要拜师吗？"
# TRANSLATORS: in the question before a change of family, one line per 势力 line it cuts short for good (DECISIONS「改投提示」): {title} the line's name on the 任务 page.
const LINE_ENDS: String = "· 「{title}」这条线就此中止，以后再也接不上。\n"
# TRANSLATORS: {title} is a school lesson. Progress is retained on changing schools.
const LINE_RETAINED: String = "· 「{title}」保留进度。若有只传本门的课，须回门再学。\n"
# TRANSLATORS: native (势力线复查): before joining another family, a line already walked to its end: {title} its name.
const LINE_TAKES_BACK: String = "· 「{title}」这条线已经走完：它给你的名分和虹台上那一票，就此收回。\n"
# TRANSLATORS: native (势力线复查): before joining a family, its own line that will not open because a line already walked excludes it: {title} its name.
const LINE_BLOCKED: String = "· 「{title}」这条线不会出现：你走过的另一条线同它不能并存。\n"
# TRANSLATORS: native (势力线复查): before joining a family again, its own line that was cut short once: {title} its name.
const LINE_GONE: String = "· 「{title}」这条线断过，回到这一派也接不上了。\n"
# TRANSLATORS: in the question before a change of family, one line per 势力 line it shuts for good before it began (a line the new family begins excludes it; DECISIONS「改投提示」): {title} the line's name.
const LINE_CLOSES: String = "· 「{title}」这条线从此不会再出现。\n"
# TRANSLATORS: asked before 拜师 or an oath that makes the player change master inside their family: {current} the master now, {master} the new one, {teach} what {current} teaches them after (one of the CHANGE_TEACHES_* lines, or nothing).
const CHANGE_MASTER_WARNING: String = "你现在是{current}的嫡传弟子。改拜{master}为师，{current}就不再是你的师父：\n· 门派不变，辈分随{master}。\n{teach}确定要改拜{master}为师吗？"
# TRANSLATORS: what the old master teaches a member of the family who is not their apprentice (master.c prevent_learn()): {current}, {pronoun} 他 or 她 for them.
const CHANGE_TEACHES_LESS: String = "· 以后{current}只教你{pronoun}的等级超过你三倍的武功。\n"
# TRANSLATORS: the old master teaches only his own apprentices (privs 0, learn.c): {current}.
const CHANGE_TEACHES_NONE: String = "· {current}只教嫡传弟子，以后不再教你。\n"
# TRANSLATORS: the accept test's last point when passing it makes the player change master inside their family: {current} the master now, {master} the new one, {teach} as above.
const TRIAL_CHANGES_MASTER: String = "· 你现在是{current}的嫡传弟子；三招都接住，便改拜{master}为师，{current}就不再是你的师父。\n{teach}"
# TRANSLATORS: asked before 於兰天武's accept test (champion.c: three real blows; owner: asked first). {master} the master, {after} what passing it does (one of the TRIAL_* lines).
const TRIAL_WARNING: String = "{master}的三招是真打：\n· 每一招都实打实地落在你身上，挨中了会受伤。\n· 哪一招接不住，测试就算失败，你随后会昏倒。\n· 伤得太重会死。\n{after}\n确定接受测试吗？"
# TRANSLATORS: asked before an accept test whose blows spare the student (瑷伦's, 成长曲线 A: no wound, no death). {master} the master, {after} what passing it does (one of the TRIAL_* lines).
const TRIAL_WARNING_SPARED: String = "{master}的三招是真打：\n· 每一招都实打实地落在你身上。\n· 哪一招接不住，测试就算失败：你会昏倒，但不伤性命、不留伤，歇一会儿就能再来。\n{after}\n确定接受测试吗？"
# TRANSLATORS: the accept test's last point when passing it makes the player the master's apprentice at once: {master}, {family}.
const TRIAL_RECRUITS: String = "· 三招都接住，便拜入{master}门下，成为{family}的弟子。"
# TRANSLATORS: added when that would be the player's first master: changing family later is a betrayal.
const TRIAL_FIRST_MASTER: String = "· 这是你第一次拜师；日后再改投别派，就是背叛师门。"
# TRANSLATORS: the accept test's last point when passing it makes a member of another family betray it (recruit.c): {title} the player's title now, {master}, {family} the new family, {score} the player's 综合评价 now, {next} the betrayals counted after it.
const TRIAL_BETRAYS: String = "· 你现在是{title}；三招都接住，就改投{master}门下，等于背叛师门：综合评价清零（现在是 {score}），背叛师门的次数变成 {next} 次；门派、师父和称号都换成{family}的，已经学会的武功保留。"
# TRANSLATORS: the accept test's last point when the player has not asked the master to take them (recruit.c then only offers): {master}, {pronoun} 他 or 她 for the master.
const TRIAL_OFFERS: String = "· 三招都接住，{master}便愿意收你为徒，再向{pronoun}拜师即可。"
# TRANSLATORS: asked before 拜师 with 绝尘子 or 瑷伦, who take only commoners (juechen/master.c, elon.c): one with a family's title is taken for a traitor and killed. {master} the master, {pronoun} 他 or 她 for the master, {title} the player's title now.
const TRAITOR_WARNING: String = "{master}只收没有门派的普通百姓为徒。你现在是{title}，向{pronoun}拜师：\n· {pronoun}会当你要背叛师门，当众大声喝破。\n· 然后当场出手要杀你，这是一场生死之战。\n确定要向{pronoun}拜师吗？"


## The quote lines' colour: quieter than the lines the teacher says.
const QUOTE_COLOR: Color = Color(0.78, 0.76, 0.66)


## The panel's box, and the popup's page (SharedGameplayLayout calls these on it): on the
## paper its foot stands at the paper's lower edge.
class TeacherPage extends PanelContainer:
	var on_paper: bool = false
	var foot: Control
	## Called with each move onto the paper and back (TeacherPanel._seat()).
	var seat: Callable

	func page_foot() -> Control:
		return foot if on_paper else null

	func hosted_in_popup(hosted: bool) -> void:
		on_paper = hosted
		# The teacher's service may be gone with its NPC before the popup closes.
		if seat.is_valid():
			seat.call(hosted)


func configure(contact: TeacherService) -> void:
	_contact = contact


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	panel = TeacherPage.new()
	panel.name = "Panel"
	panel.seat = _seat
	panel.hide()
	add_child(panel)
	# 界面重做 3: the popup's window is its box.
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	panel.add_child(_rows)
	_title = _label("", "Title")
	status = _label("", "Status")
	status.set_meta(InteractionPanel.WHOLE_ROW, true)
	if _contact.takes_apprentices():
		# Above their buttons: the focus stays on the button, so the lines just above show.
		# Not "Feedback" either (see below).
		apprentice_feedback = _label("", "ApprenticeLines")
		apprentice_button = _button("Apprentice", "拜师 / 向师父请安", request_apprentice)
		if _contact.teaching().apprentice.kind == NpcTeaching.Kind.OATH:
			oath_button = _button("Swear", "发誓恪守门规", swear_oath)
		if _contact.teaching().apprentice.kind == NpcTeaching.Kind.TRIAL:
			trial_button = _button("AcceptTest", "接受测试", take_trial)
		cancel_button = _button("CancelApprentice", "取消拜师请求", cancel_apprentice)
		confirm_box = ConfirmPrompt.new()
		confirm_box.name = "ApprenticeConfirm"
		confirm_box.hide()
		_rows.add_child(confirm_box)
		confirm_text = confirm_box.message
		confirm_button = confirm_box.confirm_button
		keep_button = confirm_box.cancel_button
		confirm_box.confirmed.connect(_confirmed)
		confirm_box.cancelled.connect(_keep_family)
	paths_box = VBoxContainer.new()
	paths_box.name = "Roads"
	paths_box.add_theme_constant_override("separation", 2)
	paths_box.hide()
	_rows.add_child(paths_box)
	ask_label = Label.new()
	ask_label.name = "MasterAsks"
	ask_label.set_meta(InteractionPanel.WHOLE_ROW, true)
	ask_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ask_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	paths_box.add_child(ask_label)
	own_row = _road_row("OwnWay", toggle_own)
	for skill_id: StringName in _contact.teachable_skills():
		quote_labels[skill_id] = _label("", "LearnHint_" + String(skill_id))
		quote_labels[skill_id].add_theme_color_override("font_color", QUOTE_COLOR)
		var row := HBoxContainer.new()
		row.name = "LearnRow_" + String(skill_id)
		row.add_theme_constant_override("separation", 8)
		_rows.add_child(row)
		# On paper (the interaction popup's 请教, DECISIONS「交互窗口」) a skill is a ledger's line:
		# its name, dots, the level; read, it opens (its hint, the progress and the cost), 请教 on
		# a plate, 连续请教 beside it. Elsewhere the button it was.
		var line := LedgerRow.new()
		line.name = "Learn_" + String(skill_id)
		line.set_meta(InteractionPanel.WHOLE_ROW, true)
		line.custom_minimum_size.y = 44
		line.theme_type_variation = &""
		line.alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.pressed.connect(_learn.bind(skill_id))
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		learn_buttons[skill_id] = line
		run_buttons[skill_id] = _button("LearnRun_" + String(skill_id), "", _run_learn.bind(skill_id), row)
		line.companions = [run_buttons[skill_id]]
	slip = TrainingSlip.new()
	_rows.add_child(slip)
	for part: Control in [slip.heading, slip.target_text, slip.target, slip.budget_text, slip.budget,
			slip.estimate_text, slip.estimate_details, slip.plan_text, slip.swap_button, slip.bound_text]:
		part.set_meta(InteractionPanel.WHOLE_ROW, true)
	slip.resized.connect(_fit_slip)
	slip.chosen.connect(_slip_chosen)
	slip.cancelled.connect(_slip_cancelled)
	slip.swapped.connect(_slip_swapped)
	progress = TrainingProgress.new()
	_rows.add_child(progress)
	progress.finished.connect(_run_finished)
	_foot = VBoxContainer.new()
	_foot.name = "Foot"
	_foot.add_theme_constant_override("separation", 8)
	_rows.add_child(_foot)
	panel.foot = _foot
	# Not "Feedback": SharedGameplayUI copies a panel's Feedback label into the log, and
	# TeacherService has logged these lines already.
	feedback = Label.new()
	feedback.name = "LastLines"
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var box := PanelContainer.new()
	box.name = "ReplyBox"
	box.add_theme_stylebox_override("panel", SharedUiAskPanel.answer_bar())
	box.add_child(feedback)
	_reply = SharedUiAskPanel.AnswerScroll.new(box, feedback)
	_reply.name = "Reply"
	_foot.add_child(_reply)
	_asides = HFlowContainer.new()
	_asides.name = "Asides"
	_asides.set_meta(InteractionPanel.WHOLE_ROW, true)
	_asides.add_theme_constant_override("h_separation", 8)
	_rows.add_child(_asides)
	rest_button = _button("Rest", "", rest, _asides)
	follow_button = _button("PracticeOn", "", _follow_on, _asides)
	follow_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	follow_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	follow_button.custom_minimum_size.x = 180.0
	_place_rest(status)
	_close = _button("Close", "离开", close_panel)
	_close.theme_type_variation = &"QuietButton"
	_present()


## The title and the skill buttons in the shown language, put together again on each opening.
func _present() -> void:
	_title.text = _contact.npc.definition().short_name()
	var catalog: ContentCatalog = GameContent.catalog()
	for skill_id: StringName in learn_buttons:
		var skill: String = tr(catalog.skill(skill_id).display_name)
		learn_buttons[skill_id].text = tr("请教%s（一次）") % skill
		# TRANSLATORS: the teacher panel's button that asks again and again until something stops it (DECISIONS「连续修炼」).
		run_buttons[skill_id].text = tr("连续请教")
	rest_button.text = tr(RestLines.BUTTON)
	# TRANSLATORS: the last line under a teacher's roads on the 请教 page: unfolds the skills, to ask for each by hand as before.
	own_row.title = tr("我自己分")
	own_row.text = own_row.title
	# TRANSLATORS: under that line, opened: what it is for.
	own_row.note = tr("一门一门地请教：一次，或连着请教到说好的等级。")


## A road's line (a ledger's on paper, a plain row elsewhere), before 「我自己分」.
func _road_row(node_name: String, action: Callable) -> LedgerRow:
	var row := LedgerRow.new()
	row.set_meta(InteractionPanel.WHOLE_ROW, true)
	row.name = node_name
	row.custom_minimum_size.y = 44
	row.theme_type_variation = &""
	row.alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.pressed.connect(action)
	paths_box.add_child(row)
	if own_row != null:
		paths_box.move_child(row, own_row.get_index())
	return row


## A road by its path and the skill it is about.
static func _road_key(plan: TrainingPlan) -> String:
	return "%s:%s" % [plan.path.path_id, plan.lead_id if plan.path.each else &""]


## The roads open now, a line each (looked up again after every act: _plans_dirty).
func _lay_roads() -> void:
	_plans_dirty = false
	_plans = _contact.training_plans() if GameContent.catalog().pacing().training_settle else ([] as Array[TrainingPlan])
	while path_rows.size() < _plans.size():
		var row: LedgerRow = _road_row("Road%d" % path_rows.size(), _take_road.bind(path_rows.size()))
		path_rows.append(row)
	var catalog: ContentCatalog = GameContent.catalog()
	for index: int in path_rows.size():
		var row: LedgerRow = path_rows[index]
		row.visible = index < _plans.size()
		if not row.visible:
			continue
		var plan: TrainingPlan = _plans[index]
		var aim: int = plan.first_target(TrainingSlip.FIRST_GOAL)
		var likely: TrainingPlan.Estimate = plan.estimate(aim, plan.potential)
		row.title = TrainingLines.plan_title(plan, catalog)
		row.text = row.title
		# TRANSLATORS: at the end of a road's line on a teacher's 请教 page: the level a run along it would aim at first.
		row.figure = tr("到 %d 级") % aim
		var parts: PackedStringArray = []
		for member: TrainingPlan.Member in plan.members:
			if member.how != TrainingPlan.How.NONE:
				# TRANSLATORS: under a road's opened line: one of its skills and the level it stands at.
				parts.append(tr("{skill} {level}").format({"skill": tr(catalog.skill(member.skill_id).display_name), "level": member.level}))
		# TRANSLATORS: joins the skills named under a road's opened line.
		row.note = tr(" · ").join(parts)
		if likely.lessons > 0 and likely.exact:
			# TRANSLATORS: under a road's opened line: the potential a run along it spends (exact; DECISIONS「请教的价钱是准的」).
			row.aside = tr("花 %d 点潜能") % likely.lessons
		elif likely.lessons > 0:
			# TRANSLATORS: under a road's opened line: the potential a run along it likely spends.
			row.aside = tr("约花 %d 点潜能") % likely.lessons
		elif likely.tired and plan.next_lesson({}, aim) != null:
			# A lesson it has no 精 for and no rest to take: the slip says why.
			row.aside = ""
		else:
			# TRANSLATORS: under a road's opened line: the run would be practice alone.
			row.aside = tr("只练习，不花潜能")
		# TRANSLATORS: on a road's opened line: what pressing it does (shows the slip that says what the run comes to).
		row.act = tr("看帖")
		row.wrap_caption()
	var family: FamilyDefinition = catalog.family(_contact.teaching().family_id) if _contact.teaching() != null else null
	var asks: String = "" if family == null or _plans.is_empty() else family.training_ask
	ask_label.text = "" if asks.is_empty() else ShownText.of(tr(TrainingLines.PLAN_SAID).format({"npc": tr(_contact.display_name()), "line": tr(asks)}))
	ask_label.visible = not asks.is_empty()


## The roads show (some are open now); else the skills' lines are the page, as before.
func roads_shown() -> bool:
	return not _plans.is_empty()


## 「我自己分」: the skills' lines unfold under the roads, or fold away.
func toggle_own() -> void:
	if not panel.visible or progress.running():
		return
	_own_open = not _own_open
	refresh()
	if _own_open and not learn_buttons.is_empty():
		var first: Button = learn_buttons.values()[0]
		if first.is_visible_in_tree():
			first.grab_focus()


## A road's line pressed: the slip asks how far and how much for the whole of it.
func _take_road(index: int) -> void:
	if not panel.visible or progress.running() or index >= _plans.size():
		return
	_plan = _plans[index]
	_last_road = _road_key(_plan)
	_practice_use = &""
	_put_aside(true, slip)
	slip.ask_plan(_plan, TrainingLines.plan_title(_plan, GameContent.catalog()), tr(_contact.display_name()))
	refresh()


## The run along the road on the slip: to level `target` with at most `budget` potential.
func _begin_plan(target: int, budget: int) -> void:
	feedback.text = ""
	var run := PlayerPlanRun.new(_contact.map.session, _contact, _plan, target, budget)
	run.window_holds.assign([SharedGameplayUI.INTERACTION_TIME_HOLD])
	_last_ran = true
	_last_was_road = true
	_last_skill = &""
	_rest_down(null)
	# TRANSLATORS: a run along a road of a teacher's 请教 page under way: %s the road (封山剑法再进一层 …).
	progress.start(run, tr("照「%s」练功") % TrainingLines.plan_title(_plan, GameContent.catalog()), paths_box)
	refresh()


## The line of the road last taken, if it is still open.
func _last_road_row() -> LedgerRow:
	for index: int in mini(_plans.size(), path_rows.size()):
		if _road_key(_plans[index]) == _last_road:
			return path_rows[index]
	return null


func _label(text: String, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(label)
	return label


func _button(node_name: String, text: String, action: Callable, parent: Node = null) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size.y = 44
	button.pressed.connect(action)
	(_rows if parent == null else parent).add_child(button)
	return button


func interact() -> void:
	if not _contact.panel_may_open() or not _contact.can_teach():
		return
	_set_confirming(false)
	_quotes_dirty = true
	_plans_dirty = true
	_plan = null
	feedback.text = ""
	_follow = null
	_rest_down(null)
	_place_rest(status)
	if apprentice_feedback != null:
		apprentice_feedback.text = ""
	_present()
	_contact.open_panel(_contact.context_title(), panel)
	refresh()
	var first: Button = apprentice_button if apprentice_button != null and apprentice_button.visible else (learn_buttons.values()[0] if not learn_buttons.is_empty() else null)
	if (apprentice_button == null or not apprentice_button.visible) and roads_shown():
		# The road last taken, if it is open still; else the first.
		var road: LedgerRow = _last_road_row()
		first = road if road != null else path_rows[0]
	if first != null:
		first.grab_focus()


func _process(_delta: float) -> void:
	if not is_instance_valid(panel):
		return
	# The focus pause keeps the panel and its run as they are (DECISIONS「切出窗口」).
	var hud: SharedGameplayUI = _contact.map.session.shared_ui() if _contact != null and _contact.map != null and _contact.map.session != null else null
	if hud != null and hud.focus_paused():
		return
	if panel.visible and not _contact.can_teach():
		close_panel()
	if panel.visible:
		refresh()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(panel) and panel.visible:
		_contact.map.player_body.quarantine_current_movement_input()


func refresh() -> void:
	var player: WorldPlayerRuntimeState = _contact.map.session.player_runtime()
	var state: CharacterState = player.state
	var catalog: ContentCatalog = GameContent.catalog()
	var lines: Array[String] = [player.shown_title()]
	# As the popup's page each skill's line says its own level, progress and cost.
	var paper: bool = _hosted()
	_title.visible = not paper
	for skill_id: StringName in _contact.teachable_skills():
		var skill: SkillDefinition = catalog.skill(skill_id)
		var line: String = tr("{skill} {level} · 学习进度 {progress} · 耗精 {cost}").format({
			"skill": tr(skill.display_name), "level": state.skills.raw_level(skill_id),
			"progress": state.skills.learned_progress(skill_id), "cost": _cost_text(state, skill_id),
		})
		if not paper:
			lines.append(line)
	var uses: Array[StringName] = []
	for skill_id: StringName in _contact.teachable_skills():
		for use_id: StringName in catalog.skill(skill_id).valid_enabled_uses():
			if not uses.has(use_id):
				uses.append(use_id)
	for use_id: StringName in uses:
		var use_skill: SkillDefinition = catalog.skill(use_id)
		if use_skill == null:
			continue # a use the game does not model as a skill yet (move)
		lines.append(tr("有效{skill} {level}").format({
			"skill": tr(use_skill.display_name),
			"level": _contact.map.session.martial_arts().effective_level(use_id),
		}))
	lines.append(tr("精 {gin}（须大于消耗才可进步） · 可用潜能 {potential} · 实战经验 {exp}").format({
		"gin": state.essence.current, "potential": state.progression.potential - state.progression.potential_spent,
		"exp": state.progression.combat_experience,
	}))
	# On paper the lines over the skills are only what a lesson draws on (精, 潜能, 经验).
	status.text = ShownText.of(lines[-1] if paper else "\n".join(lines))
	status.theme_type_variation = &"MutedLabel" if paper else &""
	# As the interaction popup's page (请教), 拜师 and what follows it are the popup's own
	# rows, asked on its pages (DECISIONS「说话和交互」).
	var here: bool = not _hosted()
	if apprentice_button != null:
		apprentice_button.visible = here and not is_confirming()
		apprentice_feedback.visible = here and not is_confirming()
	if cancel_button != null:
		cancel_button.visible = here and player.apprenticeship_request.is_pending() and not is_confirming()
	if oath_button != null:
		oath_button.visible = here and _contact.awaits_oath() and not is_confirming()
	if trial_button != null:
		trial_button.visible = here and _contact.offers_trial() and not is_confirming()
	if _plans_dirty:
		_lay_roads()
	var roads: bool = roads_shown()
	paths_box.visible = roads and not is_confirming()
	own_row.ledger = paper
	# TRANSLATORS: on 「我自己分」's opened line: what pressing it does (unfolds the skills' lines / folds them away).
	own_row.act = tr("收起") if _own_open else tr("展开")
	own_row.queue_redraw()
	for road: LedgerRow in path_rows:
		road.ledger = paper
		road.queue_redraw()
	# With roads over them the skills' lines wait under 「我自己分」.
	var own_shown: bool = not roads or _own_open
	if _quotes_dirty:
		_quotes_dirty = false
		for skill_id: StringName in quote_labels:
			var quote: LearnQuote = _contact.quote(skill_id)
			quote_labels[skill_id].text = "" if quote == null else ShownText.of(LearnLines.quote_line(quote, _contact.display_name(), catalog.skill(skill_id)))
	for skill_id: StringName in quote_labels:
		quote_labels[skill_id].visible = own_shown and not paper and not quote_labels[skill_id].text.is_empty() and not is_confirming()
	for skill_id: StringName in learn_buttons:
		var row: LedgerRow = learn_buttons[skill_id] as LedgerRow
		var run: Button = run_buttons[skill_id]
		(row.get_parent() as Control).visible = own_shown and not is_confirming()
		row.ledger = paper
		var title: String = tr(catalog.skill(skill_id).display_name)
		# TRANSLATORS: a skill's level at the end of its ledger line on a teacher's 请教 page: %d the level.
		var level: String = tr("%d 级") % state.skills.raw_level(skill_id)
		var hint: String = quote_labels[skill_id].text
		# TRANSLATORS: under a skill's opened ledger line on a teacher's 请教 page: {progress} points learned toward the next level, {cost} the 精 one lesson takes.
		var facts: String = tr("学习进度 {progress} · 耗精 {cost}").format({"progress": state.skills.learned_progress(skill_id), "cost": _cost_text(state, skill_id)})
		row.note = hint
		if row.title != title or row.figure != level or row.aside != facts:
			row.title = title
			row.figure = level
			row.aside = facts
			row.wrap_caption()
		# TRANSLATORS: on a skill's opened ledger line: what pressing the line does (one lesson).
		row.act = tr("请教")
		# 连续请教 stands at the foot of its opened line on paper, beside the line elsewhere.
		var beside: Node = row.get_parent()
		if paper and run.get_parent() != row:
			run.reparent(row, false)
		elif not paper and run.get_parent() == row:
			run.reparent(beside, false)
		row.queue_redraw()
	# While a continuous 请教 runs, only its 停止 (and 离开) can be pressed.
	var running: bool = progress != null and progress.running()
	for button: Button in [apprentice_button, cancel_button, oath_button, trial_button]:
		if button != null:
			button.disabled = running
	for skill_id: StringName in learn_buttons:
		learn_buttons[skill_id].disabled = running
		run_buttons[skill_id].disabled = running
	own_row.disabled = running
	for road: LedgerRow in path_rows:
		road.disabled = running
	rest_button.visible = WorldSessionController.rest_offered() and not RestRules.rested(state) and not is_confirming()
	var refused: String = _contact.map.session.rest_refusal()
	rest_button.disabled = running or not refused.is_empty()
	rest_button.tooltip_text = _contact.map.session.rest_hint() if refused.is_empty() else refused
	follow_button.visible = _follow != null and not running and not is_confirming()
	_asides.visible = rest_button.visible or follow_button.visible
	if follow_button.visible:
		var follow: SkillDefinition = GameContent.catalog().skill(_follow.skill_id)
		var basic: String = tr(GameContent.catalog().skill(_follow.use_id).display_name)
		# TRANSLATORS: on a teacher's page after a lesson: goes on to practise %s (a martial art), which costs no potential.
		follow_button.text = tr("接着练习%s") % tr(follow.display_name)
		# TRANSLATORS: the hint of that button: {skill} can be practised up to {level}, the level of {basic}.
		follow_button.tooltip_text = slip.practice_bound(_follow, basic) if not _follow.short_of.is_empty() else tr("「{skill}」可以练到 {level} 级（{basic}的等级），练习不花潜能。").format({
			"skill": tr(follow.display_name), "level": _follow.ceiling, "basic": basic,
		})
	# On paper 离开 is the paper's own 返回 (B), as the 当铺's 关闭 is.
	_close.visible = not paper and not is_confirming()
	_reply.visible = not is_confirming() and not feedback.text.is_empty()
	if panel.on_paper:
		slip.actions.visible = slip.visible
	_foot.visible = _reply.visible or (panel.on_paper and slip.visible)


## Shown as the interaction popup's page (its rows do 拜师 and what follows).
func _hosted() -> bool:
	var session: WorldSessionController = _contact.map.session
	return session != null and session.has_node(^"SharedGameplayUI") and session.shared_ui().interaction_open()


## 拜师: a member of another family is told what betraying it costs, and one
## without a family what changing it later would cost; both are asked first. A master
## who would take the player for a traitor and attack them asks first too.
func request_apprentice() -> void:
	if not panel.visible or _hosted():
		return
	var question: Array[String] = apprentice_question()
	if question[0].is_empty():
		request_apprentice_now()
	else:
		_ask(question[0], question[1], question[2], request_apprentice_now, costs_dearly())


## What 拜师 asks first, as [question, choice, cancel]; the question "" when it asks
## nothing. Asked only when 拜师 will take place: the master takes the player (it has
## offered, or its requirements hold) and no request already waits on him (apprentice.c
## then only says he has not answered). The interaction popup asks it on its page.
func apprentice_question() -> Array[String]:
	var player: WorldPlayerRuntimeState = _contact.map.session.player_runtime()
	var master: NpcDefinition = _contact.npc.definition()
	var awake: bool = _contact.npc.life_status == CharacterRuntimeLifeStatus.Value.ACTIVE
	player.apprenticeship_request.affords = _contact.map.player_can_afford
	# juechen/master.c: a family's member is attacked for it; asked first (owner).
	if awake and player.would_be_attacked_by(master):
		return [tr(TRAITOR_WARNING).format({"master": tr(master.display_name), "pronoun": _pronoun(master), "title": player.shown_title()}), "确定拜师", "不拜了"]
	if awake and player.would_be_taken_by(master):
		return _family_change_question(player, master, "确定改投", "确定拜师")
	return ["", "", ""]


## Whether that step loses the player something or draws steel on them: a betrayal, or a master
## who attacks a family's member. Its question then has the dark red button (DECISIONS「界面样式」).
func costs_dearly() -> bool:
	var player: WorldPlayerRuntimeState = _contact.map.session.player_runtime()
	var master: NpcDefinition = _contact.npc.definition()
	return player.would_be_attacked_by(master) or NpcApprenticeship.would_betray(player.state, master)


## The family-change question before a step that makes the player `master`'s apprentice
## (betrayal, a first master, a change of master), as [question, choice, cancel]; the
## question "" when it changes none of these.
func _family_change_question(player: WorldPlayerRuntimeState, master: NpcDefinition, betray_choice: String, first_choice: String) -> Array[String]:
	var text: String = family_change_warning(player, master, _family_name(), _quest_test())
	if text.is_empty():
		return ["", "", ""]
	if NpcApprenticeship.would_betray(player.state, master):
		return [text, betray_choice, "不改投了"]
	return [text, first_choice, "再想想"]


## The question before the player becomes `master`'s apprentice when that makes them
## betray their family, gives them their first master or changes it inside their family;
## "" when it does none of these. The 背包 asks it too before a gift the master answers with
## a recruit that takes the player at once (d/city/npc/chen.c: 陈剑秋's letter).
## `quest_test` tells whether a condition holds now (WorldSessionController.quest_condition_test()):
## with it, the 势力 lines the change of family ends or shuts are named (DECISIONS「改投提示」).
static func family_change_warning(player: WorldPlayerRuntimeState, master: NpcDefinition, family_name: String, quest_test: Callable = Callable()) -> String:
	if NpcApprenticeship.would_betray(player.state, master):
		return _t(BETRAYAL_WARNING).format({
			"title": player.shown_title(), "master": _t(master.display_name),
			"family": family_name, "score": player.state.progression.score,
			"next": player.state.apprenticeship.betrayer_count + 1, "lines": line_changes(player, master, quest_test),
		})
	if NpcApprenticeship.would_join_first(player.state, master):
		return _t(FIRST_MASTER_WARNING).format({"master": _t(master.display_name), "family": family_name, "lines": line_changes(player, master, quest_test)})
	if NpcApprenticeship.would_change_master(player.state, master):
		var current: String = _current_master_name(player)
		return _t(CHANGE_MASTER_WARNING).format({
			"current": current, "master": _t(master.display_name), "teach": _old_master_teaches(player, current),
		})
	return ""


## One LINE_ENDS / LINE_TAKES_BACK / LINE_CLOSES line for each 势力 line becoming `master`'s apprentice ends, takes back or shuts
## (StoryQuestLog.family_change()); "" for none, or when `quest_test` is not given.
static func line_changes(player: WorldPlayerRuntimeState, master: NpcDefinition, quest_test: Callable) -> String:
	var teaching: NpcTeaching = null if master == null else master.teaching()
	if teaching == null or not quest_test.is_valid():
		return ""
	var change: StoryQuestLog.FamilyChange = StoryQuestLog.family_change(player.state, teaching.family_id, GameContent.catalog().story_quests(), quest_test)
	var text: String = ""
	for quest: StoryQuestDefinition in change.ends:
		text += _t(LINE_ENDS).format({"title": _t(quest.title)})
	for quest: StoryQuestDefinition in change.retained_lessons:
		text += _t(LINE_RETAINED).format({"title": _t(quest.title)})
	for quest: StoryQuestDefinition in change.takes_back:
		text += _t(LINE_TAKES_BACK).format({"title": _t(quest.title)})
	for quest: StoryQuestDefinition in change.blocked:
		text += _t(LINE_BLOCKED).format({"title": _t(quest.title)})
	for quest: StoryQuestDefinition in change.gone:
		text += _t(LINE_GONE).format({"title": _t(quest.title)})
	for quest: StoryQuestDefinition in change.closes:
		text += _t(LINE_CLOSES).format({"title": _t(quest.title)})
	return text


static func _current_master_name(player: WorldPlayerRuntimeState) -> String:
	return _t(player.state.apprenticeship.legacy_master_name)


## What the master the player leaves teaches them afterwards: nothing (privs 0), or only
## what he knows three times as well (an F_MASTER's prevent_learn()).
static func _old_master_teaches(player: WorldPlayerRuntimeState, current: String) -> String:
	var old: NpcDefinition = GameContent.catalog().npc(player.state.apprenticeship.master_teacher_id)
	var teaching: NpcTeaching = null if old == null else old.teaching()
	if teaching == null:
		return ""
	if teaching.family_privileges != -1:
		return _t(CHANGE_TEACHES_NONE).format({"current": current})
	if teaching.f_master:
		return _t(CHANGE_TEACHES_LESS).format({"current": current, "pronoun": _pronoun(old)})
	return ""


static func _t(text: String) -> String:
	return TranslationServer.translate(text)


func request_apprentice_now() -> void:
	_contact.request_apprentice()
	_show_apprentice_last()


## The oath: asked first when it will make the player his apprentice and that
## changes their family or is their first master (the 拜师 that waits on him).
func swear_oath() -> void:
	if not panel.visible or _hosted() or not _contact.awaits_oath():
		return
	var question: Array[String] = oath_question()
	if question[0].is_empty():
		swear_now()
	else:
		_ask(question[0], question[1], question[2], swear_now, costs_dearly())


## What the oath asks first, as [question, choice, cancel] (question "" for nothing).
func oath_question() -> Array[String]:
	var player: WorldPlayerRuntimeState = _contact.map.session.player_runtime()
	var master: NpcDefinition = _contact.npc.definition()
	if player.apprenticeship_request.recruit_takes_at_once(player.state, master):
		return _family_change_question(player, master, "确定发誓", "确定发誓")
	return ["", "", ""]


func swear_now() -> void:
	_contact.swear_oath()
	_show_apprentice_last()


## The accept test: always asked first (owner): three real blows, a fall, maybe death,
## and what passing it does.
func take_trial() -> void:
	if not panel.visible or _hosted() or not _contact.offers_trial():
		return
	var question: Array[String] = trial_question()
	_ask(question[0], question[1], question[2], take_trial_now, true)


## The accept test's question, as [question, choice, cancel].
func trial_question() -> Array[String]:
	var player: WorldPlayerRuntimeState = _contact.map.session.player_runtime()
	var master: NpcDefinition = _contact.npc.definition()
	var npc_name: String = tr(master.display_name)
	var after: String = tr(TRIAL_OFFERS).format({"master": npc_name, "pronoun": _pronoun(master)})
	if player.apprenticeship_request.recruit_takes_at_once(player.state, master):
		var lines: String = line_changes(player, master, _quest_test()).strip_edges()
		if NpcApprenticeship.would_betray(player.state, master):
			after = tr(TRIAL_BETRAYS).format({
				"title": player.shown_title(), "master": npc_name, "family": _family_name(),
				"score": player.state.progression.score, "next": player.state.apprenticeship.betrayer_count + 1,
			})
			if not lines.is_empty():
				after += "\n" + lines
		elif NpcApprenticeship.would_change_master(player.state, master):
			var current: String = _current_master_name(player)
			after = tr(TRIAL_CHANGES_MASTER).format({"current": current, "master": npc_name, "teach": _old_master_teaches(player, current)}).strip_edges()
		else:
			after = tr(TRIAL_RECRUITS).format({"master": npc_name, "family": _family_name()})
			if NpcApprenticeship.would_join_first(player.state, master):
				after += "\n" + tr(TRIAL_FIRST_MASTER)
			if not lines.is_empty():
				after += "\n" + lines
	var spared: bool = not _contact.teaching().apprentice.lethal
	return [tr(TRIAL_WARNING_SPARED if spared else TRIAL_WARNING).format({"master": npc_name, "after": after}), "接受测试", "不试了"]


func take_trial_now() -> void:
	_contact.take_trial()
	_show_apprentice_last()


## gender.c gender_pronoun() for the master.
static func _pronoun(master: NpcDefinition) -> String:
	if master.gender == CharacterState.GENDER_FEMALE:
		# TRANSLATORS: a woman named in the third person (gender.c).
		return TranslationServer.translate("她")
	# TRANSLATORS: a man named in the third person (gender.c).
	return TranslationServer.translate("他")


## Whether a condition holds now, for the 势力 lines a change of family names (DECISIONS「改投提示」).
func _quest_test() -> Callable:
	var session: WorldSessionController = _contact.map.session
	return Callable() if session == null else session.quest_condition_test()


func _family_name() -> String:
	var family: FamilyDefinition = GameContent.catalog().family(_contact.teaching().family_id)
	return tr(family.display_name) if family != null else ""


func _ask(text: String, choice: String, cancel: String, action: Callable, danger: bool = false) -> void:
	_on_confirm = action
	# Asking first: refresh() (from _set_confirming) keeps 拜师's buttons hidden while it asks.
	confirm_box.ask(text, choice, cancel, "", danger)
	_set_confirming(true)
	confirm_box.focus_default()


func is_confirming() -> bool:
	return (confirm_box != null and confirm_box.is_asking() and confirm_box.visible) or (slip != null and slip.visible)


func _confirmed() -> void:
	_set_confirming(false)
	var action: Callable = _on_confirm
	_on_confirm = Callable()
	if not panel.visible or not action.is_valid():
		return
	action.call()
	if panel.visible and apprentice_button.is_visible_in_tree():
		apprentice_button.grab_focus()


func _keep_family() -> void:
	_set_confirming(false)
	_on_confirm = Callable()
	if panel.visible:
		apprentice_button.grab_focus()


## While asking, only the title and the question show.
func _set_confirming(on: bool) -> void:
	_put_aside(on, confirm_box)


## `asking` (the question, the slip) has the page: the rest of it but the title aside, or back.
func _put_aside(on: bool, asking: Control) -> void:
	for child: Node in _rows.get_children():
		if child == confirm_box or child == slip:
			if not on or child != asking:
				(child as Control).hide()
		elif child == progress:
			progress.visible = not on and progress.running()
		elif child != _title and child is CanvasItem:
			(child as CanvasItem).visible = not on
	if on and asking == slip and panel.on_paper:
		# The foot was hidden while there was no reply. Make it focusable
		# before ask() gives 练 the focus, and start the text at its heading.
		slip.show()
		var popup: InteractionPanel = _contact.map.session.shared_ui().interaction_panel
		popup.foot_mount().show()
		popup.reveal(slip.heading)
	refresh()


func cancel_apprentice() -> void:
	if panel.visible and not _hosted():
		_contact.cancel_apprentice()
		_show_apprentice_last()


func _learn(skill_id: StringName) -> void:
	if panel.visible and not progress.running():
		_last_skill = skill_id
		_last_ran = false
		_last_was_road = false
		_rest_down(null)
		var lesson: LearnResult = _contact.request_learn(skill_id)
		_show_last(lesson.completion in [LearnResult.Completion.PROGRESSED, LearnResult.Completion.LEVEL_INCREASED])


## 连续请教: learn again and again until something stops it (TrainingRun). With 快结算 (pacing
## training_settle) the slip asks first how far and how much; with nothing to choose (no potential,
## nothing more to learn here) the run says so itself, as before.
func _run_learn(skill_id: StringName) -> void:
	if not panel.visible or progress.running():
		return
	_practice_use = &""
	var quote: LearnQuote = _contact.quote(skill_id)
	var state: CharacterState = _contact.map.session.player_runtime().state
	var potential: int = state.progression.potential - state.progression.potential_spent
	if not GameContent.catalog().pacing().training_settle or quote == null or not TrainingSlip.has_choice(quote.level, quote.ceiling, potential):
		_begin_run(skill_id)
		return
	_run_skill = skill_id
	_put_aside(true, slip)
	var skill: SkillDefinition = GameContent.catalog().skill(skill_id)
	var offer: PracticeOffer = _practice_offer(skill_id)
	slip.ask(tr(skill.display_name), quote.level, quote.ceiling, potential, LearnLines.quote_line(quote, _contact.display_name(), skill), func(target: int, budget: int) -> LearnEstimate:
		return _contact.estimate_learn(skill_id, target, budget),
		0 if offer == null else offer.ceiling, "" if offer == null else tr(GameContent.catalog().skill(offer.use_id).display_name))
	refresh()


## The 练习 that would raise `skill_id` now (练功 二; DECISIONS「练习快结算」; core's PracticeOffer:
## through which use, how far), or null when there is none to offer.
func _practice_offer(skill_id: StringName) -> PracticeOffer:
	var session: WorldSessionController = _contact.map.session
	# Held beside the teacher: his hand is lent (pacing teacher_lends_hand) and the run ends rested.
	var offer: PracticeOffer = PracticeOffer.of_skill(session.player_runtime().state, GameContent.catalog(), skill_id, session.martial_arts().preview_practice.bind(true), func(use_id: StringName) -> int:
		var spot: PracticeSpotDefinition = session.practice_spot(&"practice", use_id)
		return 100 if spot == null else spot.percent)
	if offer != null:
		offer.ends_rested = true
	return offer


## When the buttons have focus, the popup has no focused row to refit on
## resize. Refit the first page without interrupting a reader farther down.
func _fit_slip() -> void:
	if not panel.on_paper or not slip.is_visible_in_tree():
		return
	var focus := slip.get_viewport().gui_get_focus_owner()
	if focus == null or not slip.actions.is_ancestor_of(focus):
		return
	var popup: InteractionPanel = _contact.map.session.shared_ui().interaction_panel
	var area := popup.page_area() as ScrollContainer
	if area != null and area.scroll_vertical == 0:
		popup.reveal(slip.heading)


## 改成练习 on the slip: the same slip asks how far to practise.
func _slip_swapped() -> void:
	if slip.visible:
		_ask_practice(_practice_offer(_run_skill))


## The slip, shown, asks how far to practise what `offer` offers.
func _ask_practice(offer: PracticeOffer) -> void:
	if offer == null:
		_slip_cancelled()
		return
	_practice_use = offer.use_id
	_practice_skill = offer.skill_id
	_put_aside(true, slip)
	var catalog: ContentCatalog = GameContent.catalog()
	slip.ask_offer(offer, tr(catalog.skill(offer.skill_id).display_name), tr(catalog.skill(offer.use_id).display_name))


## 接着练习: the slip asks how far to practise the skill the last 请教 left behind its basic skill.
func _follow_on() -> void:
	if not panel.visible or progress.running() or _follow == null:
		return
	var special: StringName = _follow.skill_id
	_run_skill = &""
	_ask_practice(_practice_offer(special))
	refresh()


## What 接着练习 would practise after a 请教 of `skill_id`: that skill, or the one enabled on it.
func _find_follow(skill_id: StringName) -> void:
	_follow = null
	if skill_id.is_empty() or not GameContent.catalog().pacing().training_settle:
		return
	var state: CharacterState = _contact.map.session.player_runtime().state
	for special: StringName in [skill_id, state.skills.mapped_skill(skill_id)]:
		_follow = _practice_offer(special)
		if _follow != null:
			return


func _slip_chosen(target: int, budget: int, watched: bool) -> void:
	_put_aside(false, slip)
	if not panel.visible:
		return
	if _plan != null:
		_begin_plan(target, budget)
	elif _practice_use.is_empty():
		_begin_run(_run_skill, target, budget, watched)
	else:
		_begin_practice(_practice_skill, _practice_use, target, watched)


func _slip_cancelled() -> void:
	_practice_use = &""
	_practice_skill = &""
	_put_aside(false, slip)
	if _plan != null:
		_plan = null
		_focus_road()
		return
	if _run_skill.is_empty() and follow_button.is_visible_in_tree():
		follow_button.grab_focus()
		return
	_focus_run_button()


## The run itself: to level `target` (0: none named) with at most `budget` potential (-1: all);
## `watched` (跟着练一会儿): step by step as before, to the next level.
func _begin_run(skill_id: StringName, target: int = 0, budget: int = -1, watched: bool = false) -> void:
	feedback.text = ""
	var skill: String = tr(GameContent.catalog().skill(skill_id).display_name)
	var run: PlayerTrainingRun = PlayerTrainingRun.learn(_contact.map.session, _contact, skill_id)
	run.training.target_level = target
	run.training.budget = budget
	if watched:
		run.settles = false
	# 自动歇: the popup this page is in holds world time; a rest of the run's own lifts that hold.
	run.window_holds.assign([SharedGameplayUI.INTERACTION_TIME_HOLD])
	_run_skill = skill_id
	_last_skill = skill_id
	_last_ran = true
	_last_was_road = false
	_rest_down(null)
	# TRANSLATORS: a continuous 请教 under way: %s the skill.
	progress.start(run, tr("连续请教「%s」") % skill, learn_buttons[skill_id].get_parent() as Control)
	refresh()


## 练习 from the slip, beside the teacher: `skill_id` through `use_id` to level `target`. The run
## shows by that skill's line, or by the line last asked when this teacher does not teach it.
func _begin_practice(skill_id: StringName, use_id: StringName, target: int, watched: bool) -> void:
	feedback.text = ""
	var run: PlayerTrainingRun = PlayerTrainingRun.practice(_contact.map.session, use_id)
	# The teacher stays where they stand while the rests on the way are settled, as in a lesson.
	run.beside_id = _contact.npc.character_id
	run.training.target_level = target
	if watched:
		run.settles = false
	run.window_holds.assign([SharedGameplayUI.INTERACTION_TIME_HOLD])
	if learn_buttons.has(skill_id):
		_last_skill = skill_id
		_last_ran = true
	_run_skill = _last_skill
	_last_was_road = false
	_rest_down(null)
	# TRANSLATORS: a continuous 练习 under way: %s the skill practised.
	progress.start(run, tr("连续练习%s") % tr(GameContent.catalog().skill(skill_id).display_name), learn_buttons[_run_skill].get_parent() as Control)
	refresh()


func _run_finished(lines: Array[ColoredLine]) -> void:
	var road: bool = _plan != null
	var learned: bool = not road and _practice_use.is_empty() and progress.last_stop in [TrainingRun.Stop.TARGET, TrainingRun.Stop.BUDGET, TrainingRun.Stop.LEVEL_UP]
	_plan = null
	# A 练习 run is the player's own: its lines are this page's last all the same.
	if not _practice_use.is_empty():
		_practice_use = &""
		_practice_skill = &""
		_contact.last_colored = lines
		_contact.last_lines = ColoredLine.texts(lines)
	# On paper the run's lines are the reply at the paper's foot: not a second time under its line.
	if panel.on_paper:
		progress.hide()
	_show_last(learned)
	# Stopped for want of 精: the rest is the next thing to do.
	var tired: bool = progress.last_stop == TrainingRun.Stop.WASTE_ESSENCE
	if tired:
		# Right under the run's stop line, where the eye is (on paper under the 精 line, and ↓
		# from it goes back to the line run).
		_place_rest(progress)
		if panel.on_paper:
			_rest_down(_last_road_row() if road else learn_buttons.get(_run_skill))
	if tired and rest_button.is_visible_in_tree() and not rest_button.disabled:
		rest_button.grab_focus()
		if panel.on_paper:
			# The 精 line over it says why.
			_show_status.call_deferred()
		return
	# A run of lessons left something practice raises for nothing: that is the next thing to do.
	if follow_button.is_visible_in_tree() and progress.last_stop != TrainingRun.Stop.CANCELLED:
		follow_button.grab_focus()
		if panel.on_paper:
			_show_status.call_deferred()
		return
	if road:
		_focus_road()
		return
	_focus_run_button()


## The focus back on the road last taken (the first, or 「我自己分」, when it is open no more).
func _focus_road() -> void:
	var row: LedgerRow = _last_road_row()
	if row == null:
		row = path_rows[0] if roads_shown() else own_row
	if row.is_visible_in_tree():
		row.grab_focus()
	elif not learn_buttons.is_empty() and learn_buttons.values()[0].is_visible_in_tree():
		learn_buttons.values()[0].grab_focus()


## The focus back on the 连续请教 last pressed.
func _focus_run_button() -> void:
	var focus: Button = run_buttons.get(_run_skill)
	if focus == null:
		return
	var line: LedgerRow = learn_buttons.get(_run_skill) as LedgerRow
	if focus.is_visible_in_tree():
		focus.grab_focus()
	elif line != null and focus.get_parent() == line and line.is_visible_in_tree():
		# On paper 连续请教 shows only while its line is open: the line opens and hands it on.
		line.focus_companion(focus)


func _show_last(learned: bool) -> void:
	_find_follow(_last_skill)
	var reply: String = "\n".join(_contact.last_lines)
	if learned and _follow != null and not _practice_hint_shown and NpcApprenticeship.is_master_of(_contact.map.player_runtime().state, _contact.npc.definition()):
		_practice_hint_shown = true
		# TRANSLATORS: the player's master points out an available practice after a lesson. {skill} is the martial art, {level} the reachable level.
		var hint: String = tr("「{skill}」你自己就能练到 {level} 级。把潜能留给别的功夫吧。").format({
			"skill": tr(GameContent.catalog().skill(_follow.skill_id).display_name), "level": _follow.ceiling,
		})
		reply = tr(TrainingLines.PLAN_SAID).format({"npc": tr(_contact.display_name()), "line": hint}) + "\n" + reply
	feedback.text = ShownText.of(reply)
	_reply.scroll.scroll_vertical = 0
	_quotes_dirty = true
	_plans_dirty = true
	refresh()
	# On paper the reply grows at the foot and the page over it shortens: the line just asked
	# (the focus) stays in view, as with 打听's answer.
	var focused: Control = panel.get_viewport().gui_get_focus_owner() if panel.on_paper and panel.is_inside_tree() else null
	if focused != null and panel.is_ancestor_of(focused):
		_contact.map.session.shared_ui().interaction_panel.reveal(focused)


func _show_apprentice_last() -> void:
	apprentice_feedback.text = ShownText.of("\n".join(_contact.last_lines))
	_quotes_dirty = true
	_plans_dirty = true
	refresh()


## The master's later answer to 拜师 (taolord.c), shown where 拜师's lines are if the panel is open.
func show_answer() -> void:
	if is_instance_valid(panel) and panel.visible and apprentice_feedback != null:
		_show_apprentice_last()


## 歇到回满 goes right after `control`: under the 精 line on opening, under a run's lines when it
## stopped for want of 精. On paper always under the 精 line: the foot keeps only the reply, so
## an opened line still fits over it in a small window (960×540).
func _place_rest(control: Control) -> void:
	if _asides.get_parent() != null:
		_asides.get_parent().remove_child(_asides)
	(status if panel.on_paper else control).add_sibling(_asides)


## The 精 line in view (on paper, when 歇到回满 under it takes the focus after a run).
func _show_status() -> void:
	var node: Node = status.get_parent()
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	if node != null and status.is_visible_in_tree():
		(node as ScrollContainer).ensure_control_visible(status)


## ↓ from 歇到回满 goes to `line` (the line a run stopped for want of 精 on), or where the page's
## order takes it (null).
func _rest_down(line: Control) -> void:
	rest_button.focus_neighbor_bottom = rest_button.get_path_to(line) if line != null and line.is_inside_tree() else NodePath()


## The page goes onto the popup's paper, or comes back from it (TeacherPage.hosted_in_popup()):
## on paper the reply is four lines at most (a longer one scrolls); back, the reply is under
## the lines again before 离开.
func _seat(hosted: bool) -> void:
	_rest_down(null)
	slip.pin_actions(_foot if hosted else null)
	slip.actions.set_meta(FocusTip.KEEP_CLEAR, hosted)
	_reply.lines = SharedUiAskPanel.ANSWER_LINES if hosted else 0
	_reply.update_minimum_size()
	if not hosted and _foot.get_parent() != _rows:
		_foot.reparent(_rows, false)
		_rows.move_child(_foot, _close.get_index())
	_place_rest(status)


## 歇到回满: the window closes, the player rests, and the page opens again once 精, 气 and 神 are
## full (DECISIONS「歇到回满」): on the popup's paper when it was pressed there.
func rest() -> void:
	if not panel.visible or progress.running():
		return
	var hud: SharedGameplayUI = _contact.map.session.shared_ui()
	if panel.on_paper:
		# SharedGameplayUI.rest() closes the popup itself.
		hud.rest(_reopen_on_paper)
		return
	close_panel()
	hud.rest(_reopen)


## After a rest begun on the panel: the page again, and the 接着练习 that stood beside 歇到回满.
func _reopen() -> void:
	interact()
	if panel.visible:
		_find_follow(_last_skill)
		refresh()


## After a rest begun on the popup's 请教 page: the popup on the teacher again, that page, the
## rest's ending line in the reply (owner 2026-12-13), the line last asked for focused (its
## 连续请教 after a run). Nothing when he is out of reach or something else shows.
func _reopen_on_paper() -> void:
	var hud: SharedGameplayUI = _contact.map.session.shared_ui()
	if not hud.interact_with(_contact.npc.character_id) or not hud.interaction_open() or not hud.interaction_panel.press(_contact.verb()):
		return
	feedback.text = ShownText.of(hud.rest_overlay.ended_line) if is_instance_valid(hud.rest_overlay) else ""
	_reply.scroll.scroll_vertical = 0
	# The 接着练习 that stood beside 歇到回满 is still the next thing to do.
	_find_follow(_last_skill)
	refresh()
	if _last_was_road:
		if panel.visible:
			_focus_road()
		return
	var line: LedgerRow = learn_buttons.get(_last_skill) as LedgerRow
	if not panel.visible or line == null or not line.is_visible_in_tree():
		return
	if _last_ran:
		line.focus_companion(run_buttons[_last_skill])
	else:
		line.grab_focus()


func close_panel() -> void:
	if not is_instance_valid(panel):
		return
	var was_open: bool = panel.visible
	panel.hide()
	_contact.map.session.shared_ui().close_business(panel)
	if was_open and is_instance_valid(_contact.map.player_body):
		_contact.map.player_body.quarantine_current_movement_input()


## learn.c's gin cost with the teacher's own int: 150/int + 150/int, doubled for a new skill.
func _cost_text(state: CharacterState, skill_id: StringName) -> String:
	var teacher_int: int = _contact.npc.character_state.attributes.intelligence
	if state.attributes.intelligence == 0 or teacher_int == 0:
		return tr("无法计算")
	var cost: int = LearnService.base_essence_cost(teacher_int, state.attributes.intelligence)
	return str(cost * 2 if state.skills.raw_level(skill_id) == 0 else cost)
