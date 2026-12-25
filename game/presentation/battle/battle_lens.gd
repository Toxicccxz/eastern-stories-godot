class_name BattleLens
extends RefCounted

## 战斗界面重做 包 3 (build/plans, 计划四「近而低」): the picture interface's camera. It stands
## nearer and lower than the old panel's (battle_stage.json `lens` over `camera`), and how low
## goes by where the fight is (case_of()): open ground, the camera's side close against a wall
## or a house (or a small room), a crowd. Lower, the eye meets more of what stands on the map,
## so what the map knows to stand high (heights()) and the crowns its trees hold up (crowns())
## say how much of the fighters they would stand before (covered()): that picks the walled case
## and, among the places a fight may be set down, the one with the clearest foreground (cost(),
## BattleArena.settle()). What still stands before
## them gives way as dots (VoxelOcclusion.lend()). The training show looks through it too
## (hold() / release(): no fight, the figures where they stand).
## On with the picture interface (BattleFace), so the two change together; the old panel keeps
## the old camera untouched. Presentation only: it reads the map and the voxel layout, and
## moves nothing but the camera and where figures are drawn.

const OPEN: String = "open"
const WALLED: String = "walled"
const CROWD: String = "crowd"
## A figure's height (units): cover is counted up to here.
const FIGURE: float = 1.8
## The ground kind a blocked box is (where the view keeps it: VoxelMapGeometry.terrain_cells).
const BLOCKED_KIND: String = "blocked"
## How far past the reach a blocked box's middle may lie and still be looked at (2D px): half
## of the longest piece of furniture. (A wall's kinds are looked at wherever they are.)
const THING_REACH: float = 160.0
## How far off its root a tree's leaves may reach (2D px): the widest canopy, and how far off
## the root its middle lies. A tree standing farther from the ground asked about is not measured.
const CROWN_REACH: float = 320.0


## The crowns over a piece of ground (crowns()), each an upright drum: `discs` where its middle
## is on the 2D map and how far it reaches round it (px), `spans` from how high to how high its
## leaves hang (units). `far`: how far off the eye stands (units) — what is past it hides nobody.
class Canopy:
	extends RefCounted
	## How wide a strip of the ground is (px): met() sorts the discs into strips lying along
	## the way to the eye, so a sight line asks only those of its own (a cliff's growth can
	## hang hundreds of crowns over one piece of ground).
	const STRIP: float = 32.0
	var discs := PackedVector3Array()
	var spans := PackedVector2Array()
	var far: float = 0.0
	var _strips: Dictionary[int, PackedInt32Array] = {}
	var _sorted_for := Vector2.ZERO
	var _sorted: int = -1

	## Which discs a sight line toward `way` may pass through: those reaching into the strip
	## it runs in, `line` px across that way (a point's cross with it).
	func met(way: Vector2, line: float) -> PackedInt32Array:
		if _sorted != discs.size() or _sorted_for != way:
			_sorted = discs.size()
			_sorted_for = way
			_strips.clear()
			for index: int in discs.size():
				var disc: Vector3 = discs[index]
				var middle: float = Vector2(disc.x, disc.y).cross(way)
				for strip: int in range(floori((middle - disc.z) / STRIP), floori((middle + disc.z) / STRIP) + 1):
					var row: PackedInt32Array = _strips.get(strip, PackedInt32Array())
					row.append(index)
					_strips[strip] = row
		return _strips.get(floori(line / STRIP), PackedInt32Array())


## The lens's data (battle_stage.json `lens`).
static func data() -> Dictionary:
	return BattleArena.data().get("lens", {})


## Whether fights are framed through it now.
static func on() -> bool:
	return BattleFace.picture() and not data().is_empty()


## The case a fight takes: `walled` (the camera's side against a wall, or a small room), `most`
## the greater number of fighters on one side. Of those that apply, the steepest.
static func case_of(walled: bool, most: int) -> String:
	var cases: Dictionary = data().get("cases", {})
	var best: String = OPEN
	var applying: Array[String] = []
	if walled:
		applying.append(WALLED)
	if most >= int(data().get("crowd_from", 3)):
		applying.append(CROWD)
	for key: String in applying:
		if cases.has(key) and pitch(key, false) > pitch(best, false):
			best = key
	return best


