class_name TrainingProgress
extends VBoxContainer

## A continuous 请教 / 练习 / 打坐 under way (PlayerTrainingRun; DECISIONS「连续修炼」): what
## it does and the count, a bar (the skill's progress to its next level, or the store cultivated
## to twice its maximum), and 停止. It takes a step each pacing.json
## `training_step_ms` (`training_auto_step_ms` for a run that rests by itself; all at once
## with 0, as in the suites). While such a run rests (自动歇) the count says so and how long,
## the page staying open; the world runs behind it. B / Esc and 停止 stop it (and the rest),
## and so does the page going away (the menu closed, another tab); the pause holds it. Once
## it stops, the run's lines stay in its place while the page shows. It scrolls itself
## into view. The host greys its own buttons while running() and gets `finished` with
## the run's lines.
## 练功演出 (DECISIONS「练功演出」): with the feel's training_stage_ms the window the run was begun
## in stands aside once its first step is taken or its first rest begun (faded out, still open:
## nothing under it takes a click) and the player's figure is seen at it on the map
## (TrainingShow), sitting out a rest the run takes by itself (自动歇); a band at the foot of the
## screen carries the count, the bar and 停止. The run over, the stage
## holds a moment (the figure is given the time for a stroke, a gain the time of its 成长时刻:
## a run of a few steps is over in half a second), then the window is back
## with the run's lines as before. Only what is shown changes: the steps and their timing are
## the run's own.
## 快结算 (DECISIONS「快结算」): a run that `settles` takes its steps as fast as they go, a slice of
## each frame, and is shown over the feel's training_settled_ms (the short one for SHORT_STEPS or
## fewer): the count and the bar go from its beginning to its end, the sky over the map rolls to
## the hour it ended at, what was gained is told in one 成长时刻 before the window is back. 停止
## stops the run while steps are left to take; after, 跳过 (B / Esc, a click) only cuts the show.
## Where it must rest in the world (WorldSessionController.settle_rest()) it goes on as above.
signal finished(lines: Array[ColoredLine])

## The band's layer: above the menu (60) and the shared frame's dialogs (61).
const BAND_LAYER: int = 62
## Around the band and between its text and 停止.
const BAND_GAP: int = 16
## 快结算: what the steps may take of a frame (more once they have gone on for LONG_AFTER seconds: a
## run of thousands), a run short enough for the short show, and the least the sky takes to roll
## once a long run's steps are done.
const SLICE_USEC: int = 12_000
const LONG_SLICE_USEC: int = 26_000
const LONG_AFTER: float = 1.0
const SHORT_STEPS: int = 10
const LEAST_ROLL: float = 0.6
## A settled run's show tells its gain this long before a school's drill ends its first round.
const ROUND_MARGIN: float = 0.08
const DAY: float = float(DayClock.DAY_MINUTES)

var status: Label
var bar: ProgressBar
var stop_button: Button
var _run: PlayerTrainingRun
var _what: String = ""
var _waited: float = 0.0
## 练功演出: the figure's show, the band, and what stands aside: the window this is in (the
## menu's, the shared frame's) and the scrim behind it; the HUD's card stays.
var show_stage: TrainingShow
var band: CanvasLayer
var band_status: Label
var band_bar: ProgressBar
var band_stop: Button
var _aside: Array[Control] = []
var _aside_tween: Tween
var _staged: bool = false
## The run is over and the stage holds before the window is back: its lines, and the wait.
var _leaving: bool = false
var _leaving_lines: Array[ColoredLine] = []
var _leave_left: float = 0.0
## How long the stage has stood (the least it stands: growth.json training.min_seconds).
var _staged_for: float = 0.0
## 快结算: the run is being shown; its time so far, when its steps were done (< 0: not yet), when
## the show ends; the count, the store's maximum (打坐) and the hour it began at; the gain told already.
var _settling: bool = false
var _shown_for: float = 0.0
var _done_at: float = -1.0
var _until: float = 0.0
var _count_from: int = 0
var _maximum_from: int = 0
var _hour_from: float = 0.0
## The minutes rested before that hour: those of a rest taken in the world have been seen.
var _minutes_from: int = 0
var _told: bool = false
var _view: WorldVoxelView


