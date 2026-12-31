class_name TipTargets
extends RefCounted

## Where on the screen a 新手提示's target is now (TipDefinition.TARGETS; DECISIONS「新手提示」,
## 引导步): the rectangle TipSpotlight lights and frames, and for a control target the control
## itself (a guide keeps the focus there). An empty rectangle: the target is not on the screen
## (a guide then waits for it, a board shows without a frame).

## Clear space round a figure (screen units).
const FIGURE_PAD: float = 10.0
## Clear space round a control.
const CONTROL_PAD: float = 6.0

var _ui: SharedGameplayUI
## A fight's targets are the battle panel's (新手提示 B).
var _fight: TipFight


func _init(ui: SharedGameplayUI, fight: TipFight) -> void:
	_ui = ui
	_fight = fight


## `tip`'s target on the screen, or an empty rectangle.
func rect_of(tip: TipDefinition) -> Rect2:
	if tip.in_fight():
		return Rect2() if tip.target.is_empty() else _fight.rect_of(tip.target)
	match tip.target:
		&"player":
			var map: WorldMapController = _map()
			return Rect2() if map == null else _figure(map, map.runtime_player_body().global_position).grow(FIGURE_PAD)
		&"person":
			return _person()
		&"key_word":
			var word: Rect2 = _ui.dialogue_box.lit_rect() if _ui.dialogue_box.is_open() else _ui.ask.lit_rect()
			return word.grow(CONTROL_PAD) if word.has_area() else Rect2()
	var control: Control = control_of(tip)
	if control == null or not control.is_visible_in_tree():
		return Rect2()
	var rect: Rect2 = control.get_global_rect()
	match tip.target:
		&"objective":
			# The 目标 row and the 建议 row under it, whichever show.
			rect = _around([_ui.player_objective, _ui.player_advice])
		&"vitals":
			rect = _around([_ui.player_essence, _ui.player_essence_text, _ui.player_vitality, _ui.player_vitality_text, _ui.player_spirit, _ui.player_spirit_text])
		&"arts_steps", &"arts_detail", &"arts_practice", &"arts_exercise", &"way_button":
			if tip.target in [&"arts_practice", &"arts_exercise"]:
				var plate: MartialPlate = _arts_plate(tip.target)
				rect = _around([plate.plate, plate.time])
			# The card and the page can both scroll. A clipped button is still visible in the tree.
			var parent: Control = control.get_parent_control()
			while parent != null:
				if parent.clip_contents and not parent.get_global_rect().encloses(rect):
					return Rect2()
				parent = parent.get_parent_control()
	return rect.grow(CONTROL_PAD) if rect.has_area() else Rect2()


## The rectangle round those of `controls` that show.
static func _around(controls: Array) -> Rect2:
	var rect := Rect2()
	for control: Control in controls:
		if control != null and control.is_visible_in_tree():
			rect = control.get_global_rect() if not rect.has_area() else rect.merge(control.get_global_rect())
	return rect


## The 武学 page while the menu shows it, or null.
func _arts_page() -> MartialArtsPage:
	if not _ui.menu.is_presented() or _ui.menu.current_tab() != GameMenu.Tab.MARTIAL_ARTS:
		return null
	return _ui.martial_arts_page()


## The chosen entry's plate the target `which` is about (练习's, or 打坐's on the 内力上限 card), one
## that can be pressed now; null when its card has none.
func _arts_plate(which: StringName) -> MartialPlate:
	var page: MartialArtsPage = _arts_page()
	if page == null:
		return null
	var plate: MartialPlate = page.practice if which == &"arts_practice" else page.sittings[TrainingRun.Kind.EXERCISE]
	if which != &"arts_practice" and not page.cultivation.visible:
		return null
	return plate if plate.has_plate() and not plate.plate.disabled else null


