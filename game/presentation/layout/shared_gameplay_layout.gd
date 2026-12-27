class_name SharedGameplayLayout
extends Node

## One Session-owned surface and one dismissable frame. Business forms remain
## owned by their resident component and return there when this frame closes.
var ui: SharedGameplayUI
var overlay: Control
var bar: PanelContainer
## The card's header (DECISIONS「说话和交互」): the player's name and 菜单; under it 精气神,
## the conditions and the waits. What is near shows on the map (the prompt over the
## target, the interaction popup); the room's name and text at the top on coming in.
var menu_button: Button
## 切至左侧 / 右侧: the voxel view's side (V, the right stick pressed).
var view_side_button: VoxelViewSideButton
## The selected thing's commands (SharedGameplayUI's inspect_button … bribe_button) and the
## nearest door or service's context_button, kept off the card.
var contexts: HFlowContainer
var context_button: Button
## The selected thing's name (SharedGameplayUI.selected_target_label), off the card too.
var target_section: VBoxContainer
## What the player waits for (SharedUiWaits): a line, a thin bar, 继续 where it can be hurried.
var waits: VBoxContainer
## The card's button size now (touch or not).
var button_size: Vector2 = Vector2(80, 38)
## The scene's messages at the bottom left (owner, 2026-10-06).
var toasts: MessageToasts
var barrier: Control
var frame: PanelContainer
var frame_title: Label
## The frame's whole title (frame_title shows it, or as much of its end as fits: set_title()).
var _title: String = ""
## The fight forecast's word beside the title while the popup shows an NPC (界面重做 3:
## 稳赢 … 必败 on its plate; its line as the hover).
var frame_badge: PanelContainer
var frame_badge_text: Label
## Between the title's text and the plate.
const BADGE_GAP: float = 12.0
## What a title that lost its front starts with.
const TITLE_CUT: String = "…"
var mount: VBoxContainer
var holding: Control
var details: VBoxContainer
## The current zone's authored ES2 description, opened by Look.
var room: RoomNote
## The message log (消息), shown on the menu's 任务 page. Its own box keeps the log's
## height: a RichTextLabel alone shows nothing once its minimum size is zeroed.
var messages: VBoxContainer
var close_button: Button
## The interaction popup and the observation note have their own headings.
var _heading_row: HBoxContainer
var _heading_rule: ColorRect
var _frame_layout: ResponsivePanelLayout
var _safe: SafeAreaPresenter
var _content: Control
var _return_parent: Node
## Where the focus goes back when the frame closes (the 背包 row, the card's button).
var _return_focus: WeakRef
var _valid: Callable
var _heading: PanelContainer
var _captions: Array[Label] = []
var _portrait_id: String
var _portrait: Texture2D
var _bar_rows: VBoxContainer
var _bar_scroll: ScrollContainer
var _bar_area: Rect2
## Where the frame and its barrier live while the menu does not cover them.
var _frame_home: Node
## The safe area and the frame's area there, as last laid out.
var _panel_metrics: SafeAreaMetrics
var _panel_area: Rect2


