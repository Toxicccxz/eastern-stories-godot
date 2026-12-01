class_name TipCoach
extends CanvasLayer

## 新手提示 (DECISIONS「新手提示」; owner 2026-12-01): teaches by doing. Each tick it reads the HUD
## for each tip's moment (TipDefinition.SHOWS_ON); the first tip not yet learned on this machine
## (NewcomerTips) whose moment has held its wait shows on a TipCard at the bottom right, one at a
## time, and goes once the player has done what it says (TipDefinition.LEARNED_BY), or is clicked.
## One that runs out (FeelDefinition.tip_seconds()) or loses its moment unlearned comes back next
## time; after TipDefinition.MAX_SHOWS such showings it counts as learned. A window closing or a
## line turning counts only when the player pressed something since the tip showed (a fight that
## shuts the popup, a line that goes on by itself, teach nothing). Nothing shows over a fight, a
## card, a question, the shell's pause, a resting player, the 切磋 summary or the epilogue; the
## world tips wait for nothing else to be open. It changes no rule and holds no world time. Off
## with the setting or with tip_ms 0 (suites).

## Over the menu window (GameMenu.LAYER), under the focus pause.
const LAYER: int = 65
## The screen's edge to the card (logical pixels).
const MARGIN: float = 16.0
## A walk this long (map units) is a walk.
const MOVED_DISTANCE: float = 48.0

var _ui: SharedGameplayUI
var _card: TipCard
## The tip shown now, or null.
var _current: TipDefinition
var _shown_for: float = 0.0
## How long each tip's moment has held (seconds), by id.
var _held: Dictionary[StringName, float] = {}
## Showings that ran out unlearned in this run, by id.
var _shows: Dictionary[StringName, int] = {}
## What the HUD was as the tip showed (to tell what the player has done since).
var _from_position := Vector2.INF
var _from_line: String = ""
var _from_tab: int = -1
## The player pressed a key, a button or the mouse since the tip showed.
var _acted: bool = false
## How many tips were learned last tick: fewer now is 重新提示, and the run's showings start over.
var _learned_count: int = 0


func configure(ui: SharedGameplayUI) -> void:
	_ui = ui


func _ready() -> void:
	name = "TipCoach"
	layer = LAYER
	_card = TipCard.new()
	_card.theme = GameTheme.shared()
	_card.visible = false
	_card.dismissed.connect(_on_dismissed)
	add_child(_card)


## The tip shown now ("" for none; tests).
func shown_tip() -> StringName:
	return &"" if _current == null else _current.tip_id


## Where the card is on the screen (tests).
func card_rect() -> Rect2:
	return _card.get_global_rect()


## The shown tip as read (TipCard.shown_text(); tests).
func shown_text() -> String:
	return "" if _current == null else _card.shown_text()


func _process(delta: float) -> void:
	if _ui == null or GameContent.catalog().pacing().feel.tip_seconds <= 0.0 or not NewcomerTips.shown:
		_put_away(false)
		return
	if _ui.focus_paused():
		return
	if NewcomerTips.learned.size() < _learned_count:
		_shows.clear()
	_learned_count = NewcomerTips.learned.size()
	if _current != null:
		_follow(delta)
		return
	if _blocked():
		_held.clear()
		return
	for tip: TipDefinition in GameContent.catalog().tips():
		if NewcomerTips.is_learned(tip.tip_id):
			continue
		if not tip.after.is_empty() and not NewcomerTips.is_learned(tip.after):
			continue
		if not _moment(tip.shows_on):
			_held.erase(tip.tip_id)
			continue
		_held[tip.tip_id] = _held.get(tip.tip_id, 0.0) + delta
		if _held[tip.tip_id] >= tip.wait_seconds:
			_show(tip)
			return


