class_name TipCoach
extends CanvasLayer

## 新手提示 (DECISIONS「新手提示」; owner 2026-12-01): teaches by doing. Each tick it reads the HUD
## for each tip's moment (TipDefinition.SHOWS_ON); the first tip not yet learned on this machine
## (NewcomerTips) whose moment has held its wait shows on a TipCard at the bottom right, one at a
## time, and goes once the player has done what it says (TipDefinition.LEARNED_BY), or is clicked.
## One that runs out (FeelDefinition.tip_seconds()) or loses its moment unlearned comes back next
## time; after TipDefinition.MAX_SHOWS such showings it counts as learned. A window closing or a
## line turning counts only when the player pressed something since the tip showed (a fight that
## shuts the popup, a line that goes on by itself, teach nothing). Nothing shows over a card, a
## question, the shell's pause, a resting player, the 切磋 summary or the epilogue; the world
## tips wait for nothing else to be open, and over a fight only the fight's own tips show
## (新手提示 B, TipFight: the first fight's coach — the steps at the first move choice — and its
## boards, which stand over the battle panel's foot). The one tip over a question is 拜师's
## (新手提示 C, the `page_asks` moment: read before the choice); C's others are boards on the
## popup's pages, the 武学 page and what the player's own state brings (TipWorld). It changes no
## rule. Off with the setting or with tip_ms 0 (suites).
##
## 引导步 (owner 2026-12-03: the boards were 不明显; 适当夺取控制权，可以长按跳过): a tip of the
## `guide` style holds the game while it shows. World time stands still (GUIDE_HOLD), the screen
## dims but for its target (TipSpotlight, TipTargets), its line stands as a banner across the
## screen's lower middle (owner 2026-12-03, of three looks: 「下方横幅」; at the top when the
## target is down there; in a fight the other way round, off the battle panel's buttons), and
## only what the step asks for passes: the actions it `allows` and a
## click on the target; any other press makes the frame shake. It stays, with no time limit,
## until the player has done it. Holding the cancel key or button (or the plate, TipSkipChip) for
## FeelDefinition.guide_skip_seconds skips this one step, which then counts as learned. The pause
## stays in reach: Esc tapped, a pad's Back, the touch Ⅱ open 系统 as ever (the step comes back
## after it), and under the focus pause the coach hears nothing. A board with a target has the
## target framed, nothing more; a step whose moment comes while a board shows takes its place
## (the board comes back, that showing not counted). A step and a growth scroll (GrowthMoments)
## take turns: the dim would lie over the scroll as it is read.

## Over the menu window (GameMenu.LAYER), under the focus pause.
const LAYER: int = 65
## The screen's edge to the card (logical pixels).
const MARGIN: float = 16.0
## A walk this long (map units) is a walk.
const MOVED_DISTANCE: float = 48.0
## Seconds from the last growth scroll's going to a guide's step.
const AFTER_SCROLL: float = 0.4
## A guide holds world time under this name.
const GUIDE_HOLD: StringName = &"guide"
## Held, it skips the guide's step (Esc, a pad's B).
const SKIP_ACTION: StringName = &"ui_cancel"
## The shell's pause (Esc too, which is also the skip: tapped it pauses, held it skips).
const PAUSE_ACTION: StringName = &"pause_game"
## An Esc let go within this share of the skip's hold was a tap.
const TAP_SHARE: float = 0.5
## The confirm: with `keeps_focus` it passes only on the target.
const CONFIRMS: Array[StringName] = [&"interact", &"ui_accept"]
const DIRECTIONS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right"]
## A guide's banner and its plate keep this clear of its target.
const CARD_GAP: float = 14.0
## The banner stands this far over the screen's foot (the plate under it), or under its top.
const BANNER_FOOT: float = 64.0
const BANNER_TOP: float = 72.0

