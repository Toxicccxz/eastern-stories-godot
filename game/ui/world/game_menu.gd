class_name GameMenu
extends CanvasLayer
## The menu window (owner, 2026-10-15; DECISIONS「菜单窗口」): one window
## with the tabs 角色, 武学, 背包, 任务, 地图, 声望, 百科 and 系统 in place of the HUD's separate
## panels. 系统 is the pause: the shell's pause state shows this window and lends it its
## pause buttons (继续, 存档, 设置, 返回主菜单) through a node of HOST_GROUP. Under the other
## tabs the tree runs (their actions need it: portable_inventory_available()) but world
## time stands still (SharedGameplayUI holds it while the menu is open, owner); a fight an
## action starts closes the menu. Without a shell (tests) 系统 opens on its own. The pages
## keep their own rules; this class only shows one page at a time.

signal tab_shown(tab: int)

enum Tab { CHARACTER, MARTIAL_ARTS, INVENTORY, JOURNAL, MAP, STANDING, CODEX, SYSTEM }

## Tab titles, in Tab order.
const TAB_TITLES: Array[String] = ["角色", "武学", "背包", "任务", "地图", "声望", "百科", "系统"]
const TAB_NODE_NAMES: Array[String] = ["CharacterTab", "ArtsTab", "InventoryTab", "JournalTab", "MapTab", "StandingTab", "CodexTab", "SystemTab"]
## The keys that open a tab directly (project.godot), in Tab order; "" none.
const TAB_ACTIONS: Array[StringName] = [&"menu_character", &"menu_martial_arts", &"menu_inventory", &"menu_journal", &"menu_map", &"", &"", &""]
## The shell's group: request_menu(Tab.SYSTEM) pauses, request_resume() resumes.
const HOST_GROUP: StringName = &"game_menu_hosts"
## Above the battle surface (50), below the shared frame's dialogs (61), the touch
## controls (90) and the shell (100).
const LAYER: int = 60
## The window's size before 统一大小 (owner 2026-12-01): kept as the least a window is.
const WINDOW_SIZE: Vector2 = Vector2(920, 600)
## Every tab takes nearly the whole screen, as 地图 did (owner 2026-12-01: 「将整个菜单放大到和
## 地图一样大小，统一起来」): what is left round it.
const MAP_MARGIN: float = 24.0
## DECISIONS「小屏菜单排法」: on a short canvas (under ApplicationShellLayout.SHORT_HEIGHT: 960×540
## at 1280×720, 1600×900 and 1080p「大」) the window takes nearly all of it and its rows close up.
const COMPACT_MARGIN: float = 4.0
## Below this canvas width the tree's two-thirds share beside the sheet cannot
## hold even four 180px columns with the paper and window margins.
const MARTIAL_SPLIT_WIDTH: float = 1280.0
## A tab with its name, and one that shows only its picture (MenuTabIcons).
const TAB_SIZE := Vector2(72, 38)
const ICON_TAB_SIZE := Vector2(44, 38)
# TRANSLATORS: the 系统 tab during a fight: the other tabs wait until it is over.
const FIGHT_HINT: String = "战斗中只能使用系统功能。"
## Meta on a page's button that shows another tab (任务's 在地图上看): B there comes back to it
## once, before it closes the menu (DECISIONS「手柄焦点区」).
const COMES_BACK: StringName = &"menu_comes_back"

var root: Control
var barrier: ColorRect
var window: PanelContainer
var tab_buttons: Array[Button] = []
## The keys or pad buttons that step through the tabs (Q / E, LB / RB), at the strip's ends.
var tab_glyphs: Array[TextureRect] = []
var close_button: Button
var _tabs: HFlowContainer
var _rows: VBoxContainer
## The tabs' names do not fit one row: pictures, and the shown page's name (fit_tabs()).
var _icons_only: bool = false
var _compact: bool = false
## The window's width and touch-sized controls, as last laid out (_reflow()).
var _width: float = 0.0
var _touch: bool = false
var pages: Array[Control] = []
## The 系统 page (DECISIONS「系统页」), and the column in it where the shell puts its pause
## buttons (继续, 存档, 读档, 设置, 返回主菜单) while it shows this window.
var system_page: SystemPage
var system_mount: VBoxContainer
var fight_hint: Label
var _page_scroll: ScrollContainer
var _page_rows: MenuMotion
var _ui: SharedGameplayUI
var _layout: ResponsivePanelLayout
var _safe: SafeAreaPresenter
var _current: int = Tab.CHARACTER
var _system_only: bool = false
var _paused_view: bool = false
## Where keys' or pad's focus goes back when the window closes (the card's list).
var _return_focus: WeakRef
## The COMES_BACK button and its tab B goes back to once (-1: none).
var _back_to: WeakRef
var _back_tab: int = -1
## Set while show_tab() asks the shell to resume: the window stays open.
var _switching: bool = false
## Frames left in which the shown page is brought back to its top (_reveal_after_layout).
var _reveal_frames: int = 0
var _reveal_tree: SceneTree
## Only a real input can cut the first opening short. Giving the page focus cannot.
var _opening_page: bool = false