## Whether `control` is the tip's target or stands in it (a fight's tiles are no one
## container's children: the fight says which are the target's).
func holds(tip: TipDefinition, control: Control) -> bool:
	if control == null:
		return false
	if tip.in_fight():
		return not tip.target.is_empty() and _fight.holds(tip.target, control)
	var target: Control = control_of(tip)
	return target != null and (target == control or target.is_ancestor_of(control))


## The control `tip` is about, or null (a figure in the world, a target not shown now).
func control_of(tip: TipDefinition) -> Control:
	if tip.in_fight():
		return null if tip.target.is_empty() else _fight.control_of(tip.target)
	var found: Control = null
	match tip.target:
		&"popup_row":
			if _ui.interaction_open() and not _ui.interaction_panel.page_shown():
				var row: Button = _ui.interaction_panel.button_of(tip.target_key)
				found = null if row == null or row.disabled else row
		&"topics":
			# In the dialogue box, or on the interaction popup's paper (DECISIONS「交互窗口」).
			var asking: Control = _ui.ask.shown_panel()
			if asking != null:
				found = asking.find_child("Topics", true, false) as Control
				if found != null and found.get_child_count() == 0:
					found = null
		&"dialogue":
			found = _ui.dialogue_box.panel() if _ui.dialogue_box.is_open() else null
		&"objective":
			found = _ui.player_objective if _ui.player_objective.is_visible_in_tree() else _ui.player_advice
		&"menu_button":
			found = _ui.menu_button()
		&"menu_tabs":
			found = _ui.menu.tab_row() if _ui.menu.is_presented() else null
		&"way_button":
			if not _ui.quest_page.chosen_way_set():
				found = _ui.quest_page.detail.find_child("PointTheWay", true, false) as Control
		&"vitals":
			found = _ui.player_vitality
		&"page":
			found = _ui.interaction_panel.page_area() if _ui.interaction_open() else null
		&"arts_steps":
			var page: MartialArtsPage = _arts_page()
			found = page.steps_box if page != null and page.has_step_link() else null
		&"arts_detail":
			var page: MartialArtsPage = _arts_page()
			if page != null and page.compact() and not page.sheet_open() and (_arts_plate(&"arts_practice") != null or _arts_plate(&"arts_exercise") != null):
				found = page.detail_button
		&"arts_practice", &"arts_exercise":
			# On a small screen the plate isn't shown until the player opens 详情.
			var plate: MartialPlate = _arts_plate(tip.target)
			found = plate.plate if plate != null else null
	return found if found != null and found.is_visible_in_tree() else null


## The person under E / A: their figure and the prompt on them (a click on either is E).
func _person() -> Rect2:
	var map: WorldMapController = _map()
	var focus: WorldFocus = _ui.nearby.target_focus()
	if map == null or focus == null or focus.thing == null or focus.thing.kind != WorldNearbyThing.Kind.NPC or not focus.at().is_finite():
		return Rect2()
	var rect: Rect2 = _figure(map, focus.at())
	var prompt: Rect2 = _ui.focus_marker.prompt_rect()
	if prompt.has_area():
		rect = rect.merge(prompt)
	return rect.grow(FIGURE_PAD)


## A standing figure at `at` (map units) on the screen, feet to over the name.
static func _figure(map: WorldMapController, at: Vector2) -> Rect2:
	var feet: Vector2 = map.screen_position(at)
	var top: Vector2 = map.screen_position(at, WorldFocusMarker.PLAYER_HEIGHT)
	var half: float = WorldFocusMarker.PLAYER_HALF_WIDTH * map.screen_scale().x
	return Rect2(Vector2(feet.x - half, minf(top.y, feet.y)), Vector2(half * 2.0, absf(feet.y - top.y) + 4.0))


## The map the player walks now, or null.
func _map() -> WorldMapController:
	var session: WorldSessionController = _ui.session()
	if session == null or not session.is_initialized() or session.active_map_child_count() == 0:
		return null
	var map: WorldMapController = session.active_map() as WorldMapController
	return null if map == null or map.runtime_player_body() == null else map