## `key`'s pitch in degrees, `near` while the blows are told.
static func pitch(key: String, near: bool) -> float:
	var cases: Dictionary = data().get("cases", {})
	var case: Dictionary = cases.get(key, cases.get(OPEN, {}))
	return float(case.get("near_pitch_degrees" if near else "pitch_degrees", 20.0))


## The camera's numbers for `key` in the shape of battle_stage.json `camera`: the old camera's
## own with the lens's sizes and the case's pitches over them (a small room has no pitch of its
## own here: it is the walled case).
static func camera(key: String) -> Dictionary:
	var numbers: Dictionary = (BattleArena.data().get("camera", {}) as Dictionary).duplicate()
	var lens: Dictionary = data()
	for size: String in ["size", "near_size"]:
		if lens.has(size):
			numbers[size] = lens[size]
	numbers["pitch_degrees"] = pitch(key, false)
	numbers["near_pitch_degrees"] = pitch(key, true)
	numbers["small_pitch_degrees"] = pitch(key, false)
	return numbers


## The way to the camera on the 2D map (a unit vector) for the view's `yaw`.
static func toward(yaw: float) -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


## How much of the figures standing at `spots` (2D px) is behind something for a camera at
## `pitch_degrees` standing `way` of them (toward()): for each, the share of its height under
## the sight lines that `tall` (a 2D point's height in units, 0 for open ground) cuts within
## `reach` units, and of the rest the share whose sight lines pass through a crown of `over`
## (leaves hang: the eye looks under a high crown at who stands below it, and meets it before
## who stands far behind) — looked for down its middle and, a figure having a width, `shoulder`
## px to either side; their mean, 0 (all clear) .. 1 (all behind).
static func covered(tall: Callable, spots: Array[Vector2], way: Vector2, pitch_degrees: float, reach: float, shoulder: float = 0.0, over: Canopy = null) -> float:
	if spots.is_empty() or not tall.is_valid():
		return 0.0
	var rise: float = tan(deg_to_rad(pitch_degrees))
	var steps: int = ceili(reach * VoxelMapGeometry.UNIT / BattleArena.CELL)
	var across := Vector2(-way.y, way.x) * shoulder
	var lines: Array[Vector2] = [Vector2.ZERO]
	if shoulder > 0.0:
		lines = [Vector2.ZERO, across, -across]
	var hidden: float = 0.0
	var hung: bool = over != null and not over.discs.is_empty()
	for spot: Vector2 in spots:
		for line: Vector2 in lines:
			var under: float = 0.0
			for step: int in range(1, steps + 1):
				var along: float = float(step) * BattleArena.CELL
				var height: float = float(tall.call(spot + line + way * along))
				if height > 0.0:
					# The sight line from the figure at height y clears it where y + run * rise >= height.
					under = maxf(under, height - along / VoxelMapGeometry.UNIT * rise)
					if under >= FIGURE:
						break
			under = clampf(under, 0.0, FIGURE)
			if hung and under < FIGURE:
				under += _behind_leaves(over, spot + line, way, rise, under)
			hidden += under / FIGURE
	return hidden / float(spots.size() * lines.size())


