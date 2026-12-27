class_name TeacherPanel
extends CanvasLayer

## A teacher's panel (请教一页 二; DECISIONS「请教一页」): one page. Two numbers over it (the
## potential to spend, the 实战经验 that says how high a skill goes), a tile for every skill he
## teaches (TeachGrid), and under the tiles what the thing pointed at would do: a tile's own plates
## (a level, or as far as it goes now), or why it goes no further and where to turn; with nothing
## pointed at, what 「请师父安排」 at the foot does — every skill as far as it goes, in one go
## (TrainingPlan). A press does the whole of what its plate says: no slip, no second question, and
## nothing that would waste potential can be pressed. The run is shown as before (TrainingProgress);
## after it the tiles that rose carry a red tag and the lines say what it came to, what to do next
## and what the master had to say.
## TeacherService owns the rules; this only presents them (TeachBoard reads them). In play it is
## the interaction popup's 请教 page (DECISIONS「交互窗口」): 「请师父安排」 at the paper's foot, the
## paper's own 返回 for 离开, 拜师 and what follows it the popup's own rows. Opened by itself (the
## suites call the service) it is a panel with those buttons on it.
var _contact: TeacherService
var _rows: VBoxContainer
var _title: Label
var panel: TeacherPage
var _close: Button
## Above the apprenticeship buttons: the lines apprentice.c printed.
var apprentice_feedback: Label
var apprentice_button: Button
var cancel_button: Button
## Shown while the master awaits the oath (萧辟尘) or offers its test (李火狮).
var oath_button: Button
var trial_button: Button
## Asked before a 拜师 that would betray the player's family, or be the first one.
var confirm_box: ConfirmPrompt
var confirm_text: Label
var confirm_button: Button
var keep_button: Button
## What 确定 does for the question showing.
var _on_confirm: Callable = Callable()

## The page as it stands (TeachBoard), read again once something changed (`_dirty`, or the numbers
## it was read from: `_read_from`). While a run goes on every step of it changes them, and a reading
## reckons all he arranges: then no more often than READ_SECONDS (`_read_ago`: since the last).
var board: TeachBoard
var _dirty: bool = true
var _read_from: int = 0
var _read_ago: float = 0.0
## Over the tiles: the potential and the 实战经验.
var numbers: HBoxContainer
var potential_text: Figure
var experience_text: Figure
var grid: TeachGrid
var chart_scroll: ScrollContainer
var heading: TeachHeading
## Follow a dependency such as a lock on 内力, with a way straight back to the art.
var _return_to: StringName = &""
## Under the tiles: what the thing pointed at would do.
var zone: VBoxContainer
## Nothing pointed at: the master's standing word, what the big plate does, what holds it back
## this time, and the locks counted.
var ask_label: Label
var plate_text: Label
var bar_text: Label
var locks_text: Label
## A tile pointed at: its name and level, its plates (a level; as far as it goes) with what is to
## be said beside them, or why it goes no further and where to turn.
var name_text: Label
## What the name line may say, the fullest first (_say_head()).
var _heads: Array[String] = []
var tile_plates: HFlowContainer
var one_plate: TeachPlate
var top_plate: TeachPlate
var aside_text: Label
## What is to be said beside the plates, the longest way first: the first that fits their row is.
var _asides: Array[String] = []
## What is said of the pointed tile's plates and found no room on the paper (its tile's hover).
var _unsaid: String = ""
## What else is to be said of the pointed tile's plates, on the reason's lines under them: why
## a lesson is dark beside a lit practice plate, why practice raises nothing beside a dark lesson.
var _below: String = ""
## Why the pointed lock is one, where its own plate opens it (打坐): its name's line says so while
## that fits the paper, else it goes under the plate before `_note`, what keeps the plate short of
## what the lock asks (_say_head()).
var _reason: String = ""
var _note: String = ""
## What is said of the plates stands on a line of its own under them.
var _aside_below: bool = false
var why_text: Label
var way_text: Label
## After a run: what it came to, what to do next, what the master said.
var result_text: Label
var next_text: Label
var said_text: Label
## A continuous run under way (its band over the world while the window stands aside).
var progress: TrainingProgress
## At the page's foot: 「请师父安排」 and what is left after it.
var _foot: HBoxContainer
var big_plate: TeachPlate
var after_text: Label

## The skill pointed at (&"": none, 「请师父安排」 speaks), and the tile last pointed at.
var picked: StringName = &""
var _last_tile: StringName = &""
## The run under way, the levels it began at and what was locked then; what the last one came to,
## under the tiles until the player points at something else (_put_result_away()); the levels it
## gave (the red tags) stay until the next run.
var _run: PlayerTrainingRun
var _before: Dictionary[StringName, int] = {}
var _locked: Array[StringName] = []
var result: Outcome
var _rises: Dictionary[StringName, int] = {}
## The focus goes back to a tile or to the big plate after a run without pointing at it: the
## run's lines stay.
var _quiet_focus: bool = false
## The pointer moved since the last run ended: where it rests is the player's own pointing (a
## window coming back under a pointer left where it was points at nothing).
var _pointer_moved: bool = true
## The page just opened: the focus goes to what it opens on once that shows (the paper's foot
## comes a frame later than the page).
var _focus_due: bool = false
## The 拜师 card is up (or about to be): the page opens by itself once it is read.
var _opens_after_card: bool = false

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


## Room for the selected skill, explanation and two three-line action buttons.
const DETAIL_HEIGHT: float = 146.0
## Between two readings of the page while a run goes on (`_read_ago`).
const READ_SECONDS: float = 0.5
## The stops a run of this page ends with when it went its whole way.
const WHOLE_WAY: Array[TrainingRun.Stop] = PlayerTrainingRun.WHOLE_WAY


## The panel's box, and the popup's page (SharedGameplayLayout calls these on it): on the
## paper its foot stands at the paper's lower edge.
class TeacherPage extends PanelContainer:
	var on_paper: bool = false
	var foot: Control
	## Called with each move onto the paper and back (TeacherPanel._seat()).
	var seat: Callable
	## Gives the focus to what the page opens on (TeacherPanel.focus_default()).
	var first: Callable
	## He teaches the player something on this page (TeacherPanel._teaches()).
	var teaches: Callable

	## The newcomer hint of the 请教 page (TipCoach's `page` moment) is for a page that teaches:
	## not for one whose every tile is locked to one who is not his student.
	func page_tip_due() -> bool:
		return not teaches.is_valid() or bool(teaches.call())

	func page_foot() -> Control:
		return foot if on_paper else null

	## Keep the main page and its quote still; only the skill chart scrolls.
	func page_room() -> Vector2:
		return Vector2(1100, 650)

	func page_scrolls() -> bool:
		return false

	func hosted_in_popup(hosted: bool) -> void:
		on_paper = hosted
		# The teacher's service may be gone with its NPC before the popup closes.
		if seat.is_valid():
			seat.call(hosted)

	func focus_default() -> void:
		if first.is_valid():
			first.call()


## What a run made from this page came to, for the lines under the tiles.
class Outcome extends RefCounted:
	## Skill -> the levels it rose.
	var rises: Dictionary[StringName, int] = {}
	## The lessons' own cost, independent of potential regained during a rest.
	var spent: int = 0
	## What it came to in one line; why it broke off (its own lines; "" where it went its whole
	## way); what to do next; what the master said. All in the shown language.
	var line: String = ""
	var stopped: String = ""
	var next: String = ""
	var said: String = ""
	## The master's word is his question (DECISIONS「入门的一问」): said once, it goes before the rest.
	var asked: bool = false


