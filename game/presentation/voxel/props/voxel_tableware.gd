extends RefCounted

## A serving rests on the surface that called it. VoxelLife supplies the usable
## area between the table edges. The serving bar has a much shallower top.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const STEAM = preload("res://presentation/voxel/shaders/steam.gdshader")
const SETTINGS: Array[String] = ["tea_tray", "dumplings", "wine_jar", "satchel", "chicken", "cleared"]
const TEA := "b76020"
const WINE := "8c2521"
var s: Shapes
var root: Node3D
var air: VoxelAmbience


func _init(shapes: Shapes, parent: Node3D, ambience: VoxelAmbience) -> void:
	s = shapes
	air = ambience
	root = Node3D.new()
	root.name = "Tableware"
	parent.add_child(root)
	if s.merged.has(parent):
		s.merge(root, s.merged[parent])


func setting(top: float, w: float, d: float, contents: String) -> void:
	root.position.y = top
	root.scale = Vector3.ONE * minf(w / 1.60, d / 0.70)
	match contents:
		"tea_tray":
			# A celadon pot on a dark tray, two cups already taken off.
			s.box(root, Vector3(-0.20,0.028,-0.03), Vector3(0.94,0.056,0.57), "632e20")
			for side: float in [-1.0,1.0]:
				s.box(root, Vector3(-0.20,0.075,-0.03+side*0.26), Vector3(0.94,0.044,0.043), "97492a")
			_teapot(Vector3(-0.21,0.056,-0.03))
			_cup(Vector3(0.44,0,0.18), TEA)
			_cup(Vector3(0.65,0,-0.12), TEA)
		"dumplings":
			_steamer(Vector3(-0.13,0,-0.02))
			_cup(Vector3(-0.63,0,0.11), TEA)
			_cup(Vector3(0.52,0,-0.16), "632717")
			_sticks(Vector3(0.52,0,0.18), -0.19)
		"wine_jar":
			_jar(Vector3(-0.46,0,-0.04), "4f3530")
			_cup(Vector3(-0.05,0,0.19), WINE)
			_cup(Vector3(0.67,0,-0.18), WINE)
			_dish(Vector3(0.23,0,-0.07), 0.39)
			for i: int in 8:
				var a := i*2.4
				var nut := Vector3(0.23+0.106*cos(a),0.093+i*0.005,-0.07+0.106*sin(a))
				s.tilted_box(root, nut, Vector3(0.086,0.054,0.057), "edaf59" if i%2 else "b65722", Vector3(0,a,0))
		"satchel":
			_bundle(Vector3(0.35,0,-0.01))
			# Fold in a travel letter and the stamp at its foot.
			s.tilted_box(root, Vector3(-0.30,0.009,0.06), Vector3(0.45,0.018,0.41), "f2d599", Vector3(0,0.15,0))
			for i: int in 4:
				s.box(root, Vector3(-0.20-i*0.068,0.021,0.02), Vector3(0.02,0.006,0.19-i*0.021), "6d482d")
			s.box(root, Vector3(-0.45,0.022,0.17), Vector3(0.061,0.008,0.061), "b43825")
			_cup(Vector3(-0.69,0,-0.07), TEA)
		"chicken":
			_roast(Vector3(-0.18,0,-0.03))
			_cup(Vector3(-0.69,0,-0.11), WINE)
			_cup(Vector3(0.49,0,-0.08), WINE)
			_sticks(Vector3(0.45,0,0.19), 0.14)
		"cleared":
			# Spilled wine, an abandoned chopstick and the waiter's bundled rag.
			s.shard(root, Vector3(-0.24,0.005,-0.09), Vector3(0.39,0.01,0.22), "742f22", 0, 0.42)
			s.shard(root, Vector3(-0.48,0.006,0.09), Vector3(0.078,0.012,0.06), "6e3121", 0)
			_cup(Vector3(-0.55,0,-0.18), "997967")
			s.tilted_box(root, Vector3(-0.04,0.014,0.21), Vector3(0.47,0.028,0.023), "e3a85c", Vector3(0,0.22,0))
			for i: int in 3:
				s.tilted_box(root, Vector3(0.51,0.034+i*0.055,-0.07), Vector3(0.37,0.064,0.29), "ccb994" if i==1 else "ebe0b9", Vector3(0,i*0.28,0))