## How much of a figure standing at `from` (2D px), over what is hidden of it from the ground up
## already (`under`, units), the drums of `over` stand before on the way `way`: the heights whose
## sight line, rising `rise` a unit, passes through one of them before it reaches the eye.
static func _behind_leaves(over: Canopy, from: Vector2, way: Vector2, rise: float, under: float) -> float:
	var parts := PackedVector2Array()
	for index: int in over.met(way, from.cross(way)):
		var disc: Vector3 = over.discs[index]
		var to := Vector2(disc.x, disc.y) - from
		var aside: float = absf(to.cross(way))
		if aside >= disc.z:
			continue
		# From where the line enters the drum to where it leaves it (units along the ground).
		var along: float = to.dot(way)
		var half: float = sqrt(disc.z * disc.z - aside * aside)
		var near: float = maxf(0.0, along - half) / VoxelMapGeometry.UNIT
		var beyond: float = minf(over.far, (along + half) / VoxelMapGeometry.UNIT)
		if beyond <= near:
			continue
		# The line from height y is in the leaves somewhere on that stretch where
		# low <= y + run * rise <= high for a run of it.
		var span: Vector2 = over.spans[index]
		var low: float = maxf(under, span.x - beyond * rise)
		var high: float = minf(FIGURE, span.y - near * rise)
		if high > low:
			# (One crown before all that is left of the figure: no need to ask the others.)
			if low <= under and high >= FIGURE:
				return FIGURE - under
			parts.append(Vector2(low, high))
	if parts.is_empty():
		return 0.0
	parts.sort()
	var behind: float = 0.0
	var reached: float = under
	for part: Vector2 in parts:
		if part.y > reached:
			behind += part.y - maxf(part.x, reached)
			reached = part.y
	return behind


## Half a figure's width (px) for covered(): battle_stage.json lens.heights.shoulder (units).
static func shoulder() -> float:
	return float(data().get("heights", {}).get("shoulder", 0.0)) * VoxelMapGeometry.UNIT


## What stands high round `near` (2D px, within `reach` px) on `map` as `view` shows it: a
## Callable of a 2D point giving the height there in units, 0 where the ground is open. Walls
## (not those cut low for the view's side), rock as high as the map raises it (VoxelCliffs),
## buildings (but one a fighter of `standing` is inside: its roof is off) and the prop kinds of
## `walled.kinds` that carry a height. With `everything` also what the map only knows to block:
## a wood's ground, furniture (the layout's blocked boxes), the stems of the trees the view
## drew one by one (what they hold up hangs over the ground and is no height of it: crowns()),
## and `bystanders` (their 2D points).
static func heights(view: WorldVoxelView, map: WorldMapController, near: Vector2, reach: float, standing: Array[Vector2], everything: bool, bystanders: Array[Vector2] = []) -> Callable:
	var houses: Array = _houses(view, near, reach)
	var over: Dictionary[Vector2i, PackedInt32Array] = {}
	return _roofed(_standing_high(view, map, near, reach, everything, bystanders), houses[0], houses[1], standing, over)


## The map's cell a 2D point lies in, as VoxelMapGeometry keys it (its middle, px).
static func _cell(point: Vector2) -> Vector2i:
	return Vector2i(floori(point.x / 16.0) * 16 + 8, floori(point.y / 16.0) * 16 + 8)


## The buildings round `near` (the voxel config's `buildings`): [their rects (2D px), how high
## each stands with its roof on (units)].
static func _houses(view: WorldVoxelView, near: Vector2, reach: float) -> Array:
	var rects: Array[Rect2] = []
	var tops: PackedFloat32Array = PackedFloat32Array()
	var around := Rect2(near, Vector2.ZERO).grow(reach)
	var roof: float = float(data().get("heights", {}).get("roof", 0.0))
	var layout: Dictionary = view.layout if view != null else {}
	for building: Dictionary in layout.get("buildings", []):
		var corners: Array = building.get("rect", [])
		if corners.size() < 4:
			continue
		var rect := Rect2(Vector2(corners[0], corners[1]), Vector2(corners[2] - corners[0], corners[3] - corners[1]))
		if rect.intersects(around):
			rects.append(rect)
			tops.append(float(building.get("height", 3.4)) + roof)
	return [rects, tops]


