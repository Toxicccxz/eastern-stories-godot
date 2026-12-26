class_name BattleArena
extends Node3D

## 战斗观感 A (DECISIONS「战斗观感 A」): the ground a fight is fought on — where its fighters stand
## on the map, nothing built and nothing raised. The fighters' places (formation(): the player on
## the left, their side behind them, the other side on the right) are set down on free ground near
## the fight's middle (settle()): walkable cells clear of walls, furniture and bystanders. Round
## them one brush stroke is drawn on the ground (VoxelBackdrop's ring) with a brush's sound, the
## mode's own sounds as it closes (a 切磋's gong, a 死斗's drum and scrape); the map dims away from
## it (the backdrop's veil; the mode says how dark). The stroke's ink is the mode's (a 切磋's thin
## black, a 死斗's dark red); what it blew outward is the ground's (leaves on grass, dust on earth,
## chips on paving: battle_stage.json ring.grounds). A heavy or felling blow sends a ripple out
## from the stroke (ripple()), a special's opening lights it (flare()); a 切磋 that turns 死斗
## restains it (restyle()). At the fight's end it fades (take_down()).
## Presentation only: it is drawn over the voxel world, never in the 2D map; it moves no body,
## blocks nothing and is not saved.

signal laid
const DATA_PATH: String = "res://data/common/battle_stage.json"
## A 2D cell is this many pixels (the map's walking grid).
const CELL: float = 16.0
## A body's half-width on the 2D map: a place nearer than this to a wall is not free.
const BODY: float = 6.0

static var _data: Dictionary = {}

var look_key: String = ""
## The pass over the screen that draws the veil and the ring.
var backdrop: VoxelBackdrop
var _look: Dictionary = {}
var _ring: Dictionary = {}
## The ring in the arena's own frame (units): its middle (x, and z as y) and its radius.
var _centre := Vector2.ZERO
var _radius: float = 0.0
## The fighters' places' box in the same frame.
var _box := Rect2()
var _seed: int = 0
var _laying: bool = false
var _taking_down: bool = false
var _draw_tween: Tween
var _wave_tween: Tween
var _glow_tween: Tween
var _restyle_tween: Tween
var _grow_tween: Tween
var _pulse_tween: Tween
## How much darker than its look the veil is held now (a special's dark).
var _deepen: float = 0.0
var _light: OmniLight3D


## The stage's data (battle_stage.json), read once.
static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_data = parsed if parsed is Dictionary else {}
	return _data


## The look's key for a fight's mode: spar, lesson, else lethal (a story fight too).
static func look_for(mode: int) -> String:
	match mode:
		CombatEncounterMode.Value.SPAR:
			return "spar"
		CombatEncounterMode.Value.LESSON:
			return "lesson"
	return "lethal"


## The fighters' places in the fight's own frame (2D px: x to the camera's right, y toward the
## camera), by `formation` (battle_stage.json): the player on the left, their side's others
## behind them (further left), the other side on the right facing them, `rows` to a column (the
## first in front), each column's back rows a little further out. `mine`: the player first, then
## those on their side; `theirs`: the other side, the one the player faces first.
static func formation(mine: Array[StringName], theirs: Array[StringName], data_formation: Dictionary) -> Dictionary[StringName, Vector2]:
	var spots: Dictionary[StringName, Vector2] = {}
	var gap: float = float(data_formation.get("gap", 2.4))
	var column: float = float(data_formation.get("column", 1.1))
	var row: float = float(data_formation.get("row", 1.0))
	var rows: int = maxi(1, int(data_formation.get("rows", 3)))
	var stagger: float = float(data_formation.get("stagger", 0.35))
	for side: int in 2:
		var ids: Array[StringName] = mine if side == 0 else theirs
		var sign: float = -1.0 if side == 0 else 1.0
		# The player stands alone in front; their helpers' columns are behind them.
		var columns: Array[Array] = []
		var rest: Array[StringName] = ids.duplicate()
		if side == 0 and not rest.is_empty():
			columns.append([rest.pop_front()])
		while not rest.is_empty():
			var count: int = mini(rows, rest.size())
			columns.append(rest.slice(0, count))
			rest = rest.slice(count)
		for at: int in columns.size():
			var people: Array = columns[at]
			for index: int in people.size():
				var depth: float = (float(index) - float(people.size() - 1) / 2.0) * row
				if people.size() == 3:
					depth = [0.0, -row, row][index]
				var out: float = gap / 2.0 + float(at) * column + stagger * signf(-depth)
				spots[people[index]] = Vector2(sign * out, depth) * VoxelMapGeometry.UNIT
	return spots


