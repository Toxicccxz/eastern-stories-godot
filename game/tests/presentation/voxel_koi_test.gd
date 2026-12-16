extends RefCounted

## A little rockery pool and a larger pond with a bridge splitting its bank.
## The walker's approach sets the water stirring; standing still lets it clear.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Koi = preload("res://presentation/voxel/terrain/voxel_koi.gd")
var assertions: int = 0
var failures: Array[String] = []


func run_all(tree: SceneTree) -> Dictionary:
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var air := VoxelAmbience.new()
	holder.add_child(air)
	var cells: Dictionary[Vector2i, String] = {}
	for y: int in 44:
		for x: int in 24:
			var pool := x < 5 and y < 8
			var pond := y > 19 and not (x in [10,11,12] and y < 40)
			cells[Vector2i(x*16+8,y*16+8)] = "water" if pool or pond else "grass"
	var garden: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/latemoon/voxel/garden.json"))
	var water := VoxelWater.new(garden["water"])
	water.collect(cells)
	var shapes := Shapes.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 38
	await water.build(holder, cells, null, shapes, rng, Callable(), air)
	shapes.flush()
	var pool_fish: Array = air._koi.filter(func(fish: Koi) -> bool: return fish.centre.z < 4.0)
	_check(pool_fish.size() >= 2 and air._koi.size() > pool_fish.size(), "fish in both pools")
	if not pool_fish.is_empty():
		_approach(air, pool_fish[0])
	_check_bounds(air, water)
	holder.free()
	return {"assertions": assertions, "failures": failures}


func _approach(air: VoxelAmbience, fish: Koi) -> void:
	air.observer = Vector2(-64, fish.position.z*32.0)
	air.advance(0.05)
	_check(not fish.ripple.visible, "appearing beside the pool is not a footstep")
	var before := fish.position
	air.observer.x += 6.0
	air.advance(0.05)
	var wake := fish.ripple.position
	_check(fish.ripple.visible and is_equal_approx(wake.x,before.x) and is_equal_approx(wake.z,before.z), "the approach leaves a ring where the fish turned")
	var away := Vector2(before.x,before.z) - air.observer / VoxelMapGeometry.UNIT
	var dart := fish.position - before
	_check(Vector2(dart.x,dart.z).dot(away) > 0.0, "the fish darts away from the approaching walker")
	var size := fish.ripple.scale.x
	var tail := fish.tail.rotation.y
	for step: int in 9:
		air.advance(0.04)
	_check(fish.ripple.visible and fish.ripple.position == wake and fish.ripple.scale.x > size, "the ring widens where it began")
	_check(not fish.position.is_equal_approx(before) and not is_equal_approx(tail,fish.tail.rotation.y), "the tail beats as the fish turns")
	for step: int in 40:
		air.advance(0.05)
	_check(not fish.ripple.visible, "no new wake without another approach")


func _check_bounds(air: VoxelAmbience, water: VoxelWater) -> void:
	var safe := true
	var clear := true
	var reacted := false
	for step: int in 600:
		air.observer = Vector2(184, 320 + pingpong(step*8.0, 298.0))
		air.advance(0.05)
		for fish: Koi in air._koi:
			var cell := _cell(fish.position)
			safe = safe and water.levels.has(cell) and water.beds[cell]+0.08 < fish.position.y and fish.position.y < water.levels[cell]
			var nose := fish.to_global(Vector3.BACK*0.43)
			var tip := fish.tail.to_global(Vector3.FORWARD*0.30)
			clear = clear and water.levels.has(_cell(nose)) and water.levels.has(_cell(tip))
			reacted = reacted or (fish.ripple.visible and fish.centre.z > 10.0)
	_check(reacted, "footsteps along a bridge also startle nearby fish")
	_check(safe, "turns, darts and dives stay in the pond above its bed")
	_check(clear, "neither a nose nor a tail sweeps onto the bank")


func _cell(at: Vector3) -> Vector2i:
	return Vector2i((Vector2(at.x,at.z)*2.0).floor())*16 + Vector2i(8,8)


func _check(ok: bool, label: String) -> void:
	assertions += 1
	if not ok:
		failures.append(label)