func _init() -> void:
	name = "TrainingProgress"
	add_theme_constant_override("separation", 6)
	status = Label.new()
	status.name = "Status"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(status)
	bar = ProgressBar.new()
	bar.name = "Bar"
	bar.custom_minimum_size.y = 12
	bar.show_percentage = false
	# The theme draws no bar: the interface's square one, in gold.
	GameTheme.dress_bar(bar, UiPalette.GOLD)
	add_child(bar)
	stop_button = Button.new()
	stop_button.name = "Stop"
	stop_button.text = "停止"
	stop_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stop_button.custom_minimum_size = Vector2(120, 40)
	stop_button.pressed.connect(stop)
	add_child(stop_button)
	InputGlyphs.decorate(stop_button, &"ui_cancel")
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	visibility_changed.connect(_on_visibility_changed)


func running() -> bool:
	return _run != null or _leaving


## The window stands aside now (the run shown on the map, or its last moment held).
func staged() -> bool:
	return _staged


## Starts `run`; `what` names it (学「基本剑法」 on the 请教 page, 练「柳家拳」 on the 武学 page). Shown
## under `after` (the row of the button that started it) when given.
func start(run: PlayerTrainingRun, what: String, after: Control = null) -> void:
	if running():
		return
	if after != null and after.get_parent() != null:
		# Out first: moving within the parent would count this among the rows above.
		if get_parent() != null:
			get_parent().remove_child(self)
		after.add_sibling(self)
	_run = run
	_what = what
	_waited = 0.0
	_settling = run.settles and run.feel_seconds() > 0.0
	_shown_for = 0.0
	_done_at = -1.0
	_count_from = 0
	_maximum_from = _maximum()
	_told = false
	_hour_from = run.session().day_clock().day_minutes()
	_minutes_from = 0
	_hold_moments(_settling)
	if not _settling and (run.settles or run.step_seconds() <= 0.0):
		_burst()
		if not running():
			return
	_show()
	bar.show()
	stop_button.show()
	show()
	stop_button.grab_focus()
	_reveal()


## 停止 (B / Esc): the run stops before its next step; the stage's last moment is cut short.
func stop() -> void:
	if _run != null and _done_at >= 0.0:
		_tell_gain()
		_end()
	elif _run != null:
		_run.cancel()
		_end()
	elif _leaving:
		_leave_stage()


func _process(delta: float) -> void:
	# The pause (系统, Start) holds the run until the game goes on.
	if not running() or get_tree().paused:
		return
	_staged_for += delta
	if _leaving:
		_leave_left -= delta
		if _leave_left <= 0.0:
			_leave_stage()
		return
	# 自动歇: the run's rest goes on in the world; the rest's end takes it on (or ends it), the next
	# step at once (the line said 歇息中 until then). The figure sits the rest out (练功演出).
	if _run.resting():
		# A run that began by resting (精 or 气 short at its first step) is under way all the same.
		if not _staged:
			_enter_stage()
		if show_stage != null:
			show_stage.rest(true)
		_show()
		_hour_from = -1.0
		_waited = INF
		return
	if show_stage != null:
		show_stage.rest(false)
	if _settling:
		_settle(delta)
		return
	var every: float = _run.step_seconds()
	if every <= 0.0:
		_burst()
		if running():
			_show()
		return
	_waited += delta
	if _waited < every:
		return
	_waited = 0.0
	var goes_on: bool = _run.step()
	# 练功演出: once a step is taken (a run refused at its first step shows nothing, nor one that
	# step cut short: a fight it began has the screen).
	if not _staged and _run.training.steps > 0 and (goes_on or not _run.training.stop in [TrainingRun.Stop.CANCELLED, TrainingRun.Stop.INTERRUPTED]):
		_enter_stage()
	if not goes_on:
		_end()
		return
	_show()