## A place of the fight's own frame (px) on the 2D map, the frame's middle at `middle` and turned
## by `yaw` (the camera's).
static func on_map(middle: Vector2, yaw: float, spot: Vector2) -> Vector2:
	return middle + spot.rotated(-yaw)


## Whether a 2D point of `map` is free ground: a walkable cell, a body's width clear of walls,
## door wings and furniture, and of `others` (those standing by, their 2D points).
static func free_ground(map: WorldMapController, near: Vector2, reach: float, others: Array[Vector2] = []) -> Callable:
	var blocked: Array[Rect2] = []
	var around := Rect2(near, Vector2.ZERO).grow(reach)
	for rect: Rect2 in _blocked_rects(map):
		var grown: Rect2 = rect.grow(BODY)
		if grown.intersects(around):
			blocked.append(grown)
	var parts: WorldMapStaticNodes = map.static_nodes()
	return func(point: Vector2) -> bool:
		if not parts.walkable_tile(point):
			return false
		for rect: Rect2 in blocked:
			if rect.has_point(point):
				return false
		for other: Vector2 in others:
			if other.distance_to(point) < BODY * 2.5:
				return false
		return true


## The fight's middle on `map` (2D px): the point nearest `middle` (within arena.search_cells)
## from which every place of `local` (formation()'s, turned by `yaw`) stands on free ground and
## is reached over free ground; where there is none, the one that frees the most places. `cost`:
## settle_on()'s.
static func settle(map: WorldMapController, middle: Vector2, yaw: float, local: Array[Vector2], others: Array[Vector2] = [], cost: Callable = Callable()) -> Vector2:
	var cells: int = int(data().get("arena", {}).get("search_cells", 6))
	return settle_on(free_ground(map, middle, settle_reach(local), others), middle, yaw, local, cells, cost)


## How far from the middle given to settle() a place of `local` may come to stand (2D px).
static func settle_reach(local: Array[Vector2]) -> float:
	var cells: int = int(data().get("arena", {}).get("search_cells", 6))
	var reach: float = float(cells) * CELL + BODY
	for spot: Vector2 in local:
		reach = maxf(reach, float(cells) * CELL + spot.length() + BODY)
	return reach


## settle() over `free` (a Callable of a 2D point). `cost` (战斗界面重做 包 3, BattleLens.cost():
## a Callable of the places on the map for one middle, giving what standing there costs in
## cells): among the nearest lens.foreground.candidates middles everyone stands on, the one
## whose cost and distance (in cells) together are least; without it the nearest, as ever.
static func settle_on(free: Callable, middle: Vector2, yaw: float, local: Array[Vector2], cells: int, cost: Callable = Callable()) -> Vector2:
	var offsets: Array[Vector2i] = []
	for y: int in range(-cells, cells + 1):
		for x: int in range(-cells, cells + 1):
			offsets.append(Vector2i(x, y))
	offsets.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var near: int = a.length_squared()
		var far: int = b.length_squared()
		return near < far or (near == far and a < b))
	var best: Vector2 = middle
	var most: int = -1
	var least: float = INF
	var tried: int = 0
	var limit: int = maxi(1, int(data().get("lens", {}).get("foreground", {}).get("candidates", 24)))
	for offset: Vector2i in offsets:
		var far: float = Vector2(offset).length()
		# (Nearest first: none further can cost less than its own distance.)
		if most == local.size() and (far >= least or tried >= limit):
			break
		var at: Vector2 = middle + Vector2(offset) * CELL
		var count: int = standing(free, at, yaw, local)
		if count < local.size() or not cost.is_valid():
			if count > most:
				most = count
				best = at
			if count == local.size():
				break
			continue
		var places: Array[Vector2] = []
		for spot: Vector2 in local:
			places.append(on_map(at, yaw, spot))
		var price: float = far + float(cost.call(places))
		tried += 1
		if most < count or price < least:
			most = count
			least = price
			best = at
	return best


