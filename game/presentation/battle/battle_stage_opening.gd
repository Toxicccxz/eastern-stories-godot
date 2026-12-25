class_name BattleStageOpening
extends Node

## 战斗观感 A (DECISIONS「战斗观感 A」): a fight's opening, fought where it stands. The camera draws
## in on the fighters and looks down a little less steeply; they step to their places on free
## ground near the fight's middle (BattleArena.settle(): the player on the left, their side behind
## them, the other side on the right, a crowd in two or three ranks); one brush stroke is drawn
## on the ground round them (BattleArena) and the map dims away from it; then the battle panel
## slides in: the title drops, the cards come down (the player's side first), the panel rises.
## Any key or click while it runs puts everything in place at once. The first opening_full_fights
## fights of a run of the game open in full, the rest short (half the times); 自动 always short;
## the setting 战斗开场动画 can make every one short, or put everything in place at once. A 切磋
## that turns 死斗 restains the ring and the veil (not skippable: the fight now kills). At the
## fight's end the ring fades, the fighters step back to where their bodies stand and the camera
## is given back.
## Presentation only: it holds no rule and moves no body (WorldVoxelView.place_actor() draws the
## figures at their places); while it runs the panel tells no line (they wait).

signal finished
## 战斗演出 E: the panel begins to slide in, over `seconds` (0: at once).
signal sliding(seconds: float)

enum Kind { FULL, SHORT, OFF }

## 战斗演出 C: the band keeps this much over the fighters' heads for the move's name.
const TITLE_HEADROOM: float = 1.0
## What stands between the eye and the fighters gives way: over their places' box CLEAR_ROUND
## wider (a lunge's reach), from CLEAR_FROM over the ground (the grass and what lies low stay) to
## CLEAR_OVER (their heads, a leap; owner, 2026-11-12: a gorge's walls hid the fight).
const CLEAR_ROUND: float = 0.45
const CLEAR_FROM: float = 0.3
const CLEAR_OVER: float = 2.2
## The ring begins to be drawn this far into the fighters' step to their places.
const RING_AFTER: float = 0.4
## The fighters' feet over the ground (as WorldVoxelView stands every figure).
const GROUND: float = 0.02

## Fights opened this run of the game (not saved): the first few open in full.
static var fights_opened: int = 0

var arena: BattleArena
var view: WorldVoxelView
## 战斗绝招: the fight's mode now (its backdrop's look), and the dark a special's opening holds.
var _mode: int = CombatEncounterMode.Value.LETHAL
var _dim_tween: Tween
## The arena's pass over the screen (the veil and the ring).
var backdrop: VoxelBackdrop
var kind: int = Kind.FULL
var _running: bool = false
var _slide: Array = []
var _slide_tween: Tween
var _laid: bool = false
var _stepped: bool = false
var _slid: bool = false
## 战斗观感 C: the panel waits for the versus card (hold() / release()) before it slides in.
var _held: bool = false
var _scale: float = 1.0
var _target := Vector3.ZERO
var _height: float = WorldVoxelView.VIEW_HEIGHT
var _band: Rect2
var _zoom: float = 1.0
var _small: bool = false
var _near: bool = false
## 战斗界面重做 包 3: the map the fight stands on, and whether the camera's side there is close
## against a wall (BattleLens.walled(): -1 not judged yet), for the lens's case.
var _map: WorldMapController
var _walled: int = -1
## The fight's middle on the ground, its turn (the camera's yaw), how far the fighters have
## stepped to their places (0 .. 1), and each one's place (the fight's own px) and in the world;
## the player's side (the player first) and the other.
var _anchor := Vector3.ZERO
var _yaw: float = 0.0
var _step: float = 0.0
var _step_tween: Tween
var _local: Dictionary[StringName, Vector2] = {}
var _spots: Dictionary[StringName, Vector3] = {}
var _mine: Array[StringName] = []
var _theirs: Array[StringName] = []
var _player_id: StringName = &""
## The stepping back after the fight (its tween; the view it lets go of when done).
var _land_tween: Tween
var _landing: Array = []


## Whether the opening is still playing.
func running() -> bool:
	return _running