func build(owner_ui: SharedGameplayUI) -> void:
	ui = owner_ui
	overlay = Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 界面重做 3: the HUD, its frame and the forms it shows wear GameTheme (DECISIONS「界面样式」).
	overlay.theme = GameTheme.shared()
	ui.add_child(overlay)
	holding = Control.new()
	holding.name = "ClosedPanels"
	holding.hide()
	overlay.add_child(holding)
	bar = PanelContainer.new()
	bar.name = "ExplorationHUD"
	overlay.add_child(bar)
	bar.add_theme_stylebox_override("panel", HudArt.margins(1, 1, 1, 9))
	bar.draw.connect(HudArt.paper.bind(bar))
	# Small screens scroll the HUD instead of letting it leave the safe area.
	_bar_scroll = ScrollContainer.new()
	_bar_scroll.name = "Rows"
	_bar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bar_scroll.follow_focus = true
	bar.add_child(_bar_scroll)
	_bar_rows = VBoxContainer.new()
	_bar_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar_rows.add_theme_constant_override("separation", 4)
	_bar_scroll.add_child(_bar_rows)
	# The card follows its rows at once (a target's buttons appear): no clipped button.
	_bar_rows.minimum_size_changed.connect(fit_bar)
	_heading = PanelContainer.new()
	_heading.name = "Portrait"
	_heading.add_theme_stylebox_override("panel", HudArt.margins(80, 6, 10, 5))
	_heading.custom_minimum_size.y = 77
	_heading.draw.connect(_draw_heading)
	_bar_rows.add_child(_heading)
	var identity := VBoxContainer.new()
	identity.add_theme_constant_override("separation", 3)
	_heading.add_child(identity)
	var header := HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", 8)
	identity.add_child(header)
	ui.player_name = Label.new()
	ui.player_name.name = "PlayerName"
	ui.player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.player_name.clip_text = true
	ui.player_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.player_name.add_theme_color_override("font_color", HudArt.LIGHT)
	ui.player_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui.player_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	header.add_child(ui.player_name)
	var view_side := VoxelViewSideButton.new()
	view_side.name = "ViewSide"
	view_side.ui = ui
	view_side.custom_minimum_size = Vector2(0, HUD_CHIP_HEIGHT)
	view_side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HudArt.button(view_side, false)
	header.add_child(view_side)
	view_side_button = view_side
	InputGlyphs.decorate(view_side, &"view_side")
	menu_button = _button(header, "Menu", "菜单", ui.open_menu)
	menu_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HudArt.button(menu_button, true)
	# Start / M opens it: the card takes no focus.
	menu_button.focus_mode = Control.FOCUS_NONE
	InputGlyphs.decorate(menu_button, &"menu_open")
	var vitals := HBoxContainer.new()
	vitals.name = "Vitals"
	vitals.add_theme_constant_override("separation", 8)
	identity.add_child(vitals)
	var essence: Array = _stat(vitals, "Essence", "精", &"essence", 1.0)
	ui.player_essence = essence[0]
	ui.player_essence_text = essence[1]
	var vitality: Array = _stat(vitals, "Vitality", "气", &"vitality", 1.5)
	ui.player_vitality = vitality[0]
	ui.player_vitality_value = vitality[1]
	var spirit: Array = _stat(vitals, "Spirit", "神", &"spirit", 1.0)
	ui.player_spirit = spirit[0]
	ui.player_spirit_text = spirit[1]
	refresh_card_type()
	# The conditions the player has (蛇毒), shown only when there are some.
	ui.player_vitality_text = _label(_bar_rows, "Resources")
	ui.player_vitality_text.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_TEXT_SIZE))
	ui.player_vitality_text.hide()
	ui.player_conditions = ConditionSigns.new()
	ui.player_conditions.position = Vector2(31, 1)
	ui.player_vitality_text.add_child(ui.player_conditions)
	# 口渴 / 饿了 (DECISIONS「口渴和饿」): one row, a word each with what it means on its hover.
	var needs := MarginContainer.new()
	needs.name = "Needs"
	needs.add_theme_constant_override("margin_left", 31)
	needs.add_theme_constant_override("margin_top", 1)
	needs.add_theme_constant_override("margin_right", 10)
	needs.draw.connect(HudArt.note.bind(needs))
	_bar_rows.add_child(needs)
	var words := HFlowContainer.new()
	words.add_theme_constant_override("h_separation", 14)
	needs.add_child(words)
	ui.player_thirst = _label(words, "Thirst")
	ui.player_hunger = _label(words, "Hunger")
	for word: Label in [ui.player_thirst, ui.player_hunger]:
		word.autowrap_mode = TextServer.AUTOWRAP_OFF
		word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		word.mouse_filter = Control.MOUSE_FILTER_STOP
		word.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_TEXT_SIZE))
	ui.player_needs = needs
	needs.hide()
	# What to do next (前两小时 A, a guide chain's `advice`; off with the 目标提示 setting).
	ui.player_objective = _label(_bar_rows, "Objective")
	ui.player_objective.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_TEXT_SIZE))
	ui.player_objective.hide()
	ui.player_danger = _label(_bar_rows, "Danger")
	ui.player_danger.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_SMALL_SIZE))
	ui.player_danger.hide()
	# A guide chain's next step while a quest holds the 目标 row (任务系统, owner Q1).
	ui.player_advice = _label(_bar_rows, "Advice")
	ui.player_advice.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_SMALL_SIZE))
	ui.player_advice.hide()
	# Where the wind comes from, on a map with a guiding wind (第十章 A, DECISIONS「风」).
	ui.player_wind = _label(_bar_rows, "Wind")
	ui.player_wind.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_SMALL_SIZE))
	ui.player_wind.mouse_filter = Control.MOUSE_FILTER_STOP
	# TRANSLATORS: 第十章 A: the HUD wind row's hover (DECISIONS「风」).
	ui.player_wind.tooltip_text = "草往哪边倒，风就往哪边吹。"
	ui.player_wind.hide()
	# The hour while the 昼夜 setting holds the light (DECISIONS「一直白天只改画面」).
	ui.player_time = _label(_bar_rows, "Hour")
	ui.player_time.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_SMALL_SIZE))
	ui.player_time.mouse_filter = Control.MOUSE_FILTER_STOP
	# TRANSLATORS: the HUD hour row's hover while the 昼夜 setting holds day or night.
	ui.player_time.tooltip_text = "设置里的「昼夜」让画面一直是白天或夜晚，可时辰照常走：街上的人照样按时辰起居。这里是现在真正的时辰。"
	ui.player_time.hide()
	waits = VBoxContainer.new()
	waits.name = "Waits"
	waits.add_theme_constant_override("separation", 6)
	waits.hide()
	for label: Label in [ui.player_objective, ui.player_danger, ui.player_advice, ui.player_time, ui.player_wind, ui.player_vitality_text]:
		label.add_theme_color_override("font_color", HudArt.RED if label in [ui.player_vitality_text, ui.player_danger] else HudArt.PEN)
		label.add_theme_stylebox_override("normal", HudArt.margins(31, 1, 10, 0))
		label.draw.connect(HudArt.note.bind(label))
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 10)
	inset.add_theme_constant_override("margin_right", 10)
	_bar_rows.add_child(inset)
	inset.add_child(waits)
	# Where the player is (card.refresh_exploration()), kept off the card.
	ui.world_title = Label.new()
	ui.world_title.name = "Location"
	ui.world_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	holding.add_child(ui.world_title)
	target_section = VBoxContainer.new()
	target_section.name = "TargetSection"
	target_section.add_theme_constant_override("separation", 8)
	holding.add_child(target_section)
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = Color(1, 1, 1, 0.08)
	rule.custom_minimum_size.y = 1
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_section.add_child(rule)
	var target_row := HBoxContainer.new()
	target_row.name = "TargetRow"
	target_row.add_theme_constant_override("separation", 8)
	target_section.add_child(target_row)
	var tag_chip := PanelContainer.new()
	tag_chip.name = "TargetTag"
	tag_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag_chip.theme_type_variation = &"PlatePanel"
	target_row.add_child(tag_chip)
	var tag := Label.new()
	tag.name = "Tag"
	tag.text = "目标"
	tag.add_theme_font_size_override("font_size", GameTheme.text_size(12))
	tag.add_theme_color_override("font_color", ACCENT_COLOR)
	tag_chip.add_child(tag)
	ui.selected_target_label = _label(target_row, "Target")
	ui.selected_target_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.selected_target_label.add_theme_color_override("font_color", NAME_COLOR)
	ui.selected_target_label.hide()
	target_section.hide()
	contexts = HFlowContainer.new()
	contexts.name = "Contexts"
	contexts.add_theme_constant_override("h_separation", 8)
	contexts.add_theme_constant_override("v_separation", 8)
	holding.add_child(contexts)
	context_button = _button(contexts, "Context", "交互", ui.open_current_context)
	context_button.theme_type_variation = &"PrimaryButton"
	ui.inspect_button = _button(contexts, "Inspect", "查看", Callable())
	ui.attack_button = _button(contexts, "Attack", "攻击", Callable())
	ui.spar_button = _button(contexts, "Spar", "切磋", Callable())
	ui.ask_button = _button(contexts, "Ask", "打听", Callable())
	ui.portal_button = _button(contexts, "Traverse", "通行", Callable())
	ui.open_loot_button = _button(contexts, "Loot", "拾取", Callable())
	ui.animate_button = _button(contexts, "Animate", AnimateSpell.WORLD_LABEL, Callable())
	ui.lifeheal_button = _button(contexts, "Lifeheal", ExertFunctions.LABELS[&"lifeheal"], Callable())
	ui.heart_sense_button = _button(contexts, "HeartSense", HeartSenseConjure.LABEL, Callable())
	ui.steal_button = _button(contexts, "Steal", "偷窃", Callable())
	ui.bribe_button = _button(contexts, "Bribe", "行贿", Callable())
	# Context controls appear only once the HUD knows what is here.
	contexts.hide()
	for button: Node in contexts.get_children():
		(button as Control).hide()
	barrier = Control.new()
	barrier.name = "PanelInputBarrier"
	barrier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	barrier.mouse_filter = Control.MOUSE_FILTER_STOP
	barrier.hide()
	barrier.draw.connect(_shade_note)
	overlay.add_child(barrier)
	frame = PanelContainer.new()
	frame.name = "SharedPanel"
	frame.hide()
	overlay.add_child(frame)
	frame.theme_type_variation = &"MenuWindow"
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	frame.add_child(rows)
	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 12)
	rows.add_child(heading)
	_heading_row = heading
	frame_title = _label(heading, "Title")
	frame_title.theme_type_variation = &"TitleLabel"
	# One line, the row's width (a long title must not widen the frame past the screen); one too
	# long loses its front, not its name (_fit_title()); KEEPS_WIDTH keeps the layout from
	# wrapping it. The whole title is the hover then.
	frame_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	frame_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	frame_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame_title.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	frame_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame_title.mouse_filter = Control.MOUSE_FILTER_PASS
	frame_title.resized.connect(_fit_title)
	# The forecast's plate sits right after the title's text (placed by _fit_title()).
	frame_badge = PanelContainer.new()
	frame_badge.name = "Badge"
	frame_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	frame_badge.hide()
	frame_title.add_child(frame_badge)
	frame_badge_text = Label.new()
	frame_badge_text.name = "Word"
	frame_badge_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	frame_badge_text.add_theme_color_override("font_color", Color("fff3dc"))
	frame_badge_text.set_meta(ResponsivePanelLayout.KEEPS_WIDTH, true)
	frame_badge.add_child(frame_badge_text)
	close_button = _button(heading, "Close", "关闭", close_panel)
	close_button.theme_type_variation = &"QuietButton"
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	InputGlyphs.decorate(close_button, &"ui_cancel")
	var heading_rule := ColorRect.new()
	heading_rule.name = "Rule"
	heading_rule.color = Color(UiPalette.BONE, 0.12)
	heading_rule.custom_minimum_size.y = 2
	heading_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(heading_rule)
	_heading_rule = heading_rule
	mount = VBoxContainer.new()
	mount.name = "Content"
	# A panel of fixed size (the interaction popup) fills the frame's height.
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mount.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(mount)
	_frame_layout = ResponsivePanelLayout.new()
	add_child(_frame_layout)
	_frame_layout.initialize(frame)
	_frame_layout.blocks_touch_gameplay = true
	_frame_layout.dismiss_requested.connect(_dismiss_requested)
	frame.add_child(ExplorationPresentationBlocker.new())
	_frame_home = overlay
	details = VBoxContainer.new()
	holding.add_child(details)
	ui.target_vitality = ProgressBar.new()
	details.add_child(ui.target_vitality)
	ui.target_vitality_text = _label(details, "TargetResources")
	ui.inspection_text = RichTextLabel.new()
	ui.inspection_text.custom_minimum_size = Vector2(0, 180)
	details.add_child(ui.inspection_text)
	room = RoomNote.new()
	holding.add_child(room)
	room.closed.connect(close_panel)
	messages = VBoxContainer.new()
	messages.name = "Messages"
	holding.add_child(messages)
	ui.combat_log = MessageLedger.new()
	messages.add_child(ui.combat_log)
	ui.inventory_panel = load("res://scenes/ui/player_inventory_panel.tscn").instantiate() as PlayerInventoryPanel
	holding.add_child(ui.inventory_panel)
	ui.loot_panel = load("res://scenes/ui/oldpine_loot_panel.tscn").instantiate() as OldPineLootPanel
	holding.add_child(ui.loot_panel)
	ui.confirm_prompt = QuestionSlip.new()
	holding.add_child(ui.confirm_prompt)
	ui.steal_panel = StealPanel.new()
	holding.add_child(ui.steal_panel)
	ui.bribe_panel = BribePanel.new()
	holding.add_child(ui.bribe_panel)
	# Last, so they draw above the card and the frame (they take no input).
	toasts = MessageToasts.new()
	overlay.add_child(toasts)
	_attach()
	bar.create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT).tween_property(
		bar, "scale:x", 1.0, 0.45).from(0.72)