## `ground` (heights without the buildings) with _houses()'s over it — but one that somebody
## of `standing` is inside: the view takes its roof off. `over` remembers the houses over each
## cell (looked at in its middle, as the ground is): the caller's, one for all the places a
## fight tries over the same houses.
static func _roofed(ground: Callable, rects: Array[Rect2], tops: PackedFloat32Array, standing: Array[Vector2], over: Dictionary[Vector2i, PackedInt32Array]) -> Callable:
	if rects.is_empty():
		return ground
	var open: PackedInt32Array = PackedInt32Array()
	for index: int in rects.size():
		for spot: Vector2 in standing:
			if rects[index].has_point(spot):
				open.append(index)
				break
	return func(point: Vector2) -> float:
		var height: float = float(ground.call(point))
		var cell: Vector2i = _cell(point)
		if not over.has(cell):
			var found: PackedInt32Array = PackedInt32Array()
			var at := Vector2(cell)
			for index: int in rects.size():
				if rects[index].has_point(at):
					found.append(index)
			over[cell] = found
		for index: int in over[cell]:
			if not open.has(index):
				height = maxf(height, tops[index])
		return height


## heights() without the buildings. A point's height is its cell's (looked at in the cell's
## middle) and is worked out once: a fight's places are tried many at a time over the same
## ground (cost()).
static func _standing_high(view: WorldVoxelView, map: WorldMapController, near: Vector2, reach: float, everything: bool, bystanders: Array[Vector2]) -> Callable:
	var lens: Dictionary = data()
	var numbers: Dictionary = lens.get("heights", {})
	var around := Rect2(near, Vector2.ZERO).grow(reach)
	var trees: float = float(numbers.get("trees", 0.0))
	var thing: float = float(numbers.get("thing", 0.0))
	var person_height: float = float(numbers.get("person", 0.0))
	var boxes: Array[Rect2] = []
	var tops: PackedFloat32Array = PackedFloat32Array()
	var layout: Dictionary = view.layout if view != null else {}
	var kinds: Array = lens.get("walled", {}).get("kinds", [])
	var geometry: VoxelMapGeometry = view.geometry if view != null else null
	# The trees the view drew one by one here (set down by hand, or grown by a cliff): the
	# stem of each, in the cell its root stands in — a great tree's bole as wide as it was
	# built (VoxelCrown.girth()) — up to where its leaves begin; one that holds none up as
	# high as `trunk`, for a tree of full size. The box the map keeps clear round a tree is
	# wider than its stem and is no height (`clear`: no furniture where its cells stay blocked).
	var stems: Dictionary[Vector2i, float] = {}
	var clear: Array[Rect2] = []
	if everything and geometry != null:
		var bare: float = float(numbers.get("trunk", 0.0))
		var stand: Rect2 = around.grow(THING_REACH)
		for entry: Variant in geometry.crowned:
			# (One the story has not set out yet, or has taken away, stands before nobody.)
			if not is_instance_valid(entry) or not (entry as Node3D).is_visible_in_tree():
				continue
			var root := entry as Node3D
			var stood := Vector2(root.global_position.x, root.global_position.z) * VoxelMapGeometry.UNIT
			if not stand.has_point(stood):
				continue
			var drum: AABB = VoxelCrown.drum(root)
			var top: float = drum.position.y if drum.size.x > 0.0 else root.global_position.y + bare * root.global_transform.basis.y.length()
			if top <= 0.0:
				continue
			var girth: float = VoxelCrown.girth(root) * VoxelMapGeometry.UNIT
			if girth > BattleArena.CELL:
				boxes.append(Rect2(stood - Vector2(girth, girth) / 2.0, Vector2(girth, girth)))
				tops.append(top)
			else:
				var cell: Vector2i = _cell(stood)
				stems[cell] = maxf(stems.get(cell, 0.0), top)
	# Each with whether it is a blocked box of the map's own (a Furnishings node): outdoors the
	# view lays ground under those (VoxelMapGeometry._ground_under_blocks()), so no cell tells.
	var props: Array[Array] = []
	for prop: Dictionary in layout.get("props", []):
		props.append([prop, false])
	var furnishings: Node = map.get_node_or_null("Furnishings") if map != null else null
	if furnishings != null:
		var looked_at: Rect2 = around.grow(THING_REACH)
		for node: Node in furnishings.get_children():
			if node is Node2D and node.has_meta("look"):
				var kind: String = (node.get_meta("look") as Dictionary).get("kind", "")
				if kind in kinds or (everything and looked_at.has_point((node as Node2D).global_position)):
					props.append([VoxelMapGeometry.furnishing(node as Node2D), true])
	for entry: Array in props:
		var prop: Dictionary = entry[0]
		if not prop.has("at"):
			continue
		var kind: String = prop.get("kind", "")
		var at: Array = prop["at"]
		var size: Array = prop.get("size", [64, 32])
		var extent := Vector2(size[0], size[1])
		if posmod(roundi(float(prop.get("rotation", 0))), 180) == 90:
			extent = Vector2(extent.y, extent.x)
		var rect := Rect2(Vector2(at[0], at[1]) - extent / 2.0, extent)
		if not rect.intersects(around):
			continue
		# (A tree's own box is the ground it keeps clear: what stands there is its stem, above.)
		if kind in VoxelMapGeometry.CROWNED_KINDS:
			if entry[1]:
				clear.append(rect)
			continue
		var top: float = 0.0
		if kind in kinds and prop.has("height"):
			top = float(prop["height"])
		elif everything and entry[1]:
			top = thing
		if top > 0.0:
			boxes.append(rect)
			tops.append(top)
	var people: Dictionary[Vector2i, bool] = {}
	if everything:
		for person: Vector2 in bystanders:
			if around.has_point(person):
				people[_cell(person)] = true
	var cells: Dictionary[Vector2i, String] = {}
	var rock: Dictionary[Vector2i, float] = {}
	if geometry != null:
		cells = geometry.terrain_cells
		if geometry.cliffs != null:
			rock = geometry.cliffs.heights
	var wall: float = geometry.wall_height if geometry != null else 0.0
	var left: bool = view != null and view.left_view
	var wooded: Array = geometry.flora.get("tree_kinds", ["forest", "boundary"]) if geometry != null and not geometry.indoor else []
	var known: Dictionary[Vector2i, float] = {}
	return func(point: Vector2) -> float:
		var cell: Vector2i = _cell(point)
		if known.has(cell):
			return known[cell]
		var at := Vector2(cell)
		var kind: String = cells.get(cell, "")
		var height: float = 0.0
		if kind in VoxelMapGeometry.WALLS:
			height = VoxelMapGeometry.LOW_WALL if geometry.cuts and geometry.low_wall(at, left) else wall
		elif rock.has(cell):
			# (A pit's rock is under the ground: nothing stands there.)
			height = maxf(0.0, rock[cell])
		elif everything:
			if kind in wooded:
				height = trees
			elif kind == BLOCKED_KIND:
				height = thing
				for kept: Rect2 in clear:
					if kept.has_point(at):
						height = 0.0
						break
			if people.has(cell):
				height = maxf(height, person_height)
		# (A stem stands on rock as on open ground.)
		if stems.has(cell):
			height = maxf(height, stems[cell])
		for index: int in boxes.size():
			if boxes[index].has_point(at):
				height = maxf(height, tops[index])
		known[cell] = height
		return height