## The map's voxel world released while the ring was being drawn (it went with the world): the
## opening goes on without it, so the panel is not left waiting.
func _process(_delta: float) -> void:
	if _running and arena != null and not is_instance_valid(arena):
		arena = null
		if not _laid:
			_on_laid()
		if not _stepped:
			_on_stepped()


## The kind of opening the next fight takes: OFF / SHORT by the setting, SHORT under 自动 or
## after the first opening_full_fights of this run, else FULL.
static func next_kind(auto: bool) -> int:
	if BattlePace.opening == BattlePace.Opening.OFF:
		return Kind.OFF
	if BattlePace.opening == BattlePace.Opening.SHORT or auto:
		return Kind.SHORT
	return Kind.FULL if fights_opened < GameContent.catalog().pacing().feel.opening_full_fights else Kind.SHORT


## Whether the next opening takes no time (关, or a feel with its times off — the suites'):
## everything is in place at once, the panel's lines never wait on it.
static func next_instant(auto: bool) -> bool:
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	return next_kind(auto) == Kind.OFF or (feel.opening_camera_seconds <= 0.0 and feel.arena_draw_seconds <= 0.0 and feel.opening_slide_seconds <= 0.0 and feel.opening_step_seconds <= 0.0)


## Whether this opening took no time.
var instant: bool = false


## The opening of a fight on `map` shown in `p_view`: `fighters` each one's 2D point by id,
## `player_id` among them, `foes` those on the other side (the one the player faces first);
## `mode` the fight's; `band` the share of the screen the fighters should stand in (战斗演出 E:
## between the side panels, under the head, over the panel); `slide` the panel's parts to slide in, each
## [Control, from offset Vector2, delay share].
func open(p_view: WorldVoxelView, map: WorldMapController, fighters: Dictionary[StringName, Vector2], player_id: StringName, foes: Array[StringName], mode: int, band: Rect2, slide: Array, auto: bool) -> void:
	close(0.0)
	instant = next_instant(auto)
	kind = next_kind(auto)
	fights_opened += 1
	view = p_view
	_slide = slide
	_laid = false
	_stepped = false
	_slid = false
	_held = false
	_player_id = player_id
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	_scale = BattlePace.real_seconds(1.0) * (0.5 if kind == Kind.SHORT else 1.0)
	if instant:
		_scale = 0.0
	_running = true
	_hide_slide()
	if view == null or view.world == null or view.camera == null or map == null or not fighters.has(player_id):
		_on_laid()
		_on_stepped()
		return
	_sides(fighters, foes)
	_yaw = -WorldVoxelView.VIEW_SIDE_ANGLE if view.left_view else WorldVoxelView.VIEW_SIDE_ANGLE
	var player: Vector2 = fighters[player_id]
	var middle: Vector2 = player
	if not _theirs.is_empty():
		var sum := Vector2.ZERO
		for id: StringName in _theirs:
			sum += fighters[id]
		middle = player.lerp(sum / float(_theirs.size()), 0.5)
	_local = BattleArena.formation(_mine, _theirs, BattleArena.data().get("formation", {}))
	_map = map
	_walled = -1
	var by: Array[Vector2] = _standing_by(map, fighters)
	# Under the close lens the fight is set down where the foreground is clearest (the old camera:
	# on the nearest free ground, as ever).
	var cost: Callable = BattleLens.cost(view, map, middle, BattleArena.settle_reach(_points()), _yaw, by) if BattleLens.on() else Callable()
	middle = BattleArena.settle(map, middle, _yaw, _points(), by, cost)
	_anchor = VoxelMapGeometry.point(middle, 0.0)
	arena = BattleArena.new()
	arena.name = "BattleArena"
	arena.position = _anchor
	arena.rotation.y = _yaw
	view.world.add_child(arena)
	arena.laid.connect(_on_laid)
	_mode = mode
	var step: float = feel.opening_step_seconds * _scale
	var ground: String = view.geometry.ground_kind(middle) if view.geometry != null else ""
	arena.lay(_points(), mode, feel.arena_draw_seconds * _scale, step * RING_AFTER, hash(Vector2i((middle / BattleArena.CELL).floor())), ground)
	backdrop = arena.backdrop
	_place()
	_frame(band, BattleArena.small_room(map, middle))
	view.stage(_target, _height, _zoom, feel.opening_camera_seconds * _scale)
	if step <= 0.0:
		_set_step(1.0)
		_on_stepped()
	else:
		_set_step(0.0)
		_step_tween = create_tween()
		_step_tween.tween_method(_set_step, 0.0, 1.0, step)
		_step_tween.tween_callback(_on_stepped)