var _ui: SharedGameplayUI
var _card: TipCard
var _targets: TipTargets
var _fight: TipFight
var _world: TipWorld
var _spotlight: TipSpotlight
var _chip: TipSkipChip
## The skip is held: its key since a fresh press, seconds so far.
var _skip_down: bool = false
var _skip_held: float = 0.0
## The key that skipped is still down: it does nothing else until let go.
var _skip_spent: bool = false
## The tip shown now, or null.
var _current: TipDefinition
var _shown_for: float = 0.0
## How long each tip's moment has held (seconds), by id.
var _held: Dictionary[StringName, float] = {}
## How long no growth scroll has been up, nor about to come (seconds).
var _since_scroll: float = AFTER_SCROLL
## Time free to explore since learning to walk. A chat or a board doesn't restart the menu wait.
var _explored_for: float = 0.0
## Showings that ran out unlearned in this run, by id.
var _shows: Dictionary[StringName, int] = {}
## What the HUD was as the tip showed (to tell what the player has done since).
var _from_position := Vector2.INF
var _from_line: String = ""
var _from_tab: int = -1
var _from_ways: int = 0
var _from_moves: int = 0
var _from_choices: int = 0
var _from_lessons: int = 0
## The player pressed a key, a button or the mouse since the tip showed.
var _acted: bool = false
## The last press a guide let through was what its step asks for (not the pause).
var _asked: bool = false
## How many tips were learned last tick: fewer now is 重新提示, and the run's showings start over.
var _learned_count: int = 0
## keeps_focus: the control last focused inside the guide's target (given back when a press
## takes the focus out of it).
var _kept: WeakRef = null


func configure(ui: SharedGameplayUI) -> void:
	_ui = ui
	_fight = TipFight.new(ui)
	_world = TipWorld.new(ui)
	_targets = TipTargets.new(ui, _fight)


func _ready() -> void:
	name = "TipCoach"
	layer = LAYER
	_spotlight = TipSpotlight.new()
	add_child(_spotlight)
	_card = TipCard.new()
	_card.theme = GameTheme.shared()
	_card.visible = false
	_card.dismissed.connect(_on_dismissed)
	add_child(_card)
	_chip = TipSkipChip.new()
	_chip.theme = GameTheme.shared()
	_chip.visible = false
	add_child(_chip)


## The tip shown now ("" for none; tests).
func shown_tip() -> StringName:
	return &"" if _current == null else _current.tip_id


## Where the card is on the screen (tests).
func card_rect() -> Rect2:
	return _card.get_global_rect()


## The shown tip as read (TipCard.shown_text(); tests).
func shown_text() -> String:
	return "" if _current == null else _card.shown_text()


## A guide holds the game now.
func guiding() -> bool:
	return _current != null and _current.guided()


## A reply can give an item and advance a quest together. Leave the screen available
## for its first clue until the reader sees it, asks something else or leaves the page.
func awaiting_answer_clue() -> bool:
	if not NewcomerTips.shown or GameContent.catalog().pacing().feel.tip_seconds <= 0.0 or not _ui.ask.has_lit_answer():
		return false
	for tip: TipDefinition in GameContent.catalog().tips():
		if tip.shows_on == &"key_word" and tip.guided() and not NewcomerTips.is_learned(tip.tip_id):
			return _moment(tip)
	return false


## The frame and the dim (tests, the walk).
func spotlight() -> TipSpotlight:
	return _spotlight


## The 长按跳过 plate (tests, the walk).
func skip_chip() -> TipSkipChip:
	return _chip


func _process(delta: float) -> void:
	if _ui == null or GameContent.catalog().pacing().feel.tip_seconds <= 0.0 or not NewcomerTips.shown:
		_put_away(false)
		return
	if _ui.focus_paused():
		# A key down as the window went is not held on behind it.
		_drop_skip()
		return
	if NewcomerTips.learned.size() < _learned_count:
		_shows.clear()
		_explored_for = 0.0
	_learned_count = NewcomerTips.learned.size()
	_since_scroll = 0.0 if is_instance_valid(_ui.growth_moments) and _ui.growth_moments.has_screen() else _since_scroll + delta
	_world.tick(delta)
	if _current != null:
		_follow(delta)
		# A step goes before a board: the board steps aside, that showing not counted.
		if _current != null and not _current.guided() and not _blocked():
			var step: TipDefinition = _due(delta, true)
			if step != null:
				_put_away(false)
				_show(step)
		return
	if _blocked():
		_held.clear()
		return
	var tip: TipDefinition = _due(delta, false)
	if tip != null:
		_show(tip)