func refresh_card_type() -> void:
	# Keep the actual numbers intact. Longer captions (Essência, Espíritu) yield first.
	for label: Label in _captions:
		label.add_theme_font_size_override("font_size", HudArt.Book.fitted(tr(label.text), 60, GameTheme.BODY_SIZE))


func show_portrait(gender: String) -> void:
	var id := PersonPortraits.player_id(gender)
	if _portrait_id != id:
		_portrait_id = id
		_portrait = PersonPortraits.bust(id)
		_heading.queue_redraw()


func _draw_heading() -> void:
	HudArt.heading(_heading, _portrait)


func _enter_tree() -> void:
	if is_instance_valid(frame):
		_attach.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_safe) and _safe.metrics_changed.is_connected(_reflow):
		_safe.metrics_changed.disconnect(_reflow)
	_safe = null


func _attach() -> void:
	if not is_inside_tree():
		return
	_safe = SafeAreaPresenter.find_or_create(self)
	if not _safe.metrics_changed.is_connected(_reflow):
		_safe.metrics_changed.connect(_reflow)
	_reflow(_safe.current_metrics())


func _reflow(metrics: SafeAreaMetrics) -> void:
	var area: Rect2 = metrics.content_rect()
	_bar_area = area
	if metrics.touch_controls():
		# The card ends above the movement pad's corner; taller (waits), it scrolls.
		# Not below the name, the bars and the navigation row (a very short screen keeps the
		# whole height, as before).
		var above_pad: float = metrics.future_movement_rect().position.y - area.position.y - 8.0
		if above_pad >= BAR_MIN_ABOVE_PAD:
			_bar_area.size.y = minf(area.size.y, above_pad)
	bar.position = area.position
	bar.size = Vector2(minf(CARD_WIDTH_TOUCH if metrics.touch_sized() else CARD_WIDTH, maxf(1, area.size.x - (80 if metrics.touch_sized() else 0))), 0)
	# Touch-sized buttons stay 64 px square so five fit one row on 480 px.
	var gap: int = 4 if metrics.touch_sized() else 8
	button_size = Vector2(64, 64) if metrics.touch_sized() else Vector2(80, 38)
	menu_button.custom_minimum_size = Vector2(64, 64) if metrics.touch_sized() else Vector2(0, HUD_CHIP_HEIGHT)
	# The voxel view's side button beside it: a touch target too.
	var toggle := menu_button.get_parent().get_node("ViewSide") as Control
	toggle.custom_minimum_size.y = 64.0 if metrics.touch_sized() else HUD_CHIP_HEIGHT
	contexts.add_theme_constant_override("h_separation", gap)
	contexts.add_theme_constant_override("v_separation", gap)
	for button: Node in contexts.get_children():
		(button as Control).custom_minimum_size = button_size
	# Touch screens keep the world visible: shorter toasts, the full text in Messages/Look,
	# right of the movement pad's corner while the pad is there (not with a gamepad).
	var toast_area: Rect2 = area
	if metrics.touch_controls():
		var pad: Rect2 = metrics.future_movement_rect()
		toast_area = Rect2(Vector2(pad.end.x + 8.0, area.position.y), Vector2(maxf(1.0, area.end.x - pad.end.x - 8.0), area.size.y))
	toasts.place(toast_area, minf(TOAST_WIDTH, maxf(1, toast_area.size.x - (72 if metrics.touch_sized() else 0))), 2 if metrics.touch_sized() else 3)
	fit_bar()
	var panel_area := area
	if metrics.touch_controls():
		panel_area.position.y += 72
		panel_area.size.y = maxf(1, panel_area.size.y - 72)
	_panel_metrics = metrics
	_panel_area = panel_area
	_apply_frame_width()