func build(ui: SharedGameplayUI, character_page: Control, arts_page: Control, inventory_page: Control, journal_page: Control, map_page: Control, standing_page: Control, codex_page: Control) -> void:
	_ui = ui
	name = "GameMenu"
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	root = Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 界面重做: the window and its pages wear GameTheme (DECISIONS「界面样式」).
	root.theme = GameTheme.shared()
	add_child(root)
	barrier = ColorRect.new()
	barrier.name = "Barrier"
	barrier.color = UiPalette.SCRIM_LIGHT
	barrier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	barrier.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(barrier)
	window = PanelContainer.new()
	window.name = "Window"
	window.theme_type_variation = &"MenuWindow"
	root.add_child(window)
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 10)
	window.add_child(rows)
	_rows = rows
	var header := HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", 8)
	rows.add_child(header)
	var tabs := HFlowContainer.new()
	tabs.name = "Tabs"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(tabs)
	tab_glyphs.append(_tab_glyph(tabs, &"menu_tab_previous"))
	var group := ButtonGroup.new()
	for tab: int in TAB_TITLES.size():
		var button := Button.new()
		button.name = TAB_NODE_NAMES[tab]
		button.text = TAB_TITLES[tab]
		button.toggle_mode = true
		button.theme_type_variation = &"TabButton"
		button.button_group = group
		button.custom_minimum_size = TAB_SIZE
		# fit_tabs() sets its width: a name, or only a picture.
		button.set_meta(ResponsivePanelLayout.OWN_MINIMUM, true)
		# Clicked or switched with LB/RB, never a D-pad stop (DECISIONS「手柄焦点区」).
		button.focus_mode = Control.FOCUS_CLICK
		button.pressed.connect(_tab_pressed.bind(tab))
		tabs.add_child(button)
		tab_buttons.append(button)
	tab_glyphs.append(_tab_glyph(tabs, &"menu_tab_next"))
	_tabs = tabs
	# ResponsivePanelLayout leaves these gaps to fit_tabs().
	tabs.set_meta(&"own_separation", true)
	fit_tabs()
	close_button = Button.new()
	close_button.name = "Close"
	close_button.text = "关闭"
	close_button.theme_type_variation = &"QuietButton"
	BrushLook.dress(close_button, BrushLook.Role.QUIET, false, GameTheme.HEADER_BACK_PAD)
	close_button.custom_minimum_size = Vector2(80, 38)
	close_button.focus_mode = Control.FOCUS_CLICK # B closes on a pad.
	close_button.pressed.connect(close)
	header.add_child(close_button)
	InputGlyphs.decorate(close_button, &"ui_cancel")
	InputDevices.shared().changed.connect(_show_tab_glyphs)
	_show_tab_glyphs()
	var rule := ColorRect.new()
	rule.name = "Rule"
	rule.color = Color(UiPalette.BONE, 0.12)
	rule.custom_minimum_size.y = 2
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(rule)
	_page_scroll = ScrollContainer.new()
	_page_scroll.name = "PageScroll"
	_page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page_scroll.follow_focus = true
	_page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_scroll.add_to_group(PadSupport.SCROLL_GROUP)
	rows.add_child(_page_scroll)
	_page_rows = MenuMotion.new()
	_page_rows.name = "Pages"
	_page_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_page_scroll.add_child(_page_rows)
	# A page's edges stop the D-pad: up from its top row stays on the page.
	FocusZone.mark(_page_rows, {}, _back_to_page)
	system_page = SystemPage.new()
	system_mount = system_page.column
	fight_hint = _placeholder(FIGHT_HINT)
	fight_hint.name = "FightHint"
	system_mount.add_child(fight_hint)
	for page: Control in [character_page, arts_page, inventory_page, journal_page, map_page, standing_page, codex_page, system_page]:
		if page.get_parent() != null:
			page.reparent(_page_rows, false)
		else:
			_page_rows.add_child(page)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.hide()
		pages.append(page)
	system_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_layout = ResponsivePanelLayout.new()
	_layout.name = "WindowLayout"
	add_child(_layout)
	_layout.initialize(window)
	# Like the shared frame: the movement pad hides, Back closes the window.
	_layout.blocks_touch_gameplay = true
	_layout.dismiss_requested.connect(close)
	window.add_child(ExplorationPresentationBlocker.new())
	_attach()