## The first tip not yet learned whose moment has now held its wait (`steps_only`: of the guides),
## or null; each one's moment is counted on by `delta`. A guide's step waits for a growth scroll too.
func _due(delta: float, steps_only: bool) -> TipDefinition:
	for tip: TipDefinition in GameContent.catalog().tips():
		if NewcomerTips.is_learned(tip.tip_id) or (steps_only and not tip.guided()):
			continue
		# Players who find the menu early can go straight to learning the tabs. Esc to
		# 系统 is a pause, even on a HUD without the shell.
		if tip.learned_by == &"menu_opened" and _ui.menu.is_presented() and _ui.menu.current_tab() != GameMenu.Tab.SYSTEM:
			NewcomerTips.learn(tip.tip_id)
			continue
		# A quick press can beat the guide's delay. Once the topics or the answer
		# are here, never force a second question (it could have the very same reply).
		if tip.learned_by in [&"asking", &"asked"] and _ui.ask.shown_panel() != null and _learned_now(tip):
			NewcomerTips.learn(tip.tip_id)
			continue
		if tip.learned_by == &"sheet_opened" and _learned_now(tip):
			NewcomerTips.learn(tip.tip_id)
			continue
		if not tip.after.is_empty() and not NewcomerTips.is_learned(tip.after):
			continue
		# What it points at is on the screen (the battle panel, the popup and the 武学 page
		# show a part only when there is one).
		if not _moment(tip) or (not tip.target.is_empty() and not _targets.rect_of(tip).has_area()):
			_held.erase(tip.tip_id)
			continue
		var elapsed: float
		if tip.learned_by == &"menu_opened":
			_explored_for += delta
			elapsed = _explored_for
		else:
			elapsed = _held.get(tip.tip_id, 0.0) + delta
			_held[tip.tip_id] = elapsed
		if elapsed >= tip.wait_seconds and (not tip.guided() or _since_scroll >= AFTER_SCROLL):
			return tip
	return null


func _follow(delta: float) -> void:
	# A fight, a card, the pause first: what they shut was not the player's doing. A guide that
	# loses its moment comes back with it, however often.
	if _blocked():
		# 系统 is the menu's last page and the pause at once: the menu opened on it (the page it
		# was left on), a page turned to it, is the step done.
		if _asked and _ui.menu.in_pause_view() and (_current.learned_by == &"menu_opened" or _current.learned_by == &"menu_tab"):
			_learn()
		else:
			_put_away(not _current.guided())
		return
	# A fight that began over a tip of the world's shut what it spoke of: not the player's doing
	# either. (A fight's own tip is asked first: the move chosen may well have ended the fight.)
	if _fight.on() and not _current.in_fight():
		_put_away(not _current.guided())
		return
	if _learned_now(_current):
		_learn()
		return
	if not _moment(_current):
		# The choice over a fallen foe interrupts even a board that just appeared.
		_put_away(not _current.guided() and not (_current.in_fight() and _fight.choosing()))
		return
	# A board whose row or button went (the popup turned to a page, another skill was chosen)
	# has nothing left to speak of: it comes back with it, that showing not counted. (A fight's
	# board stays: the battle panel gives way for each blow.)
	if not _current.guided() and not _current.in_fight() and not _current.target.is_empty() and not _targets.rect_of(_current).has_area():
		_put_away(false)
		return
	_shown_for += delta
	if _current.guided():
		_guide(delta)
		return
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
	_from_line = _line()
	_from_tab = _ui.menu.current_tab()
	if tip.learned_by == &"pointed":
		_from_ways = _ui.quest_page.ways_pointed
	_from_moves = _fight.moves_chosen()
	_from_choices = _fight.choices_made
	_from_lessons = _world.lessons()
	_acted = false
	_asked = false
	_kept = null
	_drop_skip()
	_card.show_text(tr(tip.hint))
	# Unseen for its first frame: a wrapping line has no height until laid out (_place() then).
	_card.modulate.a = 0.0
	_card.visible = true
	if tip.guided():
		_guide(0.0)
	else:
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
	_drop_skip()
	if _card != null:
		_card.visible = false
		_chip.visible = false
		_spotlight.clear()
	_release_world()