## Where those of `map` not in the fight stand (2D): no fighter is set down on one of them.
static func _standing_by(map: WorldMapController, fighters: Dictionary[StringName, Vector2]) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for npc: NpcRuntimeState in map.npc_runtimes():
		if fighters.has(npc.character_id):
			continue
		var body: Node2D = map.runtime_body_for_character(npc.character_id)
		if body != null and body.visible:
			points.append(body.global_position)
	return points


## The two sides from `fighters` (their order kept): the player and those not in `foes`, then
## `foes` in their order.
func _sides(fighters: Dictionary[StringName, Vector2], foes: Array[StringName]) -> void:
	_mine = [_player_id]
	_theirs = []
	for id: StringName in foes:
		if fighters.has(id) and id != _player_id:
			_theirs.append(id)
	for id: StringName in fighters:
		if id != _player_id and not _theirs.has(id):
			_mine.append(id)


static func _look_of(mode: int) -> Dictionary:
	return BattleArena.data().get("looks", {}).get(BattleArena.look_for(mode), {})


## Every fighter's place in the world (on the ground round the fight's middle), shown there.
func _place() -> void:
	_spots.clear()
	if view == null or not is_instance_valid(view) or arena == null or not is_instance_valid(arena):
		return
	var turn := Basis(Vector3.UP, _yaw)
	var right: Vector3 = turn * Vector3.RIGHT
	for id: StringName in _local:
		var at: Vector2 = _local[id] / VoxelMapGeometry.UNIT
		_spots[id] = _anchor + turn * Vector3(at.x, GROUND, at.y)
		var facing: Vector3 = right if _mine.has(id) else -right
		view.place_actor(id, _spots[id], atan2(facing.x, facing.z))


func _points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for id: StringName in _local:
		points.append(_local[id])
	return points


## How far the fighters have stepped to their places (0 where their bodies stand, 1 there): the
## figures and the veil with them (eased together).
func _set_step(progress: float) -> void:
	_step = clampf(progress, 0.0, 1.0)
	var eased: float = smoothstep(0.0, 1.0, _step)
	if backdrop != null and is_instance_valid(backdrop):
		backdrop.amount = eased
	_hold_clear()
	if view != null and is_instance_valid(view):
		view.placed_blend = eased


## The map's occluders give way before the fighters (VoxelOcclusion.hold_show).
func _hold_clear() -> void:
	if view == null or not is_instance_valid(view) or arena == null or not is_instance_valid(arena) or not arena.is_inside_tree():
		return
	view.occlusion.hold_show(arena.global_transform, arena.standing_box(CLEAR_ROUND), CLEAR_FROM, CLEAR_OVER)
	_lend()


## 战斗界面重做 包 3 (计划四「前景让开」): under the close lens what is no occluder gives way
## before the fighters too (VoxelOcclusion.lend(); the view lends those standing by); the old
## camera lends nothing, and a fight changed back to it has everything put back. A lend_reach of
## 0 turns it off.
func _lend() -> void:
	if view == null or not is_instance_valid(view) or view.occlusion.show.is_empty():
		return
	var reach: float = float(BattleLens.data().get("foreground", {}).get("lend_reach", 24.0))
	if BattleLens.on() and reach > 0.0:
		view.occlusion.lend(reach)
	elif view.occlusion.lending():
		view.occlusion.give_back()


## The lens's case for this fight (BattleLens.case_of()): whether the camera's side is walled is
## judged once the fight is set down (`small`: the room is small, which counts as walled); how
## many stand on a side is counted as they come.
func _case(small: bool) -> String:
	if _walled < 0:
		var places: Array[Vector2] = []
		var middle := Vector2(_anchor.x, _anchor.z) * VoxelMapGeometry.UNIT
		for id: StringName in _local:
			places.append(BattleArena.on_map(middle, _yaw, _local[id]))
		_walled = 1 if is_instance_valid(_map) and BattleLens.walled(view, _map, places, _yaw) else 0
	return BattleLens.case_of(small or _walled == 1, maxi(_mine.size(), _theirs.size()))