func _enter_tree() -> void:
	if is_instance_valid(window):
		_attach.call_deferred()


func _exit_tree() -> void:
	_stop_revealing()
	if is_instance_valid(_safe) and _safe.metrics_changed.is_connected(_reflow):
		_safe.metrics_changed.disconnect(_reflow)
	_safe = null


func _attach() -> void:
	if not is_inside_tree() or not is_instance_valid(window):
		return
	_safe = SafeAreaPresenter.find_or_create(self)
	if not _safe.metrics_changed.is_connected(_reflow):
		_safe.metrics_changed.connect(_reflow)
	_reflow(_safe.current_metrics())


## The window keeps one size whatever the tab: nearly the whole safe area (centred); touch
## screens keep the top strip for the pause button while it is there (not with a gamepad), as
## the shared frame does.
func _reflow(metrics: SafeAreaMetrics) -> void:
	if metrics == null:
		return
	var area: Rect2 = metrics.content_rect()
	if metrics.touch_controls():
		area.position.y += 72
		area.size.y = maxf(1, area.size.y - 72)
	_compact = area.size.y < ApplicationShellLayout.SHORT_HEIGHT
	var margin: float = COMPACT_MARGIN if _compact else MAP_MARGIN
	var wanted: Vector2 = area.size - Vector2(margin, margin) * 2.0
	var size := Vector2(minf(wanted.x, area.size.x), minf(wanted.y, area.size.y))
	_layout.apply(metrics, Rect2(area.position + (area.size - size) / 2.0, size), false, size.x)
	_width = size.x
	_touch = metrics.touch_sized()
	_rows.add_theme_constant_override("separation", 6 if _compact else 10)
	for page: Control in pages:
		if page.has_method(&"set_compact"):
			var narrow_chart: bool = page is MartialArtsPage and metrics.safe_rect().size.x < MARTIAL_SPLIT_WIDTH
			page.call(&"set_compact", _compact or narrow_chart)
	fit_tabs()


# --- opening and closing ---


## The player asks for the menu on `tab` (-1: the last one). 系统 is the pause: it goes
## through the shell, which pauses the tree and calls begin_pause_view(); the other tabs
## open at once (world time held, the tree running).
func open(tab: int = -1) -> void:
	fit_tabs()
	var wanted: int = _current if tab < 0 else tab
	if wanted == Tab.SYSTEM and not _paused_view:
		var host: Node = _host()
		if host != null:
			host.request_menu(Tab.SYSTEM)
			return
	present(wanted)


## The player closes the menu: from 系统 the shell resumes the world (and calls
## end_pause_view()), else it just closes.
func close() -> void:
	var host: Node = _host()
	if _paused_view and host != null:
		host.request_resume()
	else:
		dismiss()


## Shows the window on `tab` (-1: the last one).
func present(tab: int = -1) -> void:
	var first: bool = not visible
	if first:
		var focused: Control = root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
		_return_focus = null if focused == null or root.is_ancestor_of(focused) else weakref(focused)
	visible = true
	if first:
		_fade_in()
	if first and _ui != null:
		_ui.menu_presented()
	show_tab(_current if tab < 0 else tab)


var _fade: Tween


## The window fades in over the feel's menu_fade_ms (DECISIONS「手感」); it takes its keys
## and holds world time from the first frame, and closes at once so the player walks on.
func _fade_in() -> void:
	_finish_fade()
	var seconds: float = GameContent.catalog().pacing().feel.menu_fade_seconds
	if seconds <= 0.0:
		return
	root.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(root, "modulate:a", 1.0, seconds)


func _finish_fade() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = null
	root.modulate.a = 1.0


func dismiss() -> void:
	_dismiss(false)