## 快结算: this frame's share of the steps, and the show over them.
func _settle(delta: float) -> void:
	_shown_for += delta
	if _hour_from < 0.0:
		_hour_from = _run.session().day_clock().day_minutes()
		_minutes_from = _run.training.rest_minutes
	if _done_at < 0.0:
		var goes_on: bool = _run.step_for(SLICE_USEC if _shown_for < LONG_AFTER else LONG_SLICE_USEC)
		var abrupt: bool = _run.training.stop in [TrainingRun.Stop.CANCELLED, TrainingRun.Stop.INTERRUPTED]
		if not _staged and _run.training.steps > 0 and not abrupt:
			_enter_stage()
		if goes_on:
			_count_from = _run.training.steps
			_maximum_from = _maximum()
			# The world goes on now where it rests there: what was gained so far shows as it comes.
			_hold_moments(not _run.resting())
			_show()
			return
		# Refused at its first step, or cut short: the result at once.
		if _run.training.steps == 0 or abrupt:
			_end()
			return
		_done_at = _shown_for
		_until = maxf(_done_at + LEAST_ROLL, _run.feel_seconds(_run.training.steps <= SHORT_STEPS))
		# A school's own drill (DECISIONS「请教一页」) is seen whole once before the gain is told.
		if _staged and show_stage != null and show_stage.showing():
			var drilled: float = TrainingShow.first_round_seconds(show_stage.form)
			if drilled > 0.0:
				# A moment before its end, so the gain is told before a second round would begin.
				_until = maxf(_until, (_shown_for - _staged_for) + drilled - ROUND_MARGIN + GameContent.catalog().pacing().feel.growth_moment_seconds)
		_hold_moments(true)
		# TRANSLATORS: the button that cuts short the show of a training that is already done.
		(band_stop if _staged else stop_button).text = "跳过"
	if _until - _shown_for <= GameContent.catalog().pacing().feel.growth_moment_seconds:
		_tell_gain()
	if _shown_for >= _until:
		_end()
		return
	_show()


## The most the store being cultivated holds as the run stands (打坐, 冥思, 修行); 0 for any other.
func _maximum() -> int:
	var state: CharacterState = _run.state()
	return _run.training.store_in(TrainingRun.Snapshot.of(state, &"")).y if state != null and _run.training.cultivates() else 0


## How much of the show has gone by since the steps were done (0 … 1).
func _rolled() -> float:
	return 0.0 if _done_at < 0.0 else clampf((_shown_for - _done_at) / maxf(_until - _done_at, 0.01), 0.0, 1.0)


## The hour the sky shows: from the one the run began at on to the one it ended at, going round
## once where it took days.
func _shown_hour() -> float:
	var took: float = float(_run.training.rest_minutes - _minutes_from)
	return fposmod(_hour_from + (took if took <= DAY else DAY + fmod(took, DAY)) * _rolled(), DAY)


func _hold_moments(on: bool) -> void:
	var moments: GrowthMoments = _moments(_run.session()) if _run != null else null
	if moments != null:
		moments.held = on


## What the run gained, looked at once: one 成长时刻 a skill however many levels it rose.
func _tell_gain() -> void:
	if _told:
		return
	_told = true
	_hold_moments(false)
	var moments: GrowthMoments = _moments(_run.session())
	if moments != null:
		moments.look_now()
	if show_stage != null:
		show_stage.closing = true


## Steps all at once (no pacing between them) until the run stops, or rests by itself.
func _burst() -> void:
	while _run.step():
		if _run.resting():
			return
	_end()


