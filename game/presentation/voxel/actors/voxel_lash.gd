extends Node3D

## 打斗动作 (DECISIONS「打斗动作」): a whip's lash, in the space of the weapon that holds it (+z along the
## handle): so many links laid along a line. A fight's poses lay it (lay()): from the handle, out to where the
## pose has its end or to what the blow is aimed at, wound round that when it is a blade. Otherwise it trails
## from the handle, stiff (rest()). Presentation only.

const Shapes := preload("res://presentation/voxel/props/voxel_shapes.gd")
const LINKS: int = 13
## From the hand to where the lash begins; how long it is.
const HANDLE: float = 0.1
const LENGTH: float = 1.7
## The links left to wind round a blade, their turns about it, how far out from its middle and along it.
const WINDING: int = 5
const TURNS: float = 1.6
const ROUND: float = 0.055
const ALONG: float = 0.04

## Its end.
var end: Node3D
var _links: Array[Node3D] = []
var _handle: float = HANDLE
var _width := Vector2(0.042, 0.0204)
var _segmented: bool = false


## Uncoil the item's lash from the end of its handle. Changing whips keeps the
## tip and any trail following it in place.
func plait(hex: String, item: Dictionary = {}, handle: float = HANDLE) -> void:
	if end == null:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		for index: int in LINKS:
			var link := MeshInstance3D.new()
			link.mesh = mesh
			add_child(link)
			_links.append(link)
		end = Node3D.new()
		add_child(end)
	_handle = handle
	_segmented = item.get("style") == "segmented"
	_width = Vector2(0.042, 0.0204)
	if _segmented:
		_width = Vector2(0.06, 0.039)
	elif item.get("style") == "tail":
		_width = Vector2(0.09, 0.04)
	elif item.get("kind") == "whisk":
		_width = Vector2(0.06, 0.1)
	var shapes := Shapes.new()
	if item.is_empty():
		shapes.material(hex).roughness = 1.0
	for index: int in LINKS:
		var color := hex
		if item.has("tuft") and index >= LINKS - 3:
			color = item.tuft
		elif item.get("kind") == "rope" and index % 2 == 0:
			color = item.get("color2", hex)
		(_links[index] as MeshInstance3D).material_override = shapes.material(color)
	rest()


## Its end, in the world.
func tip() -> Vector3:
	return end.global_position


## Trailing from the handle, hanging lower the farther it is.
func rest() -> void:
	var points := PackedVector3Array()
	for index: int in LINKS + 1:
		var far: float = 1.02*index/LINKS
		points.append(Vector3(0, -0.5*far*far*0.8, _handle + far))
	_string(points)


## Along a bend from the hand `held` (the handle runs `way`) to `p`'s end of it, or `aimed` (0..1) of the way
## from there to `target`, round which it winds when `axis` is some way. All in the figure's space; `into`:
## from there to this node's.
func lay(into: Transform3D, held: Vector3, way: Vector3, p: VoxelFightPose, mirror: Vector3, target: Vector3, aimed: float, axis: Vector3) -> void:
	var from: Vector3 = held + way*_handle
	var trails: Vector3 = held + way*1.1 + Vector3.DOWN*0.3
	var to: Vector3 = (p.lash*mirror).lerp(trails, p.lash_trails).lerp(target, aimed)
	var bow: Vector3 = (p.lash_bow*mirror).lerp(way*-0.35, p.lash_trails)*(1.0 - 0.6*aimed)
	var reach: float = from.distance_to(to)
	var wound: bool = aimed > 0.0 and axis != Vector3.ZERO
	var free: int = LINKS - (WINDING if wound else 0)
	# A line evenly paced along a bend: out the way the handle points, in the way the end is bent.
	var fine := PackedVector3Array()
	var run := PackedFloat32Array([0.0])
	for step: int in 25:
		var t: float = step/24.0
		fine.append(from.bezier_interpolate(from + way*reach*0.38, to + bow, to, t))
		if step > 0:
			run.append(run[step - 1] + fine[step].distance_to(fine[step - 1]))
	var points := PackedVector3Array()
	var at: int = 0
	for index: int in free + 1:
		var far: float = run[24]*index/free
		while at < 23 and run[at + 1] < far:
			at += 1
		points.append(into*fine[at].lerp(fine[at + 1], clampf((far - run[at])/maxf(run[at + 1] - run[at], 0.0001), 0.0, 1.0)))
	if wound:
		var along: Vector3 = axis.normalized()
		var out: Vector3 = (from - to) - along*(from - to).dot(along)
		out = out.normalized() if out.length_squared() > 0.0001 else along.cross(Vector3.UP).normalized()
		for index: int in WINDING:
			var turn: float = TAU*TURNS*aimed*(index + 1)/WINDING
			points.append(into*(to + out.rotated(along, turn)*ROUND + along*ALONG*(index + 1)*aimed))
	_string(points)


func _string(points: PackedVector3Array) -> void:
	end.position = points[LINKS]
	for index: int in LINKS:
		var from: Vector3 = points[index]
		var way: Vector3 = points[index + 1] - from
		var long: float = maxf(way.length(), 0.001)
		var z: Vector3 = way/long
		var x: Vector3 = Vector3.UP.cross(z)
		x = x.normalized() if x.length_squared() > 0.0001 else Vector3.RIGHT
		var thick := lerpf(_width.x, _width.y, float(index)/(LINKS - 1))
		var span := long * 0.82 if _segmented else long + 0.012
		_links[index].transform = Transform3D(Basis(x*thick, z.cross(x)*thick, z*span), from + way*0.5)