func _follow(delta: float) -> void:
	# A fight, a card, the pause first: what they shut was not the player's doing.
	if _blocked():
		_put_away(true)
		return
	if _learned_now(_current):
		_learn()
		return
	if not _moment(_current.shows_on):
		_put_away(true)
		return
	_shown_for += delta
	if _shown_for >= GameContent.catalog().pacing().feel.tip_seconds:
		if _current.learned_by == &"read":
			_learn()
		else:
			_put_away(true)
		return
	_place()


func _show(tip: TipDefinition) -> void:
	_current = tip
	_shown_for = 0.0
	_held.clear()
	var body: WorldCharacterBody2D = _player_body()
	_from_position = Vector2.INF if body == null else body.global_position
	_from_line = _ui.dialogue_box.line() if _ui.dialogue_box.is_open() else ""
	_from_tab = _ui.menu.current_tab()
	_acted = false
	_card.custom_minimum_size = Vector2(440.0 if style == Style.BANNER else TipCard.WIDTH, 0.0)
	_card.show_text(tr(tip.hint))
	# Unseen for its first frame: a wrapping line has no height until laid out (_place() then).
	_card.modulate.a = 0.0
	_card.visible = true
	_place()


func _learn() -> void:
	NewcomerTips.learn(_current.tip_id)
	_put_away(false)


## The tip goes; `counted`: a showing that ran out or lost its moment unlearned (the last of
## MAX_SHOWS of them counts as learned: it does not come back every time the game starts).
func _put_away(counted: bool) -> void:
	if _current != null and counted:
		_shows[_current.tip_id] = _shows.get(_current.tip_id, 0) + 1
		if _shows[_current.tip_id] >= TipDefinition.MAX_SHOWS:
			NewcomerTips.learn(_current.tip_id)
	_current = null
	_held.clear()
	if _card != null:
		_card.visible = false


func _on_dismissed() -> void:
	if _current != null:
		_learn()


func _input(event: InputEvent) -> void:
	if _current == null or event.is_echo():
		return
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch) and event.is_pressed():
		_acted = true


## The bottom right; over the dialogue box (and the speaker's bust on it) while it shows.
func _place() -> void:
	var view: Vector2 = _card.get_viewport_rect().size
	_card.reset_size()
	match style:
		Style.BESIDE:
			_place_beside(view)
		Style.BANNER:
			_place_banner(view)
		_:
			var foot: float = view.y - MARGIN
			if _ui.dialogue_box.is_open():
				foot = minf(foot, _ui.dialogue_box.right_top() - MARGIN)
			_card.position = Vector2(view.x - _card.size.x - MARGIN, foot - _card.size.y)
	if _shown_for > 0.0:
		_card.modulate.a = 1.0
	# Over a window (the menu's corner, the popup) a click goes to the window, not the card.
	_card.mouse_filter = Control.MOUSE_FILTER_STOP if _free() else Control.MOUSE_FILTER_IGNORE


## DEV-ONLY variants for the owner to pick from (videos); the two not picked go.
enum Style { CORNER, BESIDE, BANNER }
static var style: int = Style.CORNER


## Beside the player's head, following them; over a window (the menu, the popup, the box) the corner.
func _place_beside(view: Vector2) -> void:
	var body: WorldCharacterBody2D = _player_body()
	var map: WorldMapController = null if _ui.session() == null else _ui.session().active_map() as WorldMapController
	if body == null or map == null or not _free():
		style = Style.CORNER
		_place()
		style = Style.BESIDE
		return
	var head: Vector2 = map.screen_position(body.global_position, 70.0)
	var at := Vector2(head.x + 40.0, head.y - _card.size.y * 0.5)
	if at.x + _card.size.x > view.x - MARGIN:
		at.x = head.x - 40.0 - _card.size.x
	at.x = clampf(at.x, MARGIN, view.x - MARGIN - _card.size.x)
	at.y = clampf(at.y, MARGIN, view.y - MARGIN - _card.size.y)
	if Rect2(at, _card.size).intersects(_ui.card_rect()):
		at.y = _ui.card_rect().end.y + MARGIN
	_card.position = (_card.position.lerp(at, 0.25) if _shown_for > 0.0 else at).round()


