class_name BattleLens
extends RefCounted

## 战斗界面重做 包 3 (build/plans, 计划四「近而低」): the picture interface's camera. It stands
## nearer and lower than the old panel's (battle_stage.json `lens` over `camera`), and how low
## goes by where the fight is (case_of()): open ground, the camera's side close against a wall
## or a house (or a small room), a crowd. Lower, the eye meets more of what stands on the map,
## so what the map knows to stand high (heights()) says how much of the fighters it would stand
## before (covered()): that picks the walled case and, among the places a fight may be set down,
## the one with the clearest foreground (cost(), BattleArena.settle()). What still stands before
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
## How far past the reach a tree's root may stand and its crown still be measured (2D px): the
## widest canopy's reach, and how far off its root a crown's middle lies.
const CROWN_REACH: float = 320.0
## Where a crown's measure is kept on its root (_crown()).
const CROWN_KEPT: StringName = &"lens_crown"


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
## `reach` units — looked for down its middle and, a figure having a width, `shoulder` px to
## either side; their mean, 0 (all clear) .. 1 (all behind).
static func covered(tall: Callable, spots: Array[Vector2], way: Vector2, pitch_degrees: float, reach: float, shoulder: float = 0.0) -> float:
	if spots.is_empty() or not tall.is_valid():
		return 0.0
	var rise: float = tan(deg_to_rad(pitch_degrees))
	var steps: int = ceili(reach * VoxelMapGeometry.UNIT / BattleArena.CELL)
	var across := Vector2(-way.y, way.x) * shoulder
	var lines: Array[Vector2] = [Vector2.ZERO]
	if shoulder > 0.0:
		lines = [Vector2.ZERO, across, -across]
	var hidden: float = 0.0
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
			hidden += clampf(under, 0.0, FIGURE) / FIGURE
	return hidden / float(spots.size() * lines.size())


## Half a figure's width (px) for covered(): battle_stage.json lens.heights.shoulder (units).
static func shoulder() -> float:
	return float(data().get("heights", {}).get("shoulder", 0.0)) * VoxelMapGeometry.UNIT


## What stands high round `near` (2D px, within `reach` px) on `map` as `view` shows it: a
## Callable of a 2D point giving the height there in units, 0 where the ground is open. Walls
## (not those cut low for the view's side), rock as high as the map raises it (VoxelCliffs),
## buildings (but one a fighter of `standing` is inside: its roof is off) and the prop kinds of
## `walled.kinds` that carry a height. With `everything` also what the map only knows to block:
## a wood's ground, furniture (the layout's blocked boxes), the crowns of the trees the view
## drew one by one (VoxelMapGeometry.crowned — set down by hand or grown by a cliff: each as
## wide and as high as it was built, _crown()), and `bystanders` (their 2D points).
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
	# The crowns over this ground: where each is on the 2D map and how far it reaches (px), its top.
	var crowns: Array[Vector3] = []
	var crown_tops: PackedFloat32Array = PackedFloat32Array()
	if everything and geometry != null:
		var measure: Dictionary = numbers.get("crown", {})
		var low: float = float(measure.get("low", 0.0))
		var fill: float = float(measure.get("fill", 1.0))
		var within: Rect2 = around.grow(CROWN_REACH)
		for entry: Variant in geometry.crowned:
			# (One the story has not set out yet, or has taken away, stands before nobody.)
			if not is_instance_valid(entry) or not (entry as Node3D).is_visible_in_tree():
				continue
			var root := entry as Node3D
			if not within.has_point(Vector2(root.global_position.x, root.global_position.z) * VoxelMapGeometry.UNIT):
				continue
			var crown: Vector4 = _crown(root, low, fill)
			if crown.w > 0.0 and around.grow(crown.z).has_point(Vector2(crown.x, crown.y)):
				crowns.append(Vector3(crown.x, crown.y, crown.z))
				crown_tops.append(crown.w)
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
		# (A tree's own box is its trunk, which hides nobody: its crown is counted above.)
		if kind in VoxelMapGeometry.CROWNED_KINDS:
			continue
		var top: float = 0.0
		if kind in kinds and prop.has("height"):
			top = float(prop["height"])
		elif everything and entry[1]:
			top = thing
		if top <= 0.0:
			continue
		var at: Array = prop["at"]
		var size: Array = prop.get("size", [64, 32])
		var extent := Vector2(size[0], size[1])
		if posmod(roundi(float(prop.get("rotation", 0))), 180) == 90:
			extent = Vector2(extent.y, extent.x)
		var rect := Rect2(Vector2(at[0], at[1]) - extent / 2.0, extent)
		if rect.intersects(around):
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
			if people.has(cell):
				height = maxf(height, person_height)
		# (A crown stands over a wall or a rock as over open ground.)
		for index: int in crowns.size():
			var crown: Vector3 = crowns[index]
			if Vector2(crown.x, crown.y).distance_to(at) < crown.z:
				height = maxf(height, crown_tops[index])
		for index: int in boxes.size():
			if boxes[index].has_point(at):
				height = maxf(height, tops[index])
		known[cell] = height
		return height


## The crown `root` holds up (a root of VoxelMapGeometry.crowned): where its middle is on the 2D
## map and how far it reaches round it (px: `fill` of half the box its parts fill), and how high
## its top stands (units) — measured from what the view built, the parts whose top is over `low`
## (roots and litter are none of it, nor a trunk drawn into its neighbours' batch), and once:
## kept on the root. Nothing (a top of 0) where no such part is: a bare trunk, a stump.
static func _crown(root: Node3D, low: float, fill: float) -> Vector4:
	if root.has_meta(CROWN_KEPT):
		return root.get_meta(CROWN_KEPT)
	var bounds := AABB()
	var any: bool = false
	for piece: Node in root.find_children("*", "GeometryInstance3D", true, false):
		if not (piece is MeshInstance3D or piece is MultiMeshInstance3D):
			continue
		var shown := piece as GeometryInstance3D
		var box: AABB = shown.global_transform * shown.get_aabb()
		if box.end.y <= low:
			continue
		bounds = bounds.merge(box) if any else box
		any = true
	var crown := Vector4.ZERO
	if any:
		var middle: Vector3 = bounds.get_center()
		crown = Vector4(middle.x, middle.z, (bounds.size.x + bounds.size.z) / 4.0 * fill, 0.0) * VoxelMapGeometry.UNIT
		crown.w = bounds.end.y
	root.set_meta(CROWN_KEPT, crown)
	return crown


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
## pitch, in cells of distance (foreground.weight for full cover).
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
	return func(spots: Array[Vector2]) -> float:
		# (A house the fighters would stand in has its roof off for them: _roofed().)
		return covered(_roofed(ground, houses[0], houses[1], spots, over), spots, way, degrees, reach, wide) * weight
