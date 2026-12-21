extends RefCounted

## The winder and the cutting board share the blocked footprint of one
## workbench. A hand turns the small crank, the other guides the silk.
const Shapes = preload("res://presentation/voxel/props/voxel_shapes.gd")
const Town = preload("res://presentation/voxel/props/voxel_town.gd")


func build(s: Shapes, block: Node3D, w: float, d: float, air: VoxelAmbience, data: Dictionary) -> void:
	var table := Node3D.new()
	table.name = "SilkBench"
	block.add_child(table)
	# Leave a standing bay between the end of the bench and the wall.
	var bay := minf(1.05, w * 0.3)
	table.position.x = -0.5 * w + bay
	var width := w - bay
	var silk := String(data.get("robe", "bc482b"))
	var cloth := String(data.get("cloth", "365775"))
	for x: float in [0.12, width - 0.12]:
		for z: float in [-d * 0.39, d * 0.39]:
			s.box(table, Vector3(x, 0.41, z), Vector3(0.16, 0.82, 0.15), "603322")
		s.box(table, Vector3(x, 0.32, 0), Vector3(0.115, 0.1, d * 0.84), "854623")
	s.box(table, Vector3(width * 0.5, 0.31, 0), Vector3(width, 0.105, 0.094), "6c381c")
	s.box(table, Vector3(width * 0.5, 0.84, 0), Vector3(width, 0.18, d), "a66135")
	# A cut of indigo falls over the near edge. Gold measured marks on
	# the rule, the shears and a folded robe sit to the right of the reel.
	var cx := width * 0.61
	var edge := d * 0.5
	s.box(table, Vector3(cx, 0.95, 0.12*d), Vector3(width*0.43, 0.036, 0.8*d), cloth)
	s.box(table, Vector3(cx, 0.7, edge+0.029), Vector3(width*0.43, 0.51, 0.045), cloth)
	for side: int in [-1, 1]:
		var seam := cx + side * width * 0.177
		s.box(table, Vector3(seam, 0.973, 0.12*d), Vector3(0.036, 0.012, 0.79*d), "dab786")
		s.box(table, Vector3(seam, 0.703, edge+0.056), Vector3(0.036, 0.505, 0.013), "dab786")
		s.tilted_box(table, Vector3(cx+0.12, 0.999, 0.28+side*0.066), Vector3(0.36, 0.034, 0.055), "ccd3ce:gloss", Vector3(0, -side*0.33, 0))
		s.box(table, Vector3(cx+0.35, 1.001, 0.28+side*0.135), Vector3(0.13, 0.052, 0.096), "73432b")
	s.box(table, Vector3(cx, 1.001, -0.11), Vector3(width*0.36, 0.052, 0.092), "e5b66a")
	for i: int in 9:
		s.box(table, Vector3(cx+(i-4)*width*0.038, 1.031, -0.095), Vector3(0.018, 0.01, 0.056), "573f27")
	for i: int in 3:
		s.box(table, Vector3(width-0.29, 0.99+i*0.092, -0.23), Vector3(0.47, 0.086, 0.62), silk)
	s.box(table, Vector3(width-0.29, 1.223, -0.23), Vector3(0.094, 0.025, 0.63), "ffe0bc")
	# Brass bearings and the square posts stay still. The reel itself
	# turns about its axle, along with the ivory-coloured silk.
	var reel := Node3D.new()
	reel.name = "WindingReel"
	table.add_child(reel)
	reel.position = Vector3(0.388, 1.335, 0.25)
	for sign_x: int in [-1, 1]:
		var post := reel.position + Vector3(sign_x*0.3, 0, 0)
		s.box(table, post-Vector3.UP*0.18, Vector3(0.087, 0.47, 0.116), "804323")
		s.box(table, post, Vector3(0.113, 0.13, 0.135), "e8ad57")
		for i: int in 3:
			s.tilted_box(reel, Vector3(sign_x*0.239, 0, 0), Vector3(0.053, 0.621, 0.051), "bd7337", Vector3(PI*i/3, 0, 0))
	s.box(reel, Vector3(-0.018, 0, 0), Vector3(0.855, 0.061, 0.061), "452c20")
	for i: int in 6:
		var angle := TAU*i/6
		var radial := Vector3(0, cos(angle), sin(angle))
		s.tilted_box(reel, radial*0.257, Vector3(0.562, 0.056, 0.06), "c07a42", Vector3(angle, 0, 0))
		s.tilted_box(reel, radial*0.244, Vector3(0.36, 0.035, 0.286), "ffe9b0" if i%2 else "edc881", Vector3(angle, 0, 0))
		s.tilted_box(reel, radial*0.267, Vector3(0.087, 0.02, 0.3), silk, Vector3(angle, 0, 0))
	s.box(reel, Vector3(-0.418, 0.081, 0), Vector3(0.047, 0.218, 0.058), "7b452c")
	s.box(reel, Vector3(-0.478, 0.17, 0), Vector3(0.201, 0.069, 0.069), "eeb76a")
	var worker := Winder.new()
	worker.name = "Winder"
	worker.configure(data["winding"])
	worker.position = Vector3(-bay*0.49, 0, 0)
	worker.rotation.y = PI * 0.5
	worker.air = air
	worker.centre = block.position + Vector3.UP
	worker.reel = reel
	table.add_child(worker)


class Winder extends Town.Bystander:
	var reel: Node3D
	var strand := Node3D.new()
	var previous := 0.0

	func _prop() -> void:
		add_child(strand)
		_held(strand, Vector3.ZERO, Vector3(0.021, 0.019, 1.0), "fff0be")

	func _work() -> void:
		# Slow at the ends of a traverse to check the lay of the thread.
		var feed := sin(clock*1.31 + 0.3*sin(clock*0.67))
		var step := clampf(clock - previous, 0.0, 0.09)
		previous = clock
		reel.rotation.x += step * (0.3 + 4.4 * smoothstep(0.02, 0.56, 1.0 - absf(feed)))
		var pin := reel.to_global(Vector3(-0.49, 0.17, 0))
		var lean := 0.11 + 0.12 * smoothstep(1.18, 1.49, pin.y-global_position.y)
		torso.rotation.x = lean
		var hip := Vector3.UP * 0.59
		torso.position = hip - torso.basis * hip + Vector3.UP * _breath()
		var reach := torso.to_local(pin) - arms[0].position
		arms[0].basis = Basis(Quaternion(Vector3.DOWN, reach.normalized())).scaled_local(Vector3(1, reach.length()/0.37, 1))
		arms[1].rotation = Vector3(-1.59-0.25*feed, -0.1, 0.1)
		var finger := to_local(hand(1))
		var contact := to_local(reel.get_parent_node_3d().to_global(reel.position + Vector3(0.122*feed, 0.12, -0.2)))
		var thread := contact - finger
		strand.transform = Transform3D(Basis.looking_at(thread, Vector3.UP).scaled_local(Vector3(1, 1, thread.length())), (finger+contact)*0.5)
