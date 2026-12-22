class_name ApplicationShellLayout
extends Node

var _presenter: SafeAreaPresenter
var _dialogs: Array[ResponsivePanelLayout] = []
var _widths: Array[float] = [330.0, 460.0, 580.0, 560.0]
var _status: Label
var _setup: NewGameSetup
var _busy: Label
## The shell's question or notice, on the paper slip the world's questions are asked on.
var _slip: QuestionSlip
var _result: Control
## What the slip was opened with: another result in its place opens it anew.
var _told: PackedStringArray = []
## The voxel animation over the busy note (owner, 2026-11-07: a wait shows it is working).
var _busy_loader: VoxelLoader
## Below this content height (the 界面缩放 at 150%: 480) the dialogs close up their margins
## and rows so their titles stay in view.
const SHORT_HEIGHT: float = 600.0
const SHORT_MARGIN: int = 14
const SHORT_SEPARATION: int = 8
## Each dialog's authored spacing: [margin left, top, right, bottom, row separation].
var _spacing: Array[PackedInt32Array] = []


func _ready() -> void:
	var shell: Node = get_parent()
	_status = shell.get_node("%StatusLabel") as Label
	_setup = shell.get_node("%NewGameSetupPanel") as NewGameSetup
	# 界面重做: the shell's surfaces wear GameTheme (also those added later, the slot list),
	# and the focus arrow sits on top of them.
	var canvas: CanvasLayer = shell.get_node("%ShellCanvas") as CanvasLayer
	for child: Node in canvas.get_children():
		_dress(child)
	canvas.child_entered_tree.connect(_dress)
	canvas.add_child(FocusCursor.new(canvas))
	for path: String in [
		"ShellCanvas/MainMenuPanel/Center/Panel", "ShellCanvas/PausePanel/Center/Panel",
		"ShellCanvas/RecoveryPanel/Center/Panel",
		"ShellCanvas/ResultOverlay/ResultCenter/Panel",
	]:
		var layout: ResponsivePanelLayout = ResponsivePanelLayout.new()
		add_child(layout)
		layout.initialize(shell.get_node(path) as PanelContainer)
		_dialogs.append(layout)
		_spacing.append(_authored_spacing(layout.content))
	# The six rows divide the height between the lettering and the save note.
	_dialogs[0].content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogs[0].touch_sized = false
	_dialogs[0].content.minimum_size_changed.connect(_queue_reflow)
	_status.minimum_size_changed.connect(_queue_reflow)
	_slip = shell.get_node("%ResultPrompt") as QuestionSlip
	_result = shell.get_node("%ResultOverlay") as Control
	_result.visibility_changed.connect(_turn_result)
	_slip.worded.connect(_turn_result)
	_busy = shell.get_node("ShellCanvas/BusyOverlay/BusyCenter/BusyLabel") as Label
	_busy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_busy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_busy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var busy_overlay: Control = _busy.get_parent().get_parent() as Control
	_busy_loader = VoxelLoader.new()
	_busy_loader.size = _busy_loader.custom_minimum_size
	_busy.get_parent().add_child(_busy_loader)
	busy_overlay.visibility_changed.connect(func() -> void:
		if busy_overlay.visible:
			_busy_loader.restart())
	_presenter = SafeAreaPresenter.find_or_create(self)
	_presenter.metrics_changed.connect(_reflow)
	_reflow(_presenter.current_metrics())


static func _dress(node: Node) -> void:
	if node is Control and (node as Control).theme == null:
		(node as Control).theme = GameTheme.shared()


## The slip opens once its words are on it (the shell shows the overlay, then asks), and is
## the plain prompt again as it goes (a save slip may borrow it next).
func _turn_result() -> void:
	if _result.visible:
		_unfold_result.call_deferred()
	else:
		_slip.stop()
		# Its buttons are the plain prompt's size again: the box forgets the slip's.
		_dialogs[3].remeasure()


func _unfold_result() -> void:
	if not _result.visible or _presenter == null:
		return
	var told: PackedStringArray = [_slip.message.text, _slip.confirm_button.text]
	if _slip.is_unfolded():
		if told == _told:
			return
		_slip.stop()
	_told = told
	_slip.unfold(_dialogs[3].panel, tr("请确认") if _slip.cancel_button.visible else "")
	_dialogs[3].remeasure()
	_reflow(_presenter.current_metrics())


var _reflow_queued: bool = false


func _queue_reflow() -> void:
	if _reflow_queued or _presenter == null:
		return
	_reflow_queued = true
	_reflow_later.call_deferred()