## The lens's case now (tests, kits): "" under the old camera.
func lens_case() -> String:
	return _case(_small) if BattleLens.on() else ""


## Someone joined the fight (summoned, or one more of a gang): a place for them at the back of
## their side, the ring drawn wider round them. `fighters` / `foes` as open().
func seat(fighters: Dictionary[StringName, Vector2], foes: Array[StringName]) -> void:
	if arena == null or not is_instance_valid(arena) or _local.is_empty():
		return
	# One gone from the fight while still standing on the map (fled, let go) comes down; the
	# fallen stay (their corpse lies in the ring).
	for id: StringName in _local.keys():
		if not fighters.has(id) and id != _player_id and view != null and is_instance_valid(view) and view.actors.has(id):
			_local.erase(id)
			_spots.erase(id)
			_mine.erase(id)
			_theirs.erase(id)
			view.unplace(id)
	var added: bool = false
	for id: StringName in fighters:
		if _local.has(id):
			continue
		added = true
		if foes.has(id):
			_theirs.append(id)
		else:
			_mine.append(id)
	if not added:
		return
	_local = BattleArena.formation(_mine, _theirs, BattleArena.data().get("formation", {}))
	arena.grow_to(_points())
	_place()
	_hold_clear()
	# A new rank may extend beyond the framing of the initial duel, including in auto.
	if not running():
		focus(_band, _near, 0.0 if instant else BattlePace.real_seconds(0.24))


## Where the camera looks, how high over it and how near: on the player and the middle of the
## others, as near as everyone still stands inside the band and the ring inside the screen's
## width (the camera's zoom at the nearest, back to its crowd_zoom for a crowd), the band's middle
## where the fighters' middle shows.
func _frame(band: Rect2, small: bool, near: bool = false) -> void:
	_band = band
	_near = near
	# 战斗界面重做 包 3: the picture interface's lens in the old camera's place (its case's pitch;
	# a small room is its walled case, near or not).
	var lens: bool = BattleLens.on()
	var camera_data: Dictionary = BattleLens.camera(_case(small)) if lens else BattleArena.data().get("camera", {})
	var degrees: float = float(camera_data.get("small_pitch_degrees" if small and not lens else "near_pitch_degrees" if near else "pitch_degrees", 26.0))
	_height = WorldVoxelView.VIEW_RADIUS * tan(deg_to_rad(degrees))
	_small = small
	var others: Array[Vector3] = []
	for id: StringName in _spots:
		if id != _player_id:
			others.append(_spots[id])
	# The ring's left and right ends (the whole stroke shows across the screen while the player
	# chooses; while the blows are told the fighters are the picture).
	var edges: Array[Vector3] = []
	if arena != null and is_instance_valid(arena) and not near:
		var turn := Basis(Vector3.UP, _yaw)
		var foot: Rect2 = arena.footprint(0.0)
		for x: float in [foot.position.x, foot.end.x]:
			edges.append(_anchor + turn * Vector3(x, 0.0, foot.get_center().y))
	var at: Array = framed(view if view != null and is_instance_valid(view) else null, _yaw, _height, camera_data, near, _spots[_player_id], others, band, edges)
	_target = at[0]
	_zoom = at[1]


## [target, zoom] for `shown`'s camera turned `yaw` and `height` over its target (stage()), by
## `camera_data` (battle_stage.json camera, or the lens's): on `player_foot` and the middle of
## `others` (feet in the world), as near as everyone still stands inside `band` and `edges` inside
## the screen's width (the camera's zoom at the nearest, back to its crowd_zoom for a crowd), the
## band's middle where their middle shows. A fight's opening frames by it, and so does the lens
## held on figures outside a fight (BattleLens.hold()).
static func framed(shown: WorldVoxelView, yaw: float, height: float, camera_data: Dictionary, near: bool, player_foot: Vector3, others: Array[Vector3], band: Rect2, edges: Array[Vector3] = []) -> Array:
	# The nearest it comes: so many units of the world down the screen (a duel on a wide map
	# and in a small room the same size), nearer while the blows are told.
	var base: float = shown.base_size() if shown != null else 24.0
	var nearest: float = float(camera_data.get("near_size" if near else "size", 6.4)) / maxf(base, 0.001)
	var fitted: Array = fit(shown, yaw, height, nearest, player_foot, others, band, edges)
	var zoom: float = clampf(fitted[1], minf(nearest, 1.0), maxf(float(camera_data.get("crowd_zoom", 0.85)), minf(nearest, 1.0)))
	var target: Vector3 = fitted[0]
	if fitted.size() > 2:
		target += (fitted[2] as Vector3) * shift(shown, zoom, fitted, band) + (fitted[5] as Vector3) * shift_across(shown, zoom, band)
	return [target, zoom]