## How many of `local`'s places stand free with the fight's middle at `at`: the place itself and
## the way to it from the middle (no one is set down behind a wall or across a counter).
static func standing(free: Callable, at: Vector2, yaw: float, local: Array[Vector2]) -> int:
	if not free.call(at):
		return 0
	var count: int = 0
	for spot: Vector2 in local:
		var to: Vector2 = on_map(at, yaw, spot)
		var steps: int = maxi(1, ceili(spot.length() / (CELL * 0.5)))
		var clear: bool = true
		for step: int in range(1, steps + 1):
			if not free.call(at.lerp(to, float(step) / float(steps))):
				clear = false
				break
		if clear:
			count += 1
	return count


## Whether the room around `point` (2D, on `map`) is small: few free cells within eight (the
## camera looks down more steeply there, so the view stays inside the room).
static func small_room(map: WorldMapController, point: Vector2) -> bool:
	var blocked: Array[Rect2] = _blocked_rects(map)
	var parts: WorldMapStaticNodes = map.static_nodes()
	var free := func(cell: Vector2i) -> bool:
		var centre: Vector2 = point + Vector2(cell) * CELL
		if not parts.walkable_tile(centre):
			return false
		for rect: Rect2 in blocked:
			if rect.has_point(centre):
				return false
		return true
	return _free_around(Vector2i.ZERO, free) < int(data().get("arena", {}).get("small_cells", 64))


## Whether the room around `cell` is small: its free cells within eight cells.
static func _free_around(cell: Vector2i, free: Callable) -> int:
	var count: int = 0
	for y: int in range(cell.y - 8, cell.y + 9):
		for x: int in range(cell.x - 8, cell.x + 9):
			if free.call(Vector2i(x, y)):
				count += 1
	return count


## The map's walls, door wings and furniture as 2D rectangles.
static func _blocked_rects(map: WorldMapController) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for collision: CollisionShape2D in map.static_nodes().static_shapes:
		if collision.disabled or collision.shape == null:
			continue
		rects.append(collision.global_transform * collision.shape.get_rect())
	return rects


## The ring's shape and what it blows outward on ground of `kind` (the map's terrain kind there;
## battle_stage.json ring, its `grounds` by kind): width, gap, grain, ink, specks (how many),
## colour (theirs).
static func ring_for(kind: String) -> Dictionary:
	var ring: Dictionary = data().get("ring", {})
	var result: Dictionary = {
		"width": float(ring.get("width", 0.3)), "gap": float(ring.get("gap", 0.5)), "grain": float(ring.get("grain", 0.0)),
		"ink": float(ring.get("ink", 1.0)), "specks": float(ring.get("specks", 0.4)), "colour": String(ring.get("colour", "b8a080e0")),
	}
	for ground: Dictionary in ring.get("grounds", []):
		if kind in ground.get("kinds", []):
			result["specks"] = float(ground.get("specks", result["specks"]))
			result["colour"] = String(ground.get("colour", result["colour"]))
			break
	return result


## The ring's radius (units).
func radius() -> float:
	return _radius


## The ring's middle in the world.
func centre() -> Vector3:
	return global_transform * Vector3(_centre.x, 0.0, _centre.y) if is_inside_tree() else transform * Vector3(_centre.x, 0.0, _centre.y)