func _on_dismissed() -> void:
	if _current != null:
		_learn()


func _input(event: InputEvent) -> void:
	# The focus pause is over everything (FocusPauseLayer): its 继续 is clicked through the GUI.
	if _ui != null and _ui.focus_paused():
		return
	if _skip_spent and event.is_action(SKIP_ACTION):
		# The key that skipped a step: held on, it closes nothing; let go (or pressed anew, its
		# release unseen), it is itself again.
		if not event.is_pressed() or not event.is_echo():
			_skip_spent = false
		if not event.is_pressed() or event.is_echo():
			get_viewport().set_input_as_handled()
			return
	if _current == null:
		return
	if _current.guided() and _held_back(event):
		# Stopped here, it reaches nothing below: the buttons drawn still follow the input in
		# use (a pad's button pressed under a step that shows keys).
		InputDevices.shared().observe(event)
		get_viewport().set_input_as_handled()
		return
	if event.is_echo():
		return
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventAction) and event.is_pressed():
		_acted = true


## A guide shows: whether `event` waits (true) or passes. The skip's key is counted here.
func _held_back(event: InputEvent) -> bool:
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		return false
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		if not event.is_pressed():
			return false
		var at: Vector2 = (event as InputEventMouseButton).position if event is InputEventMouseButton else (event as InputEventScreenTouch).position
		if _chip.visible and _chip.get_global_rect().has_point(at):
			return false
		var wheel: bool = event is InputEventMouseButton and (event as InputEventMouseButton).button_index != MOUSE_BUTTON_LEFT
		if not wheel and _current.learned_by == &"read":
			# Nothing to do but read: a click or a tap anywhere goes on.
			_learn()
			return true
		# A touch screen walks by its own pad, wherever that is.
		if not wheel and (_spotlight.hole().has_point(at) or (_walks() and InputDevices.shared().is_touch())):
			_asked = true
			return false
		_spotlight.nudge()
		return true
	if event.is_action(SKIP_ACTION):
		if not event.is_echo():
			var seconds: float = GameContent.catalog().pacing().feel.guide_skip_seconds
			var tapped: bool = _skip_down and not event.is_pressed() and _skip_held < seconds * TAP_SHARE
			_skip_down = event.is_pressed()
			if tapped and event.is_action(PAUSE_ACTION):
				_pause()
		return true
	if event.is_action(PAUSE_ACTION):
		# A pad's Back, the touch Ⅱ: the shell's, as ever.
		_asked = false
		return false
	if not event.is_pressed():
		return false
	for action: StringName in _current.allows:
		if not event.is_action(action):
			continue
		if _current.keeps_focus and CONFIRMS.has(action) and not _focus_on_target():
			break
		if _current.learned_by == &"read":
			# Nothing to do but read: the confirm goes on, and is nothing else's.
			if not event.is_echo():
				_learn()
			return true
		_asked = true
		return false
	# A stick still held from the walk repeats as actions (PadSupport): no shake for each.
	if not event.is_echo() and not event is InputEventJoypadMotion and not (event is InputEventAction and DIRECTIONS.any(func(action: StringName) -> bool: return event.is_action(action))):
		_spotlight.nudge()
	return true


## Esc tapped under a guide: 系统, the shell's pause (GameMenu.open()); the step waits behind it.
func _pause() -> void:
	_asked = false
	_ui.menu.open(GameMenu.Tab.SYSTEM)


func _drop_skip() -> void:
	_skip_down = false
	_skip_held = 0.0


## The guide's step, each frame: the world held, its target lit, the focus on it, the skip counted.
func _guide(delta: float) -> void:
	var rect: Rect2 = _targets.rect_of(_current)
	if not _current.target.is_empty() and not rect.has_area():
		# Its target left the screen: it comes back with it.
		_put_away(false)
		return
	var session: WorldSessionController = _ui.session()
	if session != null:
		session.hold_world_time(GUIDE_HOLD)
	_keep_focus()
	_spotlight.light(rect, true, _fight.reads(_current.target) if _current.in_fight() else Rect2())
	_place_guide(rect)
	var seconds: float = GameContent.catalog().pacing().feel.guide_skip_seconds
	if _skip_down or _chip.pressed_down():
		_skip_held += delta
	else:
		_skip_held = 0.0
	_chip.show_progress(1.0 if seconds <= 0.0 else _skip_held / seconds)
	if _skip_held > 0.0 and _skip_held >= seconds:
		_skip()