## `from_pause`: the shell resumed the world; held input is the shell's to release.
func _dismiss(from_pause: bool) -> void:
	if not visible:
		return
	var focused: Control = root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
	if focused != null and root.is_ancestor_of(focused):
		focused.release_focus()
	visible = false
	_finish_fade()
	_page_rows.cancel_turn()
	_stop_revealing()
	_system_only = false
	_hide_pages()
	if _ui != null:
		_ui.menu_dismissed(from_pause)
	var back: Control = FocusNav.held(_return_focus)
	_return_focus = null
	FocusNav.give(back)


## The shell paused the world for 系统 (Esc, or the 系统 tab). `system_only`: during a
## fight only 系统 is shown, as the pause menu was the only thing there before.
func begin_pause_view(system_only: bool) -> void:
	_paused_view = true
	_system_only = system_only
	# A question asked over a gameplay tab is dropped: nothing is done in the pause.
	if visible and _ui != null:
		_ui._presentation_layout.close_frame()
	present(Tab.SYSTEM)


## The shell resumed the world: the menu closes, unless the player left 系统 for another
## tab (show_tab()).
func end_pause_view() -> void:
	_paused_view = false
	_system_only = false
	if not _switching:
		_dismiss(true)


## Whether the shell's pause shows this window (its buttons are on 系统).
func in_pause_view() -> bool:
	return _paused_view


## The tabs' gap for the shown language (English words are wider than two characters, so its
## tabs sit closer), and what they show: their names while those fit one row beside 关闭, else
## their pictures with only the shown page's name (DECISIONS「小屏菜单排法」: never a second row,
## never a row that scrolls).
func fit_tabs() -> void:
	if _tabs == null:
		return
	_tabs.add_theme_constant_override("h_separation", 8 if MessageGrammar.shows_chinese() else 0)
	_icons_only = not _names_fit()
	var height: float = maxf(64.0, TAB_SIZE.y) if _touch else TAB_SIZE.y
	for tab: int in tab_buttons.size():
		var button: Button = tab_buttons[tab]
		var named: bool = not _icons_only or tab == _current
		button.icon = MenuTabIcons.texture(tab) if _icons_only else null
		button.text = TAB_TITLES[tab] if named else ""
		button.tooltip_text = "" if named else TAB_TITLES[tab]
		var width: float = TAB_SIZE.x if named else ICON_TAB_SIZE.x
		button.custom_minimum_size = Vector2(maxf(64.0, width) if _touch else width, height)


## Whether the tabs show pictures in place of their names (the shown page keeps its name).
func icons_only() -> bool:
	return _icons_only


## The room the tabs have in the window as last laid out, and whether their names fit it.
func _names_fit() -> bool:
	if _width <= 0.0 or not is_instance_valid(window):
		return true
	var room: float = _width - window.get_theme_stylebox("panel").get_minimum_size().x - close_button.get_combined_minimum_size().x - 8.0
	return names_width() <= room