## The crowns of the trees `view` drew one by one (VoxelMapGeometry.crowned: set down by hand
## or grown by a cliff) that may stand before somebody within `reach` px of `near` (2D px), for
## an eye standing `way` of them at `pitch_degrees`: of those shown (one the story has not set
## out yet, or has taken away, stands before nobody), each its drum as built (VoxelCrown.drum()),
## `crown.fill` of it across. Left out: one beside that ground or behind it, and one so far
## before it that the lowest sight line has risen over its top, or that the eye stands nearer.
static func crowns(view: WorldVoxelView, near: Vector2, reach: float, way: Vector2, pitch_degrees: float) -> Canopy:
	var over := Canopy.new()
	over.far = WorldVoxelView.VIEW_RADIUS
	var geometry: VoxelMapGeometry = view.geometry if view != null else null
	if geometry == null:
		return over
	var fill: float = float(data().get("heights", {}).get("crown", {}).get("fill", 1.0))
	var rise: float = tan(deg_to_rad(pitch_degrees))
	var roomy: float = reach + CROWN_REACH
	for entry: Variant in geometry.crowned:
		if not is_instance_valid(entry) or not (entry as Node3D).is_visible_in_tree():
			continue
		var root := entry as Node3D
		var stood: Vector2 = Vector2(root.global_position.x, root.global_position.z) * VoxelMapGeometry.UNIT - near
		var ahead: float = stood.dot(way)
		if absf(stood.cross(way)) >= roomy or ahead <= -roomy or ahead >= roomy + over.far * VoxelMapGeometry.UNIT:
			continue
		var drum: AABB = VoxelCrown.drum(root)
		if drum.size.x <= 0.0:
			continue
		var middle: Vector3 = drum.get_center()
		var to: Vector2 = Vector2(middle.x, middle.z) * VoxelMapGeometry.UNIT - near
		var wide: float = drum.size.x / 2.0 * fill * VoxelMapGeometry.UNIT
		var along: float = to.dot(way)
		if absf(to.cross(way)) >= reach + wide or along + wide <= -reach:
			continue
		if along - wide - reach >= minf(over.far, drum.end.y / rise) * VoxelMapGeometry.UNIT:
			continue
		over.discs.append(Vector3(to.x + near.x, to.y + near.y, wide))
		over.spans.append(Vector2(drum.position.y, drum.end.y))
	return over


