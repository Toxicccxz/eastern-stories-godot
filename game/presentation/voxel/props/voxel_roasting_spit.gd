extends Node3D

## A hand-turned spit laid across a pair of iron forks. Only the skewer,
## roast and handle turn. The existing hearth supplies the fire and light.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
var _air: VoxelAmbience


func build(s: Shapes, w: float, air: VoxelAmbience) -> void:
	_air = air
	name = "RoastingSpit"
	position.y = 1.24
	var stone := get_parent() as Node3D
	for side: int in [-1, 1]:
		var x := side * w * 0.403
		s.box(stone, Vector3(x, 0.858, 0), Vector3(0.085, 0.751, 0.085), "3f3430")
		s.box(stone, Vector3(x, 0.61, 0), Vector3(0.23, 0.09, 0.32), "65574c")
		for prong: int in [-1, 1]:
			s.box(stone, Vector3(x, 1.22, 0.087 * prong), Vector3(0.09, 0.22, 0.064), "776055")
	s.box(self, Vector3.ZERO, Vector3(w * 0.93, 0.083, 0.083), "a59275")
	s.box(self, Vector3(-w * 0.46, 0.164, 0), Vector3(0.065, 0.4, 0.079), "463833")
	s.box(self, Vector3(-w * 0.463, 0.33, 0), Vector3(0.243, 0.1, 0.104), "884727")
	# A lacquered rind over the shoulders, then the rib cuts and the haunch.
	var meat := Node3D.new()
	add_child(meat)
	meat.scale = Vector3.ONE * minf(1.0, w / 3.9)
	s.merge(meat, self)
	var skin := ["8c341c", "a8471e", "c05420", "aa4017", "c86124"]
	for i: int in 11:
		var p := Vector3((i-5.7)*0.185, 0.013*sin(i), 0)
		var r := 0.704 + 0.132*cos(i*0.72)
		s.box(meat, p, Vector3(0.194, r, r*0.68), skin[i%5])
		s.box(meat, p, Vector3(0.195, r*0.66, r), skin[(i+1)%5])
		if i > 1 and i < 8:
			s.box(meat, p+Vector3(0, r*0.5, 0), Vector3(0.048, 0.026, r*0.57), "e4973c")
	s.box(meat, Vector3(1.02, 0, 0), Vector3(0.54, 0.54, 0.538), "b14a20")
	s.box(meat, Vector3(1.326, -0.046, 0), Vector3(0.199, 0.226, 0.29), "89351a")
	for side: int in [-1,1]:
		s.box(meat, Vector3(1.15, 0.087, side*0.271), Vector3(0.096, 0.048, 0.016), "592818")
		s.tilted_box(meat, Vector3(0.883, 0.293, side*0.167), Vector3(0.146, 0.19, 0.144), "7f2f19", Vector3(0, 0, 0.46))
		for x: float in [-0.827, 0.516]:
			s.box(meat, Vector3(x, -0.201, side*0.286), Vector3(0.354, 0.292, 0.287), "b44a1a")
			s.box(meat, Vector3(x+0.066, -0.388, side*0.298), Vector3(0.194, 0.146, 0.17), "762f14")
			s.box(meat, Vector3(x+0.15, -0.468, side*0.291), Vector3(0.142, 0.1, 0.12), "49231b")
	set_process(air != null)


func _process(_delta: float) -> void:
	if not is_instance_valid(_air):
		return
	# A short turn and a longer pause to brown each face.
	var phase := _air.clock * 0.39
	rotation.x = (floorf(phase) + smoothstep(0.0, 0.38, fposmod(phase, 1.0))) * PI * 0.5
