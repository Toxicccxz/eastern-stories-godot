class_name SettingsBook
extends ColorRect

## 设置. The book changes which controls are visible. The shell owns the single draft,
## previews, persistence and the decision to return to the title or to the pause menu.
const Art := preload("res://ui/common/settings_book_art.gd")
const Widgets := preload("res://ui/common/settings_book_controls.gd")
const Ink := Art.Ink
const RIGHT := Vector2(527, 76)
const STATUS := Rect2(528, 532, 640, 46)
const ROMAN: Array[String] = ["I", "II", "III", "IV", "V"]

@onready var _stage: Control = $Stage
@onready var _pages: Array[Control] = [$Stage/Display, $Stage/Sound, $Stage/Battle, $Stage/Interface]
@onready var _status: Label = %SettingsStatusLabel
@onready var _keys: Button = %KeysButton
@onready var _rows: Array[Array] = [
	[%WindowModeOption, %ResolutionOption, %UiScaleOption, %GraphicsQualityOption, %DayNightOption],
	[%MasterVolumeSlider, %MusicVolumeSlider, %AmbienceVolumeSlider, %EffectsVolumeSlider],
	[%BattleSpeedOption, %BattleOpeningOption, %KnockoutOption, %HitFlashCheck],
	[%LanguageOption, %FocusPauseCheck, %DialogueAutoCheck, %ObjectiveHintsCheck, %AutosaveNoticeCheck, %NewcomerTipsCheck],
]

var key_page: KeyBindingsPage
var chapters: Array[Button] = []
var chapter: int = 0
var _headings: Array[Label] = []
var _tabs: Array[Control] = []
var _leaf: Control
var _seal: Control
var _hint: Label
var _platform: Label
var _hover: Control
var _turn: Tween
var _arrival: Tween


func _ready() -> void:
	draw.connect(Art.backdrop.bind(self))
	resized.connect(queue_redraw)
	_stage.draw.connect(_paper)
	_seal = Art.layer(_stage, Rect2(342, 106, 40, 40), Ink.chop)
	_seal.rotation = -0.07
	for i: int in _pages.size():
		_make_chapter(i)
	_add_tab(_keys)
	_leaf = Art.layer(_stage, Rect2(490, 51, 722, 611), Art.turn)
	_leaf.hide()
	Art.lettering(%UiScaleNote, Rect2(0, 411, 636, 28), 18, Art.DIM)
	_platform = Art.label(_pages[0], "窗口模式由这个平台管理。", Rect2(0, 96, 636, 84), 20, Art.DIM)
	_platform.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%WindowModeRow.visibility_changed.connect(_platform_hint)
	_platform_hint()
	Art.button(%TipsResetButton, Rect2(436, 416, 198, 40))
	Art.button(%SettingsCancelButton, Rect2(738, 584, 190, 50), BrushLook.Role.QUIET)
	Art.button(%SettingsApplyButton, Rect2(944, 584, 222, 50), BrushLook.Role.MAIN)
	for action: Button in [%SettingsCancelButton, %SettingsApplyButton]:
		action.set_meta(Art.ASKED, 24)
	%SettingsCancelButton.set_meta(Art.TAKEN, 64)
	Art.lettering(_status, STATUS, 18, Art.RED)
	_hint = Art.label(_stage, "", STATUS, 18, Art.DIM)
	for line: Label in [_status, _hint]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.max_lines_visible = 2
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	key_page = KeyBindingsPage.new()
	add_child(key_page)
	var presenter := SafeAreaPresenter.find_or_create(self)
	presenter.metrics_changed.connect(_reflow)
	_reflow(presenter.current_metrics())
	get_viewport().size_changed.connect(_resize, CONNECT_DEFERRED)
	key_page.visibility_changed.connect(_bindings)
	_keys.pressed.connect(func() -> void: key_page.open(_keys))
	visibility_changed.connect(_visibility)
	set_process(false)


func _reflow(metrics: SafeAreaMetrics) -> void:
	if metrics == null:
		return
	var safe := metrics.safe_rect()
	Art.fit(_stage, safe)
	key_page.fit(safe)
	_resize()


## Another 分辨率 can leave the interface's own size as it was (界面缩放 大: 960×540 on every
## 16:9 screen), so the window says it, not the metrics.
func _resize() -> void:
	if not is_visible_in_tree():
		return
	Art.sharpen(_stage)
	_language()
	key_page.resize()


