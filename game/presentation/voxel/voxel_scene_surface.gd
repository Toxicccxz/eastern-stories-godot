extends Node3D

## Water breaks before the head shows. Clear the swimmer at the foot of the
## stairs in one bound, then leave both hands hanging, well away from a weapon.
const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const SPLASH: float = 0.16
const BREAK: float = 0.62
const LAND: float = 2.16
const UP := Vector3.UP

var pose: Callable
var focus := Vector3.INF
var size: float = 0.0
var impact: float = 0.0
var pool := Vector3.INF
var _last: WorldMapStaging.Run
var _rings: Array[Node3D] = []
var _drops: Array[Node3D] = []


func sync(view: WorldVoxelView, stage: WorldMapStaging, live: bool) -> void:
	focus = Vector3.INF
	hide()
	if not live:
		_last = null
		return
	if stage.witness.is_finite():
		focus = VoxelMapGeometry.point(stage.witness, 0.84)
		size = 6.3
		return
	for run: WorldMapStaging.Run in stage.takes():
		if run.act != &"surface" or not view.actors.has(run.id):
			continue
		if _last != run:
			_last = run
			pool = _mouth(view.geometry.water, run.spot)
		if not pool.is_finite():
			return
		if _rings.is_empty():
			_build()
		show()
		_surface(run)
		return


## Find the water nearest the point of arrival, including the far bank.
## The pool's footprint and level belong to the map.
func _mouth(water: VoxelWater, arrival: Vector2) -> Vector3:
	var best := INF
	var centre := Vector2.ZERO
	var level := 0.0
	for cell: Vector2i in water.levels:
		var distance := arrival.distance_squared_to(Vector2(cell))
		if distance < best:
			best = distance
			centre = Vector2(cell)
			level = water.levels[cell]
	if not is_finite(best):
		return Vector3.INF
	var bounds := Rect2(centre, Vector2.ZERO)
	for cell: Vector2i in water.levels:
		if centre.distance_to(Vector2(cell)) <= 64.0 and water.levels[cell] == level:
			bounds = bounds.expand(Vector2(cell))
	return VoxelMapGeometry.point(bounds.get_center(), level + 0.055)


func _surface(run: WorldMapStaging.Run) -> void:
	var t := run.elapsed
	var home := VoxelMapGeometry.point(run.from, 0.02)
	var facing := (VoxelMapGeometry.point(run.spot) - home).slide(UP).normalized()
	var travel := (home - pool).slide(UP).normalized()
	var rise := smoothstep(BREAK - 0.19, 1.28, t)
	var leap := clampf((t - 1.14) / (LAND - 1.14), 0.0, 1.0)
	var plant := smoothstep(LAND - 0.05, LAND + 0.11, t)
	var rest := smoothstep(LAND + 0.12, 3.17, t)
	var turn := smoothstep(LAND + 0.04, 3.07, t)
	var path := leap * leap * (2.0 - leap)
	var at := pool.lerp(home, path) + UP * (-2.35 * (1.0 - rise) + 6.25 * leap * (1.0 - leap))
	var face := travel.rotated(UP, travel.signed_angle_to(facing, UP) * turn)
	var p := VoxelFightPose.new()
	var catch := plant - rest
	var spread := sin(PI * leap)
	p.hip.y = -0.36 * catch
	p.lean = 0.48 * (1.0 - rest) - 0.17 * spread
	p.head.x = 0.38 * (1.0 - smoothstep(2.52, 3.41, t))
	p.turn = -0.31 * spread + 0.14 * catch
	p.lead = Vector3(-0.22 - 0.52 * spread, -0.96 + 0.62 * spread, -0.58 * spread + 0.44 * catch)
	p.off = Vector3(0.17 + 0.59 * spread, -0.98 + 0.58 * spread, 0.48 * spread)
	p.foot_lead += Vector3(-0.08 * catch, 0.38 * spread, 0.56 * spread + 0.21 * (1.0 - rest))
	p.foot_off += Vector3(0, 0.19 * spread, -0.65 * spread - 0.29 * catch)
	p.heel_off = 0.79 * spread + 0.45 * catch
	pose.call(run.id, at, face, p)
	_spray(t, at, face)
	focus = pool.lerp(home, smoothstep(1.13, LAND + 0.17, t)) + UP * (0.76 + spread * 0.71)
	size = 5.4 + spread * 2.45 - 0.61 * rest


func _spray(t: float, at: Vector3, face: Vector3) -> void:
	for i: int in _rings.size():
		var life := (t - SPLASH - i * 0.31) / 0.83
		var ring := _rings[i]
		ring.visible = life > 0.0 and life < 1.0
		if ring.visible:
			ring.position = pool
			var width := 0.24 + 0.73 * life
			ring.scale = Vector3(width * 1.29, 1.0 - life * life, width)
	for i: int in _drops.size():
		var drop := _drops[i]
		var splash := i < 16
		var life := (t - BREAK - i * 0.019) / 0.76 if splash else (t - LAND - (i - 16) * 0.081) / 0.48
		drop.visible = life > 0.0 and life < 1.0
		if not drop.visible:
			continue
		if splash:
			var dir := Vector3.RIGHT.rotated(UP, i * 2.4)
			drop.position = pool + dir * (0.28 + 0.79 * life) + UP * ((2.7 + i % 5) * life * (1.0 - life))
		else:
			var side := face.cross(UP) * (0.39 if i % 2 == 0 else -0.39)
			drop.position = at + side + UP * (0.72 + 0.24 * (i % 3)) * (1.0 - life * life)
		drop.scale.y = 0.3 + absf(2.0 * life - 1.0)


func _build() -> void:
	var shapes := Shapes.new()
	for i: int in 2:
		var ring := Node3D.new()
		add_child(ring)
		_rings.append(ring)
		for j: int in 24:
			var angle := j * TAU / 24.0
			shapes.tilted_box(ring, Vector3.FORWARD.rotated(UP, angle), Vector3(0.22, 0.033, 0.047), "96dfec:glow", UP * angle)
	for i: int in 30:
		var drop := Node3D.new()
		add_child(drop)
		_drops.append(drop)
		shapes.box(drop, Vector3.ZERO, Vector3(0.045, 0.14, 0.045), "8bddfc:glow" if i % 3 else "cefaff:glow")
	shapes.flush()