## Whether a fight whose fighters stand at `spots` (2D px) on `map` has the camera's side close
## against a wall or a house: what stands high there would stand before `walled.share` of them
## at the open pitch.
static func walled(view: WorldVoxelView, map: WorldMapController, spots: Array[Vector2], yaw: float) -> bool:
	if spots.is_empty() or view == null or map == null:
		return false
	var judged: Dictionary = data().get("walled", {})
	var reach: float = float(judged.get("reach", 12.0))
	var middle := Vector2.ZERO
	for spot: Vector2 in spots:
		middle += spot / float(spots.size())
	var far: float = 0.0
	for spot: Vector2 in spots:
		far = maxf(far, spot.distance_to(middle))
	var tall: Callable = heights(view, map, middle, reach * VoxelMapGeometry.UNIT + far + BattleArena.CELL, spots, false)
	return covered(tall, spots, toward(yaw), pitch(OPEN, false), reach, shoulder()) >= float(judged.get("share", 0.5))


## The lens held on figures standing where they are, no fight and no ring (练功演出, 计划八.1):
## `view` staged on `figures` (its own actors' roots; the frame between the first and the middle
## of the others) inside `band`, at the pitch of the case where they stand, and what stands
## between them and the eye giving way as in a fight — never they themselves. The stage is a
## quiet one (WorldVoxelView.stage_quiet): nobody is fighting, the street's life goes on. Gives
## the show it holds, for release(); empty (nothing done): the lens is off, or the view is
## staged already (a fight's).
static func hold(view: WorldVoxelView, figures: Array[Node3D], band: Rect2, seconds: float) -> Dictionary:
	if not on() or view == null or view.camera == null or view.staged or figures.is_empty():
		return {}
	var feet: Array[Vector3] = []
	for figure: Node3D in figures:
		feet.append(figure.position)
	var yaw: float = -WorldVoxelView.VIEW_SIDE_ANGLE if view.left_view else WorldVoxelView.VIEW_SIDE_ANGLE
	var places: Array[Vector2] = []
	var others: Array[Vector3] = []
	var middle := Vector3.ZERO
	for index: int in feet.size():
		places.append(Vector2(feet[index].x, feet[index].z) * VoxelMapGeometry.UNIT)
		middle += feet[index] / float(feet.size())
		if index > 0:
			others.append(feet[index])
	var flat := Vector2(middle.x, middle.z) * VoxelMapGeometry.UNIT
	var close: bool = view.map != null and (BattleArena.small_room(view.map, flat) or walled(view, view.map, places, yaw))
	var numbers: Dictionary = camera(case_of(close, 1))
	var height: float = WorldVoxelView.VIEW_RADIUS * tan(deg_to_rad(float(numbers["pitch_degrees"])))
	var at: Array = BattleStageOpening.framed(view, yaw, height, numbers, false, feet[0], others, band)
	view.stage(at[0], height, at[1], seconds)
	view.stage_quiet = true
	# The box of where they stand, in a frame turned to the camera as a fight's ring is.
	var stage := Transform3D(Basis(Vector3.UP, yaw), Vector3(middle.x, 0.0, middle.z))
	var inverse: Transform3D = stage.affine_inverse()
	var box := Rect2()
	for index: int in feet.size():
		var local: Vector3 = inverse * feet[index]
		var spot := Rect2(Vector2(local.x, local.z), Vector2.ZERO)
		box = spot if index == 0 else box.merge(spot)
	view.occlusion.hold_show(stage, box.grow(BattleStageOpening.CLEAR_ROUND), BattleStageOpening.CLEAR_FROM, BattleStageOpening.CLEAR_OVER, figures)
	var reach: float = float(data().get("foreground", {}).get("lend_reach", 24.0))
	if reach > 0.0:
		view.occlusion.lend(reach)
	return view.occlusion.show