## 长按跳过: this one step is passed, and counts as learned.
func _skip() -> void:
	_skip_spent = _skip_down
	_learn()


func _physics_process(_delta: float) -> void:
	# A guide that is not about walking: the player stands (as under the menu).
	if guiding() and not _walks():
		_ui.quarantine_movement()


## The guide shown is done by walking.
func _walks() -> bool:
	return _current != null and _current.allows.has(&"move_up")


## The guide's target has the focus (a confirm then presses it, nothing else).
func _focus_on_target() -> bool:
	return _targets.holds(_current, get_viewport().gui_get_focus_owner())


## keeps_focus: a press that took the focus out of the target gives it back where it was there
## (the move or topic walked to), else to the target's first.
func _keep_focus() -> void:
	if not _current.keeps_focus:
		return
	var control: Control = _targets.control_of(_current)
	if control == null:
		return
	if _focus_on_target():
		_kept = weakref(get_viewport().gui_get_focus_owner())
		return
	var kept: Control = FocusNav.held(_kept)
	if kept == null or not FocusNav.can_focus(kept) or not _targets.holds(_current, kept):
		kept = FocusNav.first_focusable(control, true)
	FocusNav.give(kept)


func _release_world() -> void:
	var session: WorldSessionController = null if _ui == null else _ui.session()
	if session != null:
		session.release_world_time(GUIDE_HOLD)


func _exit_tree() -> void:
	_release_world()


## A guide's line as a banner across the screen's lower middle, at the top when its target is
## down there; the 长按跳过 plate at the bottom's middle, or at the top when something is there.
## Both keep clear of the dialogue box when the target is in it (its line and its buttons stay
## read).
func _place_guide(rect: Rect2) -> void:
	var view := Rect2(Vector2.ZERO, _card.get_viewport_rect().size).grow(-MARGIN)
	_card.reset_size()
	var size: Vector2 = _card.size
	var clear: Rect2 = rect
	if rect.has_area() and _ui.dialogue_box.is_open() and _ui.dialogue_box.panel().get_global_rect().intersects(rect):
		clear = rect.merge(_ui.dialogue_box.panel().get_global_rect())
	elif rect.has_area() and _ui.ask.answer_rect().intersects(rect):
		clear = rect.merge(_ui.ask.answer_rect())
	# Over a fight the banner keeps off the battle panel's buttons: at the top first.
	var spots: Array[float] = [view.end.y - size.y - BANNER_FOOT, view.position.y + BANNER_TOP]
	var foot: Rect2 = _fight.foot_rect() if _fight.on() else Rect2()
	if foot.has_area():
		spots.reverse()
	var place := Vector2(view.get_center().x - size.x / 2.0, spots[0])
	if clear.has_area() and Rect2(place, size).grow(CARD_GAP).intersects(clear):
		place.y = spots[1]
	# A page of the popup fills the frame's height: over the frame, at the screen's very top,
	# when the frame leaves the room (its title is not read through the banner).
	var frame: Rect2 = _ui.frame_rect()
	if frame.has_area() and frame.encloses(rect) and Rect2(place, size).intersects(frame) and frame.position.y - view.position.y >= size.y:
		place.y = view.position.y
	# A long list of topics can reach both banner positions on a short screen.
	# Use the top margin if it fits, then the free side of the paper.
	if clear.has_area() and Rect2(place, size).intersects(clear):
		if view.position.y + size.y <= clear.position.y:
			place.y = view.position.y
		else:
			place = beside(place, size, clear, view)
	# Over a fight the words stand beside what they speak of (the seal over the foe's head), to
	# whichever side is nearer and has the room.
	if _current != null and _fight.on():
		place = beside(place, size, _fight.reads(_current.target), view)
	_card.position = place.round()
	if _shown_for > 0.0:
		_card.modulate.a = 1.0
	# The card is read, not clicked: what the step asks for is the way on.
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chip.visible = true
	_chip.reset_size()
	var chip := Vector2(view.get_center().x - _chip.size.x / 2.0, view.end.y - _chip.size.y)
	var taken: Array[Rect2] = [clear, Rect2(_card.position, size), foot]
	if taken.any(func(other: Rect2) -> bool: return other.has_area() and other.intersects(Rect2(chip, _chip.size).grow(CARD_GAP / 2.0))):
		chip.y = view.position.y
		chip = beside(chip, _chip.size, clear, view)
	_chip.position = chip.round()