## 战斗观感 B (DECISIONS「战斗观感 B」): the camera framed again for `band` over `seconds` — `near`
## while the blows are told (the panel has given way: the fighters are the picture), back to the
## whole ring when the player chooses. Nothing while the opening runs or the camera is given back.
func focus(band: Rect2, near: bool, seconds: float) -> void:
	if view == null or not is_instance_valid(view) or not view.staged or _spots.is_empty() or not _spots.has(_player_id):
		return
	_frame(band, _small, near)
	view.stage(_target, _height, _zoom, seconds)
	_lend()


## Whether the camera is framed near now (tests).
func near() -> bool:
	return _near


## [target, zoom needed, the camera's up, low, high, the camera's right] for the player and
## `others` (their feet in the world), `edges` (the ring's ends) inside the screen's width: the
## target halfway between the player and the others' middle. [target, `zoom`] without a camera.
static func fit(shown: WorldVoxelView, yaw: float, height: float, zoom: float, player_foot: Vector3, others: Array[Vector3], band: Rect2, edges: Array[Vector3] = []) -> Array:
	var lift := Vector3.UP * 0.9
	var player: Vector3 = player_foot + lift
	var middle := Vector3.ZERO
	for foot: Vector3 in others:
		middle += foot + lift
	var target: Vector3 = player if others.is_empty() else player.lerp(middle / float(others.size()), 0.5)
	if shown == null or shown.camera == null:
		return [target, zoom]
	# The camera's axes once staged (its yaw stays the map's; only the height changes).
	var offset := Vector3(sin(yaw) * WorldVoxelView.VIEW_RADIUS, height, cos(yaw) * WorldVoxelView.VIEW_RADIUS)
	var forward: Vector3 = -offset.normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var up: Vector3 = right.cross(forward).normalized()
	var aspect: float = _aspect(shown)
	var wide: float = 0.0
	var across_all: float = 0.0
	var low: float = INF
	var high: float = -INF
	var points: Array[Vector3] = [player_foot]
	points.append_array(others)
	for foot: Vector3 in points:
		var at: Vector3 = foot + lift - target
		wide = maxf(wide, absf(at.dot(right)) + 0.5)
		low = minf(low, at.dot(up) - 0.9)
		# Room over the head for the move's name (BattleMoveTitles' rise and a line of it).
		high = maxf(high, at.dot(up) + 0.9 + TITLE_HEADROOM)
	for edge: Vector3 in edges:
		var at: Vector3 = edge - target
		across_all = maxf(across_all, absf(at.dot(right)))
	var top: float = clampf(band.position.y, 0.05, 0.9)
	var bottom: float = clampf(band.end.y, top + 0.1, 0.98)
	var across: float = clampf(band.size.x, 0.3, 1.0)
	var size_needed: float = maxf(maxf(wide * 2.0 / (aspect * across * 0.9), across_all * 2.0 / (aspect * 0.97)), (high - low) / ((bottom - top) * 0.85))
	return [target, size_needed / shown.base_size(), up, low, high, right]


## How far along the camera's up the look-at point moves so that the fighters' middle shows at
## the band's middle (at `zoom`; `fitted` as fit() gives it).
static func shift(shown: WorldVoxelView, zoom: float, fitted: Array, band: Rect2) -> float:
	var top: float = clampf(band.position.y, 0.05, 0.9)
	var bottom: float = clampf(band.end.y, top + 0.1, 0.98)
	var size: float = shown.base_size() * zoom
	return (float(fitted[3]) + float(fitted[4])) / 2.0 - size * (0.5 - (top + bottom) / 2.0)


## How far along the camera's right the look-at point moves so the fighters' middle shows at the
## band's middle across (the side panels may stand unevenly).
static func shift_across(shown: WorldVoxelView, zoom: float, band: Rect2) -> float:
	var width: float = shown.base_size() * zoom * _aspect(shown)
	return -width * (band.get_center().x - 0.5)