## The frame's place on the screen: a fixed share of it while it shows the interaction popup.
func _apply_frame_width() -> void:
	if _panel_metrics != null:
		var area: Vector2 = _panel_area.size
		_frame_layout.fixed_size = Vector2.ZERO if _host == null else Vector2(maxf(area.x * HOST_SHARE.x, HOST_MIN.x), maxf(area.y * HOST_SHARE.y, HOST_MIN.y))
		# A chart needs room for its branches and its pinned actions. The frame
		# still fits inside the safe area and returns to the usual size on Back.
		if _host != null and is_instance_valid(_page) and _page.has_method(&"page_room"):
			_frame_layout.fixed_size = _frame_layout.fixed_size.max(_page.call(&"page_room"))
		if _frame_content is QuestionSlip:
			_frame_layout.apply(_panel_metrics, _panel_area, true, (_frame_content as QuestionSlip).fit(_panel_area))
		elif _frame_content == room:
			_frame_layout.apply(_panel_metrics, room.bounds(_panel_area, bar.get_rect(), _panel_metrics.touch_sized()))
		else:
			_frame_layout.apply(_panel_metrics, _panel_area, true, FRAME_WIDTH)


## Shrinks the HUD to its content, but never past the safe content area.
func fit_bar() -> void:
	if _bar_area.size.y <= 0:
		return
	# The card's own top and bottom margins.
	var margins: float = bar.get_theme_stylebox("panel").get_minimum_size().y
	var wanted: float = _bar_rows.get_combined_minimum_size().y
	_bar_scroll.custom_minimum_size.y = minf(wanted, maxf(1, _bar_area.size.y - margins))
	bar.size.y = 0