func _make_chapter(index: int) -> void:
	var tab := Button.new()
	_stage.add_child(tab)
	tab.pressed.connect(select_chapter.bind(index))
	_add_tab(tab)
	var page: Control = _pages[index]
	Art.place(page, Rect2(RIGHT, Vector2(642, 467)))
	page.visible = index == 0
	_headings.append(Art.label(page, "", Rect2(4, 0, 490, 66), GameTheme.PIXEL_SIZE, UiPalette.INK))
	var number: Label = Art.label(page, "0%d   /   04" % (index + 1), Rect2(496, 9, 140, 45), 18, Art.DIM)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var height: int = [64, 78, 78, 54][index]
	for j: int in _rows[index].size():
		var item: Control = _rows[index][j]
		var row: Control = item if item is CheckButton else item.get_parent() as Control
		row.position = Vector2(2, 82 + j * height)
		Widgets.style(item, height)
		item.mouse_entered.connect(_point.bind(item))
		item.mouse_exited.connect(_leave.bind(item))
		item.focus_entered.connect(_point.bind(null))


func _add_tab(b: Button) -> void:
	var i: int = _tabs.size()
	if b != _keys:
		chapters.append(b)
	b.set_meta(TitleMenuFx.NO_ARROW, true)
	b.clip_text = true
	b.self_modulate.a = 0
	Art.place(b, Rect2(107, 180 + i * 60, 318, 50))
	var face: Control = Art.layer(b, Rect2(Vector2.ZERO, b.size), _tab.bind(i, b))
	_tabs.append(face)
	b.focus_entered.connect(face.queue_redraw)
	b.focus_exited.connect(face.queue_redraw)
	b.mouse_entered.connect(face.queue_redraw)
	b.mouse_exited.connect(face.queue_redraw)