## The serving bar keeps the middle clear for the waiter. Return cups at one
## end, ledgers and a bead frame on the dry side, stacks of hot buns beyond.
func counter(top: float, w: float, d: float) -> void:
	root.position.y = top
	root.scale = Vector3.ONE * minf(w / 10.0, d / 0.5)
	for i: int in 3:
		_jar(Vector3(-4.56 + 0.58*i,0,0), ["61392a","427976","88512e"][i])
	for i: int in 4:
		_cup(Vector3(-2.83 + i*0.28,0,0.07*cos(i*2.6)), "895534" if i==0 else "bca384")
	_teapot(Vector3(-1.06,0,-0.02))
	# The account book, its column rules, a seal and tally brush.
	s.box(root, Vector3(1.25,0.042,0), Vector3(1.06,0.084,0.46), "50423a")
	s.box(root, Vector3(1.25,0.092,0), Vector3(1.00,0.035,0.43), "f5dda2")
	for i: int in 11:
		s.box(root, Vector3(0.82+i*0.085,0.112,0), Vector3(0.018,0.006,0.39 if i==5 else 0.23-0.084*sin(i*3.6)), "8b4330")
	s.box(root, Vector3(1.62,0.118,0.15), Vector3(0.08,0.01,0.08), "bd3421")
	s.tilted_box(root, Vector3(0.98,0.135,0), Vector3(0.038,0.038,0.43), "4a2218", Vector3(0,0.46,0))
	s.box(root, Vector3(2.39,0.046,0), Vector3(0.94,0.092,0.43), "5b301d")
	s.box(root, Vector3(2.39,0.092,0), Vector3(0.83,0.018,0.34), "301d17")
	for column: int in 8:
		var x := 2.04+column*0.10
		s.box(root, Vector3(x,0.115,0), Vector3(0.023,0.023,0.36), "b3793f")
		for row: int in 3:
			var z := (row-1)*0.108 + 0.03*cos(2.1*column)
			s.box(root, Vector3(x,0.116,z), Vector3(0.076,0.057,0.074), "eab359" if row==0 else "af6531")
	for i: int in 2:
		for layer: int in range(1+i):
			_basket(Vector3(3.54+i*0.87,layer*0.17,0), 0.53)
		_buns(Vector3(3.54+i*0.87,0.17*(i+1),0), 0.74)
	_steam(Vector3(4.40,0.43,0), 0.75, 1.21)


## Nested bevels share one low-poly mesh across the old ceramics.
func _round(at: Vector3, diameter: float, height: float, glaze: String) -> void:
	s.shard(root, at+Vector3.UP*height*0.5, Vector3(diameter,height,diameter), glaze, 0)


func _cup(at: Vector3, drink: String) -> void:
	_round(at, 0.137, 0.057, "4b7776")
	_round(at+Vector3.UP*0.048, 0.185, 0.071, "e4ddbc")
	_round(at+Vector3.UP*0.102, 0.196, 0.021, "39737b")
	_round(at+Vector3.UP*0.12, 0.135, 0.011, drink)


## One cup filled, the other upside down with an unglazed foot.
func tea_pair(at: Vector3) -> void:
	_teapot(at+Vector3(-0.29,0,-0.04))
	_cup(at+Vector3(0.21,0,0.12), "9e601f:gloss")
	var other := at+Vector3(0.55,0,-0.08)
	_round(other, 0.196, 0.021, "39737b")
	_round(other+Vector3.UP*0.019, 0.185, 0.071, "e4ddbc")
	_round(other+Vector3.UP*0.083, 0.137, 0.043, "b58463")
	_round(other+Vector3.UP*0.123, 0.091, 0.006, "7e5946")


func _dish(at: Vector3, diameter: float) -> void:
	_round(at, diameter*0.78, 0.036, "a6b9a1")
	_round(at+Vector3.UP*0.031, diameter, 0.037, "fff2ca")
	_round(at+Vector3.UP*0.064, diameter*0.82, 0.01, "90b6a7")


func _sticks(at: Vector3, angle: float) -> void:
	for i: int in 2:
		s.tilted_box(root, at+Vector3(0,0.014,i*0.062), Vector3(0.47,0.028,0.023), "efb567", Vector3(0,angle+i*0.055,0))


func _jar(at: Vector3, glaze: String) -> void:
	_round(at, 0.3, 0.095, "47261f")
	_round(at+Vector3.UP*0.08, 0.44, 0.31, glaze)
	_round(at+Vector3.UP*0.37, 0.30, 0.074, glaze)
	_round(at+Vector3.UP*0.43, 0.225, 0.12, "ac3320")
	_round(at+Vector3.UP*0.467, 0.251, 0.036, "eba541")
	s.tilted_box(root, at+Vector3(0,0.244,0.222), Vector3(0.174,0.174,0.024), "d33a1f", Vector3(0,0,PI*0.25))
	s.box(root, at+Vector3(0,0.244,0.24), Vector3(0.055,0.092,0.02), "48241a")