## The interaction popup while the frame shows it (DECISIONS「说话和交互」): whatever else
## opens then (打听, a shop, 偷窃, a question) is its page, in its right column, and closing
## that page goes back to its 查看.
var _host: InteractionPanel
## The page the popup shows (_content then), where it goes back to, and while it stays.
var _page: Control
var _page_parent: Node
## The page's foot while it stands at the paper's lower edge (a page with page_foot()).
var _page_foot: Control
var _page_valid: Callable
## The frame's own content (the popup while it has a page).
var _frame_content: Control
## The popup's frame is wider: its two columns hold what a panel alone held.
const FRAME_WIDTH: float = 660.0
## The popup keeps one size, a share of the screen, whatever its page holds (owner,
## 2026-10-17); never under HOST_MIN, so a small or scaled screen is nearly all popup.
## 界面重做 3: a little over half the screen (it held three lines in three quarters).
const HOST_SHARE: Vector2 = Vector2(0.62, 0.64)
const HOST_MIN: Vector2 = Vector2(760, 420)


## The popup's page now, or null (its 查看, or no popup).
func page() -> Control:
	return _page


## The frame shows the interaction popup (its 查看 or a page).
func hosting() -> bool:
	return frame.visible and _host != null


func open_panel(title: String, content: Control, valid: Callable = Callable()) -> void:
	if _content == content:
		return
	if hosting() and content != _host:
		# Its 查看 (the details live in it) goes back there; anything else is its page.
		if _host.is_ancestor_of(content) and not _host.page_mount().is_ancestor_of(content):
			close_page()
		else:
			_open_page(title, content, valid)
		return
	# The focus goes back where it was when this panel closes (a panel replacing another
	# keeps the first one's place).
	var back: WeakRef = _return_focus if frame.visible else _focus_outside_frame()
	# Only the menu's own questions show over it; anything else replaces it.
	if ui.menu != null and ui.menu.is_presented() and not ui.is_menu_dialog(content):
		ui.menu.close()
	close_frame(false)
	_return_focus = back
	_valid = valid
	if valid.is_valid() and not valid.call():
		_valid = Callable()
		return
	_content = content
	_frame_content = content
	_host = content as InteractionPanel if content == ui.interaction_panel else null
	_return_parent = content.get_parent()
	_unbox(content)
	content.reparent(mount, false)
	content.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size = Vector2.ZERO
	content.show()
	set_badge("", -1)
	set_title(title)
	close_button.text = "关闭"
	if content is QuestionSlip:
		(content as QuestionSlip).unfold(frame, title)
		_frame_layout.scroll.scroll_vertical = 0
		_apply_frame_width()
	frame.show()
	barrier.show()
	_dress_frame()
	if _host != null:
		_host.show_look(true)
		_apply_frame_width()
	elif content == room:
		_apply_frame_width()
		room.unfold()
	ui.panel_opened()
	ui.quarantine_movement()
	_frame_layout.restyle_dynamic_content()
	focus_content()


