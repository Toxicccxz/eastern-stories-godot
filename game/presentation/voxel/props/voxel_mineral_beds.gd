extends RefCounted

## Layered scree and the deposits of a spring. Only the exposed upper
## ledge of a column can carry crystals. The vent itself stays walkable.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const OCHRE := ["84623d", "b98531", "e1b747", "ffe283"]


static func outcrop(s: Shapes, root: Node3D, w: float, d: float, look: Dictionary) -> void:
	var rng := Shapes.spot_rng(root.position, 651)
	var face: Array = look["colors"]
	var count := int(look["crystals"])
	var cols := maxi(3, roundi(w / 0.46))
	var dx := w * 0.93 / cols
	var peak := rng.randf_range(0.24, 0.76)
	var spice := rng.randf_range(0.35, 0.62)
	for i: int in cols:
		var t := (i + 0.5) / cols
		var x := (t - 0.5) * dx * cols
		var ridge := 1.0 - absf(t - peak) * 1.19 + rng.randf_range(-0.16, 0.13)
		var courses := maxi(1, roundi(ridge * float(look["height"]) / 0.177))
		var drift := rng.randf_range(-0.08, 0.08)
		for j: int in courses:
			var a := float(j) / courses
			var centre := Vector3(x, 0.177 * j + 0.064, drift * d)
			var deep := d * (0.84 - 0.52 * a) * rng.randf_range(0.76, 1.0)
			var stone: String = face[posmod(j + rng.randi_range(0, 1), face.size())]
			s.box(root, centre, Vector3(dx * 0.99, 0.18, deep), stone)
			if count > 0 and a <= spice and spice < a + 1.0 / courses:
				var cut := Vector3(dx, 0.042, deep + 0.044)
				s.box(root, centre + Vector3.UP * 0.032, cut, OCHRE[rng.randi_range(0, 1)])
			if j == courses - 1 and absf(t - peak) < count * 0.057:
				_bud(s, root, centre + Vector3.UP * 0.09, rng, 0.114)


static func _bud(s: Shapes, root: Node3D, foot: Vector3, rng: RandomNumberGenerator, step: float) -> void:
	for lobe: int in 4:
		var p := foot + Vector3(lobe % 2 - 0.5, 0, floorf(lobe * 0.5) - 0.5) * step
		var h := rng.randi_range(1, 3) * step
		s.box(root, p + Vector3.UP * h * 0.5, Vector3(step, h, step), OCHRE[rng.randi_range(0, 2)])
		s.box(root, p + Vector3.UP * (h + step * 0.18), Vector3(step * 0.71, step * 0.39, step * 0.76), OCHRE[3])


static func vent(s: Shapes, root: Node3D, w: float, d: float, look: Dictionary, air: VoxelAmbience) -> void:
	var rng := Shapes.spot_rng(root.position, 977)
	var crust: Array = look["crust"]
	var n := maxi(4, roundi(w / 0.12))
	var z := 0.0
	for i: int in n:
		z = clampf(z + rng.randi_range(-1, 1) * 0.074, -d * 0.27, d * 0.27)
		var p := Vector3(w * ((i + 0.5) / n - 0.5), 0.014, z)
		s.box(root, p, Vector3(w / n, 0.028, 0.135), String(look["fissure"]))
		for sign_z: int in [-1, 1]:
			var rim := p + Vector3.BACK * sign_z * 0.094
			s.box(root, rim, Vector3(w / n, 0.047, 0.082), crust[rng.randi_range(0, crust.size() - 1)])
			if rng.randf() < 0.15:
				_bud(s, root, rim + Vector3.UP * 0.016, rng, 0.044)
		if i == (n >> 1) and air != null:
			air.smoke(root, p, String(look.get("fumes", "cac5ae")), 5, 0.156)