## The screen's width over its height as `shown` is seen.
static func _aspect(shown: WorldVoxelView) -> float:
	var visible: Rect2 = shown.get_viewport().get_visible_rect() if shown.is_inside_tree() else Rect2()
	return visible.size.x / visible.size.y if visible.size.y > 0.0 else 16.0 / 9.0


## The camera's frame (tests): [target, height, zoom].
func frame() -> Array:
	return [_target, _height, _zoom]


## Each fighter's place in the world (tests, kits).
func spots() -> Dictionary[StringName, Vector3]:
	return _spots


## 战斗演出 E: whether `id` stands behind another of their side in their column (their name plate
## goes over their head, the front one's under the feet).
func back_rank(id: StringName) -> bool:
	if not _local.has(id):
		return false
	var rows: int = maxi(1, int(BattleArena.data().get("formation", {}).get("rows", 3)))
	for side: Array[StringName] in [_mine, _theirs]:
		var at: int = side.find(id)
		if at < 0:
			continue
		# The columns as formation() lays them: the player alone first on their side, then `rows`.
		var start: int = 0
		var lead: int = 1 if side == _mine else 0
		if at < lead:
			return false
		start = at - (at - lead) % rows
		for other: int in range(start, mini(side.size(), start + rows)):
			if other != at and _local.has(side[other]) and _local[side[other]].y > _local[id].y:
				return true
	return false


## How far the fighters have stepped to their places now (0 .. 1).
func stepped() -> float:
	return _step


## The share of the panel's own shade to keep now: the veil dims the map in its place, not the
## fighters (battle_stage.json backdrop.shade), as far as it has come in.
func shade_share() -> float:
	if backdrop == null or not is_instance_valid(backdrop):
		return 1.0
	var keep: float = float(BattleArena.data().get("backdrop", {}).get("shade", 0.3))
	return lerpf(1.0, keep, backdrop.amount)


func _on_laid() -> void:
	_laid = true
	_try_slide()


func _on_stepped() -> void:
	_stepped = true
	_try_slide()


## 战斗观感 C: the panel does not slide in until release() (the versus card is up); nothing
## when it has slid already.
func hold() -> void:
	_held = _running and not _slid


func release() -> void:
	_held = false
	if _running:
		_try_slide()


func held() -> bool:
	return _held


## The panel slides in once the ring is drawn and the fighters stand in their places (and the
## versus card, if one is up, has let it go).
func _try_slide() -> void:
	if not _laid or not _stepped or _slid or _held:
		return
	_slid = true
	_slide_in(GameContent.catalog().pacing().feel.opening_slide_seconds * _scale)


## The panel's parts hidden at their offsets before they slide.
func _hide_slide() -> void:
	for part: Array in _slide:
		var control: Control = part[0]
		if is_instance_valid(control):
			control.modulate.a = 0.0


func _slide_in(seconds: float) -> void:
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	sliding.emit(seconds)
	if seconds <= 0.0:
		_settle_slide()
		_done()
		return
	_slide_tween = create_tween().set_parallel(true)
	for part: Array in _slide:
		var control: Control = part[0]
		if not is_instance_valid(control):
			continue
		var home: Vector2 = control.position
		var delay: float = float(part[2]) * seconds
		var length: float = seconds * 0.5
		control.position = home + (part[1] as Vector2)
		_slide_tween.tween_property(control, "position", home, length).set_delay(delay).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_slide_tween.tween_property(control, "modulate:a", 1.0, length).set_delay(delay)
	# Home again by the containers' own sort (one may have re-sorted while the parts slid).
	_slide_tween.chain().tween_callback(func() -> void:
		_settle_slide()
		_done())


func _settle_slide() -> void:
	for part: Array in _slide:
		var control: Control = part[0]
		if is_instance_valid(control):
			control.modulate.a = 1.0
			# The container puts it home on its next sort.
			var parent := control.get_parent() as Container
			if parent != null:
				parent.queue_sort()


func _done() -> void:
	if not _running:
		return
	_running = false
	finished.emit()