## The ring's box in the arena's own frame (units; x along its x, y along its z), `margin` wider
## all round (a lunge to its edge).
func footprint(margin: float) -> Rect2:
	if _radius <= 0.0:
		return Rect2()
	return Rect2(_centre - Vector2(_radius, _radius), Vector2(_radius, _radius) * 2.0).grow(margin)


## The box of the fighters' places in the arena's own frame (units), `margin` wider all round:
## what stands between it and the eye gives way, not everything round the ring.
func standing_box(margin: float) -> Rect2:
	return _box.grow(margin)


## Whether the ring is still being drawn.
func laying() -> bool:
	return _laying


## The ring round `spots` (formation()'s places, the fight's own px) in `mode`'s look, on ground
## of `ground` kind: drawn over `seconds` after `delay` (0 seconds: there at once, no brush's
## sound). `place_seed`: the same place, the same stroke.
func lay(spots: Array[Vector2], mode: int, seconds: float, delay: float = 0.0, place_seed: int = 0, ground: String = "") -> void:
	look_key = look_for(mode)
	_look = data().get("looks", {}).get(look_key, {})
	_ring = ring_for(ground)
	_seed = place_seed
	_measure(spots)
	if backdrop == null:
		backdrop = VoxelBackdrop.new()
		add_child(backdrop)
	backdrop.set_look(_veil_look(0.0))
	_apply()
	_lamp()
	backdrop.ring_drawn = 0.0
	_laying = true
	if seconds <= 0.0 or not is_inside_tree():
		_finish_laying(true)
		return
	_draw_tween = create_tween()
	if delay > 0.0:
		_draw_tween.tween_interval(delay)
	_draw_tween.tween_callback(_brush_sound)
	_draw_tween.tween_property(backdrop, "ring_drawn", 1.0, seconds).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_draw_tween.tween_callback(_finish_laying.bind(false))


## The ring's middle and radius for `spots`: round all of them with ring.margin to spare, never
## smaller than ring.min_radius.
func _measure(spots: Array[Vector2]) -> void:
	var ring: Dictionary = data().get("ring", {})
	var box := Rect2()
	for index: int in spots.size():
		var at: Vector2 = spots[index] / VoxelMapGeometry.UNIT
		box = Rect2(at, Vector2.ZERO) if index == 0 else box.expand(at)
	_box = box
	_centre = box.get_center()
	var far: float = 0.0
	for spot: Vector2 in spots:
		far = maxf(far, (spot / VoxelMapGeometry.UNIT).distance_to(_centre))
	_radius = maxf(float(ring.get("min_radius", 2.0)), far + float(ring.get("margin", 0.9)))


## The ring and the veil where the arena stands now.
func _apply() -> void:
	if backdrop == null:
		return
	var veil: Dictionary = data().get("backdrop", {})
	var inner: float = _radius * float(veil.get("inner", 1.15))
	backdrop.set_ring(_radius, _ring, float(posmod(_seed, 997)) * 0.173)
	backdrop.hold(centre(), rotation.y, inner, inner + float(veil.get("reach", 9.0)))
	# 手机稳 30 帧: a phone's 低 draws no rim (four more looks at the depth a pixel).
	var rim: Dictionary = data().get("rim", {})
	var beyond: float = float(rim.get("beyond", 0.6))
	# One thrown back or leaning far keeps it: `aside` further along the line they fight on.
	var half: Vector2 = _box.size / 2.0 + Vector2(beyond + float(rim.get("aside", 0.7)), beyond)
	backdrop.set_rim(half if GraphicsQuality.stage_lights() else Vector2.ZERO, float(rim.get("px", 2.0)), float(rim.get("apart", 0.07)))


## The arena moved or turned: the ring and the veil follow.
func placed() -> void:
	_apply()
	_lamp()


