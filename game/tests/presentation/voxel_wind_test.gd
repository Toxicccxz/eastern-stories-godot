extends RefCounted

## 风与落叶 (DECISIONS「风与落叶」): one wind for the eye over every map — it breathes by itself,
## follows a guiding wind where the map has one and is all but still indoors; crowns are made of
## leaves and wear the surface that stirs in it; trees shed the more the harder it blows, the
## leaves land on what lies under them and never draw a gameplay random number.

var assertions: int = 0
var failures: Array[String] = []


func run_all(_tree: SceneTree) -> Dictionary:
	_check_wind()
	_check_crowns()
	_check_surfaces()
	_check_leaf_fall()
	_check_drifts()
	VoxelWind.forced = ""
	return {"assertions": assertions, "failures": failures}


func _check_wind() -> void:
	var lowest: float = INF
	var highest: float = -INF
	for step: int in 4000:
		var level: float = VoxelWind.level_at(step * 0.25)
		lowest = minf(lowest, level)
		highest = maxf(highest, level)
	check(lowest > 0.0 and lowest < 0.1 and highest > 0.5 and highest < 1.0, "by itself: from a light air to a gust, never a dead calm nor a gale (%.2f .. %.2f)" % [lowest, highest])
	var wind := VoxelWind.new()
	VoxelWind.forced = "storm"
	for frame: int in 600:
		wind.advance(1.0 / 60.0)
	check(wind.strength > 0.95 and is_equal_approx(wind.direction.length(), 1.0), "a held storm blows at its full strength after a few seconds (%.2f)" % wind.strength)
	var here := Vector3(3.0, 0.0, 5.0)
	var least: float = INF
	var most: float = -INF
	for frame: int in 600:
		wind.advance(1.0 / 60.0)
		least = minf(least, wind.at(here))
		most = maxf(most, wind.at(here))
	check(least >= wind.strength * 0.25 - 0.01 and least < wind.strength * 0.4 and most > wind.strength * 0.9 and most <= wind.strength + 0.01, "it comes over a place in waves: a quarter of it between them, all of it at the crest (%.2f .. %.2f)" % [least, most])
	VoxelWind.forced = "calm"
	for frame: int in 600:
		wind.advance(1.0 / 60.0)
	check(wind.strength < 0.08, "and dies away again (%.2f)" % wind.strength)
	VoxelWind.forced = ""
	var twin := VoxelWind.new()
	var other := VoxelWind.new()
	for frame: int in 300:
		twin.advance(1.0 / 60.0)
		other.advance(1.0 / 60.0)
	check(is_equal_approx(twin.strength, other.strength) and twin.direction.is_equal_approx(other.direction), "the same clock, the same wind")
	var indoors := VoxelWind.new()
	indoors.indoor = true
	for frame: int in 600:
		indoors.advance(1.0 / 60.0)
	check(indoors.strength < 0.05, "indoors the air is all but still (%.3f)" % indoors.strength)
	var guided := VoxelWind.new()
	for frame: int in 600:
		guided.advance(1.0 / 60.0, Vector2(0.0, -1.0), true)
	check(guided.direction.dot(Vector2(0.0, -1.0)) > 0.99 and guided.strength > 0.9, "a map's guiding wind is the one shown: its way, its gust")
	var dark := VoxelWind.new()
	var clear := VoxelWind.new()
	for frame: int in 600:
		dark.advance(1.0 / 60.0, Vector2.ZERO, false, 1.0)
		clear.advance(1.0 / 60.0)
	check(dark.strength > clear.strength + 0.2, "under a dark sky it blows harder (%.2f over %.2f)" % [dark.strength, clear.strength])


