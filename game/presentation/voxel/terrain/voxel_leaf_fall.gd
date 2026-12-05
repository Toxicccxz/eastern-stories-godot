class_name VoxelLeafFall
extends Node3D

## 落叶 (DECISIONS「风与落叶」): leaves and petals the wind takes from the crowns near the camera — a petal now and
## then in still air, a few on a breeze, a stream of them in a gust (the wave of it is seen going
## from tree to tree: VoxelWind.at). Each falls turning, is carried along the wind, lies a while
## where it lands and is gone. One MultiMesh of a fixed number of leaves, moved here each frame.
## Presentation only: its random numbers are its own, it blocks nothing and nothing is saved.

## How readily each species sheds (a flowering tree's petals, a maple's leaves; evergreens hardly).
const SHED: Dictionary = {"blossom": 1.0, "peach": 1.0, "apricot": 1.0, "crabapple": 0.8, "plum": 0.6, "maple": 0.9,
	"poplar": 0.35, "locust": 0.3, "willow": 0.3, "bamboo": 0.3, "broadleaf": 0.25, "slender": 0.2, "osmanthus": 0.15, "banyan": 0.15, "shrub": 0.08}
## Leaves a second from a tree that sheds readily: in still air, and more by the square of the wind.
const STILL_RATE: float = 0.12
const WIND_RATE: float = 16.0
## Units from what the camera looks at within which trees shed and leaves live.
const REACH: float = 26.0
## The centre may move this far before the trees near it are found again.
const SLACK: float = 3.0
const SIZE := Vector3(0.2, 0.04, 0.16)
enum {IDLE, FALLING, LYING}

## Every tree that sheds: {"at", "top" (units over the root), "span" (the crown's half-width),
## "rate", "colors": PackedColorArray, "due": the share of a leaf owed}.
var sites: Array[Dictionary] = []
var _near: Array[Dictionary] = []
var _near_centre: Vector3 = Vector3.INF
var _multi: MultiMesh
var _instance: MultiMeshInstance3D
var _leaves: Array[Dictionary] = []
var _free: Array[int] = []
var _random := RandomNumberGenerator.new()
## Where a leaf comes to rest at a place (local units -> the height of what lies there; NAN:
## nothing, it falls on): the geometry's. Unset: level ground everywhere.
var lands: Callable = Callable()
## Units under the ground a leaf that found nothing to land on is gone.
const DEPTH: float = 6.0

## A tree of `species` rooted at `at`, `scale` its planting's size, `colors` its crown's lighter
## shades (VoxelTree.leaf_tones). A species that sheds nothing is not kept.
func plant(at: Vector3, species: String, scale: Vector3, colors: PackedColorArray) -> void:
	var rate: float = float(SHED.get(species, 0.0))
	if rate <= 0.0 or colors.is_empty():
		return
	var low: bool = species == "shrub"
	sites.append({"at": at, "top": (1.3 if low else 3.4)*scale.y, "foot": (0.4 if low else 1.9)*scale.y, "span": (0.8 if low else 1.5)*maxf(scale.x, scale.z), "rate": rate, "colors": colors, "due": fposmod(at.x*0.37+at.z*0.61, 1.0)})

## `count` leaves at the most in the air and on the ground at once.
func finish(count: int) -> void:
	_random.seed = 7919
	if sites.is_empty() or count <= 0:
		return
	var box := BoxMesh.new()
	box.size = SIZE
	_multi = MultiMesh.new()
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_colors = true
	_multi.mesh = box
	_multi.instance_count = count
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.95
	material.metallic_specular = 0.08
	_instance = MultiMeshInstance3D.new()
	_instance.multimesh = _multi
	_instance.material_override = material
	_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_instance)
	for i: int in count:
		_multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_leaves.append({"state": IDLE})
		_free.append(i)

## How many leaves are falling or lying now (tests, kits).
func shown() -> int:
	return _leaves.size()-_free.size()