## Where words of `size` at `place` stand so that `read` (what they speak of; empty: nothing)
## stays seen: to its nearer side that has the room in `view`, else where they were.
static func beside(place: Vector2, size: Vector2, read: Rect2, view: Rect2) -> Vector2:
	if not read.has_area() or not Rect2(place, size).intersects(read.grow(CARD_GAP)):
		return place
	var sides: Array[float] = [read.position.x - CARD_GAP - size.x, read.end.x + CARD_GAP]
	sides.sort_custom(func(a: float, b: float) -> bool: return absf(a - place.x) < absf(b - place.x))
	for x: float in sides:
		if x >= view.position.x and x + size.x <= view.end.x:
			return Vector2(x, place.y)
	return place


## The bottom right; over the dialogue box (and the speaker's bust on it) while it shows.
func _place() -> void:
	var view: Vector2 = _card.get_viewport_rect().size
	_card.reset_size()
	var foot: float = view.y - MARGIN
	if _ui.dialogue_box.is_open():
		foot = minf(foot, _ui.dialogue_box.right_top() - MARGIN)
	# Over the battle panel's foot rows in a fight.
	var rows: Rect2 = _fight.foot_rect() if _fight.on() else Rect2()
	if rows.has_area():
		foot = minf(foot, rows.position.y - MARGIN)
	var target: Rect2 = _targets.rect_of(_current)
	# The bottom right; off what it speaks of (a page of the menu fills the screen): then the
	# bottom left, then the top right.
	var spots: Array[Vector2] = [Vector2(view.x - _card.size.x - MARGIN, foot - _card.size.y), Vector2(MARGIN, foot - _card.size.y), Vector2(view.x - _card.size.x - MARGIN, MARGIN)]
	_card.position = spots[0]
	for spot: Vector2 in spots:
		if not target.has_area() or not Rect2(spot, _card.size).grow(CARD_GAP).intersects(target):
			_card.position = spot
			break
	# What the board speaks of is framed (no dim: the world goes on).
	_spotlight.light(target, false)
	if _shown_for > 0.0:
		_card.modulate.a = 1.0
	# Over a window (the menu's corner, the popup) a click goes to the window, not the card.
	_card.mouse_filter = Control.MOUSE_FILTER_STOP if _free() else Control.MOUSE_FILTER_IGNORE


## Nothing shows: a load (the HUD away, and no fight), the shell's pause, a card over the HUD
## (SharedGameplayUI.card_over()). (A question: _moment().)
func _blocked() -> bool:
	if _ui.session() == null or (not _ui.visible and not _fight.on()):
		return true
	return _ui.menu.in_pause_view() or _ui.card_over()