func _input(event: InputEvent) -> void:
	if running() and is_visible_in_tree() and not get_tree().paused and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		stop()
		get_viewport().set_input_as_handled()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		return
	if running():
		stop()
	else:
		hide() # The last run's lines go with the page.


## Why the last run stopped (TrainingRun.Stop; NONE before any).
var last_stop: TrainingRun.Stop = TrainingRun.Stop.NONE


func _end() -> void:
	var run: PlayerTrainingRun = _run
	_hold_moments(false)
	var shown: bool = _done_at >= 0.0
	_settling = false
	_done_at = -1.0
	_show_hour(-1.0)
	stop_button.text = "停止"
	_run = null
	var lines: Array[ColoredLine] = run.finish()
	last_stop = run.training.stop
	# Stopped by the player, or cut short (a fight, the window gone): the window is back at once.
	var abrupt: bool = last_stop in [TrainingRun.Stop.CANCELLED, TrainingRun.Stop.INTERRUPTED]
	if _staged and is_visible_in_tree() and not abrupt and not shown:
		# The stage holds: a gain's moment plays on the figure before the window is back.
		var hold: Dictionary = GrowthFx.training().get("hold", {})
		var gained: bool = run.gained()
		_leave_left = float(hold.get("moment", 1.0)) * GameContent.catalog().pacing().feel.growth_moment_seconds if gained else float(hold.get("plain", 0.2))
		# A run of a few steps is over in a blink: the figure is given the time for a stroke.
		_leave_left = maxf(_leave_left, float(GrowthFx.training().get("min_seconds", 0.0)) - _staged_for)
		_leaving = true
		_leaving_lines = lines
		if show_stage != null:
			show_stage.closing = true
		if gained:
			var moments: GrowthMoments = _moments(run.session())
			if moments != null:
				moments.look_now()
		if band_stop != null:
			band_stop.hide()
		if _leave_left > 0.0:
			return
	_leaving_lines = lines
	_leave_stage()


## The stage is left (at once when it was never entered): the window back, then the run's lines
## in the bar's place as ever.
func _leave_stage() -> void:
	var lines: Array[ColoredLine] = _leaving_lines
	_leaving = false
	_leaving_lines = []
	_exit_stage()
	_present(lines)


func _present(lines: Array[ColoredLine]) -> void:
	status.text = ShownText.of("\n".join(ColoredLine.texts(lines)))
	bar.hide()
	stop_button.hide()
	var parent := get_parent() as CanvasItem
	visible = parent != null and parent.is_visible_in_tree() and not lines.is_empty()
	if visible:
		_reveal()
	finished.emit(lines)


## Scrolls the page to this once its layout follows (the next frame).
func _reveal() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var scroll: Node = get_parent()
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll != null:
		(scroll as ScrollContainer).ensure_control_visible(self)


## 练功演出: the window stands aside and the figure's show begins, where the feel asks for it and
## there is a map to show it on. Nothing otherwise (the suites: the bar in the page, as ever).
func _enter_stage() -> void:
	var seconds: float = GameContent.catalog().pacing().feel.training_stage_seconds
	var session: WorldSessionController = _run.session() if _run != null else null
	if seconds <= 0.0 or session == null or not is_visible_in_tree():
		return
	var map: Node = session.active_map()
	var view: WorldVoxelView = map.get_node_or_null(^"MapView") as WorldVoxelView if map != null else null
	if view == null:
		return
	var state: CharacterState = _run.state()
	var wielded: StringName = state.equipment.primary_weapon_skill_type() if state != null else &""
	var shown: Dictionary = TrainingShow.form_for(_run.training.kind, _run.skill(), _run.use_id(), wielded)
	if show_stage == null:
		show_stage = TrainingShow.new()
		show_stage.name = "TrainingShow"
		add_child(show_stage)
	if not show_stage.begin(view, session.player_runtime().character_id, _run.teacher_id(), shown):
		return
	_staged = true
	_staged_for = 0.0
	_view = view
	_build_band()
	band_stop.text = "停止"
	band.visible = true
	band_stop.show()
	_show()
	band_stop.grab_focus()
	_aside = _window_parts()
	_fade_aside(0.0, seconds)