## The popup, observation note and standalone questions supply their own paper and heading.
func _dress_frame() -> void:
	var bare: bool = _host != null or _frame_content == room or _frame_content is QuestionSlip
	frame.theme_type_variation = &"BarePanel" if bare else &"MenuWindow"
	_heading_row.visible = not bare
	_heading_rule.visible = not bare
	barrier.queue_redraw()


func _shade_note() -> void:
	if _frame_content is QuestionSlip:
		barrier.draw_rect(Rect2(Vector2.ZERO, barrier.size), Color("190f09", 0.49))
	elif _frame_content == room:
		barrier.draw_rect(Rect2(Vector2.ZERO, barrier.size), Color("1a1009", 0.14))


func _dismiss_requested() -> void:
	if _frame_content == room:
		room.fold()
	else:
		ui.dismiss_current_panel()


## `content` becomes the popup's page (its right column), replacing the page before.
func _open_page(title: String, content: Control, valid: Callable) -> void:
	if valid.is_valid() and not valid.call():
		return
	_close_page()
	_page = content
	_page_valid = valid
	_page_parent = content.get_parent()
	_content = content
	_unbox(content)
	content.reparent(_host.page_mount(), false)
	content.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size = Vector2.ZERO
	content.show()
	if content.has_method(&"hosted_in_popup"):
		content.call(&"hosted_in_popup", true)
	# What the page keeps under its lines (its sum, its confirm) stands at the paper's foot.
	if content.has_method(&"page_foot"):
		_page_foot = content.call(&"page_foot") as Control
		if _page_foot != null:
			_page_foot.reparent(_host.foot_mount(), false)
	# A page that keeps itself within the paper says so (page_scrolls(): a master's tiles).
	_host.show_page(page_heading(title, _title), not content.has_method(&"page_scrolls") or bool(content.call(&"page_scrolls")))
	# 关闭 (B) goes back to 查看 first.
	close_button.text = "返回"
	ui.panel_opened()
	if content.has_method(&"page_room"):
		_apply_frame_width()
	_frame_layout.restyle_dynamic_content()
	_host.dress_page()
	focus_content()


## Keys and pad start on the panel's first button (its own focus_default() when it has
## one: a question's 取消), else on 关闭; never inside a text box (typing would start, and
## take Esc).
func focus_content() -> void:
	if not frame.visible or not is_instance_valid(_content):
		return
	if _content.has_method(&"focus_default"):
		_content.call(&"focus_default")
	elif not FocusNav.give(FocusNav.first_focusable(_content, true)):
		close_button.grab_focus()


## Closes what shows on top: the popup's page (back to its 查看), else the frame.
## `restore`: the focus goes back where it was before.
func close_panel(restore: bool = true) -> void:
	if _page != null and hosting():
		close_page(restore)
	else:
		close_frame(restore)


## The popup's page closes: its 查看 shows again, the focus on the row that opened the page.
## The page of a place that does one thing is all its popup shows: the popup closes with it.
## The page on the popup's paper stands as its newcomer hint tells it. A page says otherwise with
## page_tip_due() (a master's 请教 page that teaches the player nothing).
func page_tip_due() -> bool:
	return not is_instance_valid(_page) or not _page.has_method(&"page_tip_due") or bool(_page.call(&"page_tip_due"))


func close_page(restore: bool = true) -> void:
	if _page == null:
		return
	if _host != null and _host.single:
		close_frame(restore)
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	var lost: bool = focused != null and _page.is_ancestor_of(focused)
	if lost:
		focused.release_focus()
	var row: String = _host.current()
	_close_page()
	close_button.text = "关闭"
	_host.show_look()
	ui.panel_opened()
	_frame_layout.restyle_dynamic_content()
	if restore or lost:
		_host.focus_row(row)


func _close_page() -> void:
	var content: Control = _page
	var destination: Node = _page_parent
	# Its foot goes back under it first.
	if is_instance_valid(_page_foot):
		PaperTheme.undress(_page_foot)
		if is_instance_valid(content):
			_page_foot.reparent(content, false)
	_page_foot = null
	if is_instance_valid(content) and content.has_method(&"hosted_in_popup"):
		content.call(&"hosted_in_popup", false)
	if is_instance_valid(content):
		# What the paper wrote in ink has its own colours again.
		PaperTheme.undress(content)
	_page = null
	_page_parent = null
	if is_instance_valid(content) and content.has_method(&"page_room"):
		_apply_frame_width()
	_page_valid = Callable()
	_content = _frame_content
	if is_instance_valid(content):
		content.hide()
		if is_instance_valid(destination):
			content.reparent(destination, false)