## Everything in place at once (a key or a click while the opening runs).
func skip() -> void:
	if not _running:
		return
	# The banners down at once too.
	sliding.emit(0.0)
	_held = false
	_slid = true
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	if _step_tween != null and _step_tween.is_valid():
		_step_tween.kill()
	_set_step(1.0)
	_stepped = true
	if arena != null and is_instance_valid(arena) and arena.laying():
		arena.skip()
	if view != null and is_instance_valid(view) and view.staged:
		view.stage(_target, _height, _zoom, 0.0)
	_laid = true
	_settle_slide()
	_done()


## A key or a click while the opening runs skips it.
func _input(event: InputEvent) -> void:
	if not _running or instant:
		return
	if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
		skip()
		# Esc and the menu key still open (the opening is put in place first); any other press is
		# only the skip.
		if not event.is_action(&"pause_game") and not event.is_action(&"menu_open"):
			get_viewport().set_input_as_handled()


## The fight turned from 切磋 to 死斗: the ring and the veil restained (`seconds`; not skipped).
func restyle(mode: int) -> void:
	_mode = mode
	var seconds: float = BattlePace.real_seconds(GameContent.catalog().pacing().feel.arena_restyle_seconds)
	if arena != null and is_instance_valid(arena):
		arena.restyle(mode, seconds)


## 战斗绝招 (DECISIONS「战斗绝招」): the map round the fight darker by `deepen` for `seconds` (a
## special opens), then as the fight's look has it again.
func dim(deepen: float, seconds: float) -> void:
	if arena == null or not is_instance_valid(arena) or seconds <= 0.0 or deepen <= 0.0:
		return
	arena.shade(deepen, seconds * 0.25)
	if _dim_tween != null and _dim_tween.is_valid():
		_dim_tween.kill()
	_dim_tween = create_tween()
	_dim_tween.tween_interval(seconds)
	_dim_tween.tween_callback(_undim)


## Whether the veil holds a special's dark now (tests).
func dimmed() -> bool:
	return _dim_tween != null and _dim_tween.is_valid() and _dim_tween.is_running()


func _undim() -> void:
	if arena != null and is_instance_valid(arena):
		arena.shade(0.0, 0.35)


## The fight is over: the ring and the veil fade, the fighters step back to where their bodies
## stand and the camera is given back over `seconds` (0: at once).
func close(seconds: float = -1.0) -> void:
	if _dim_tween != null and _dim_tween.is_valid():
		_dim_tween.kill()
	_finish_landing()
	var feel: FeelDefinition = GameContent.catalog().pacing().feel
	var back: float = maxf(feel.battle_zoom_seconds, feel.arena_take_down_seconds) if seconds < 0.0 else seconds
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	if _step_tween != null and _step_tween.is_valid():
		_step_tween.kill()
	if _running:
		_settle_slide()
	_running = false
	if arena != null and is_instance_valid(arena):
		arena.take_down(feel.arena_take_down_seconds if seconds < 0.0 else seconds)
	arena = null
	backdrop = null
	var shown: WorldVoxelView = view if view != null and is_instance_valid(view) else null
	if shown != null and shown.staged:
		shown.unstage(back)
	_landing = [shown]
	if back > 0.0 and shown != null and shown.placing():
		_land_tween = create_tween()
		_land_tween.tween_method(_set_land, shown.placed_blend, 0.0, back).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
		_land_tween.tween_callback(_finish_landing)
	else:
		_finish_landing()
	view = null
	_map = null
	_walled = -1
	_local.clear()
	_spots.clear()
	_mine.clear()
	_theirs.clear()
	_step = 0.0


func _set_land(blend: float) -> void:
	var shown: Variant = _landing[0] if _landing.size() > 0 else null
	if shown != null and is_instance_valid(shown):
		(shown as WorldVoxelView).placed_blend = blend


## The stepping back done (or cut short by the next opening): every figure on its body again.
func _finish_landing() -> void:
	if _land_tween != null and _land_tween.is_valid():
		_land_tween.kill()
	_land_tween = null
	if _landing.is_empty():
		return
	var shown: Variant = _landing[0]
	_landing = []
	if shown != null and is_instance_valid(shown):
		(shown as WorldVoxelView).release_placed()
		(shown as WorldVoxelView).occlusion.clear_show()


## Whether figures are still stepping back after a fight (tests).
func landing() -> bool:
	return not _landing.is_empty()