## The lens of hold() let go (`held`: what hold() gave): the camera back over `seconds`, and
## then everything whole again. Nothing where another show has the view by now — a fight that
## opened over this one: the stage and what gives way are that show's, to give back itself.
static func release(view: WorldVoxelView, held: Dictionary, seconds: float) -> void:
	if view == null or not is_instance_valid(view) or held.is_empty() or not is_same(view.occlusion.show, held):
		return
	if view.staged:
		view.unstage(seconds)
	if seconds <= 0.0 or not view.is_inside_tree():
		view.occlusion.clear_show()
		return
	# (By its id: a view freed meanwhile, with its map, is an error to a lambda that holds it.)
	var id: int = view.get_instance_id()
	view.get_tree().create_timer(seconds).timeout.connect(func() -> void:
		var shown := instance_from_id(id) as WorldVoxelView
		if shown != null and is_same(shown.occlusion.show, held) and not shown.staged:
			shown.occlusion.clear_show())


## What a middle costs a fight set down there (BattleArena.settle_on()'s `cost`): a Callable
## of the fighters' places at that middle (2D px) giving the cover before them at the open
## pitch — what stands on the ground within foreground.reach, and the crowns hung over it as
## far as the eye — in cells of distance (foreground.weight for full cover). `reach_px`: how
## far from `middle` a fighter may come to stand, along the map's axes (BattleArena.
## settle_reach(): the middles tried fill a square, so a corner's lies √2 as far).
static func cost(view: WorldVoxelView, map: WorldMapController, middle: Vector2, reach_px: float, yaw: float, bystanders: Array[Vector2]) -> Callable:
	var look: Dictionary = data().get("foreground", {})
	var reach: float = float(look.get("reach", 5.0))
	var weight: float = float(look.get("weight", 8.0))
	var span: float = reach_px + reach * VoxelMapGeometry.UNIT + BattleArena.CELL
	var ground: Callable = _standing_high(view, map, middle, span, true, bystanders)
	var houses: Array = _houses(view, middle, span)
	var over: Dictionary[Vector2i, PackedInt32Array] = {}
	var way: Vector2 = toward(yaw)
	var degrees: float = pitch(OPEN, false)
	var wide: float = shoulder()
	# (crowns() takes its reach along and across the way to the eye, which lies on the square's
	# diagonal.)
	var leaves: Canopy = crowns(view, middle, (reach_px + wide + BattleArena.CELL) * sqrt(2.0), way, degrees)
	return func(spots: Array[Vector2]) -> float:
		# (A house the fighters would stand in has its roof off for them: _roofed().)
		return covered(_roofed(ground, houses[0], houses[1], spots, over), spots, way, degrees, reach, wide, leaves) * weight