## The frame closes with whatever it shows (the popup and its page).
## `restore`: the focus goes back where it was before the panel opened.
func close_frame(restore: bool = true) -> void:
	if not is_instance_valid(frame) or not frame.visible:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and frame.is_ancestor_of(focused):
		focused.release_focus()
	_close_page()
	var back: Control = FocusNav.held(_return_focus)
	_return_focus = null
	var content: Control = _content
	var destination: Node = _return_parent
	var hosted: bool = _host != null
	if content == room:
		room.stop()
	_content = null
	_frame_content = null
	_host = null
	_return_parent = null
	_valid = Callable()
	frame.hide()
	if content is QuestionSlip:
		(content as QuestionSlip).stop()
	barrier.hide()
	set_badge("", -1)
	close_button.text = "关闭"
	ui.refresh_toasts()
	if is_instance_valid(content):
		content.hide()
		if is_instance_valid(destination):
			content.reparent(destination, false)
	_dress_frame()
	if hosted or content == room or content is QuestionSlip:
		_apply_frame_width()
	ui.quarantine_movement()
	if restore and not FocusNav.give(back):
		ui.refocus()


func _focus_outside_frame() -> WeakRef:
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return null if focused == null or frame.is_ancestor_of(focused) else weakref(focused)


## The menu covers the HUD: its questions (请确认, 游识) show above it, in its layer.
func lift_frame(over: Control) -> void:
	if barrier.get_parent() == over:
		return
	barrier.reparent(over, false)
	frame.reparent(over, false)
	_frame_layout.raised = true


func lower_frame() -> void:
	if barrier.get_parent() == _frame_home:
		return
	barrier.reparent(_frame_home, false)
	frame.reparent(_frame_home, false)
	# Under the toasts again, as built.
	_frame_home.move_child(barrier, toasts.get_index())
	_frame_home.move_child(frame, toasts.get_index())
	_frame_layout.raised = false


## A page that no longer holds goes back to 查看; a frame whose content no longer holds closes.
func validate_open_panel() -> void:
	if not frame.visible:
		return
	if _page != null and (not is_instance_valid(_page) or not _page.visible or (_page_valid.is_valid() and not _page_valid.call())):
		close_page()
	if not is_instance_valid(_frame_content) or not _frame_content.visible or (_valid.is_valid() and not _valid.call()):
		close_frame()


func refresh_rows() -> void:
	_frame_layout.restyle_dynamic_content()
	if _host != null:
		# A page's rows made anew: their colours in ink again.
		_host.dress_page()


## One row of `waits`: [line, bar, 继续 button] (the button hidden until it can hurry).
func wait_row(hurry: Callable) -> Array:
	var row := VBoxContainer.new()
	row.name = "Wait"
	row.add_theme_constant_override("separation", 3)
	var line := HBoxContainer.new()
	line.name = "Line"
	line.add_theme_constant_override("separation", 8)
	row.add_child(line)
	var text := _label(line, "Text")
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_TEXT_SIZE))
	text.add_theme_color_override("font_color", HudArt.RED)
	var button: Button = _button(line, "Hurry", "继续", hurry)
	button.theme_type_variation = &"ChipButton"
	button.custom_minimum_size = Vector2(64, 30)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.focus_mode = Control.FOCUS_NONE
	InputGlyphs.decorate(button, &"ui_accept")
	button.hide()
	var progress := ProgressBar.new()
	progress.name = "Bar"
	progress.show_percentage = false
	progress.custom_minimum_size.y = 4
	progress.max_value = 1.0
	progress.step = 0.0
	GameTheme.dress_bar(progress, CONDITION_COLOR)
	row.add_child(progress)
	waits.add_child(row)
	return [text, progress, button]


## The status card's look (界面微调, owner 2026-11-07: it took too much of the view).
const CARD_WIDTH: float = 400.0
## Touch rows keep five 64 px buttons on one line.
const CARD_WIDTH_TOUCH: float = 480.0
## 切至左侧 and 菜单 on the card's header.
const HUD_CHIP_HEIGHT: float = 30.0
## The least height the card keeps above the movement pad (name, bars, navigation row).
const BAR_MIN_ABOVE_PAD: float = 200.0
const TOAST_WIDTH: float = 440.0
const NAME_COLOR: Color = UiPalette.BONE
const MUTED_COLOR: Color = UiPalette.MUTED
const ACCENT_COLOR: Color = UiPalette.GOLD
## The card's lines under the bars (界面重做 3: the body face, a size down).
const HUD_TEXT_SIZE: int = 15
const HUD_SMALL_SIZE: int = 14
const CONDITION_COLOR: Color = Color(0.95, 0.68, 0.42)