func _language() -> void:
	var captions: Array[String] = [tr("画面"), tr("声音", "设置页"), tr("战斗"), tr("界面与提示")]
	for i: int in chapters.size():
		chapters[i].text = captions[i]
		_headings[i].text = captions[i]
	var title: Label = $Stage/Title
	var chinese: bool = TranslationServer.get_locale().begins_with("zh")
	Art.lettering(title, Rect2(112, 73, 272, 92), 76 if chinese else 36, UiPalette.INK, true)
	title.set_meta(Art.TAKEN, 9)
	Art.set_text(_stage)
	var width: float = title.get_theme_font("font").get_string_size(tr(title.text), HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
	_seal.position.x = title.position.x + (title.size.x + width) * 0.5 + 10
	for tab: Control in _tabs:
		tab.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_language.call_deferred()


func _platform_hint() -> void:
	_platform.visible = not %WindowModeRow.visible


func _visibility() -> void:
	set_process(is_visible_in_tree())
	if not is_visible_in_tree():
		_hover = null
		_finish_turn()
		return
	_language()
	_platform_hint()
	_show(0, false)
	# The parts under this one are not showing yet while it says so.
	_sharpen.call_deferred()
	_enter()


## Its own method, not Art's called later: a page freed the same frame takes the call with it.
func _sharpen() -> void:
	Art.sharpen(_stage)


func _bindings() -> void:
	_finish_turn()
	_stage.visible = not key_page.visible
	_hover = null
	if _stage.is_visible_in_tree():
		_wire()
		_enter(true)


func _enter(returning: bool = false) -> void:
	if _arrival:
		_arrival.kill()
	_arrival = create_tween()
	_arrival.tween_property(_stage, "modulate:a", 1.0, MenuMotion.BACK_SECONDS if returning else 0.28).from(0.82 if returning else 0.0)


func select_chapter(index: int) -> void:
	if index != chapter:
		_show(index, true)
		_wire()
	chapters[index].grab_focus()


func _finish_turn() -> void:
	if _turn != null and _turn.is_valid():
		_turn.kill()
	_leaf.hide()
	if _arrival != null and _arrival.is_valid():
		_arrival.kill()
	_stage.modulate.a = 1.0


func _show(index: int, animate: bool) -> void:
	var rapid: bool = _turn != null and _turn.is_valid()
	_finish_turn()
	chapter = index
	_hover = null
	for i: int in _pages.size():
		_pages[i].visible = i == index
		_tabs[i].queue_redraw()
	Art.sharpen(_stage)
	var page: Control = _pages[index]
	page.position = RIGHT
	page.modulate.a = 1.0
	if animate and GameContent.catalog().pacing().feel.menu_fade_seconds > 0.0:
		# Turn only a sliver along the binding. Options stay under the pointer.
		_turn = create_tween()
		if rapid:
			_turn.tween_interval(MenuMotion.SETTLE_SECONDS)
		_leaf.scale.x = 0.32
		_turn.tween_callback(_leaf.show)
		_turn.tween_property(_leaf, "scale:x", 0.001, MenuMotion.TURN_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_turn.tween_callback(_leaf.hide)


func _point(item: Control) -> void:
	_hover = item


func _leave(item: Control) -> void:
	if item == _hover:
		_hover = null


func _process(_delta: float) -> void:
	if not _stage.visible:
		return
	var item: Control = _hover if _hover != null else get_viewport().gui_get_focus_owner()
	var hint: String = item.tooltip_text if item and item.is_visible_in_tree() and _stage.is_ancestor_of(item) else ""
	if _hint.text != hint:
		_hint.text = hint
		Art.size_text(_hint)
	_hint.visible = _status.text.is_empty()


func _controls() -> Array[Control]:
	var items: Array[Control] = []
	for item: Control in _rows[chapter]:
		if item.is_visible_in_tree() and not (item is BaseButton and (item as BaseButton).disabled):
			items.append(item)
	if chapter == 3 and not %TipsResetButton.disabled:
		items.append(%TipsResetButton)
	return items


func first_control() -> Control:
	var items: Array[Control] = _controls()
	return items[0] if not items.is_empty() else %SettingsCancelButton


func wire_focus() -> void:
	for tab: Button in chapters:
		tab.disabled = false
	_wire()


## Tab traverses this chapter and its actions, then the contents. Left returns
## to the current chapter, except on sliders where it changes the value.
func _wire() -> void:
	var items: Array[Control] = _controls()
	if %SettingsApplyButton.visible:
		items.append(%SettingsApplyButton)
	items.append(%SettingsCancelButton)
	var tabs: Array[Control] = []
	tabs.append_array(chapters)
	tabs.append(_keys)
	var all: Array[Control] = items + tabs
	for i: int in all.size():
		var current: Control = all[i]
		var prev: Control = all[posmod(i - 1, all.size())]
		var next: Control = all[(i + 1) % all.size()]
		current.focus_mode = Control.FOCUS_ALL
		current.focus_previous = current.get_path_to(prev)
		current.focus_next = current.get_path_to(next)
		current.focus_neighbor_top = current.focus_previous
		current.focus_neighbor_bottom = current.focus_next
		current.focus_neighbor_left = current.get_path_to(chapters[chapter]) if not current is HSlider else NodePath(".")
		current.focus_neighbor_right = current.focus_next if not current is HSlider else NodePath(".")
	for i: int in tabs.size():
		var tab: Control = tabs[i]
		tab.focus_neighbor_top = tab.get_path_to(tabs[posmod(i - 1, tabs.size())])
		tab.focus_neighbor_bottom = tab.get_path_to(tabs[(i + 1) % tabs.size()])
		tab.focus_neighbor_left = NodePath(".")
		tab.focus_neighbor_right = tab.get_path_to(items[0])


func _paper() -> void:
	Art.paper(_stage, 477)
	Art.line(_stage, 122, 167, 290, Color("98683c"))
	# A quiet colophon below the index, with room for translated tabs above.
	for side: int in [-1, 1]:
		_stage.draw_line(Vector2(267 + side * 15, 588), Vector2(267 + side * 100, 588), Color("98683c80"))
		Ink.diamond(_stage, Vector2(267 + side * 13, 588), 3, Art.DIM)
	Ink.diamond(_stage, Vector2(267, 588), 7, Art.RED)
	Ink.diamond(_stage, Vector2(267, 588), 3, UiPalette.PAPER)
	Art.line(_stage, 529, 146, 636, Color("a17540"))
	_stage.draw_rect(Rect2(527, 144, 79, 4), Art.RED)


func _tab(c: Control, i: int, b: Button) -> void:
	var active: bool = i == chapter
	var col := UiPalette.LIGHT_TEXT if active else UiPalette.INK
	if not active:
		c.draw_line(Vector2(12, 50), Vector2(302, 50), Color("9d774f65"))
	BrushLook.worn(BrushLook.Role.ROW, true, active).paint(c.get_canvas_item(), Rect2(6, 3, 296, 45), b, c, Vector2(14, 284))
	var value: String = tr(b.text) if b == _keys else b.text
	var per_unit: float = Art.grain(c)
	c.draw_string(GameTheme.text_font(), Vector2(25, 32), ROMAN[i], HORIZONTAL_ALIGNMENT_CENTER, 41, Art.whole(18, per_unit), UiPalette.LIGHT_TEXT if active else Art.RED)
	c.draw_string(GameTheme.text_font(), Vector2(87, 34), value, HORIZONTAL_ALIGNMENT_LEFT, 185, Art.crisp(value, 185, 24, per_unit), col)
	if b.has_focus() or active or b.is_hovered():
		Ink.diamond(c, Vector2(276, 25), 7, UiPalette.LANTERN if active else Art.RED)