func _check_crowns() -> void:
	var plain := VoxelCellSurface.new()
	plain.ellipsoid(Vector3(0, 2, 0), Vector3(1.0, 0.8, 1.0), ["315645", "456b4a", "668752", "8ba264"], 3)
	plain.mesh()
	var leafy := VoxelCellSurface.new()
	leafy.leafy = true
	leafy.ellipsoid(Vector3(0, 2, 0), Vector3(1.0, 0.8, 1.0), ["315645", "456b4a", "668752", "8ba264"], 3)
	var mesh: ArrayMesh = leafy.mesh()
	check(leafy.face_count > plain.face_count * 1.5, "a leafy crown is tufts in finer cells, its skin broken up (%d faces over %d)" % [leafy.face_count, plain.face_count])
	var loose: int = 0
	for cell: Vector3i in leafy.cells:
		var alone: bool = true
		for direction: Vector3i in VoxelCellSurface.DIRECTIONS:
			alone = alone and not leafy.cells.has(cell + direction)
		loose += 1 if alone else 0
	check(loose > 0, "a few leaves hang clear of it (%d)" % loose)
	var colours: Dictionary[Color, bool] = {}
	for cell: Vector3i in leafy.cells:
		colours[leafy.cells[cell]] = true
	check(colours.size() > 4, "its four shades and one past either end, where the light and the hollows are (%d)" % colours.size())
	var again := VoxelCellSurface.new()
	again.leafy = true
	again.ellipsoid(Vector3(0, 2, 0), Vector3(1.0, 0.8, 1.0), ["315645", "456b4a", "668752", "8ba264"], 3)
	again.mesh()
	check(again.face_count == leafy.face_count and again.cells == leafy.cells, "the same crown every time it is built")
	var winding: bool = true
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i: int in range(0, vertices.size(), 3):
		winding = winding and (vertices[i + 2] - vertices[i]).cross(vertices[i + 1] - vertices[i]).dot(normals[i]) > 0
	check(winding, "its faces look outward")
	check(leafy.tones().size() == 2 and leafy.tones()[1].is_equal_approx(Color("8ba264")), "it sheds leaves of its lighter shades")
	var trees := VoxelTree.new()
	check(trees.material().get_meta("sways", false) and not trees.still_material().get_meta("sways", false), "a tree's leaves stir; a giant's pads, held on still limbs, do not")
	check(not trees.leaf_tones("blossom", 2).is_empty() and trees.leaf_tones("dead", 0).is_empty(), "a tree in bloom has petals to shed, a dead one nothing")
	check(trees.leaf_tones("blossom", 2, ["101010", "202020", "303030", "f0f0f0"])[1].is_equal_approx(Color("f0f0f0")), "a planting's own colours are its petals'")
	check(trees.crowns.size() == 2, "each crown built once (%d)" % trees.crowns.size())