## Moves the leaves on by `delta` on `wind`; `centre` is what the camera looks at (local units).
func advance(delta: float, wind: VoxelWind, centre: Vector3) -> void:
	if _multi == null:
		return
	if _near_centre.distance_to(centre) > SLACK:
		_near_centre = centre
		_near.clear()
		for site: Dictionary in sites:
			if (site["at"] as Vector3).distance_to(centre) <= REACH:
				_near.append(site)
		# The leaves' own box, so the renderer does not work it out from every leaf each frame.
		_instance.custom_aabb = AABB(centre-Vector3(REACH+12.0, 8.0, REACH+12.0), Vector3(REACH+12.0, 12.0, REACH+12.0)*2.0)
	for site: Dictionary in _near:
		var blow: float = wind.at(site["at"])
		site["due"] = float(site["due"])+delta*float(site["rate"])*(STILL_RATE+WIND_RATE*blow*blow)
		while float(site["due"]) >= 1.0:
			site["due"] = float(site["due"])-1.0
			_shed(site)
	var across := Vector2(-wind.direction.y, wind.direction.x)
	for i: int in _leaves.size():
		var leaf: Dictionary = _leaves[i]
		if leaf["state"] == IDLE:
			continue
		var at: Vector3 = leaf["at"]
		var blow: float = wind.at(at)
		leaf["age"] = float(leaf["age"])+delta
		var age: float = leaf["age"]
		var turn: Basis
		var size: float = 1.0
		if leaf["state"] == FALLING:
			var flutter: float = sin(age*3.1+float(leaf["phase"]))
			var along: Vector2 = wind.direction*(0.08+blow*3.4)+across*flutter*(0.3+0.5*blow)
			at += Vector3(along.x, -float(leaf["fall"])*(1.0-0.45*blow)+0.12*flutter*blow, along.y)*delta
			turn = Basis.from_euler((leaf["spin"] as Vector3)*age)
			size = minf(1.0, age/0.25)
			var rest: float = float(lands.call(at)) if lands.is_valid() else 0.0
			if is_nan(rest):
				# Off the land's edge: on down out of sight.
				if at.y < -DEPTH:
					size = 0.0
			elif at.y < rest-0.4:
				# Into the side of a rock: gone behind its face.
				size = 0.0
			elif at.y <= rest+float(leaf["lift"]):
				at.y = rest+float(leaf["lift"])
				leaf["state"] = LYING
				leaf["age"] = 0.0
				leaf["lie"] = _random.randf_range(5.0, 9.0)
		else:
			# Lying: a hard wind shifts it along the ground and has it gone the sooner.
			if blow > 0.5:
				at += Vector3(wind.direction.x, 0.0, wind.direction.y)*(blow-0.5)*2.6*delta
				leaf["age"] = age+delta*2.0
				# Blown off what it lay on (a rock's top, the land's edge): it falls again.
				var under: float = float(lands.call(at)) if lands.is_valid() else 0.0
				if is_nan(under) or under+float(leaf["lift"]) < at.y-0.05:
					leaf["state"] = FALLING
					leaf["age"] = 0.3
				elif under+float(leaf["lift"]) > at.y+0.3:
					# Up against a rock: it stops there and is gone.
					leaf["lie"] = 0.0
			turn = Basis(Vector3.UP, float(leaf["phase"]))
			size = clampf((float(leaf["lie"])-age)/0.6, 0.0, 1.0)
		leaf["at"] = at
		if size <= 0.0 or at.distance_to(centre) > REACH+10.0:
			leaf["state"] = IDLE
			_free.append(i)
			_multi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), at))
			continue
		_multi.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE*size), at))

## One leaf leaves `site`'s crown, from somewhere in it.
func _shed(site: Dictionary) -> void:
	if _free.is_empty():
		return
	var i: int = _free.pop_back()
	var root: Vector3 = site["at"]
	var angle: float = _random.randf()*TAU
	var out: float = sqrt(_random.randf())*float(site["span"])
	var colors: PackedColorArray = site["colors"]
	var leaf: Dictionary = _leaves[i]
	leaf["state"] = FALLING
	leaf["at"] = root+Vector3(cos(angle)*out, _random.randf_range(float(site["foot"]), float(site["top"])), sin(angle)*out)
	leaf["lift"] = 0.04+_random.randf()*0.01
	leaf["age"] = 0.0
	leaf["fall"] = _random.randf_range(0.55, 0.9)
	leaf["phase"] = _random.randf()*TAU
	leaf["spin"] = Vector3(_random.randf_range(-3.0, 3.0), _random.randf_range(-2.0, 2.0), _random.randf_range(-3.0, 3.0))
	_multi.set_instance_color(i, colors[_random.randi_range(0, colors.size()-1)])