## The look of the veil and the ring's colours now, the veil `deepen` darker.
func _veil_look(deepen: float) -> Dictionary:
	var look: Dictionary = (_look.get("backdrop", {}) as Dictionary).duplicate()
	look["strength"] = minf(0.92, float(look.get("strength", 0.35)) + deepen)
	look["ink"] = String(_look.get("ink", "0b0b0ddb"))
	look["glow"] = String(_look.get("ring_glow", "ffd08a"))
	look["specks"] = String(_ring.get("colour", "b8a080e0"))
	look["rim"] = String(_look.get("rim", "fff0cc00"))
	return look


## The veil `deepen` darker (0: as the look has it) over `seconds`.
func shade(deepen: float, seconds: float) -> void:
	_deepen = deepen
	if backdrop != null:
		backdrop.set_look(_veil_look(deepen), seconds)


## 战斗观感 B: a blow landed with weight — the map round the fight `extra` darker at once and the
## dark drawn in `close` of the way to the ring's edge, held `hold`, then back over `back` to
## where it was (a special's dark kept).
func pulse(extra: float, hold: float, back: float, close: float = 0.0) -> void:
	if backdrop == null or _taking_down or extra <= 0.0 or back <= 0.0 or not is_inside_tree():
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	backdrop.set_look(_veil_look(_deepen + extra), 0.04)
	backdrop.press(close, 0.04)
	_pulse_tween = create_tween()
	_pulse_tween.tween_interval(0.04 + maxf(hold, 0.0))
	_pulse_tween.tween_callback(func() -> void:
		backdrop.set_look(_veil_look(_deepen), back)
		backdrop.press(0.0, back))
	_pulse_tween.tween_interval(back)


## Whether the map is held darker for a blow now (tests).
func pulsing() -> bool:
	return _pulse_tween != null and _pulse_tween.is_valid() and _pulse_tween.is_running()