func _check_surfaces() -> void:
	var trees := VoxelTree.new()
	var holder := Node3D.new()
	var crown := MeshInstance3D.new()
	crown.mesh = BoxMesh.new()
	crown.material_override = trees.material()
	holder.add_child(crown)
	var wall := MeshInstance3D.new()
	wall.mesh = BoxMesh.new()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	wall.material_override = stone
	holder.add_child(wall)
	var occlusion := VoxelOcclusion.new()
	occlusion.register(holder)
	var leaves := crown.material_override as ShaderMaterial
	var rock := wall.material_override as ShaderMaterial
	check(leaves != null and rock != null and leaves != rock, "a crown's surface is its own, though a wall has its colours")
	check(is_equal_approx(float(leaves.get_shader_parameter("sway")), 1.0) and not rock.get_shader_parameter("sway"), "the crown's stirs, the wall's does not")
	var shadows: Array[ShaderMaterial] = []
	for node: Node in holder.get_children():
		if node is MeshInstance3D and (node as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and (node as MeshInstance3D).material_override is ShaderMaterial:
			shadows.append((node as MeshInstance3D).material_override)
	check(shadows.size() == 1 and is_equal_approx(float(shadows[0].get_shader_parameter("sway")), 1.0), "the crown's shadow is cast by a surface that stirs with it")
	occlusion.set_wind(12.5, 0.6, Vector2(0.0, 1.0))
	check(is_equal_approx(float(leaves.get_shader_parameter("wind_strength")), 0.6) and is_equal_approx(float(shadows[0].get_shader_parameter("wind_clock")), 12.5) and rock.get_shader_parameter("wind_strength") == null, "the wind is told to the surfaces that stir, and to no other")
	var lone := Node3D.new()
	var bough := MeshInstance3D.new()
	bough.mesh = BoxMesh.new()
	bough.material_override = trees.material()
	lone.add_child(bough)
	var post := MeshInstance3D.new()
	post.mesh = BoxMesh.new()
	post.material_override = stone
	lone.add_child(post)
	occlusion.stir(lone)
	occlusion.set_wind(13.0, 0.7, Vector2(1.0, 0.0))
	var stirring := bough.material_override as ShaderMaterial
	check(stirring != null and is_equal_approx(float(stirring.get_shader_parameter("wind_strength")), 0.7) and post.material_override == stone, "a tree that hides nobody stirs too; the post beside it is left as it was")
	holder.free()
	lone.free()


func _check_leaf_fall() -> void:
	var pink := PackedColorArray([Color("df99b1"), Color("efb4c4")])
	var fall := VoxelLeafFall.new()
	fall.plant(Vector3(2, 0, 2), "blossom", Vector3.ONE, pink)
	fall.plant(Vector3(-3, 0, 1), "maple", Vector3.ONE, pink)
	fall.plant(Vector3(0, 0, 4), "pine", Vector3.ONE, pink)
	fall.plant(Vector3(60, 0, 60), "blossom", Vector3.ONE, pink)
	check(fall.sites.size() == 3, "trees in bloom and maples shed, pines do not")
	fall.finish(120)
	var wind := VoxelWind.new()
	VoxelWind.forced = "calm"
	seed(20261204)
	var expected: int = randi()
	seed(20261204)
	for frame: int in 600:
		wind.advance(1.0 / 60.0)
		fall.advance(1.0 / 60.0, wind, Vector3.ZERO)
	var still: int = fall.shown()
	check(still >= 1 and still <= 12, "in still air a petal now and then (%d in ten seconds, two trees near)" % still)
	VoxelWind.forced = "storm"
	for frame: int in 360:
		wind.advance(1.0 / 60.0)
		fall.advance(1.0 / 60.0, wind, Vector3.ZERO)
	check(fall.shown() > still * 4 and fall.shown() <= 120, "in a storm a stream of them, never more than it may show (%d)" % fall.shown())
	check(randi() == expected, "none of it draws a gameplay random number")
	var lying: int = 0
	var afloat: int = 0
	for leaf: Dictionary in fall._leaves:
		if leaf["state"] == VoxelLeafFall.LYING:
			lying += 1
			afloat += 1 if (leaf["at"] as Vector3).y > 0.06 else 0
	check(lying > 0 and afloat == 0, "they come to rest on the ground (%d lying)" % lying)
	fall.free()
	# A ledge with nothing under it: the leaves fall on out of sight; a rock: they rest on its top.
	var edge := VoxelLeafFall.new()
	edge.plant(Vector3(0, 0, 0), "blossom", Vector3.ONE, pink)
	edge.lands = func(_at: Vector3) -> float: return NAN
	edge.finish(60)
	for frame: int in 900:
		wind.advance(1.0 / 60.0)
		edge.advance(1.0 / 60.0, wind, Vector3.ZERO)
	var resting: int = 0
	for leaf: Dictionary in edge._leaves:
		resting += 1 if leaf["state"] == VoxelLeafFall.LYING else 0
	check(edge.shown() > 0 and resting == 0, "over the land's edge none comes to rest")
	edge.free()
	VoxelWind.forced = "calm"
	var calm := VoxelWind.new()
	var rock := VoxelLeafFall.new()
	rock.plant(Vector3(0, 0, 0), "blossom", Vector3.ONE, pink)
	rock.lands = func(_at: Vector3) -> float: return 1.5
	rock.finish(60)
	var on_top: int = 0
	var elsewhere: int = 0
	for frame: int in 3600:
		calm.advance(1.0 / 60.0)
		rock.advance(1.0 / 60.0, calm, Vector3.ZERO)
		if frame % 30 != 0:
			continue
		for leaf: Dictionary in rock._leaves:
			if leaf["state"] == VoxelLeafFall.LYING:
				on_top += 1 if absf((leaf["at"] as Vector3).y - 1.545) < 0.01 else 0
				elsewhere += 0 if absf((leaf["at"] as Vector3).y - 1.545) < 0.01 else 1
	check(on_top > 0 and elsewhere == 0, "on a rock they rest on its top (%d)" % on_top)
	rock.free()
	var bare := VoxelLeafFall.new()
	bare.finish(60)
	bare.advance(1.0, calm, Vector3.ZERO)
	check(bare.shown() == 0, "a map without trees sheds nothing")
	bare.free()


func _check_drifts() -> void:
	var lifted: Array[int] = []
	var wind := VoxelWind.new()
	for wet: float in [0.0, 1.0]:
		var petals := VoxelMapGeometry.PetalDrift.new()
		petals.scatter({"colors": ["ffc1c2"], "runs": [[330, 0, 334, 0, 2, 16]]})
		var start := petals._rest.duplicate()
		for x: float in [18.0, 10.0, 10.0]:
			petals.advance(0.1, Vector3.RIGHT * x, wind, wet)
		check(petals._flying.is_empty(), "arriving or standing still never disturbs the petals")
		petals.advance(0.1, Vector3.RIGHT * 10.25, wind, wet)
		lifted.append(petals._flying.size())
		petals.advance(1.0, Vector3.RIGHT * 10.25, wind, wet)
		var settled := petals._flying.is_empty()
		var displaced := false
		for i: int in start.size():
			settled = settled and petals._rest[i].origin.x >= 10.0 and is_equal_approx(petals._rest[i].origin.y, start[i].origin.y)
			displaced = displaced or petals._rest[i].origin.x > start[i].origin.x
		check(settled and displaced, "a step sends petals forward, then back to ground level")
		petals.free()
	check(lifted[0] > lifted[1], "wet petals cling to the stone")


func check(condition: bool, message: String) -> void:
	assertions += 1
	if not condition:
		failures.append(message)