## The width of the row with every tab's name on it.
func names_width() -> float:
	var gap: float = _tabs.get_theme_constant("h_separation")
	var sample: Button = tab_buttons[0]
	var font: Font = sample.get_theme_font("font")
	var font_size: int = sample.get_theme_font_size("font_size")
	var pad: float = sample.get_theme_stylebox("normal").get_minimum_size().x
	var floor_width: float = maxf(64.0, TAB_SIZE.x) if _touch else TAB_SIZE.x
	var total: float = 0.0
	var count: int = 0
	for tab: int in tab_buttons.size():
		if not tab_available(tab) or (_system_only and tab != Tab.SYSTEM):
			continue
		total += maxf(floor_width, ceilf(font.get_string_size(tr(TAB_TITLES[tab]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + pad))
		count += 1
	for glyph: TextureRect in tab_glyphs:
		if glyph.visible:
			total += glyph.get_combined_minimum_size().x
			count += 1
	return total + gap * maxi(0, count - 1)


func is_presented() -> bool:
	return visible


func current_tab() -> int:
	return _current


func system_only() -> bool:
	return _system_only


## Whether `tab` is there: 地图 is the pacing's (PacingDefinition.map_page).
static func tab_available(tab: int) -> bool:
	return tab != Tab.MAP or GameContent.catalog().pacing().map_page


## Clicking the lit tab leaves the current selection and any work on the page alone.
func _tab_pressed(tab: int) -> void:
	if tab != _current:
		show_tab(tab)
	else:
		focus_page()


## `from_button`: the focused COMES_BACK button itself asked for it (B comes back once); any
## other switch (LB/RB, a tab key or click, opening the menu) drops the way back.
func show_tab(tab: int, from_button: bool = false, seconds: float = MenuMotion.TURN_SECONDS) -> void:
	if tab < 0 or tab >= pages.size() or not tab_available(tab):
		return
	if not from_button:
		_back_to = null
		_back_tab = -1
	if _system_only:
		tab = Tab.SYSTEM
	var host: Node = _host()
	if visible and host != null:
		if _paused_view and tab != Tab.SYSTEM:
			# Leaving 系统: the world runs again under the other tabs.
			_switching = true
			var resumed: bool = host.request_resume()
			_switching = false
			if not resumed:
				_press_current()
				return
		elif not _paused_view and tab == Tab.SYSTEM:
			# 系统 pauses the world: the shell comes back through begin_pause_view().
			if not host.request_menu(Tab.SYSTEM):
				_press_current()
			return
	var focused: Control = root.get_viewport().gui_get_focus_owner() if from_button and visible and root.is_inside_tree() else null
	var comes_back: bool = focused != null and focused.has_meta(COMES_BACK) and tab != _current
	_back_to = weakref(focused) if comes_back else null
	_back_tab = _current if comes_back else -1
	var previous: int = _current
	var turning: bool = pages[previous].visible
	_current = tab
	if not visible:
		return
	_hide_pages()
	for index: int in tab_buttons.size():
		tab_buttons[index].set_pressed_no_signal(index == tab)
		tab_buttons[index].visible = tab_available(index) and (not _system_only or index == Tab.SYSTEM)
	fight_hint.visible = _system_only
	fit_tabs()
	if turning:
		_finish_fade()
		_page_rows.begin_turn()
	var direction: int = signi(tab - previous)
	if absi(tab - previous) == pages.size() - 1:
		direction = -direction
	BrushBox.hand_of(tab_buttons[tab]).direction = direction if turning else 0
	pages[tab].show()
	_page_scroll.scroll_vertical = 0
	if _ui != null:
		_ui.menu_tab_shown(tab)
	_opening_page = not turning
	if turning:
		_page_rows.finish_turn(seconds)
	_layout.restyle_dynamic_content()
	_focus_page_later.call_deferred()
	tab_shown.emit(tab)


## Keys and pad start on the page's first control (a 背包 row, a 武学 button, a 百科
## section, 继续) or where the page says (任务: the row of what is chosen), or on its tab when
## the page has none.
func focus_page() -> void:
	if not visible or _current < 0 or _current >= pages.size():
		return
	var page: Control = pages[_current]
	# A page may say where it starts (百科: the section or the entry it shows).
	var target: Control = page.call(&"focus_target") if page.has_method(&"focus_target") else FocusNav.first_focusable(page)
	if not FocusNav.give(target):
		FocusNav.give(tab_buttons[_current])


## After the page filled its rows; a question over the menu keeps the focus.
func _focus_page_later() -> void:
	if not visible or not root.is_inside_tree():
		return
	_reveal_frames = 2
	if not get_tree().process_frame.is_connected(_reveal_after_layout):
		get_tree().process_frame.connect(_reveal_after_layout)
		_reveal_tree = get_tree()
	var focused: Control = root.get_viewport().gui_get_focus_owner()
	if focused != null and focused.is_visible_in_tree() and (pages[_current].is_ancestor_of(focused) or (_ui != null and _ui._presentation_layout.frame.is_ancestor_of(focused))):
		return
	focus_page()


## The first time the window shows, its page is sorted at a narrow width after the focus
## landed, so the scroll that followed the focus ends up past the top and clips the first
## row (project review, 2026-10-17). On the next two frames, once laid out: back to the
## top, and the focused control shown again (a 百科 entry further down).
func _reveal_after_layout() -> void:
	_reveal_frames -= 1
	if _reveal_frames <= 0:
		_stop_revealing()
	if not visible or not is_inside_tree() or not root.is_inside_tree() or not is_instance_valid(_page_scroll):
		return
	_page_scroll.scroll_vertical = 0
	var focused: Control = root.get_viewport().gui_get_focus_owner()
	if focused != null and _page_scroll.is_ancestor_of(focused):
		_page_scroll.ensure_control_visible(focused)


func _stop_revealing() -> void:
	if _reveal_tree != null and _reveal_tree.process_frame.is_connected(_reveal_after_layout):
		_reveal_tree.process_frame.disconnect(_reveal_after_layout)
	_reveal_tree = null


## The row of tabs (TipTargets).
func tab_row() -> Control:
	return _tabs


## B on a tab a COMES_BACK button showed: that tab again, on that button (where its page starts
## when it was rebuilt meanwhile); null when there is no way back (B closes the menu).
func _back_to_page() -> Control:
	var to: Control = FocusNav.held(_back_to)
	var tab: int = _back_tab
	_back_to = null
	_back_tab = -1
	if tab < 0 or tab == _current:
		return null
	show_tab(tab, false, MenuMotion.BACK_SECONDS)
	if _current != tab:
		return null
	if FocusNav.can_focus(to):
		return to
	var page: Control = pages[tab]
	return page.call(&"focus_target") if page.has_method(&"focus_target") else FocusNav.first_focusable(page)


## The tab buttons show the shown tab (a refused switch leaves the pressed one wrong).
func _press_current() -> void:
	for index: int in tab_buttons.size():
		tab_buttons[index].set_pressed_no_signal(index == _current)


## The next or previous tab, wrapping (Q / E).
func step_tab(direction: int) -> void:
	if _system_only:
		return
	var tab: int = posmod(_current + direction, pages.size())
	if not tab_available(tab):
		tab = posmod(tab + direction, pages.size())
	show_tab(tab)


## Refits the window after a page changed its rows.
func refresh_rows() -> void:
	_layout.restyle_dynamic_content()


func _hide_pages() -> void:
	for page: Control in pages:
		page.hide()
	if _ui != null:
		_ui.menu_pages_hidden()


func _host() -> Node:
	if not is_inside_tree():
		return null
	var host: Node = get_tree().get_first_node_in_group(HOST_GROUP)
	return host if host != null and host.has_method(&"request_menu") else null


## Let the incoming press reach the controls at their resting positions. The
## press still belongs to the GUI, including a click while the paper is unrolling.
func _input(event: InputEvent) -> void:
	if not visible or not _opening_page or not event.is_pressed():
		return
	var navigating: bool = event is InputEventMouseButton or event is InputEventScreenTouch
	for action: StringName in PadSupport.DIRECTIONS + [&"ui_accept", &"ui_focus_next", &"ui_focus_prev"]:
		if event.is_action_pressed(action):
			navigating = true
			break
	if not navigating:
		return
	_opening_page = false
	_finish_fade()
	var page: Control = pages[_current]
	if page.has_method(&"finish_opening"):
		page.call(&"finish_opening")


## Q / E (LB / RB) switch tabs; a tab's key opens it, or closes the menu when it is
## showing; M (Start) closes it. A question over the menu takes its own keys.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or event.is_echo() or not event.is_pressed():
		return
	if _ui != null and _ui._presentation_layout.frame.visible:
		return
	if event.is_action_pressed(&"menu_open"):
		close()
	elif event.is_action_pressed(&"menu_tab_previous"):
		step_tab(-1)
	elif event.is_action_pressed(&"menu_tab_next"):
		step_tab(1)
	else:
		var tab: int = tab_for_event(event)
		if tab < 0 or not tab_available(tab):
			return
		if _system_only:
			pass # A fight's pause: only Esc / 继续 go back to it.
		elif tab == _current:
			close()
		else:
			show_tab(tab)
	get_viewport().set_input_as_handled()


## The tab whose key `event` presses, else -1.
static func tab_for_event(event: InputEvent) -> int:
	for tab: int in TAB_ACTIONS.size():
		if not TAB_ACTIONS[tab].is_empty() and event.is_action_pressed(TAB_ACTIONS[tab]):
			return tab
	return -1


func _tab_glyph(parent: Node, action: StringName) -> TextureRect:
	var glyph := TextureRect.new()
	glyph.name = "TabGlyph"
	glyph.texture = InputGlyphTexture.new(action)
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(glyph)
	return glyph


## Touch has no tab keys: the strip's glyphs go (and their room).
func _show_tab_glyphs() -> void:
	for glyph: TextureRect in tab_glyphs:
		glyph.visible = (glyph.texture as InputGlyphTexture).has_glyph()
	if not tab_buttons.is_empty() and close_button != null:
		fit_tabs()


## Another language: other names, another fit.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _tabs != null and close_button != null:
		fit_tabs.call_deferred()


func _placeholder(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.theme_type_variation = &"MutedLabel"
	return label