func _reflow_later() -> void:
	_reflow_queued = false
	_reflow(_presenter.current_metrics())


func _reflow(metrics: SafeAreaMetrics) -> void:
	if metrics == null:
		return
	var short: bool = metrics.content_rect().size.y < SHORT_HEIGHT
	_setup.fit(metrics.safe_rect())
	for index: int in _dialogs.size():
		_space(_dialogs[index].content, _spacing[index], short)
	var menu: ResponsivePanelLayout = _dialogs[0]
	_fit_title(menu, metrics)
	for index: int in range(1, _dialogs.size()):
		var width: float = _slip.fit(metrics.content_rect()) if index == 3 and _slip.is_unfolded() else _widths[index]
		_dialogs[index].apply(metrics, metrics.content_rect(), true, width)
	# The animation above the middle, the note under it: the note's box loses twice the
	# drop off its top, so its middle sits that much lower and it stays inside the area.
	var area: Rect2 = metrics.content_rect()
	var lift: float = minf(_busy_loader.size.y / 2.0 + 10.0, area.size.y / 4.0) if _busy_loader.has_cubes() else 0.0
	var note_y: float = area.get_center().y + lift
	_busy_loader.position = Vector2(area.get_center().x - _busy_loader.size.x / 2.0, note_y - 20.0 - _busy_loader.size.y).floor()
	_busy.position = area.position + Vector2(0.0, 2.0 * lift)
	_busy.size = area.size - Vector2(0.0, 2.0 * lift)


## Keep the same left margin as the lettering on ultrawide displays. The save note
## wraps independently, so a longer translation never pushes the buttons into the logo.
func _fit_title(menu: ResponsivePanelLayout, metrics: SafeAreaMetrics) -> void:
	var safe: Rect2 = metrics.safe_rect()
	var box := TitleLogo.title_box(safe.size)
	var scale_by: float = _title_menu_scale()
	var start := (safe.position + box * Vector2(0.079, 0.38)).round()
	var size := (box * Vector2(0.36, 0.445) / scale_by).floor()
	menu.fixed_size = size
	menu.panel.scale = Vector2.ONE * scale_by
	menu.scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if menu.content.get_combined_minimum_size().y <= size.y else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	menu.apply(metrics, Rect2(start, size), false)
	_status.size = Vector2(floorf(box.x * 0.35), 0)
	var foot: float = maxf(0.08 * box.y, _status.size.y * 0.5 + 8.0)
	_status.position = Vector2(safe.position.x + box.x * 0.103, safe.end.y - foot - _status.size.y * 0.5).round()


## The title menu's own scale (ApplicationUiScale.title_menu_scale): 1 on a phone, whose
## interface is kept large on purpose (owner, 2026-11-21).
func _title_menu_scale() -> float:
	if OS.has_feature("android") or OS.has_feature("ios") or not is_inside_tree():
		return 1.0
	var root: Window = get_tree().root
	# The shell by its method, not its class: naming ApplicationShellController here made the
	# two scripts load each other, and a world session loaded on a worker thread failed to build.
	var shell: Node = get_parent()
	var percent: int = int(shell.call(&"ui_scale_percent")) if shell != null and shell.has_method(&"ui_scale_percent") else ApplicationUiScale.DEFAULT
	var base := Vector2i(int(ProjectSettings.get_setting("display/window/size/viewport_width", 1280)), int(ProjectSettings.get_setting("display/window/size/viewport_height", 720)))
	return ApplicationUiScale.title_menu_scale(percent, root.size, base, root.content_scale_factor)


static func _authored_spacing(content: Control) -> PackedInt32Array:
	var spacing := PackedInt32Array()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		spacing.append(content.get_theme_constant(side) if content is MarginContainer else 0)
	var rows: Control = _rows(content)
	spacing.append(rows.get_theme_constant("separation") if rows != null else 0)
	return spacing


static func _space(content: Control, authored: PackedInt32Array, short: bool) -> void:
	if content is MarginContainer:
		var sides: Array[String] = ["margin_left", "margin_top", "margin_right", "margin_bottom"]
		for side: int in sides.size():
			content.add_theme_constant_override(sides[side], mini(authored[side], SHORT_MARGIN) if short else authored[side])
	var rows: Control = _rows(content)
	if rows != null:
		rows.add_theme_constant_override("separation", mini(authored[4], SHORT_SEPARATION) if short else authored[4])


static func _rows(content: Control) -> VBoxContainer:
	return content.get_child(0) as VBoxContainer if content.get_child_count() > 0 else null