## A slim board at the top's middle, sliding down from above as it comes.
func _place_banner(view: Vector2) -> void:
	var rise: float = clampf(_shown_for / 0.3, 0.0, 1.0)
	rise = 1.0 - pow(1.0 - rise, 3.0)
	_card.position = Vector2((view.x - _card.size.x) * 0.5, lerpf(-_card.size.y, MARGIN, rise)).round()


## Nothing shows: a fight or a load (the HUD away), the shell's pause, a card, a question, a rest,
## the 切磋 summary, the epilogue.
func _blocked() -> bool:
	if not _ui.visible or _ui.session() == null:
		return true
	if _ui.menu.in_pause_view():
		return true
	if is_instance_valid(_ui.life_overlay) and (_ui.life_overlay.card_shown() or _ui.life_overlay.is_blocking()):
		return true
	if is_instance_valid(_ui.rest_overlay) and _ui.rest_overlay.shown():
		return true
	if is_instance_valid(_ui.spar_summary) and _ui.spar_summary.shown():
		return true
	if is_instance_valid(_ui.epilogue) and _ui.epilogue.visible:
		return true
	return _ui.confirm_prompt != null and _ui.confirm_prompt.is_visible_in_tree()


## Whether the HUD is at `moment` now (TipDefinition.SHOWS_ON).
func _moment(moment: StringName) -> bool:
	match moment:
		&"start":
			return _free()
		&"person_near":
			var thing: WorldNearbyThing = _ui.nearby.target()
			return _free() and thing != null and thing.kind == WorldNearbyThing.Kind.NPC
		&"popup":
			return _ui.interaction_open() and not _ui.dialogue_box.is_open() and not _ui.menu.is_presented()
		&"asking":
			return _ui.dialogue_box.is_open() and _ui.dialogue_box.hosting() and not _ui.menu.is_presented()
		&"told":
			return _ui.dialogue_box.is_open() and not _ui.dialogue_box.hosting() and not _ui.menu.is_presented()
		&"objective":
			return _free() and (_ui.player_objective.visible or _ui.player_advice.visible)
		&"menu":
			return _ui.menu.is_presented()
	return false


## Walking about: no window, no dialogue, no scene.
func _free() -> bool:
	return not _ui.menu.is_presented() and not _ui.panel_open() and not _ui.dialogue_box.is_open() and not _ui.scene_covered()


## Whether the player has done what `tip` says since it showed (TipDefinition.LEARNED_BY).
func _learned_now(tip: TipDefinition) -> bool:
	match tip.learned_by:
		&"moved":
			var body: WorldCharacterBody2D = _player_body()
			return body != null and _from_position != Vector2.INF and body.global_position.distance_to(_from_position) >= MOVED_DISTANCE
		&"popup_opened":
			return _ui.interaction_open()
		&"popup_closed":
			return _acted and not _ui.interaction_open()
		&"asked", &"page_turned":
			var changed: bool = not _ui.dialogue_box.is_open() or _ui.dialogue_box.line() != _from_line
			if changed and not _acted and _ui.dialogue_box.is_open():
				# The line went on by itself (对白自动继续): wait for one the player turns.
				_from_line = _ui.dialogue_box.line()
			return changed and _acted
		&"menu_opened":
			return _ui.menu.is_presented() and not _ui.menu.in_pause_view()
		&"menu_closed":
			return not _ui.menu.is_presented()
		&"menu_tab":
			return _ui.menu.is_presented() and _ui.menu.current_tab() != _from_tab
	return false


func _player_body() -> WorldCharacterBody2D:
	var session: WorldSessionController = _ui.session()
	if session == null or not session.is_initialized() or session.active_map_child_count() == 0 or session.active_map() == null:
		return null
	return session.active_map().runtime_player_body()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _current != null and _card != null:
		_card.show_text(tr(_current.hint))