## A number over the tiles: its words, a gold diamond before them where it is the potential, and
## a sentence for whoever points at it.
class Figure extends Control:
	var words: String = "":
		set(value):
			if words != value:
				words = value
				update_minimum_size()
				queue_redraw()
	var diamond: bool = false
	var paper: bool = true:
		set(value):
			paper = value
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		# The pad walks onto it to read its sentence (FocusTip shows the hover of what it walked to).
		focus_mode = Control.FOCUS_ALL
		set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _get_minimum_size() -> Vector2:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		return Vector2(ceilf(wide + (18.0 if diamond else 0.0)), ceilf(font.get_height(px)))

	func _make_custom_tooltip(for_text: String) -> Object:
		return FocusTip.hover(for_text, self)

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var px: int = get_theme_default_font_size()
		var from: float = 0.0
		if diamond:
			var c := Vector2(7.0, roundf(size.y * 0.5))
			for ring: Array in [[7.5, TeachTile.BLACK], [6.0, TeachTile.GOLD_PALE]]:
				var r: float = ring[0]
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), ring[1])
			from = 18.0
		var base: float = roundf((size.y - font.get_ascent(px) - font.get_descent(px)) * 0.5 + font.get_ascent(px))
		var ink: Color = UiPalette.INK if paper else UiPalette.LIGHT_TEXT
		draw_string(font, Vector2(from, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
		if has_focus():
			# Where the pad stands: a line under the words.
			draw_rect(Rect2(Vector2(from, size.y - 2.0), Vector2(maxf(0.0, size.x - from), 2.0)), ink)


func configure(contact: TeacherService) -> void:
	_contact = contact


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	panel = TeacherPage.new()
	panel.name = "Panel"
	panel.seat = _seat
	panel.first = focus_default
	panel.teaches = _teaches
	panel.hide()
	add_child(panel)
	# 界面重做 3: the popup's window is its box.
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_rows = VBoxContainer.new()
	_rows.name = "Rows"
	_rows.add_theme_constant_override("separation", 3)
	panel.add_child(_rows)
	_title = _label("Title")
	if _contact.takes_apprentices():
		# Above their buttons: the focus stays on the button, so the lines just above show.
		apprentice_feedback = _label("ApprenticeLines")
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
	numbers = HBoxContainer.new()
	numbers.name = "Numbers"
	_rows.add_child(numbers)
	potential_text = Figure.new()
	potential_text.name = "Potential"
	potential_text.diamond = true
	numbers.add_child(potential_text)
	numbers.add_child(TeachHeading.Legend.new())
	experience_text = Figure.new()
	experience_text.name = "Experience"
	numbers.add_child(experience_text)
	for figure: Figure in [potential_text, experience_text]:
		figure.focus_entered.connect(_figure_pointed)
	chart_scroll = ScrollContainer.new()
	chart_scroll.name = "SkillChart"
	chart_scroll.set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
	chart_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chart_scroll.follow_focus = true
	# Reveal only after the new scroll range is known. Scrolling by hand changes
	# the value, not the range, so it never snaps back to the focused entry.
	chart_scroll.get_v_scroll_bar().changed.connect(_reveal_chart_focus, CONNECT_DEFERRED)
	chart_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	_rows.add_child(chart_scroll)
	grid = TeachGrid.new()
	grid.name = "Tiles"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.above.assign([potential_text, experience_text])
	chart_scroll.add_child(grid)
	grid.pointed.connect(_tile_pointed)
	grid.chosen.connect(_tile_chosen)
	zone = VBoxContainer.new()
	zone.name = "Zone"
	zone.add_theme_constant_override("separation", 2)
	zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows.add_child(zone)
	ask_label = _line("MasterAsks", true)
	plate_text = _line("PlateDoes")
	bar_text = _line("HeldBack", true)
	locks_text = _line("Locks", true)
	heading = TeachHeading.new()
	heading.link.pressed.connect(_view_related)
	zone.add_child(heading)
	name_text = heading.title
	tile_plates = HFlowContainer.new()
	tile_plates.name = "TilePlates"
	tile_plates.alignment = FlowContainer.ALIGNMENT_CENTER
	tile_plates.set_meta(FocusTip.KEEP_CLEAR, true)
	tile_plates.set_meta(&"own_separation", true)
	tile_plates.add_theme_constant_override("h_separation", 8)
	tile_plates.add_theme_constant_override("v_separation", 2)
	zone.add_child(tile_plates)
	one_plate = _plate("LearnLevel", _learn_level, tile_plates)
	top_plate = _plate("ToTheTop", _to_top, tile_plates)
	top_plate.main = false
	aside_text = Label.new()
	aside_text.name = "Aside"
	aside_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	aside_text.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	aside_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	aside_text.theme_type_variation = &"MutedLabel"
	tile_plates.add_child(aside_text)
	why_text = _line("Why")
	way_text = _line("Way", true)
	result_text = _line("RunCame")
	next_text = _line("NextStep", true)
	said_text = _line("MasterSaid")
	progress = TrainingProgress.new()
	zone.add_child(progress)
	progress.finished.connect(_run_finished)
	_foot = HBoxContainer.new()
	_foot.name = "Foot"
	_foot.add_theme_constant_override("separation", 10)
	_rows.add_child(_foot)
	panel.foot = _foot
	big_plate = _plate("Arrange", _arrange, _foot)
	big_plate.mouse_entered.connect(_plate_hovered)
	big_plate.focus_entered.connect(_plate_focused)
	big_plate.mouse_exited.connect(_plate_left)
	big_plate.focus_exited.connect(_plate_left)
	after_text = Label.new()
	after_text.name = "After"
	after_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	after_text.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	after_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	after_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	after_text.clip_text = true
	after_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	after_text.theme_type_variation = &"MutedLabel"
	_foot.add_child(after_text)
	_foot.resized.connect(_say_after)
	_close = _button("Close", "离开", close_panel)
	_close.theme_type_variation = &"QuietButton"
	_present()


## The words that stay as they are while the page shows, in the shown language (put together
## again on each opening).
func _present() -> void:
	_title.text = _contact.npc.definition().short_name()
	# TRANSLATORS: 请教 page, the hover of the potential over the tiles.
	potential_text.tooltip_text = tr("学功夫要花潜能，牌上写的是本次总花费。切磋、办差都能得潜能。")
	# TRANSLATORS: 请教 page, the hover of 实战经验 over the tiles.
	experience_text.tooltip_text = tr("实战经验决定功夫能学多高：每一级都要够数才教。打过的架越多，它越高。")
	# TRANSLATORS: 请教 page, the big plate at the foot: the master arranges lessons and practice for every skill he teaches, as far as each goes now.
	big_plate.word = tr("请师父安排")
	var family: FamilyDefinition = GameContent.catalog().family(_contact.teaching().family_id) if _contact.teaching() != null else null
	ask_label.text = "" if family == null or family.training_ask.is_empty() else ShownText.of(tr("「{line}」").format({"line": tr(family.training_ask)}))


func _label(node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(label)
	return label


## A line under the tiles: what the page fills in (already in the shown language).
func _line(node_name: String, muted: bool = false) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if muted:
		label.theme_type_variation = &"MutedLabel"
	label.hide()
	zone.add_child(label)
	return label


func _button(node_name: String, text: String, action: Callable, parent: Node = null) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size.y = 44
	button.pressed.connect(action)
	(_rows if parent == null else parent).add_child(button)
	return button


func _plate(node_name: String, action: Callable, parent: Node) -> TeachPlate:
	var plate := TeachPlate.new()
	plate.name = node_name
	plate.pressed.connect(action)
	parent.add_child(plate)
	return plate


func interact() -> void:
	if not _contact.panel_may_open() or not _contact.can_teach():
		return
	_set_confirming(false)
	result = null
	_rises.clear()
	_pointer_moved = true
	picked = &""
	_return_to = &""
	chart_scroll.scroll_vertical = 0
	_dirty = true
	if apprentice_feedback != null:
		apprentice_feedback.text = ""
	_present()
	_contact.open_panel(_contact.context_title(), panel)
	refresh()
	_focus_due = true
	focus_default()


## Start on a disciple's first skill. A visitor sees the master's response;
## after an arrangement it is the result that stays on the page.
func focus_default() -> void:
	if not is_instance_valid(panel) or not panel.visible:
		return
	if apprentice_button != null and apprentice_button.is_visible_in_tree():
		_focus_due = false
		apprentice_button.grab_focus()
	elif panel.on_paper and board != null and not board.refused and result == null and grid.first_tile() != null and grid.first_tile().is_visible_in_tree():
		_focus_due = false
		var first: TeachTile = grid.first_tile()
		first.grab_focus()
		_point(first.tile.skill_id)
	elif not big_plate.disabled:
		if big_plate.is_visible_in_tree():
			_focus_due = false
			# Put there, not walked to: what a run came to stays up (_plate_focused()).
			_quiet_focus = not big_plate.has_focus()
			big_plate.grab_focus()
			_quiet_focus = false
	elif grid.first_tile() != null and grid.first_tile().is_visible_in_tree():
		_focus_due = false
		# With nothing for the big plate to do its lines stay up: the tile is not pointed at yet.
		_quiet_focus = not grid.first_tile().has_focus()
		grid.first_tile().grab_focus()
		_quiet_focus = false


## He teaches the player something on this page (not every tile locked to one who is not his
## student): what the page's newcomer hint is about (TeacherPage.page_tip_due()).
func _teaches() -> bool:
	return board != null and not board.refused


## The pointer moved: where it rests from now on is the player's own pointing.
func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and not motion.relative.is_zero_approx():
		_pointer_moved = true


func _process(delta: float) -> void:
	if not is_instance_valid(panel):
		return
	# The focus pause keeps the panel and its run as they are (DECISIONS「切出窗口」).
	var hud: SharedGameplayUI = _contact.map.session.shared_ui() if _contact != null and _contact.map != null and _contact.map.session != null else null
	if hud != null and hud.focus_paused():
		return
	if _opens_after_card and hud != null:
		_open_after_card(hud)
	if panel.visible and not _contact.can_teach():
		close_panel()
	if panel.visible:
		_read_ago += delta
		refresh()
		if _focus_due:
			focus_default()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(panel) and panel.visible:
		_contact.map.player_body.quarantine_current_movement_input()


## The page as it stands now: read again where something changed, then what shows of it.
func refresh() -> void:
	var player: WorldPlayerRuntimeState = _contact.map.session.player_runtime()
	var busy: bool = not _dirty and progress != null and progress.running() and _read_ago < READ_SECONDS
	if not busy and (_dirty or _read_from != _signature()):
		_read()
	# As the interaction popup's page (请教), 拜师 and what follows it are the popup's own
	# rows, asked on its pages (DECISIONS「说话和交互」).
	var paper: bool = _hosted()
	var here: bool = not paper
	var asking: bool = is_confirming()
	var running: bool = progress != null and progress.running()
	_title.visible = not paper
	if apprentice_button != null:
		apprentice_button.visible = here and not asking
		apprentice_feedback.visible = here and not asking and not apprentice_feedback.text.is_empty()
	if cancel_button != null:
		cancel_button.visible = here and player.apprenticeship_request.is_pending() and not asking
	if oath_button != null:
		oath_button.visible = here and _contact.awaits_oath() and not asking
	if trial_button != null:
		trial_button.visible = here and _contact.offers_trial() and not asking
	for part: Control in [numbers, chart_scroll, zone, _foot]:
		part.visible = not asking
	# While a run goes on only its 停止 (and 离开) can be pressed.
	for button: Button in [apprentice_button, cancel_button, oath_button, trial_button]:
		if button != null:
			button.disabled = running
	_enable_plates()
	# On paper 离开 is the paper's own 返回 (B), as the 当铺's 关闭 is.
	_close.visible = not paper and not asking
	_fit_zone()


## What can be pressed now: 「请师父安排」 while it does something; a tile's lesson while the
## potential pays its whole level, its other plate while it shows (it shows only where it acts);
## nothing but 停止 while a run goes on.
func _enable_plates() -> void:
	var running: bool = progress != null and progress.running()
	big_plate.disabled = running or board == null or not board.plate_acts()
	var shown: TeachBoard.Tile = null if board == null else board.tile(picked)
	one_plate.disabled = running or shown == null or not shown.paid
	top_plate.disabled = running or shown == null or (shown.mark != TeachBoard.Mark.RISES and shown.sit == null)


## What the page was read from: a change in any of it reads it again.
func _signature() -> int:
	return hash([_contact.map.session.martial_arts().facts(), TranslationServer.get_locale()])


func _read() -> void:
	_dirty = false
	_read_ago = 0.0
	_read_from = _signature()
	board = TeachBoard.of(_contact)
	if board.tile(picked) == null:
		picked = &""
	grid.below = big_plate
	grid.show_board(board)
	grid.pick(picked)
	grid.show_rises(_rises)
	_say_numbers()
	big_plate.show_cost(board.plate_price(), board.plate_acts())
	_say_after()
	_show_zone()


## The two numbers over the tiles, as wide as the paper lets them be: the potential with its word,
## or the number alone after its diamond (also used on the plate at the foot);
## the experience with its word, or with the shorter one.
func _say_numbers() -> void:
	if board == null:
		return
	# TRANSLATORS: 请教 page, over the tiles after a gold diamond: the potential the player has to spend.
	var potential: String = tr("潜能 %d") % board.potential
	# TRANSLATORS: 请教 page, over the tiles at the right: the player's 实战经验 (combat experience).
	var experience: String = tr("实战经验 %d") % board.experience
	var font: Font = potential_text.get_theme_default_font()
	var px: int = potential_text.get_theme_default_font_size()
	var room: float = numbers.size.x - 18.0 - 12.0
	if room > 0.0 and font.get_string_size(potential, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + font.get_string_size(experience, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		potential = str(board.potential)
		if font.get_string_size(potential, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + font.get_string_size(experience, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			# TRANSLATORS: 请教 page, the same 实战经验 (combat experience) where the paper is too narrow for its whole word: abbreviate it (Exp. %d).
			experience = tr("经验 %d") % board.experience
	potential_text.words = potential
	experience_text.words = experience


## Potential is at the very top of the paper's scroll area. Keep its cost in the gap beside it,
## even as the two numbers change width or the player resizes the window.
func _potential_slot() -> Rect2:
	var room: float = experience_text.position.x - potential_text.position.x - potential_text.size.x
	return Rect2(potential_text.size.x + 4.0, 0.0, minf(96.0, room - 8.0), potential_text.size.y)


## Beside 「请师父安排」: what is left after it and how long it takes, as much as there is room for.
func _say_after() -> void:
	if board == null or after_text == null:
		return
	var font: Font = after_text.get_theme_font("font")
	var px: int = after_text.get_theme_font_size("font_size")
	var room: float = _foot.size.x - big_plate.wanted().x - 10.0
	after_text.text = board.plate_after(func(text: String) -> bool:
		return _foot.size.x <= 0.0 or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room)
	# (What the plate does says the time where its side had no room for it.)
	if plate_text != null and plate_text.visible:
		var does: String = board.plate_line()
		if plate_text.text != does:
			plate_text.text = does


## Under the tiles: the run under way; else the tile pointed at; else what the last run came to;
## else what 「请师父安排」 does.
func _show_zone() -> void:
	var running: bool = progress != null and progress.running()
	var shown: TeachBoard.Tile = null if board == null or running else board.tile(picked)
	var came: bool = shown == null and result != null and not running
	var plain: bool = shown == null and not came and not running
	ask_label.visible = false
	plate_text.visible = plain and board != null
	bar_text.visible = false
	locks_text.visible = false
	if plate_text.visible:
		plate_text.text = board.plate_line()
		bar_text.text = board.bar_line()
		locks_text.text = board.locks_line()
		next_text.text = _next_plain()
	heading.visible = shown != null
	name_text.visible = shown != null
	if shown == null:
		grid.relate(&"", false)
	tile_plates.visible = false
	why_text.visible = false
	way_text.visible = false
	way_text.text = ""
	if shown != null:
		_show_tile(shown)
	# What a run came to: the first of its lines always, the rest as the room lets them (_fit_zone()).
	var told: Array[Label] = _came_lines() if came else ([] as Array[Label])
	for label: Label in [result_text, next_text, said_text]:
		label.visible = not told.is_empty() and label == told[0]
	if progress != null and not running:
		progress.hide()
	_wire_plates()


## The lines and plates of the tile pointed at.
func _show_tile(shown: TeachBoard.Tile) -> void:
	var skill: String = tr(shown.skill.display_name)
	# TRANSLATORS: 请教 page, under the tiles for the skill pointed at: its name and level.
	var head: String = tr("{skill} {level} 级").format({"skill": skill, "level": shown.level}) if shown.level > 0 else tr("{skill} 未学").format({"skill": skill})
	var related: StringName = _return_to if board.tile(_return_to) != null else board.related(shown)
	var hint: String = board.saving_line(shown)
	if hint.is_empty():
		hint = board.relation_line(shown, _return_to)
	if board.refused:
		related = &""
		hint = ""
	grid.relate(related, board.requires_other(shown))
	heading.show_skill(shown, board.tile(related), hint)
	_heads = [ShownText.of(head)]
	# A teacher's ceiling may exceed what this visit buys. Practice has its own limit.
	var far: LearnEstimate = board.to_top(shown) if not shown.opens else null
	var target: int = shown.top if far == null else far.level
	if shown.offer != null and shown.bound.is_empty():
		var basic: SkillDefinition = GameContent.catalog().skill(shown.offer.use_id)
		# TRANSLATORS: Practice can only raise this art to the level of its active basic skill.
		_heads.push_front(ShownText.of(tr("{head} · 自练最高与{basic}同级（{level} 级）").format({"head": head, "basic": tr(basic.display_name), "level": shown.offer.ceiling})))
	elif shown.paid and not shown.opens and not shown.practised and target > shown.level:
		var title: String = tr("{head} · 眼下最高 {level} 级")
		if target < shown.top:
			# TRANSLATORS: This visit's lessons stop short of the teacher's limit (budget, no rests…).
			title = tr("{head} · 这次能学到 {level} 级")
		elif shown.quote != null and shown.quote.bound == LearnQuote.Bound.EXPERIENCE and shown.quote.ceiling == target:
			# TRANSLATORS: The current combat experience caps lessons at this level.
			title = tr("{head} · 实战经验够学到 {level} 级")
		_heads.push_front(ShownText.of(title.format({"head": head, "level": target})))
	name_text.text = _heads[0]
	_asides.clear()
	_below = ""
	_reason = ""
	_note = ""
	match shown.mark:
		TeachBoard.Mark.RISES, TeachBoard.Mark.SHORT:
			tile_plates.show()
			# Both buttons name the resulting level. Each price is the total from here.
			one_plate.visible = shown.lesson
			var lesson: String = tr("跟师父学到 {level} 级") if shown.opens or shown.offer != null else tr("学到 {level} 级")
			one_plate.word = lesson.format({"level": shown.level + 1})
			one_plate.show_cost(shown.price, false, board.lesson_minutes(shown))
			top_plate.hide()
			if shown.offer != null:
				# A school's art that practice raises: the plate that costs no potential.
				top_plate.show()
				top_plate.show_cost(0, true, shown.minutes if shown.offer.conjuring == null else -1)
				top_plate.word = tr("自练到 {level} 级").format({"level": shown.offer.ceiling}) if shown.offer.conjuring == null else PracticeLines.plate(shown.offer)
				# What stops the practice before its basic skill does, where something does.
				var under: PackedStringArray = [] if shown.bound.is_empty() else [shown.bound]
				if shown.lesson and not shown.paid:
					# The lesson beside it is dark: why, on a line under the two plates, after the
					# dark plate's own word.
					var why: String = shown.lesson_why if not shown.lesson_why.is_empty() else tr("潜能差 {short}").format({"short": shown.short})
					under.append(ShownText.of(one_plate.word + tr(" · ") + why))
				_below = "\n".join(under)
			elif not shown.paid:
				# TRANSLATORS: 请教 page, beside a plate that cannot be pressed: the potential is {short} short of a whole level.
				_asides.append(shown.why if not shown.why.is_empty() else tr("潜能差 {short}").format({"short": shown.short}))
				# Practice raises nothing either: why, under the dark plate.
				if shown.practised:
					_below = shown.no_practice
			elif shown.practised:
				# Practice raises nothing now: why, beside the lesson that does.
				if not shown.no_practice.is_empty():
					_asides.append(shown.no_practice)
			else:
				top_plate.visible = target > shown.level + 1
				if shown.opens:
					# TRANSLATORS: The first level of an art with its own practice must be taught.
					_asides.append(tr("先学到 1 级才能自练，自练不花潜能。"))
				if top_plate.visible:
					top_plate.show_cost(0 if far == null else far.lessons, false, -1 if far == null else far.minutes)
					top_plate.word = tr("学到 {level} 级").format({"level": target})
			# The thing to do first (vermilion, and where A lands): practice where it raises the skill
			# for no potential, else the lesson.
			top_plate.main = shown.offer != null
			one_plate.main = shown.offer == null
			if shown.sit != null:
				# Its practice waits for 内力, which 打坐 beside him brings: that plate beside the lesson's.
				var under: PackedStringArray = [shown.no_practice, shown.sit_note]
				if not shown.paid:
					under.insert(0, one_plate.word + tr(" · ") + _asides[0])
				_asides.clear()
				_show_sit(shown, not shown.paid)
				one_plate.main = shown.paid
				_below = ShownText.of("\n".join(Array(under).filter(func(line: String) -> bool: return not line.is_empty())))
		_ when shown.sit != null:
			# A lock 打坐 (冥思) beside him opens: the plate for it.
			tile_plates.show()
			one_plate.hide()
			_show_sit(shown, true)
			_reason = shown.why
			_note = shown.sit_note
			# TRANSLATORS: 请教 page, the skill pointed at ({head}: its name, with its level once it has one) and what holds it ({why}: 内力上限到 50 再教（现在 10） …).
			_heads.push_front(ShownText.of(tr("{head}：{why}").format({"head": skill if shown.level <= 0 else head, "why": shown.why})))
		_:
			why_text.text = shown.why
			why_text.visible = not shown.why.is_empty()
			way_text.text = board.way(shown)
	_enable_plates()
	for index: int in _asides.size():
		_asides[index] = ShownText.of(_asides[index])
	_fit_prices()
	_say_head()
	_say_aside()


## The plate that sits beside him (打坐到 N) and about how long it takes; `main`: the thing to do
## first.
func _show_sit(shown: TeachBoard.Tile, main: bool) -> void:
	top_plate.show()
	top_plate.main = main
	top_plate.word = CultivationLines.plate(shown.sit_kind, shown.sit.maximum)
	top_plate.show_cost(0, true, shown.sit.minutes)


## The pointed tile's name line: with how high it goes now (or why it is locked, where a plate
## opens it) while that leaves what stands under it (its plates, or why it goes no further) its
## room on the paper; else its name and level alone (a long name in another language takes the
## line for itself).
func _say_head() -> void:
	if _heads.is_empty() or not heading.visible:
		return
	if not _reason.is_empty():
		_below = _note
	var room: float = _zone_room()
	var under: float = 0.0
	if tile_plates.visible:
		under = _under_wanted()
	elif why_text.visible:
		under = _tall(why_text) + zone.get_theme_constant("separation")
	# A standalone, scrolling page has no fixed-height detail slot.
	heading.fit(zone.size.x, room - under if room > 0 else INF, _heads)
	if not _reason.is_empty() and name_text.text == _heads[-1]:
		_below = _reason if _note.is_empty() else _reason + "\n" + _note


## How tall what stands under a pointed tile's name is with all of it said: its plates, what is
## said of them where that goes under them (a line of its own, or the reason's lines where it is
## wider than the paper), and what else is to be said there (`_below`).
func _under_wanted() -> float:
	var gap: float = zone.get_theme_constant("separation")
	var tall: float = _plates_tall() + gap
	var lines: PackedStringArray = []
	if not _below.is_empty():
		lines.append(_below)
	if _aside_wants_line():
		if _aside_wide(_asides[0]) <= zone.size.x:
			tall += _aside_line() + tile_plates.get_theme_constant("v_separation")
		else:
			lines.append(_asides[0])
	if not lines.is_empty():
		tall += _tall(why_text, "\n".join(lines)) + gap
	return tall


## A line of what is said beside the plates.
func _aside_line() -> float:
	return aside_text.get_theme_font("font").get_height(aside_text.get_theme_font_size("font_size"))


## Beside a tile's plates: the longest of what is to be said there that their row has room for.
## While the paper has a line to spare under them, all of it goes there on a line of its own
## (how long a practice takes); a sentence wider than the paper (why practice raises nothing now,
## in a language of long words) is written under the plates in the reason's lines, which wrap and
## are cut to the paper (_clip_why()). Nothing of it ever stands wider than the paper.
func _say_aside() -> void:
	var said: String = _aside_beside()
	var under: PackedStringArray = []
	var unsaid: PackedStringArray = []
	_aside_below = false
	if tile_plates.visible and not _asides.is_empty():
		if said != _asides[0] and _line_under_plates():
			if _aside_wide(_asides[0]) <= zone.size.x:
				# All of it on a line of its own under the plates.
				said = _asides[0]
				_aside_below = true
			elif said.is_empty():
				under.append(_asides[0])
		if said != _asides[0] and under.is_empty():
			# No room for all of it: the tile says it to whoever rests on it (_clip_why()).
			unsaid.append(_asides[0])
	if tile_plates.visible and not _below.is_empty():
		# What else is to be said of the plates comes first under them, while a line stands there.
		if _line_under_plates(1 if _aside_below else 0):
			under.insert(0, _below)
		else:
			unsaid.insert(0, _below)
	_unsaid = "\n".join(unsaid)
	aside_text.text = said
	aside_text.visible = not said.is_empty()
	if tile_plates.visible:
		# (Beside plates the reason's lines hold nothing else: a tile shows its plates or its why.)
		var lines: String = "\n".join(under)
		if why_text.text != lines:
			why_text.text = lines
		why_text.visible = not lines.is_empty()


## How wide `text` is in the letters of what is said beside the plates.
func _aside_wide(text: String) -> float:
	return aside_text.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, aside_text.get_theme_font_size("font_size")).x


## The longest of what is to be said of a tile's plates that has room beside them ("": none has).
func _aside_beside() -> String:
	if not tile_plates.visible or _asides.is_empty():
		return ""
	var gap: float = tile_plates.get_theme_constant("h_separation")
	var plates: float = 0.0
	for plate: TeachPlate in [one_plate, top_plate]:
		if plate.visible:
			plates += plate.wanted().x + gap
	for text: String in _asides:
		if zone.size.x <= 0.0 or _aside_wide(text) <= zone.size.x - plates:
			return text
	return ""


## What is said of a tile's plates has to go under them: not all of it has room beside them, and
## it is a line of the paper's width, or a sentence of which nothing fits beside them.
func _aside_wants_line() -> bool:
	if _asides.is_empty() or zone.size.x <= 0.0:
		return false
	var beside: String = _aside_beside()
	return beside != _asides[0] and (beside.is_empty() or _aside_wide(_asides[0]) <= zone.size.x)


## Leave space for a wrapped explanation or a second reason, e.g. why neither action works.
func _fit_prices() -> void:
	if not tile_plates.visible:
		return
	var wraps: bool = not _asides.is_empty() and _aside_wide(_asides[0]) > zone.size.x
	var pair: bool = one_plate.visible and top_plate.visible
	# Give the two ways to train equal weight when there is room. Leave long
	# translations at their measured widths, and stack only on narrow paper.
	var spread: bool = pair and zone.size.x >= 500.0 and _asides.is_empty() and maxf(one_plate.wanted(TeachPlate.Cost.BELOW).x, top_plate.wanted(TeachPlate.Cost.BELOW).x) <= 208.0
	var spacing: int = 22 if spread else 8
	if tile_plates.get_theme_constant("h_separation") != spacing:
		tile_plates.add_theme_constant_override("h_separation", spacing)
	if zone.size.x <= 0.0 or pair or (not wraps and _below.is_empty()):
		# Give both prices and both times the same rows, even when one translation is long.
		for mode: TeachPlate.Cost in [TeachPlate.Cost.BELOW, TeachPlate.Cost.SMALL_TIME]:
			var gap: float = tile_plates.get_theme_constant("h_separation")
			var width: float = -gap
			for plate: TeachPlate in [one_plate, top_plate]:
				if plate.visible:
					width += plate.wanted(mode).x + gap
			if zone.size.x <= 0.0 or width <= zone.size.x:
				one_plate.layout = mode
				top_plate.layout = mode
				for plate: TeachPlate in [one_plate, top_plate]:
					plate.custom_minimum_size.x = 208.0 if spread else plate.wanted().x
				return
	for plate: TeachPlate in [one_plate, top_plate]:
		if not plate.visible:
			continue
		if plate.wanted(TeachPlate.Cost.INLINE).x <= zone.size.x:
			plate.layout = TeachPlate.Cost.INLINE
		else:
			plate.layout = TeachPlate.Cost.DIAMOND


## How tall a tile's plates stand at the zone's width: side by side, or one over the other where
## they are too wide for that.
func _plates_tall() -> float:
	var gap: float = tile_plates.get_theme_constant("h_separation")
	var wide: float = -gap
	var count: int = 0
	var height: float = 0.0
	for plate: TeachPlate in [one_plate, top_plate]:
		if plate.visible:
			var wanted: Vector2 = plate.wanted()
			wide += wanted.x + gap
			height = maxf(height, wanted.y)
			count += 1
	var rows: int = mini(count, 2 if zone.size.x > 0.0 and wide > zone.size.x else 1)
	return rows * height + maxi(rows - 1, 0) * tile_plates.get_theme_constant("v_separation")


## A line under a tile's plates still stands on the paper, `before` lines standing there already.
func _line_under_plates(before: int = 0) -> bool:
	var room: float = _zone_room()
	if room <= 0.0:
		return true
	var line: float = tile_plates.get_theme_constant("v_separation") + _aside_line()
	return _tall(name_text) + zone.get_theme_constant("separation") + _plates_tall() + line * (before + 1) <= room


## The lines under the tiles keep to the room the paper leaves them: where they do not all fit,
## the least needed stay away (the master's standing word; where to turn, under why; after a run
## his word, or what to do next where his word is the question he asks once). Reckoned from the
## words and the width, so nothing is shown first to be measured. The window by itself scrolls.
func _fit_zone() -> void:
	_size_chart()
	_say_numbers()
	_say_after()
	_fit_prices()
	_say_head()
	_say_aside()
	_clip_why()
	var optional: Array[Label] = _optional_lines()
	var room: float = _zone_room()
	if room <= 0.0 or zone.size.x <= 0.0:
		for label: Label in optional:
			label.visible = true
		return
	var gap: float = zone.get_theme_constant("separation")
	var used: float = 0.0
	for child: Node in zone.get_children():
		var part := child as Control
		if part == null or not part.visible:
			continue
		var words := part as Label
		if words == null:
			used += part.get_combined_minimum_size().y + gap
		elif not optional.has(words):
			used += _tall(words) + gap
	for label: Label in optional:
		var tall: float = _tall(label) + gap
		var fits: bool = used + tall <= room + gap
		if fits:
			used += tall
		if label.visible != fits:
			label.visible = fits


## A reason too long for the paper (a skill's own sentence in another language, on a narrow
## paper) is cut at the last line that stands on it, and its tile says it whole to whoever rests
## on it (the mouse's hover, the pad's FocusTip).
func _clip_why() -> void:
	var lines: int = -1
	var tall: float = 0.0
	var room: float = _zone_room()
	if why_text.visible and room > 0.0 and zone.size.x > 0.0:
		var shape: Vector2 = _shape(why_text)
		var one: float = shape.x / shape.y
		var between: float = why_text.get_theme_constant("line_spacing")
		var over: float = _tall(name_text) + zone.get_theme_constant("separation") if name_text.visible else 0.0
		if tile_plates.visible:
			over += _plates_tall() + zone.get_theme_constant("separation")
			if _aside_below:
				over += tile_plates.get_theme_constant("v_separation") + _aside_line()
		var fit: int = maxi(1, floori((room - over + between) / (one + between)))
		if int(shape.y) > fit:
			lines = fit
			tall = ceilf(fit * one + (fit - 1) * between)
	# (A label that trims asks for one line's height only: it trims while it is cut, and is given
	# the height of the lines it keeps.)
	var trims: TextServer.OverrunBehavior = TextServer.OVERRUN_TRIM_ELLIPSIS if lines > 0 else TextServer.OVERRUN_NO_TRIMMING
	if why_text.text_overrun_behavior != trims:
		why_text.text_overrun_behavior = trims
	if why_text.max_lines_visible != lines:
		why_text.max_lines_visible = lines
	if not is_equal_approx(why_text.custom_minimum_size.y, tall):
		why_text.custom_minimum_size.y = tall
	for skill_id: StringName in grid.tiles:
		var said: String = why_text.text if lines > 0 and skill_id == picked else ""
		if said.is_empty() and skill_id == picked and tile_plates.visible:
			said = _unsaid
		if grid.tiles[skill_id].tooltip_text != said:
			grid.tiles[skill_id].tooltip_text = said


## The lines of what shows under the tiles that may stay away for want of room, the most needed
## first.
func _optional_lines() -> Array[Label]:
	var out: Array[Label] = []
	var running: bool = progress != null and progress.running()
	if running or board == null:
		return out
	if board.tile(picked) != null:
		if not way_text.text.is_empty() and not tile_plates.visible:
			out.append(way_text)
	elif result != null:
		out = _came_lines()
		# The first of them is said whatever the room.
		out.pop_front()
	else:
		# (His standing question is for his students: not asked of one he does not teach. It is
		# the first to go: under a dark plate where to turn next has its room.)
		for label: Label in [bar_text, locks_text, next_text, ask_label]:
			if not label.text.is_empty() and (label != ask_label or not board.refused):
				out.append(label)
	return out


## With no skill pointed at and nothing for 「请师父安排」 to do: where to turn next (the 武学
## page's first step, as after a run that left nothing to arrange) — not for one he does not
## teach, and not where the page says what holds this run back (a timed errand, no water); "".
func _next_plain() -> String:
	if board == null or board.refused or board.plate_acts() or not board.bar_line().is_empty():
		return ""
	return board.next_step()


## The lines of what the last run came to that have something to say, the most needed first: the
## master's question (asked once in a life) goes before the rest, his other words after it.
func _came_lines() -> Array[Label]:
	var out: Array[Label] = []
	if result == null:
		return out
	var order: Array[Label] = [result_text, next_text, said_text]
	if result.asked:
		order = [said_text, result_text, next_text]
	for label: Label in order:
		if not label.text.is_empty():
			out.append(label)
	return out


## How tall `label` stands at the zone's width (saying `words` where they are given).
func _tall(label: Label, words: String = "") -> float:
	if label == name_text:
		return heading.custom_minimum_size.y
	var shape: Vector2 = _shape(label, words)
	return shape.x + maxf(0.0, shape.y - 1.0) * label.get_theme_constant("line_spacing")


## `label`'s words (or `words` in its letters) at the zone's width: the height of their lines
## without what stands between them (x), and how many lines they are (y).
func _shape(label: Label, words: String = "") -> Vector2:
	var font: Font = label.get_theme_font("font")
	var px: int = label.get_theme_font_size("font_size")
	var lines: float = font.get_multiline_string_size(label.text if words.is_empty() else words, HORIZONTAL_ALIGNMENT_LEFT, zone.size.x, px, -1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE).y
	return Vector2(lines, maxf(1.0, roundf(lines / font.get_height(px))))


## The whole quote stays below the scroller. Changing the selected skill never
## moves the rows under the pointer, even when the previous skill had no buttons.
func _size_chart() -> void:
	var height: float = 270.0
	if panel.on_paper:
		var area: Control = _contact.map.session.shared_ui().interaction_panel.page_area()
		if area != null:
			var gaps: float = 2 * _rows.get_theme_constant("separation")
			height = maxf(48.0, floorf(area.size.y - numbers.get_combined_minimum_size().y - gaps - DETAIL_HEIGHT))
	if chart_scroll.custom_minimum_size.y != height:
		chart_scroll.custom_minimum_size.y = height


## A change of column count moves the focused row without a focus_entered signal.
func _reveal_chart_focus() -> void:
	if not chart_scroll.is_visible_in_tree():
		return
	var focused: Control = chart_scroll.get_viewport().gui_get_focus_owner()
	if focused != null and grid.is_ancestor_of(focused):
		chart_scroll.ensure_control_visible(focused)


func _zone_room() -> float:
	return DETAIL_HEIGHT if panel.on_paper and zone.is_visible_in_tree() else 0.0


## The arrows round the plates: ↑ from a tile's plates is the tile, ↓ the big plate; a tile's
## plates are entered with A (TeachTile.chosen).
func _wire_plates() -> void:
	var view: TeachTile = grid.tiles.get(picked)
	for plate: TeachPlate in [one_plate, top_plate]:
		if not plate.is_inside_tree():
			continue
		plate.focus_neighbor_top = plate.get_path_to(view) if view != null else NodePath()
		plate.focus_neighbor_bottom = plate.get_path_to(big_plate)
	one_plate.focus_neighbor_left = one_plate.get_path_to(one_plate)
	one_plate.focus_neighbor_right = one_plate.get_path_to(top_plate if top_plate.visible else one_plate)
	top_plate.focus_neighbor_left = top_plate.get_path_to(one_plate if one_plate.visible else top_plate)
	var link: TeachPlate = heading.link
	if heading.visible and link.visible and view != null:
		var last: TeachPlate = top_plate if top_plate.visible else one_plate
		last.focus_neighbor_right = last.get_path_to(link)
		link.focus_neighbor_top = link.get_path_to(view)
		link.focus_neighbor_bottom = link.get_path_to(big_plate)
		link.focus_neighbor_left = link.get_path_to(last if tile_plates.visible else view)
		link.focus_neighbor_right = link.get_path_to(link)
	else:
		top_plate.focus_neighbor_right = top_plate.get_path_to(top_plate)
	if not panel.on_paper and big_plate.is_inside_tree():
		# On the paper ↑ from its foot is the popup's own (back to what was last focused on the page).
		var back: TeachTile = grid.tiles.get(_last_tile, grid.first_tile())
		big_plate.focus_neighbor_top = big_plate.get_path_to(back) if back != null else NodePath()


# --- pointing --------------------------------------------------------------------------------------

func _tile_pointed(skill_id: StringName) -> void:
	if _quiet_focus:
		_quiet_focus = false
		return
	_point(skill_id)


## A related slip is a navigation target only. Re-read the target after a
## request is settled, as a newly learned skill can change which one it points at.
func _view_related() -> void:
	if not _may_start() or not heading.visible:
		return
	var target: TeachTile = grid.tiles.get(heading.target)
	if target == null or not target.is_visible_in_tree():
		return
	var back: StringName = picked
	var from_lock: bool = board.requires_other(board.tile(back))
	_point(target.tile.skill_id)
	# A second use (e.g. parry) must not displace the actual practice skill or a lock.
	if (from_lock or not target.tile.art) and not board.requires_other(target.tile) and board.related(target.tile) != back:
		_return_to = back
		_show_zone()
	target.grab_focus()
	chart_scroll.ensure_control_visible(target)


## A (or a click) on a tile: into its plates, the thing to do first before the other.
func _tile_chosen(skill_id: StringName) -> void:
	_point(skill_id)
	var order: Array[TeachPlate] = [one_plate, top_plate]
	if top_plate.main:
		order.reverse()
	for plate: TeachPlate in order:
		if plate.is_visible_in_tree() and not plate.disabled:
			plate.grab_focus()
			return
	if heading.visible and heading.link.visible:
		heading.link.grab_focus()


## `own_move`: the player's own pointing (a step of the pad, a click, the pointer brought there):
## what the last run came to gives way to it for good.
func _point(skill_id: StringName, own_move: bool = true) -> void:
	if progress != null and progress.running():
		return
	if not skill_id.is_empty():
		_last_tile = skill_id
		if own_move:
			result = null
	if picked == skill_id:
		return
	_return_to = &""
	picked = skill_id
	grid.pick(skill_id)
	grid.preview(skill_id.is_empty() and (big_plate.has_focus() or big_plate.is_hovered()))
	_show_zone()


## The pointer or the focus on 「请师父安排」: no tile is pointed at, the tiles show where it takes them.
func _plate_pointed() -> void:
	_point(&"")
	grid.preview(not big_plate.disabled)


## The focus walked onto 「请师父安排」: what the last run came to gives way to what the plate does
## now (not when the focus was put there after a run); ↑ from it is the tile last pointed at.
func _plate_focused() -> void:
	if _quiet_focus:
		_quiet_focus = false
	else:
		_put_result_away()
	_remember_tile()
	_plate_pointed()


## The pointer came onto 「请师父安排」 (brought there: not the window coming back under it).
func _plate_hovered() -> void:
	if _pointer_moved:
		_put_result_away()
	_plate_pointed()


## What the last run came to leaves the lines under the tiles: the page says how things stand now.
func _put_result_away() -> void:
	if result == null:
		return
	result = null
	_show_zone()


## On the paper ↑ from its foot goes back to what was last focused on the page: the tile last
## pointed at, not one of its plates (gone once nothing is pointed at).
func _remember_tile() -> void:
	var view: TeachTile = grid.tiles.get(_last_tile)
	if view == null:
		# None pointed at yet: the first tile (not the numbers over them, which come first).
		view = grid.first_tile()
	if view == null or not view.is_inside_tree():
		return
	var holder: Control = FocusZone.container_of(view)
	if holder != null:
		FocusZone.of(holder).remember(view)


## The pad on one of the two numbers: no tile is pointed at (its sentence is the FocusTip's).
func _figure_pointed() -> void:
	_point(&"")


func _plate_left() -> void:
	grid.preview(not big_plate.disabled and (big_plate.has_focus() or big_plate.is_hovered()))


# --- the runs --------------------------------------------------------------------------------------

func _may_start() -> bool:
	return panel.visible and not progress.running() and not is_confirming()


## 「请师父安排」: every skill he teaches as far as it goes now, in one run (PlayerPlanRun).
func _arrange() -> void:
	if not _may_start():
		return
	_read()
	if not board.plate_acts():
		return
	var run := PlayerPlanRun.new(_contact.map.session, _contact, board.plan)
	# TRANSLATORS: a run a master arranged under way (the band over the world while it is shown): %s the master.
	_begin(run, tr("照%s的安排练功") % tr(_contact.display_name()), &"")


## Lessons in the skill pointed at for one whole level.
func _learn_level() -> void:
	if not _may_start():
		return
	_read()
	var shown: TeachBoard.Tile = board.tile(picked)
	if shown == null or not shown.lesson or not shown.paid:
		return
	_learn(shown, shown.level + 1, shown.price if shown.price > 0 else -1)


## 「学到 N 级」/「练到 N 级」: the skill pointed at as far as it goes now.
func _to_top() -> void:
	if not _may_start():
		return
	_read()
	var shown: TeachBoard.Tile = board.tile(picked)
	if shown != null and shown.sit != null:
		_sit(shown)
		return
	if shown == null or shown.mark != TeachBoard.Mark.RISES:
		return
	if shown.practised and shown.offer == null:
		return
	if shown.offer != null:
		var run: PlayerTrainingRun = PlayerTrainingRun.practice(_contact.map.session, shown.offer.use_id)
		# The teacher stays where they stand while the rests on the way are settled, as in a lesson.
		run.beside_id = _contact.npc.character_id
		run.training.target_level = shown.offer.ceiling
		# The plate names its level: the run goes there over the levels between, watched or settled.
		run.training.through = true
		run.watcher = _contact
		# TRANSLATORS: 请教 page, the band over the world while a practice asked with the plate 「练到 N 级」 is under way: %s the skill practised.
		_begin(run, tr("练「%s」") % tr(shown.skill.display_name), shown.skill_id)
		return
	var far: LearnEstimate = board.to_top(shown)
	_learn(shown, shown.top if far == null else far.level, -1 if far == null else far.lessons)


## 「打坐到 N」 (「冥思到 N」): sitting beside him as far as what holds the skill pointed at asks.
func _sit(shown: TeachBoard.Tile) -> void:
	var run: PlayerTrainingRun = PlayerTrainingRun.cultivate(_contact.map.session, shown.sit_kind, shown.sit.maximum)
	# The teacher stays where they stand while the rests are settled, and it ends rested, as a lesson.
	run.beside_id = _contact.npc.character_id
	_begin(run, CultivationLines.plate(shown.sit_kind, shown.sit.maximum), shown.skill_id)


func _learn(shown: TeachBoard.Tile, target: int, budget: int) -> void:
	var run: PlayerTrainingRun = PlayerTrainingRun.learn(_contact.map.session, _contact, shown.skill_id)
	run.training.target_level = target
	run.training.budget = budget
	# The plate names its level and its price: the run goes there over the levels between.
	run.training.through = true
	run.watcher = _contact
	# TRANSLATORS: 请教 page, the band over the world while lessons are under way: %s the skill learned.
	_begin(run, tr("学「%s」") % tr(shown.skill.display_name), shown.skill_id)


func _begin(run: PlayerTrainingRun, what: String, skill_id: StringName) -> void:
	result = null
	_rises.clear()
	_before.clear()
	for shown: TeachBoard.Tile in board.tiles:
		_before[shown.skill_id] = shown.level
	_locked = board.locked()
	# 自动歇: the popup this page is in holds world time; a rest of the run's own lifts that hold.
	run.window_holds.assign([SharedGameplayUI.INTERACTION_TIME_HOLD])
	_run = run
	_last_tile = skill_id
	grid.show_rises({} as Dictionary[StringName, int])
	grid.preview(false)
	progress.start(run, what)
	_show_zone()
	refresh()


func _run_finished(lines: Array[ColoredLine]) -> void:
	var run: PlayerTrainingRun = _run
	_run = null
	progress.hide()
	var came := Outcome.new()
	if run != null:
		_tell(came, run, lines)
	result = came
	_rises = came.rises
	_pointer_moved = false
	picked = &""
	_return_to = &""
	# The page after the run: the tags on what rose, and what to do next from where things stand now.
	_dirty = true
	_read()
	# Only here, once the stage has given the page back. Rereading the board keeps the tags still.
	for skill_id: StringName in came.rises:
		if grid.tiles.has(skill_id):
			grid.tiles[skill_id].light_gain()
	if came.spent > 0:
		ActionFeedback.within(potential_text, -came.spent, _potential_slot)
	else:
		ActionFeedback.clear_for(potential_text)
	# What the run opened, after what it came to.
	var opened: String = board.opened_line(_locked) if run != null else ""
	if not opened.is_empty():
		came.line = opened if came.line.is_empty() else came.line + ShownText.of(tr(" · ")) + opened
	# What can be pressed now, before the focus is given back: a plate with nothing left to do is
	# dark, and the focus is not put on it (the pad still walks onto it, to read why it is dark).
	_enable_plates()
	# What to do next (the 武学 page's first step), unless the master asked something, or there is
	# more to arrange here and now: the plate at the foot, lit with its price, is the next step.
	if run != null and not came.asked and not board.plate_acts():
		came.next = board.next_step()
	var told: PackedStringArray = []
	for line: String in [came.line, came.stopped]:
		if not line.is_empty():
			told.append(line)
	result_text.text = "\n".join(told)
	next_text.text = came.next
	said_text.text = came.said
	grid.pick(&"")
	# The focus back where the run was asked for; a tile takes it without hiding the run's lines.
	var view: TeachTile = grid.tiles.get(_last_tile)
	if _last_tile.is_empty() or view == null or not view.is_visible_in_tree():
		_last_tile = &""
		_focus_due = true
		focus_default()
	else:
		_quiet_focus = not view.has_focus()
		view.grab_focus()
		_quiet_focus = false
	_show_zone()


## What `run` came to, for the lines under the tiles.
func _tell(came: Outcome, run: PlayerTrainingRun, lines: Array[ColoredLine]) -> void:
	var state: CharacterState = _contact.map.session.player_runtime().state
	var catalog: ContentCatalog = GameContent.catalog()
	var highest: int = 0
	var same: bool = true
	for skill_id: StringName in _before:
		var level: int = state.skills.raw_level(skill_id)
		if level > _before[skill_id]:
			came.rises[skill_id] = level - _before[skill_id]
			same = same and (highest == 0 or level == highest)
			highest = maxi(highest, level)
	var plan_run := run as PlayerPlanRun
	came.spent = plan_run.spent() if plan_run != null else (run.training.spent() if run.training.kind == TrainingRun.Kind.LEARN else 0)
	var minutes: int = run.training.rest_minutes
	if plan_run != null and plan_run.result != null:
		minutes = plan_run.result.rest_minutes
	var parts: PackedStringArray = []
	if came.rises.size() == 1:
		# TRANSLATORS: 请教 page after a run: the one skill that rose and its level now.
		parts.append(tr("{skill}到了 {level} 级").format({"skill": tr(catalog.skill(came.rises.keys()[0]).display_name), "level": highest}))
	elif came.rises.size() > 1 and same:
		# TRANSLATORS: 请教 page after a run: {count} skills (a number) are at level {level} now.
		parts.append(tr("{count}门到了 {level} 级").format({"count": TeachBoard.count_of(came.rises.size()), "level": highest}))
	elif came.rises.size() > 1:
		# TRANSLATORS: 请教 page after a run: {count} skills (a number) rose, to different levels.
		parts.append(tr("{count}门涨了级").format({"count": TeachBoard.count_of(came.rises.size())}))
	if run.training.cultivates() and run.gained():
		# TRANSLATORS: 请教 page after 打坐 (冥思) beside the master: the maximum of {resource} (内力, 法力) now.
		parts.append(tr("{resource}上限到了 {maximum}").format({"resource": tr(TrainingLines.RUN_RESOURCES[run.training.kind]), "maximum": run.training.store_in(run.training.after).y}))
	if came.spent > 0:
		# TRANSLATORS: 请教 page after a run: the potential it spent.
		parts.append(tr("花 {spent} 潜能").format({"spent": came.spent}))
	if minutes > 0:
		# TRANSLATORS: 请教 page after a run: the game time that passed ({time}: 三个半时辰 …).
		parts.append(tr("过了{time}").format({"time": RestLines.duration(minutes)}))
	# TRANSLATORS: joins the parts of the line that says what a run came to (七门到了 3 级 · 花 19 潜能 · 过了三个半时辰).
	came.line = ShownText.of(tr(" · ").join(parts))
	came.stopped = _why_stopped(run, lines)
	came.asked = run.said_question
	# TRANSLATORS: 请教 page after a run: what the master said, in the language's own quotation marks ({line}: his words).
	came.said = "" if run.said.is_empty() else ShownText.of(tr("「{line}」").format({"line": tr(run.said)}))


## Why `run` broke off before its end, or the rest it ends with did, in its own lines ("" where it
## went its whole way).
func _why_stopped(run: PlayerTrainingRun, lines: Array[ColoredLine]) -> String:
	var catalog: ContentCatalog = GameContent.catalog()
	var told: Array[ColoredLine] = []
	var plan_run := run as PlayerPlanRun
	if plan_run != null:
		var came: TrainingPlan.Result = plan_run.result
		if came != null and came.ended_by != null:
			told = TrainingLines.stop_lines(came.ended_by, came.ended_skill, came.ended_basic)
		elif came != null and not came.bar.is_empty():
			# It went as far as was arranged with no rest to take: why it took none.
			told.append(ColoredLine.new(tr(came.bar)))
		elif came == null:
			told = lines
	elif not run.training.stop in WHOLE_WAY:
		told = TrainingLines.stop_lines(run.training, run.skill(), catalog.skill(run.use_id()))
	if told.is_empty() and run.training.rest_cut:
		# It went its whole way, and the rest it ends with was cut short: why one is not whole.
		told.append(ColoredLine.new(run.training.rest_line))
	# (The run's own lines, as authored: the shown language's particles and articles are set here.)
	return ShownText.of("\n".join(ColoredLine.texts(told)))


# --- on the paper and off it ------------------------------------------------------------------------

## The page goes onto the popup's paper, or comes back from it (TeacherPage.hosted_in_popup()).
func _seat(hosted: bool) -> void:
	for plate: TeachPlate in [big_plate, one_plate, top_plate, heading.link]:
		plate.paper = hosted
	for figure: Figure in [potential_text, experience_text]:
		figure.paper = hosted
	if not hosted and _foot.get_parent() != _rows:
		_foot.reparent(_rows, false)
		_rows.move_child(_foot, _close.get_index())


## 拜师 took the player in (TeacherService): once its card is read the 请教 page opens by itself,
## on the popup as the player would open it.
func open_after_card() -> void:
	_opens_after_card = not _contact.teachable_skills().is_empty()


func _open_after_card(hud: SharedGameplayUI) -> void:
	if not _contact.can_teach():
		_opens_after_card = false
		return
	var card_up: bool = is_instance_valid(hud.life_overlay) and (hud.life_overlay.card_shown() or hud.life_overlay.cards_waiting())
	if card_up:
		return
	if hud.card_over() or hud.dialogue_box.is_open():
		return
	_opens_after_card = false
	if panel.visible:
		return
	# What is in reach is read every tenth of a second (the status card), and not while a card
	# is up: read now, so the master the player stands before is in it the moment the card goes.
	hud.nearby.refresh()
	if hud.interact_with(_contact.npc.character_id) and hud.interaction_open():
		hud.interaction_panel.press(_contact.verb())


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
	return confirm_box != null and confirm_box.is_asking() and confirm_box.visible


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


## While asking, only the title and the question show (refresh() puts the page aside).
func _set_confirming(on: bool) -> void:
	if confirm_box != null and not on:
		confirm_box.hide()
	if is_instance_valid(panel) and panel.visible:
		refresh()


func cancel_apprentice() -> void:
	if panel.visible and not _hosted():
		_contact.cancel_apprentice()
		_show_apprentice_last()


func _show_apprentice_last() -> void:
	apprentice_feedback.text = ShownText.of("\n".join(_contact.last_lines))
	_dirty = true
	refresh()


## The master's later answer to 拜师 (taolord.c), shown where 拜师's lines are if the panel is open.
func show_answer() -> void:
	if is_instance_valid(panel) and panel.visible and apprentice_feedback != null:
		_show_apprentice_last()


func close_panel() -> void:
	if not is_instance_valid(panel):
		return
	var was_open: bool = panel.visible
	panel.hide()
	_contact.map.session.shared_ui().close_business(panel)
	if was_open and is_instance_valid(_contact.map.player_body):
		_contact.map.player_body.quarantine_current_movement_input()