func _exit_stage() -> void:
	if not _staged:
		return
	_staged = false
	_show_hour(-1.0)
	_view = null
	if show_stage != null:
		show_stage.end()
	if band != null:
		band.visible = false
	_fade_aside(1.0, GameContent.catalog().pacing().feel.training_stage_seconds if is_visible_in_tree() else 0.0)
	_aside = []


## The sky over the stage's map at `minutes` into the day (< 0: the clock's own again).
func _show_hour(minutes: float) -> void:
	if is_instance_valid(_view):
		_view.shown_minutes = minutes


## The window this is in — the outermost panel over it (the menu's window, the shared frame) —
## and the scrim drawn behind it (a ColorRect beside it), if it has one.
func _window_parts() -> Array[Control]:
	var window: Control = null
	var top: Control = self
	while top.get_parent() is Control:
		top = top.get_parent() as Control
		if top is PanelContainer:
			window = top
	if window == null:
		return [top]
	var parts: Array[Control] = [window]
	for beside: Node in window.get_parent().get_children():
		if beside is ColorRect:
			parts.append(beside as Control)
	return parts


func _fade_aside(alpha: float, seconds: float) -> void:
	if _aside_tween != null and _aside_tween.is_valid():
		_aside_tween.kill()
	var parts: Array[Control] = []
	for index: int in _aside.size():
		var part: Variant = _aside[index]
		if is_instance_valid(part):
			parts.append(part)
	if parts.is_empty():
		return
	if seconds <= 0.0 or not is_inside_tree():
		for part: Control in parts:
			part.modulate.a = alpha
		return
	_aside_tween = create_tween().set_parallel(true)
	for part: Control in parts:
		_aside_tween.tween_property(part, "modulate:a", alpha, seconds)


## The band at the foot of the screen, on its own layer over the window that stands aside: the
## count, the bar, 停止; and under them a sheet that takes every click, so nothing of the unseen
## window is pressed.
func _build_band() -> void:
	if band != null:
		return
	band = CanvasLayer.new()
	band.name = "TrainingBand"
	band.layer = BAND_LAYER
	band.visible = false
	add_child(band)
	var sheet := Control.new()
	sheet.name = "Sheet"
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.theme = GameTheme.shared()
	sheet.gui_input.connect(_sheet_pressed)
	band.add_child(sheet)
	var foot := CenterContainer.new()
	foot.anchor_left = 0.0
	foot.anchor_right = 1.0
	foot.anchor_top = 0.84
	foot.anchor_bottom = 1.0
	foot.offset_bottom = -BAND_GAP
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(foot)
	var panel := PanelContainer.new()
	panel.name = "Band"
	panel.theme_type_variation = &"MenuWindow"
	foot.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", BAND_GAP)
	panel.add_child(row)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.custom_minimum_size.x = 360
	row.add_child(column)
	band_status = Label.new()
	band_status.name = "Status"
	band_status.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	band_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(band_status)
	band_bar = ProgressBar.new()
	band_bar.name = "Bar"
	band_bar.custom_minimum_size.y = 12
	band_bar.show_percentage = false
	GameTheme.dress_bar(band_bar, UiPalette.GOLD)
	column.add_child(band_bar)
	band_stop = Button.new()
	band_stop.name = "Stop"
	band_stop.text = "停止"
	band_stop.custom_minimum_size = Vector2(120, 44)
	band_stop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	band_stop.pressed.connect(stop)
	# The keys stay on it: nothing of the unseen window takes the focus.
	for side: String in ["focus_neighbor_left", "focus_neighbor_top", "focus_neighbor_right", "focus_neighbor_bottom", "focus_next", "focus_previous"]:
		band_stop.set(side, NodePath("."))
	row.add_child(band_stop)
	InputGlyphs.decorate(band_stop, &"ui_cancel")
	sheet.resized.connect(_fit_band)
	band_stop.minimum_size_changed.connect(_fit_band)