func _teapot(at: Vector3) -> void:
	_round(at, 0.26, 0.064, "537d70")
	_round(at+Vector3.UP*0.055, 0.41, 0.225, "6bb29b")
	_round(at+Vector3.UP*0.256, 0.325, 0.047, "396558")
	_round(at+Vector3.UP*0.301, 0.26, 0.045, "8cb29a")
	_round(at+Vector3.UP*0.337, 0.085, 0.055, "5a3523")
	for side: float in [-1.0,1.0]:
		s.tilted_box(root, at+Vector3(-0.244,0.18+0.081*side,0), Vector3(0.17,0.048,0.055), "467669", Vector3(0,0,-side*0.29))
	s.box(root, at+Vector3(-0.309,0.18,0), Vector3(0.042,0.149,0.055), "467669")
	s.tilted_box(root, at+Vector3(0.25,0.21,0), Vector3(0.24,0.083,0.09), "80ad96", Vector3(0,0,0.55))
	s.box(root, at+Vector3(0.346,0.293,0), Vector3(0.083,0.081,0.087), "97bea8")
	_steam(at+Vector3(0.346,0.333,0), 0.47, 0.98)


func _steam(at: Vector3, width: float, height: float) -> void:
	if air == null:
		return
	steam(root, at, width, height)


static func steam(parent: Node3D, at: Vector3, width: float, height: float) -> MeshInstance3D:
	var plume := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	var vapor := ShaderMaterial.new()
	vapor.shader = STEAM
	plume.mesh = sheet
	plume.material_override = vapor
	plume.position = at+Vector3.UP*height*0.5
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plume)
	return plume


func _basket(at: Vector3, diameter: float) -> void:
	_round(at, diameter, 0.164, "c47b36")
	for i: int in 12:
		var a := i*TAU/12.0
		var edge := Vector3(sin(a)*diameter*0.48,0.08,cos(a)*diameter*0.48)
		s.tilted_box(root, at+edge, Vector3(diameter*0.15,0.118,0.038), "b8682e" if i%2 else "da8e43", Vector3(0,a,0))
	_round(at+Vector3.UP*0.137, diameter*1.045, 0.033, "f7b955")
	_round(at+Vector3.UP*0.17, diameter*0.83, 0.009, "81401e")


func _buns(at: Vector3, size: float) -> void:
	for i: int in 5:
		var a := i*TAU/5.0
		var bun := at + Vector3(0.19*cos(a),0,0.19*sin(a))*size
		_round(bun, 0.201*size, 0.125*size, "fff2ce")
		s.tilted_box(root, bun+Vector3.UP*0.136*size, Vector3(0.086,0.05,0.08)*size, "ffdf94", Vector3(0,a,0))


func _steamer(at: Vector3) -> void:
	_basket(at, 0.664)
	_basket(at+Vector3.UP*0.175, 0.672)
	_buns(at+Vector3.UP*0.35, 1.0)
	_steam(at+Vector3.UP*0.45, 1.04, 1.48)


func _roast(at: Vector3) -> void:
	_dish(at, 0.665)
	for side: float in [-1.0,1.0]:
		var leg := at+Vector3(-0.08*side,0.073,side*0.111)
		s.box(root, leg+Vector3(0.174*side,0.057,0), Vector3(0.21,0.064,0.067), "f2da9d")
		s.box(root, leg+Vector3(0.28*side,0.057,0), Vector3(0.051,0.083,0.107), "ffebc0")
		s.shard(root, leg+Vector3.UP*0.086, Vector3(0.30,0.17,0.207), "b54a20", 0)
		s.shard(root, leg+Vector3.UP*0.175, Vector3(0.21,0.042,0.139), "f58e2f", 0)
		s.tilted_box(root, leg+Vector3.UP*0.199, Vector3(0.043,0.02,0.114), "7d301c", Vector3(0,side*0.4,0))


func _bundle(at: Vector3) -> void:
	s.shard(root, at+Vector3.UP*0.15, Vector3(0.612,0.3,0.514), "345478", 0)
	s.shard(root, at+Vector3.UP*0.316, Vector3(0.503,0.126,0.425), "547998", 0)
	for x: float in [-0.17,0.17]:
		s.box(root, at+Vector3(x,0.196,0), Vector3(0.045,0.387,0.533), "d7ae66")
		s.tilted_box(root, at+Vector3(x*0.36,0.45,0), Vector3(0.212,0.106,0.148), "5c84a5", Vector3(0,0,signf(x)*0.51))
	s.box(root, at+Vector3.UP*0.439, Vector3(0.088,0.116,0.161), "bd732c")