## One who joined: the ring drawn wider (quickly, no sound) when `spots` need it.
func grow_to(spots: Array[Vector2]) -> void:
	if backdrop == null or _taking_down:
		return
	var from_centre: Vector2 = _centre
	var from_radius: float = _radius
	_measure(spots)
	if from_centre.is_equal_approx(_centre) and is_equal_approx(from_radius, _radius):
		return
	if _laying:
		skip()
	if _grow_tween != null and _grow_tween.is_valid():
		_grow_tween.kill()
	var to_centre: Vector2 = _centre
	var to_radius: float = _radius
	var seconds: float = BattlePace.real_seconds(GameContent.catalog().pacing().feel.arena_restyle_seconds) * 0.5
	if seconds <= 0.0 or not is_inside_tree():
		_apply()
		_lamp()
		return
	_grow_tween = create_tween()
	_grow_tween.tween_method(func(share: float) -> void:
		_centre = from_centre.lerp(to_centre, share)
		_radius = lerpf(from_radius, to_radius, share)
		_apply()
		_lamp(), 0.0, 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## A lamp of the fight's own over the ring's middle (the look's `light`): the fighters read clear
## at night and against the dimmed map.
func _lamp() -> void:
	# 手机稳 30 帧: a phone's 低 lights no fight.
	if not GraphicsQuality.stage_lights():
		return
	if _light == null:
		_light = OmniLight3D.new()
		_light.name = "StageLight"
		_light.shadow_enabled = false
		add_child(_light)
	var lamp: Dictionary = _look.get("light", {})
	_light.light_color = Color(String(lamp.get("colour", "ffe6c0")))
	_light.light_energy = float(lamp.get("energy", 0.6))
	_light.omni_range = maxf(float(lamp.get("range", 6.0)), _radius * 2.2)
	_light.position = Vector3(_centre.x, float(lamp.get("height", 3.2)), _centre.y + float(lamp.get("forward", 1.2)))


func _brush_sound() -> void:
	var sound: Array = data().get("ring", {}).get("sound", ["brush", 1.0, -3.0])
	if sound.size() >= 3:
		BattleSounds.cue(StringName(sound[0]), float(sound[1]), float(sound[2]))


## The stroke whole at once (a key pressed during the opening).
func skip() -> void:
	if not _laying:
		return
	if _draw_tween != null and _draw_tween.is_valid():
		_draw_tween.kill()
	_finish_laying(false)


func _finish_laying(quiet: bool) -> void:
	_laying = false
	if backdrop != null:
		backdrop.ring_drawn = 1.0
	if not quiet:
		_done_sounds()
	laid.emit()


func _done_sounds() -> void:
	for sound: Array in _look.get("done_sounds", []):
		BattleSounds.cue(StringName(sound[0]), float(sound[1]), float(sound[2]))


## 战斗特效: the ground answers a blow — a ripple goes out from the stroke over `seconds`. Not
## while the ring is being drawn or fading.
func ripple(seconds: float) -> void:
	if _laying or _taking_down or backdrop == null or seconds <= 0.0 or not is_inside_tree():
		return
	if _wave_tween != null and _wave_tween.is_valid():
		_wave_tween.kill()
	backdrop.ring_wave = 0.0
	_wave_tween = create_tween()
	_wave_tween.tween_property(backdrop, "ring_wave", 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_wave_tween.tween_callback(func() -> void: backdrop.ring_wave = 0.0)


## Whether a ripple is going out (tests).
func rippling() -> bool:
	return _wave_tween != null and _wave_tween.is_valid() and _wave_tween.is_running()


## 战斗特效: the stroke lit in its look's glow — `strength` at once, dying away over `seconds`.
func flare(strength: float, seconds: float) -> void:
	if _taking_down or backdrop == null or seconds <= 0.0 or strength <= 0.0 or not is_inside_tree():
		return
	if _glow_tween != null and _glow_tween.is_valid():
		_glow_tween.kill()
	backdrop.ring_glow = clampf(strength * 0.7, 0.0, 1.0)
	_glow_tween = create_tween()
	_glow_tween.tween_property(backdrop, "ring_glow", 0.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Whether the stroke is lit (tests).
func flaring() -> bool:
	return _glow_tween != null and _glow_tween.is_valid() and _glow_tween.is_running()


## The ring and the veil restained into `mode`'s look over `seconds` (a 切磋 turned 死斗), a
## ripple going out as it turns, the new look's sounds as it is done.
func restyle(mode: int, seconds: float) -> void:
	var key: String = look_for(mode)
	if key == look_key or backdrop == null:
		return
	if _laying:
		skip()
	look_key = key
	_look = data().get("looks", {}).get(key, {})
	_lamp()
	backdrop.set_look(_veil_look(0.0), seconds)
	if _restyle_tween != null and _restyle_tween.is_valid():
		_restyle_tween.kill()
	if seconds <= 0.0 or not is_inside_tree():
		_done_sounds()
		return
	ripple(seconds)
	_restyle_tween = create_tween()
	_restyle_tween.tween_interval(seconds)
	_restyle_tween.tween_callback(_done_sounds)


func restyling() -> bool:
	return _restyle_tween != null and _restyle_tween.is_valid() and _restyle_tween.is_running()


## The ring and the veil fade over `seconds`, then the arena is freed (0: at once).
func take_down(seconds: float) -> void:
	_laying = false
	_taking_down = true
	for tween: Tween in [_draw_tween, _wave_tween, _glow_tween, _restyle_tween, _grow_tween, _pulse_tween]:
		if tween != null and tween.is_valid():
			tween.kill()
	if seconds <= 0.0 or not is_inside_tree() or backdrop == null:
		queue_free()
		return
	var down: Tween = create_tween().set_parallel(true)
	down.tween_property(backdrop, "amount", 0.0, seconds).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	if _light != null:
		down.tween_property(_light, "light_energy", 0.0, seconds)
	down.chain().tween_callback(queue_free)


func taking_down() -> bool:
	return _taking_down