## Keep short counts on one line. A translated rest and target can run past 停止.
func _fit_band() -> void:
	var rims: float = band_status.get_theme_stylebox("panel", &"MenuWindow").get_minimum_size().x
	var room: float = get_viewport_rect().size.x - rims - band_stop.get_combined_minimum_size().x - 3 * BAND_GAP
	var font: Font = band_status.get_theme_font("font")
	var ink: float = font.get_string_size(band_status.text, HORIZONTAL_ALIGNMENT_LEFT, -1, band_status.get_theme_font_size("font_size")).x
	band_status.custom_minimum_size.x = minf(ceilf(ink), maxf(0.0, room))


## A click anywhere cuts short the show of a run that is done (快结算).
func _sheet_pressed(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _done_at >= 0.0:
		stop()


## The session's 成长时刻 (GrowthMoments), if it has them.
static func _moments(session: WorldSessionController) -> GrowthMoments:
	var hud: SharedGameplayUI = session.shared_ui() if session != null else null
	return hud.growth_moments if hud != null and is_instance_valid(hud.growth_moments) else null


func _show() -> void:
	var training: TrainingRun = _run.training
	var count: int = training.steps
	if _settling and _run.resting():
		_show_hour(-1.0)
	elif _settling:
		# Until its steps are done the count is theirs; a run done within a frame or two counts up.
		count = _count_from if _done_at < 0.0 else roundi(lerpf(float(_count_from), float(training.steps), _rolled()))
		_show_hour(_shown_hour())
	if not _run.resting():
		# TRANSLATORS: a continuous run under way: {what} names it (学「基本剑法」, 练「柳家拳」, 打坐到 50, 照柳淳风的安排练功), {count} the times done so far.
		status.text = ShownText.of(tr("{what}：已做 {count} 次").format({"what": _what, "count": count}))
	else:
		# TRANSLATORS: a continuous run resting by itself on the way (自动歇): {what} and {count} as above, {rest} the rest's line (歇息中……已歇一盏茶的工夫).
		status.text = ShownText.of(tr("{what}：已做 {count} 次，{rest}").format({
			"what": _what, "count": training.steps, "rest": RestLines.under_way(_run.rest_minutes()),
		}))
	var state: CharacterState = _run.state()
	if state == null:
		return
	if training.cultivates():
		var store: Vector2i = training.store_in(TrainingRun.Snapshot.of(state, &""))
		if training.target_maximum > 0:
			# A run done within a frame or two counts up here as well.
			var maximum: int = store.y if not _settling or _run.resting() or _done_at < 0.0 else roundi(lerpf(float(_maximum_from), float(store.y), _rolled()))
			# TRANSLATORS: a continuous 打坐 towards a maximum: the maximum now {maximum}, the one aimed at {target}, and what is left {left}.
			status.text += ShownText.of(tr("，上限 {maximum} → {target}，还差 {left}").format({
				"maximum": maximum, "target": training.target_maximum, "left": maxi(0, training.target_maximum - maximum),
			}))
		bar.max_value = maxi(1, store.y * 2)
		bar.value = store.x
	else:
		var next_level: int = state.skills.raw_level(training.skill_id) + 1
		bar.max_value = next_level * next_level + 1
		bar.value = state.skills.learned_progress(training.skill_id)
	if _settling and _done_at >= 0.0:
		# The whole run on one bar: how much of it has been shown.
		bar.max_value = 1.0
		bar.value = _rolled()
	if _staged and band_status != null:
		if band_status.text != status.text:
			band_status.text = status.text
			_fit_band()
		band_bar.max_value = bar.max_value
		band_bar.value = bar.value