## One of 精/气/神: its name and number over a thin bar. Returns [bar, number].
func _stat(parent: Node, node_name: String, caption: String, key: StringName, stretch: float) -> Array:
	var color: Color = BattleHudPaint.bar_colour(key)
	var column := VBoxContainer.new()
	column.name = node_name
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = stretch
	column.add_theme_constant_override("separation", 1)
	parent.add_child(column)
	var line := HBoxContainer.new()
	line.name = "Line"
	column.add_child(line)
	var name_label := Label.new()
	name_label.name = "Caption"
	name_label.text = caption
	_captions.append(name_label)
	name_label.add_theme_color_override("font_color", color.lightened(0.3))
	line.add_child(name_label)
	var value := Label.new()
	value.name = "Value"
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.clip_text = false
	value.add_theme_font_size_override("font_size", GameTheme.text_size(HUD_TEXT_SIZE))
	value.add_theme_color_override("font_color", HudArt.LIGHT)
	value.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.add_child(value)
	var bar_control := ProgressBar.new()
	bar_control.name = "Bar"
	bar_control.show_percentage = false
	bar_control.custom_minimum_size.y = 11
	# Its numbers are the bar's; what is seen is the fight's own brush stroke over it.
	for style: String in ["background", "fill"]:
		bar_control.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	var stroke := VitalBar.new("Stroke", color, 0.0)
	stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stroke.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_control.add_child(stroke)
	column.add_child(bar_control)
	return [bar_control, value]


func _label(parent: Node, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _button(parent: Node, node_name: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(80, 40)
	if action.is_valid():
		button.pressed.connect(action)
	parent.add_child(button)
	return button


## The forecast's word beside the frame's title (`verdict` a CombatForecast.Verdict; "" or -1
## none), `line` its full sentence as the hover.
func set_badge(word: String, verdict: int, line: String = "") -> void:
	if _host != null:
		# The popup has the plate itself, at its top left.
		_host.set_badge(word, verdict, line)
	frame_badge.visible = not word.is_empty() and verdict >= 0
	if not frame_badge.visible:
		# The whole row the title's again.
		_fit_title()
		return
	frame_badge.theme_type_variation = GameTheme.verdict_plate(verdict)
	frame_badge_text.text = word
	frame_badge.tooltip_text = line
	# Once the plate has its new size.
	_fit_title.call_deferred()


## The frame's title (the frame shows as much as fits: _fit_title()).
func set_title(title: String) -> void:
	_title = title
	_fit_title()


## The title in the row's width, the plate just after its text: a title too long for both
## loses its front (fitted_title()), so the plate never covers it and the name at its end
## shows whole; the whole title is its hover then.
func _fit_title() -> void:
	if not is_instance_valid(frame_title) or not is_instance_valid(frame_badge):
		return
	var font: Font = frame_title.get_theme_font("font")
	var font_size: int = frame_title.get_theme_font_size("font_size")
	var width: Callable = func(text: String) -> float:
		return 0.0 if font == null else font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var style: StyleBox = frame_title.get_theme_stylebox("normal")
	var left: float = 0.0 if style == null else style.get_margin(SIDE_LEFT)
	var room: float = frame_title.size.x - (0.0 if style == null else style.get_minimum_size().x)
	if frame_badge.visible:
		frame_badge.reset_size()
		room -= frame_badge.size.x + BADGE_GAP
	# Not laid out yet: the whole title until it is (resized brings it back here).
	var shown: String = _title if frame_title.size.x <= 0.0 else fitted_title(_title, room, width)
	if frame_title.text != shown:
		frame_title.text = shown
	frame_title.tooltip_text = "" if shown == _title else _title
	if frame_badge.visible:
		var x: float = minf(left + width.call(shown) + BADGE_GAP, maxf(0.0, frame_title.size.x - frame_badge.size.x))
		frame_badge.position = Vector2(x, (frame_title.size.y - frame_badge.size.y) / 2.0).round()


## `title` as it fits in `room` by `width` (text → its width): whole; else its end from where
## a part begins (after a space, · or 」, or at 「), the parts before it left out whole — no …
## there, which read as letters lost (DECISIONS「标题不截名字」); else as much of its end as fits
## after …. A frame's title ends with what it is about: name.c short() puts the name last
## (天邪派第十六代弟子「镇国大将军」严廷殷 → 「镇国大将军」严廷殷).
static func fitted_title(title: String, room: float, width: Callable) -> String:
	if title.length() < 2 or width.call(title) <= room:
		return title
	var longest: String = ""
	for start: int in range(1, title.length()):
		var part: String = title.substr(start).strip_edges(true, false)
		var boundary: bool = title[start] == "「" or title[start - 1] in [" ", "·", "」"]
		if boundary and width.call(part) <= room:
			return part
		var tail: String = TITLE_CUT + part
		if longest.is_empty() and width.call(tail) <= room:
			longest = tail
	return title if longest.is_empty() else longest


## A form shown in the frame (a business, the loot, a question) has the frame for its box:
## a PanelContainer's own slab would draw a box in the box (界面重做 3).
static func _unbox(content: Control) -> void:
	if content is PanelContainer and not content.has_theme_stylebox_override("panel"):
		content.add_theme_stylebox_override("panel", StyleBoxEmpty.new())


## A page's heading in the popup, without the thing's name the frame's title has already
## ("店小二 · 购买" under 店小二 is 购买).
static func page_heading(title: String, name: String) -> String:
	var prefix: String = name + " · "
	return title.substr(prefix.length()) if not name.is_empty() and title.begins_with(prefix) and title.length() > prefix.length() else title