## Whether the HUD is at `tip`'s moment now (TipDefinition.SHOWS_ON).
func _moment(tip: TipDefinition) -> bool:
	var moment: StringName = tip.shows_on
	# Nothing shows over a question but the tip that is about it.
	var asking: bool = _ui.confirm_prompt != null and _ui.confirm_prompt.is_visible_in_tree()
	if asking != (moment == &"page_asks"):
		return false
	# A fight's tips in a fight, the world's out of one.
	var fight: bool = _fight.on()
	if moment.begins_with(TipDefinition.FIGHT_PREFIX):
		return fight and not _ui.menu.is_presented() and _fight.at(moment)
	if fight or not _ui.visible:
		return false
	match moment:
		&"start":
			return _free()
		&"person_near":
			var thing: WorldNearbyThing = _ui.nearby.target()
			return _free() and thing != null and thing.kind == WorldNearbyThing.Kind.NPC
		&"popup":
			return _ui.interaction_open() and not _ui.dialogue_box.is_open() and not _ui.menu.is_presented()
		&"asking":
			return _ui.ask.shown_panel() != null and not _ui.menu.is_presented()
		&"told":
			return _ui.dialogue_box.is_open() and not _ui.dialogue_box.hosting() and not _ui.menu.is_presented()
		&"key_word":
			# TipTargets checks the writing is finished and the word is in view on either paper.
			return not _ui.menu.is_presented() and (_ui.ask.shown_panel() != null or (_ui.dialogue_box.is_open() and not _ui.panel_open())) and _ui.stage_left() <= 0.0
		&"objective":
			return _free() and (_ui.player_objective.visible or _ui.player_advice.visible)
		&"menu":
			return _ui.menu.is_presented()
		&"journal":
			return _ui.menu.is_presented() and _ui.menu.current_tab() == GameMenu.Tab.JOURNAL
		&"arts":
			return _ui.menu.is_presented() and _ui.menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS
		&"page", &"page_asks":
			# The row's label is its source text, a service's its verb as shown.
			var row: String = _ui.interaction_panel.current() if _ui.interaction_open() else ""
			if row.is_empty() or (row != tip.page_of and row != tr(tip.page_of)) or _ui.dialogue_box.is_open() or _ui.menu.is_presented():
				return false
			# A page may say its hint is not for it as it stands (a master who teaches the player
			# nothing: SharedGameplayLayout.page_tip_due()); the question before a choice is.
			return moment == &"page_asks" or _ui.page_tip_due()
		&"gained", &"worn", &"supplies_low", &"ghost", &"autosaved":
			return _free() and _world.at(moment)
	return false


## Walking about: no window, no dialogue, no scene, and nothing that holds the picture (the
## view's fade, a map going up behind the loading screen, a staged action between two lines).
func _free() -> bool:
	return not _ui.menu.is_presented() and not _ui.panel_open() and not _ui.dialogue_box.is_open() and not _ui.scene_covered() and not _ui.session().presentation_frozen()


## The line a conversation shows now: the dialogue box's, or the answer written on the
## interaction popup's paper (打听 there, DECISIONS「交互窗口」); "" outside one.
func _line() -> String:
	if _ui.dialogue_box.is_open():
		return _ui.dialogue_box.line()
	return _ui.ask_answer_text() if _ui.ask.shown_panel() != null else ""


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
		&"asking":
			return _ui.ask.shown_panel() != null
		&"asked":
			return _acted if _ui.ask.shown_panel() == null else not _ui.ask_answer_text().is_empty()
		&"page_turned":
			var talking: bool = _ui.dialogue_box.is_open() or _ui.ask.shown_panel() != null
			var changed: bool = not talking or _line() != _from_line
			if changed and not _acted and _ui.dialogue_box.is_open():
				# The line went on by itself (对白自动继续): wait for one the player turns.
				_from_line = _line()
			return changed and _acted
		&"menu_opened":
			return _ui.menu.is_presented() and not _ui.menu.in_pause_view()
		&"menu_closed":
			return not _ui.menu.is_presented()
		&"menu_tab":
			return _ui.menu.is_presented() and _ui.menu.current_tab() != _from_tab
		&"pointed":
			return _ui.quest_page.ways_pointed > _from_ways
		&"sheet_opened":
			return _ui.menu.is_presented() and _ui.menu.current_tab() == GameMenu.Tab.MARTIAL_ARTS and _ui.martial_arts_page().sheet_open()
		&"taught":
			return _world.lessons() > _from_lessons
		&"fight_move":
			return _fight.moves_chosen() > _from_moves
		&"fight_chosen":
			return _fight.choices_made > _from_choices
	return false


func _player_body() -> WorldCharacterBody2D:
	var session: WorldSessionController = _ui.session()
	if session == null or not session.is_initialized() or session.active_map_child_count() == 0 or session.active_map() == null:
		return null
	return session.active_map().runtime_player_body()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _current != null and _card != null:
		_card.show_text(tr(_current.hint))
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		# The key's release goes to another window: it is not held on here.
		_drop_skip()
